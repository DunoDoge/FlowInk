import DefaultTheme from 'vitepress/theme';
import { h } from 'vue';
import { useData } from 'vitepress';
import './custom.css';

function otherLanguageHref(site, page) {
  const chinese = String(site.lang || '').toLowerCase().startsWith('zh');
  const otherLocale = chinese ? 'en' : 'zh-CN';
  const otherBase = site.base.replace(/\/(zh-CN|en)\/$/i, `/${otherLocale}/`);
  const relativePath = page.relativePath || 'index.md';
  if (relativePath === 'index.md') {
    return otherBase;
  }
  return `${otherBase}${relativePath.replace(/\.md$/, '.html')}`;
}

function languageLink(site, page, mobile) {
  const chinese = String(site.lang || '').toLowerCase().startsWith('zh');
  return h('a', {
    class: [
      'flowink-language-switch',
      mobile ? 'flowink-language-switch-mobile' : 'flowink-language-switch-desktop',
    ],
    href: otherLanguageHref(site, page),
    'aria-label': chinese ? '切换到英文' : '切换到简体中文',
  }, chinese ? 'English' : '简体中文');
}

export default {
  extends: DefaultTheme,
  Layout() {
    const { site, page } = useData();
    return h(DefaultTheme.Layout, null, {
      'nav-bar-content-after': () => languageLink(site.value, page.value, false),
      'nav-screen-content-after': () => languageLink(site.value, page.value, true),
    });
  },
};
