// What programs like Chromium expect of the kernel beyond the usual: wrong flags and addresses are refused, eventfds are
// shared with other processes, and mapped memory is replaced in one step for the other threads. Built and run by run.ps1.
#define _GNU_SOURCE
#include <errno.h>
#include <poll.h>
#include <pthread.h>
#include <sched.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/epoll.h>
#include <sys/eventfd.h>
#include <sys/mman.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/syscall.h>
#include <sys/wait.h>
#include <unistd.h>

static int bad;
static void check(const char *what, long got, long want) { int ok = got == want; bad += !ok; printf("%s %s", ok ? "ok  " : "FAIL", what); if (!ok) printf(": %ld, not %ld", got, want); puts(""); fflush(stdout); }

static long put(int s, const char *t, int n, const int *fd, int fds) {
    char c[64] = {0};
    struct iovec v = {(void *)t, n};
    struct msghdr m = {.msg_iov = &v, .msg_iovlen = 1};
    if (fds) {
        m.msg_control = c; m.msg_controllen = CMSG_SPACE(4 * fds);
        struct cmsghdr *h = CMSG_FIRSTHDR(&m);
        h->cmsg_level = SOL_SOCKET; h->cmsg_type = SCM_RIGHTS; h->cmsg_len = CMSG_LEN(4 * fds);
        memcpy(CMSG_DATA(h), fd, 4 * fds);
    }
    return sendmsg(s, &m, 0);
}

static long get(int s, char *t, int n, int *fd, int *fds, int *flags) {
    char c[64];
    struct iovec v = {t, n};
    struct msghdr m = {.msg_iov = &v, .msg_iovlen = 1, .msg_control = c, .msg_controllen = sizeof c};
    long r = recvmsg(s, &m, MSG_CMSG_CLOEXEC);
    struct cmsghdr *h = CMSG_FIRSTHDR(&m);
    *fds = h ? (h->cmsg_len - CMSG_LEN(0)) / 4 : 0;
    if (h) memcpy(fd, CMSG_DATA(h), 4 * *fds);
    if (flags) *flags = m.msg_flags;
    return r;
}

/* Chromium asks for these with wrong flags to see whether there is the call at all, and ends if it gets one. */
static void flags(void) {
    int p[2], s = socket(AF_UNIX, SOCK_STREAM, 0);
    uint64_t cookie = 0;
    socklen_t n = sizeof cookie;
    check("memfd_create, wrong flags", syscall(SYS_memfd_create, "", ~0) < 0 ? errno : 0, EINVAL);
    check("eventfd2, wrong flags", syscall(SYS_eventfd2, 0, ~0) < 0 ? errno : 0, EINVAL);
    check("pipe2, wrong flags", syscall(SYS_pipe2, p, ~0) < 0 ? errno : 0, EINVAL);
    check("dup3, wrong flags", syscall(SYS_dup3, s, 90, ~0) < 0 ? errno : 0, EINVAL);
    check("epoll_create1, wrong flags", syscall(SYS_epoll_create1, ~0) < 0 ? errno : 0, EINVAL);
    check("timerfd_create, wrong flags", syscall(SYS_timerfd_create, 1, ~0) < 0 ? errno : 0, EINVAL);
    check("inotify_init1, wrong flags", syscall(SYS_inotify_init1, ~0) < 0 ? errno : 0, EINVAL);
    for (int i = 0; i < 2; i++) { int f = i ? syscall(SYS_eventfd2, 3, EFD_SEMAPHORE | EFD_CLOEXEC | EFD_NONBLOCK) : syscall(SYS_memfd_create, "", 3); check(i ? "eventfd2, all its flags" : "memfd_create, two flags", f >= 0, 1); close(f); }
    check("SO_COOKIE", getsockopt(s, SOL_SOCKET, 57, &cookie, &n), 0);
    check("eight bytes of it", n == 8 && cookie != 0, 1);
    close(s);
}

/* An eventfd that another process gets is the same for both, also for who waits for it already. */
static void *reader(void *fd) { uint64_t n = 0; return (void *)(long)(read(*(int *)fd, &n, 8) == 8 ? n : 99); }
static void events(void) {
    int s[2], e[2] = {eventfd(2, EFD_NONBLOCK), eventfd(0, 0)}, got[4], n, fl, st = 0, d = dup(e[0]), ep = epoll_create1(0);
    uint64_t v = 0;
    char b[8];
    void *r = 0;
    struct epoll_event w = {.events = EPOLLIN};
    struct stat f;
    pthread_t t;
    alarm(30); /* it would wait for ever */
    socketpair(AF_UNIX, SOCK_STREAM, 0, s);
    pid_t k = fork(); /* it has copies of its own, which it does not use */
    if (!k) {
        if (get(s[1], b, 8, got, &n, &fl) != 1 || n != 2) _exit(1);
        if (read(got[0], &v, 8) != 8 || v != 2) _exit(2);
        if (read(got[0], &v, 8) != -1 || errno != EAGAIN) _exit(3);
        if (read(got[0], &v, 4) != -1 || errno != EINVAL) _exit(4);
        v = 5;
        if (write(got[1], &v, 8) != 8) _exit(5);
        struct pollfd p = {got[0], POLLIN, 0};
        if (poll(&p, 1, 5000) != 1 || read(got[0], &v, 8) != 8 || v != 7) _exit(6);
        v = 9; write(got[0], &v, 8);
        _exit(0);
    }
    pthread_create(&t, NULL, reader, &e[1]);
    usleep(100000);
    epoll_ctl(ep, EPOLL_CTL_ADD, d, &w);
    put(s[0], "x", 1, e, 2);
    pthread_join(t, &r);
    check("who read an eventfd when it was passed on", (long)r, 5);
    check("empty for both", epoll_wait(ep, &w, 1, 0), 0);
    v = 3; write(e[0], &v, 8); v = 4; write(d, &v, 8);
    waitpid(k, &st, 0);
    check("the other process and the eventfds", WEXITSTATUS(st), 0);
    check("news from it", epoll_wait(ep, &w, 1, 5000), 1);
    check("after its end", read(d, &v, 8) == 8 ? (long)v : -errno, 9);
    check("not a socket", fstat(d, &f) == 0 && S_ISSOCK(f.st_mode), 0);
    int q = eventfd(3, EFD_SEMAPHORE | EFD_NONBLOCK);
    put(s[0], "x", 1, &q, 1);
    get(s[1], b, 8, got, &n, &fl);
    long sum = 0;
    for (n = 0; read(n & 1 ? q : got[0], &v, 8) == 8; n++) sum += v;
    check("one at a time", sum * 10 + n, 33);
    close(s[0]); close(s[1]); close(d); close(ep); close(q); close(got[0]); close(e[0]); close(e[1]);
    alarm(0);
}

/* What replaces memory in use is there at once for the other threads. */
static volatile int g_over;
static void *looks(void *p) { long wrong = 0; while (!g_over) for (int i = 0; i < 16; i++) wrong += ((volatile long *)p)[i * 4096 + 7] != 0x1234567; return (void *)wrong; }
static void replaced(void) {
    size_t len = 16 * 4096 * sizeof(long);
    int f = syscall(SYS_memfd_create, "x", 1);
    pthread_t t[2];
    void *r[2];
    ftruncate(f, len);
    long *w = mmap(NULL, len, PROT_READ | PROT_WRITE, MAP_SHARED, f, 0), *at = mmap(NULL, len + 8192, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0) + 4096;
    for (size_t i = 0; i < len / sizeof *w; i++) at[i] = w[i] = 0x1234567;
    for (int i = 0; i < 2; i++) pthread_create(&t[i], NULL, looks, at);
    int failed = 0;
    for (int i = 0; i < 300; i++) failed += mmap(at, len, PROT_READ, MAP_SHARED | MAP_FIXED, f, 0) != at;
    g_over = 1;
    for (int i = 0; i < 2; i++) pthread_join(t[i], &r[i]);
    check("memory replaced under other threads", failed, 0);
    check("what they saw", (long)r[0] + (long)r[1], 0);
    munmap(w, len); close(f);
}

/* The kernel does not write where the program itself may not. Chromium makes sure of that. */
static void refused(void) {
    char *p = mmap(NULL, 0x20000, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    long pipes[2];
    memset(p, 1, 0x20000);
    mprotect(p, 0x1000e, PROT_READ);
    check("getrlimit to read-only memory", syscall(SYS_getrlimit, 6, p) < 0 ? errno : 0, EFAULT);
    check("which stays as it is", p[0], 1);
    check("getrlimit behind it", syscall(SYS_getrlimit, 6, p + 0x11000), 0);
    check("prlimit64", syscall(SYS_prlimit64, 0, 7, NULL, p) < 0 ? errno : 0, EFAULT);
    check("uname", syscall(SYS_uname, p) < 0 ? errno : 0, EFAULT);
    check("sysinfo", syscall(SYS_sysinfo, p) < 0 ? errno : 0, EFAULT);
    check("getrusage", syscall(SYS_getrusage, 0, p) < 0 ? errno : 0, EFAULT);
    check("pipe2", syscall(SYS_pipe2, p, 0) < 0 ? errno : 0, EFAULT);
    check("getrandom", syscall(SYS_getrandom, p, 16, 0) < 0 ? errno : 0, EFAULT);
    check("no memory at all", syscall(SYS_getrlimit, 6, 0x1000) < 0 ? errno : 0, EFAULT);
    check("pipe2, in order", syscall(SYS_pipe2, pipes, 0), 0);
    close(((int *)pipes)[0]); close(((int *)pipes)[1]);
    int st = -1;
    long k = syscall(SYS_clone, SIGCHLD | CLONE_CHILD_SETTID | CLONE_PARENT_SETTID, NULL, NULL, NULL, 0); /* the numbers go nowhere, and that is no error */
    if (!k) _exit(5);
    waitpid(k, &st, 0);
    check("a child whose number goes nowhere", WEXITSTATUS(st), 5);
    munmap(p, 0x20000);
}

int main(void) {
    refused();
    flags();
    events();
    replaced();
    puts(bad ? "KERNEL CALL TESTS FAILED" : "ALL KERNEL CALL TESTS PASSED");
    return bad != 0;
}
