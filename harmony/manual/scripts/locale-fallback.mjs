import { existsSync, mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

export const MANUAL_BASE = '/FlowInk/manual/';

function escapeHtml(value) {
  return String(value).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
}

/**
 * 为已声明但尚未翻译某个主题的语言写一个明确的英文回退入口。
 * 首版两种语言都有完整页面，因此不会产生回退页；以后新增语言时，缺失的页面
 * 至少不是 404，而是指向对应英文主题，并在 meta 与正文中说明实际显示英文。
 */
export function writeFallbackPages(siteDistRoot, options) {
  const written = [];
  const defaultLocale = options.defaultLocale;
  const topics = options.topics;
  for (const locale of options.locales) {
    if (locale.code === defaultLocale) {
      continue;
    }
    const localeRoot = join(siteDistRoot, locale.code);
    for (const topic of topics) {
      const destination = join(localeRoot, `${topic}.html`);
      if (existsSync(destination)) {
        continue;
      }
      const defaultName = topic === 'index' ? 'index.html' : `${topic}.html`;
      const defaultPage = join(siteDistRoot, defaultLocale, defaultName);
      if (!existsSync(defaultPage)) {
        continue;
      }
      const target = topic === 'index'
        ? `${MANUAL_BASE}${defaultLocale}/`
        : `${MANUAL_BASE}${defaultLocale}/${topic}.html`;
      const languageLinks = options.locales.map((item) => {
        const href = topic === 'index'
          ? `${MANUAL_BASE}${item.code}/`
          : `${MANUAL_BASE}${item.code}/${topic}.html`;
        const current = item.code === locale.code ? ' aria-current="page"' : '';
        return `<a href="${href}" hreflang="${escapeHtml(item.code)}"${current}>${escapeHtml(item.label || item.code)}</a>`;
      }).join(' · ');
      const html = [
        '<!doctype html>',
        `<html lang="${escapeHtml(locale.code)}">`,
        '<head>',
        '  <meta charset="utf-8">',
        '  <meta name="viewport" content="width=device-width, initial-scale=1">',
        `  <link rel="canonical" href="${target}">`,
        `  <title>${topic === 'index' ? 'User manual' : topic} — showing English</title>`,
        '  <style>html,body{margin:0}body{font:16px/1.7 system-ui,sans-serif;color:#16294A;background:#F7F2E7}.banner{padding:1rem 1.25rem;border-bottom:1px solid #D8D4C8}.banner h1{font-size:1.15rem;margin:0 0 .35rem}.banner p{margin:0 0 .5rem;color:#53627A}.banner a{color:#1e615b}iframe{display:block;width:100%;height:calc(100vh - 9.5rem);border:0;background:#fff}</style>',
        '</head>',
        '<body>',
        '  <header class="banner">',
        `    <h1>This page is not yet available in ${escapeHtml(locale.label || locale.code)}.</h1>`,
        `    <p>The English version is shown below. <a href="${target}">Open English in this window</a>.</p>`,
        `    <nav aria-label="Manual languages">${languageLinks}</nav>`,
        '  </header>',
        `  <iframe src="${target}" title="${escapeHtml((locale.label || locale.code) + ' fallback: English content')}"></iframe>`,
        '</body>',
        '</html>',
        '',
      ].join('\n');
      mkdirSync(localeRoot, { recursive: true });
      writeFileSync(destination, html);
      written.push(destination);
    }
  }
  return written;
}
