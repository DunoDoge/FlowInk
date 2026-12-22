import { fileURLToPath } from 'node:url';
import { makeSiteConfig } from '../../shared/config.mjs';

export default makeSiteConfig({
  lang: 'en-US',
  title: 'FlowInk User Manual',
  description: 'A task-based FlowInk manual for notes, organizing, reminders, locking, and backups.',
  base: '/FlowInk/manual/en/',
  outDir: fileURLToPath(new URL('../../site-dist/manual/en', import.meta.url)),
  footerMessage: 'This manual is updated with FlowInk releases; the app interface in your current version is authoritative.',
  nav: [
    { text: 'Getting started', link: '/getting-started' },
    { text: 'Notes', link: '/notes' },
    { text: 'Organize', link: '/organize' },
    { text: 'Backup', link: '/backup-migration' },
  ],
  sidebar: [
    {
      text: 'Start here',
      items: [{ text: 'Your first FlowInk notes', link: '/getting-started' }],
    },
    {
      text: 'Write and capture',
      items: [
        { text: 'Notes and checklists', link: '/notes' },
        { text: 'Photos, audio, files, and sketches', link: '/attachments' },
      ],
    },
    {
      text: 'Organize and protect',
      items: [
        { text: 'Categories, tags, search, and archive', link: '/organize' },
        { text: 'Reminders, pinning, and locking', link: '/reminders-lock' },
        { text: 'Sharing, shortcuts, and home-screen cards', link: '/sharing-widgets' },
      ],
    },
    {
      text: 'Data and settings',
      items: [
        { text: 'Backup, restore, and Android migration', link: '/backup-migration' },
        { text: 'Settings and troubleshooting', link: '/settings-faq' },
      ],
    },
  ],
});
