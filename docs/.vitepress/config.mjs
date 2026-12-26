import { defineConfig } from 'vitepress'

const repo = 'https://github.com/zhuzhi-09/wKernel64'

export default defineConfig({
  lang: 'zh-CN',
  title: 'wKernel64',
  description: '在 Windows 上直接运行 x86_64 的 Linux 程序和发行版，不用 WSL，不用虚拟机。',
  base: '/wKernel64/',
  lastUpdated: true,
  cleanUrls: true,
  // Notes for developers.
  srcExclude: ['x86dbt-notes.md'],
  head: [['link', { rel: 'icon', type: 'image/svg+xml', href: '/wKernel64/logo.svg' }]],
  markdown: {
    container: { tipLabel: '提示', warningLabel: '注意', dangerLabel: '危险', infoLabel: '说明', detailsLabel: '详细' },
    config(md) {
      // Parts of README.md are included; its links are to files of the repository.
      md.core.ruler.push('repository-links', (state) => {
        // The notices that GitHub knows, too; VitePress has no setting for their titles.
        const titles = { note: '说明', tip: '提示', important: '重要', warning: '注意', caution: '小心' }
        for (const t of state.tokens) if (t.type === 'github_alert_open') t.meta.title = titles[t.meta.type] ?? t.meta.title
        for (const block of state.tokens) for (const t of block.children ?? []) {
          const href = t.type === 'link_open' ? t.attrGet('href') : null
          if (href && /^(tools|src|tests|docs)\/|^(build\.ps1|NOTICE|LICENSE)/.test(href)) t.attrSet('href', `${repo}/blob/main/${href}`)
        }
      })
    },
  },
  themeConfig: {
    logo: '/logo.svg',
    nav: [
      { text: '快速开始', link: '/guide/start' },
      { text: '能用什么', link: '/help/works' },
      { text: '原理', link: '/more/how' },
    ],
    sidebar: [
      {
        text: '使用',
        items: [
          { text: '快速开始', link: '/guide/start' },
          { text: '日常使用', link: '/guide/use' },
          { text: '和 Windows 交换文件', link: '/guide/files' },
          { text: '网络', link: '/guide/network' },
        ],
      },
      {
        text: '帮助',
        items: [
          { text: '能用什么，不能用什么', link: '/help/works' },
          { text: '出了问题', link: '/help/troubleshooting' },
          { text: '安全', link: '/help/security' },
          { text: '更新和卸载', link: '/help/update' },
        ],
      },
      {
        text: '更多',
        items: [
          { text: '速度', link: '/more/speed' },
          { text: '原理', link: '/more/how' },
          { text: '编译和测试', link: '/more/build' },
        ],
      },
    ],
    socialLinks: [{ icon: 'github', link: repo }],
    editLink: { pattern: `${repo}/edit/main/docs/:path`, text: '在 GitHub 上修改这一页' },
    footer: {
      message: '以 Apache-2.0 许可证发布。Ubuntu 是 Canonical Ltd. 的商标，Windows 是微软集团的商标，Linux 是 Linus Torvalds 的商标，本项目和他们都没有关系。',
      copyright: '实验项目，不是成品',
    },
    search: {
      provider: 'local',
      options: {
        miniSearch: {
          options: {
            // Chinese has no spaces between words: every character, and every two next to each other, are a word.
            tokenize(text) {
              const words = []
              for (const [w] of text.toLowerCase().matchAll(/[a-z0-9_.-]+|[\u3400-\u9fff]+/g)) {
                if (w.charCodeAt(0) < 0x3400) { words.push(w); continue }
                if (w.length === 1) words.push(w)
                for (let i = 0; i + 1 < w.length; i++) words.push(w.slice(i, i + 2))
              }
              return words
            },
          },
          searchOptions: { combineWith: 'AND', prefix: true, fuzzy: false, boost: { title: 4, text: 2, titles: 1 } },
        },
        translations: {
          button: { buttonText: '搜索', buttonAriaLabel: '搜索' },
          modal: {
            displayDetails: '显示详细内容',
            resetButtonTitle: '清除',
            backButtonTitle: '关闭',
            noResultsText: '没有找到',
            footer: { selectText: '打开', navigateText: '切换', closeText: '关闭' },
          },
        },
      },
    },
    outline: { label: '本页内容', level: [2, 3] },
    docFooter: { prev: '上一页', next: '下一页' },
    lastUpdated: { text: '最后更新', formatOptions: { dateStyle: 'long' } },
    darkModeSwitchLabel: '外观',
    lightModeSwitchTitle: '换成浅色',
    darkModeSwitchTitle: '换成深色',
    sidebarMenuLabel: '目录',
    returnToTopLabel: '回到顶部',
    skipToContentLabel: '跳到正文',
    externalLinkIcon: true,
    notFound: { title: '没有这一页', quote: '网址可能变了，从首页或搜索里找找看。', linkText: '回到首页', linkLabel: '回到首页' },
  },
})
