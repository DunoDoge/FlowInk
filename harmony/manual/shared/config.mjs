import { defineConfig } from 'vitepress';

/** 两套 locale 构建共享的站点结构；语言特定文字由各自的配置传入。 */
export function makeSiteConfig(options) {
  const chinese = options.lang === 'zh-CN';
  return defineConfig({
    lang: options.lang,
    title: options.title,
    description: options.description,
    base: options.base,
    outDir: options.outDir,
    cleanUrls: false,
    lastUpdated: false,
    head: [
      ['meta', { name: 'theme-color', content: '#16294A' }],
      ['link', { rel: 'icon', type: 'image/png', href: `${options.base}flowink-mark.png` }],
    ],
    themeConfig: {
      logo: { src: '/flowink-mark.png', alt: chinese ? '流墨' : 'FlowInk', width: 32, height: 32 },
      siteTitle: options.title,
      nav: options.nav,
      sidebar: options.sidebar,
      outline: { level: [2, 3], label: chinese ? '本页目录' : 'On this page' },
      docFooter: { prev: chinese ? '上一篇' : 'Previous', next: chinese ? '下一篇' : 'Next' },
      returnToTopLabel: chinese ? '回到顶部' : 'Return to top',
      sidebarMenuLabel: chinese ? '菜单' : 'Menu',
      skipToContentLabel: chinese ? '跳到主要内容' : 'Skip to content',
      darkModeSwitchLabel: chinese ? '外观' : 'Appearance',
      lightModeSwitchTitle: chinese ? '切换到浅色模式' : 'Switch to light mode',
      darkModeSwitchTitle: chinese ? '切换到深色模式' : 'Switch to dark mode',
      langMenuLabel: chinese ? '更改语言' : 'Change language',
      externalLinkIcon: true,
      search: chinese ? {
        provider: 'local',
        options: {
          translations: {
            button: { buttonText: '搜索文档', buttonAriaLabel: '搜索文档' },
            modal: {
              displayDetails: '显示详情',
              resetButtonTitle: '清除搜索',
              backButtonTitle: '关闭搜索',
              noResultsText: '没有找到结果',
              footer: {
                selectText: '选中',
                selectKeyAriaLabel: '回车',
                navigateText: '切换',
                navigateUpKeyAriaLabel: '向上',
                navigateDownKeyAriaLabel: '向下',
                closeText: '关闭',
                closeKeyAriaLabel: 'Escape',
              },
            },
          },
        },
      } : { provider: 'local' },
      footer: { message: options.footerMessage },
    },
  });
}
