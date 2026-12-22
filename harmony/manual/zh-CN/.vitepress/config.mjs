import { fileURLToPath } from 'node:url';
import { makeSiteConfig } from '../../shared/config.mjs';

export default makeSiteConfig({
  lang: 'zh-CN',
  title: '流墨使用手册',
  description: '按任务组织的流墨用户手册：记录、整理、提醒、锁定与备份。',
  base: '/FlowInk/manual/zh-CN/',
  outDir: fileURLToPath(new URL('../../site-dist/manual/zh-CN', import.meta.url)),
  footerMessage: '本手册随流墨版本更新，内容以当前版本的界面为准。',
  nav: [
    { text: '开始使用', link: '/getting-started' },
    { text: '记笔记', link: '/notes' },
    { text: '整理与查找', link: '/organize' },
    { text: '备份与恢复', link: '/backup-migration' },
  ],
  sidebar: [
    {
      text: '开始使用',
      items: [{ text: '第一次使用流墨', link: '/getting-started' }],
    },
    {
      text: '记下内容',
      items: [
        { text: '笔记与待办清单', link: '/notes' },
        { text: '照片、录音、文件与手绘', link: '/attachments' },
      ],
    },
    {
      text: '整理与保护',
      items: [
        { text: '分类、标签、搜索与归档', link: '/organize' },
        { text: '提醒、置顶与锁定', link: '/reminders-lock' },
        { text: '分享、快捷方式与桌面卡片', link: '/sharing-widgets' },
      ],
    },
    {
      text: '数据与设置',
      items: [
        { text: '备份、恢复与从安卓版迁移', link: '/backup-migration' },
        { text: '设置与常见问题', link: '/settings-faq' },
      ],
    },
  ],
});
