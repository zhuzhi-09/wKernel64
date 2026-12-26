# Runs the tests in an Ubuntu made by tools\fetch-ubuntu.ps1. They write into its /tmp and install and remove a package of their own.
#   What is in Python needs python3 there:  .\ubuntu.ps1 /bin/bash -c "apt-get update && apt-get install -y python3"
#   What is in C needs a clang with a static x86_64 Linux libc: $env:WK_NDK, a folder of the Android NDK. Without it these are left out.
param([string]$Rootfs = (Join-Path (Split-Path $PSScriptRoot) 'ubuntu'))
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$exe = Join-Path (Split-Path $here) 'out\wkernel64.exe'
$Rootfs = (Resolve-Path $Rootfs).Path
$tmp = Join-Path $Rootfs 'tmp'
$log = Join-Path $env:TEMP "wkernel64-test-$PID.txt"
$script:failed = 0

function Test([string]$name, [string]$want, [string[]]$run, [int]$seconds = 180) { # want: a line that says that all is well
    $p = Start-Process $exe -ArgumentList (@('--rootfs', "`"$Rootfs`"") + $run) -NoNewWindow -PassThru -RedirectStandardOutput $log -RedirectStandardError "$log.err"
    $null = $p.Handle
    if (!$p.WaitForExit($seconds * 1000)) { Stop-Process -Id $p.Id -Force; $end = 'no end' } else { $end = "exit $($p.ExitCode)" }
    $l = @(Get-Content $log -Encoding UTF8) + @(Get-Content "$log.err" -Encoding UTF8)
    $good = $end -ne 'no end' -and ($l -match $want) -and !($l -cmatch 'FAIL')
    $n = if ("$l" -match 'PASS: (\d+) ') { $Matches[1] } else { @($l -cmatch '^(\[PASS\]|ok )').Count }
    if ($good) { Write-Host "ok      $name ($n checks)" }
    else { $script:failed++; Write-Host "FAILED  $name ($end)"; $l | Where-Object { $_ -cnotmatch '^(\[PASS\]|ok )' } | Select-Object -First 25 | ForEach-Object { "          $_" } }
}
function Put([string]$file, [string]$as = $file) { Copy-Item (Join-Path $here $file) (Join-Path $tmp $as) -Force }

Put 'ubuntu-test.sh'
Test 'shell, files, processes, packages' 'ALL UBUNTU TESTS PASSED' '/bin/bash', '/tmp/ubuntu-test.sh'
$links = Get-Content (Join-Path $Rootfs '.wkernel-symlinks.tsv') -ErrorAction SilentlyContinue
if ($links -match '^/usr/bin/python3\t') {
    Put 'test-inotify.py'; Test 'inotify' 'ALL INOTIFY TESTS PASSED' '/usr/bin/python3', '/tmp/test-inotify.py'
    Put 'test-pthread.py'; Test 'pthreads' 'PTHREAD TESTS DONE' '/usr/bin/python3', '/tmp/test-pthread.py'
    Put 'ubuntu-pty.py'; Test 'terminals' 'PASS: \d+ terminal checks' '/usr/bin/python3', '/tmp/ubuntu-pty.py'
    $r = @(& (Join-Path $here 'test-box.ps1') -Ubuntu $Rootfs)
    if ($r -match 'ALL NETWORK TESTS PASSED') { Write-Host "ok      network mode nat ($(@($r -match '^\[PASS\]').Count) checks)" } else { $script:failed++; Write-Host 'FAILED  network mode nat'; $r }
} else { Write-Host 'left out: no python3 in this Ubuntu' }

$llvm = if ($env:WK_NDK) { Join-Path $env:WK_NDK 'toolchains\llvm\prebuilt\windows-x86_64' }
if ($llvm -and (Test-Path "$llvm\bin\clang.exe")) {
    foreach ($t in @(@('test-net-mmap', 'sockets and mapped files', 'ALL GUEST TESTS PASSED'), @('test-threads', 'signals and threads', 'ALL THREAD TESTS PASSED'), @('test-mem', 'memory', 'ALL MEMORY TESTS PASSED'), @('test-calls', 'flags, addresses, eventfds', 'ALL KERNEL CALL TESTS PASSED'))) {
        & "$llvm\bin\clang.exe" --target=x86_64-linux-android30 "--sysroot=$llvm\sysroot" -O1 -static -o (Join-Path $tmp $t[0]) (Join-Path $here "$($t[0]).c")
        if ($LASTEXITCODE) { throw "clang failed ($LASTEXITCODE)" }
        Test $t[1] $t[2] '/bin/bash', '-c', "`"/tmp/$($t[0]); exit`"" # from a shell, so that it is not the first process
    }
} else { Write-Host 'left out: the tests in C (WK_NDK is not set)' }
Remove-Item $log, "$log.err" -ErrorAction SilentlyContinue
foreach ($f in 'ubuntu-test.sh', 'test-inotify.py', 'test-pthread.py', 'ubuntu-pty.py', 'test-net-mmap', 'test-threads', 'test-mem', 'test-calls') { Remove-Item (Join-Path $tmp $f) -ErrorAction SilentlyContinue }
if ($script:failed) { Write-Host "$($script:failed) FAILED"; exit 1 }
Write-Host 'ALL TESTS PASSED'
