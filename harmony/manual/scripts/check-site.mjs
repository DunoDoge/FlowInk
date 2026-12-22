/**
 * 核对手册构建结果：所有规定主题、内部链接、语言切换目标与本地搜索索引。
 * 用法：node scripts/check-site.mjs
 */
import { existsSync, readFileSync, readdirSync, statSync } from 'node:fs';
import { dirname, join, relative } from 'node:path';
import { fileURLToPath } from 'node:url';
import { TOPICS } from './manual-topics.mjs';
export const LOCALES = ['zh-CN', 'en'];

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const siteRoot = join(root, 'site-dist', 'manual');
const errors = [];

function walk(directory) {
  const result = [];
  for (const name of readdirSync(directory)) {
    const path = join(directory, name);
    if (statSync(path).isDirectory()) {
      result.push(...walk(path));
    } else {
      result.push(path);
    }
  }
  return result;
}

function mapUrlPath(urlPath) {
  const decoded = decodeURIComponent(urlPath);
  if (!decoded.startsWith('/FlowInk/manual/')) {
    return null;
  }
  const path = decoded.slice('/FlowInk/'.length);
  const withIndex = decoded.endsWith('/') ? `${path}index.html` : path;
  return join(root, 'site-dist', withIndex.split('/').join(requireSeparator()));
}

function requireSeparator() {
  return process.platform === 'win32' ? '\\' : '/';
}

function checkInternalLink(source, href) {
  if (/^(https?:|mailto:|tel:|data:|javascript:)/i.test(href) || href.startsWith('#')) {
    return;
  }
  const withoutHash = href.split('#')[0].split('?')[0];
  if (withoutHash === '') {
    return;
  }
  let pathname;
  try {
    pathname = new URL(withoutHash, `https://manual.invalid/FlowInk/manual/${relative(siteRoot, source).split('\\').join('/')}`).pathname;
  } catch (error) {
    errors.push(`[链接] ${relative(siteRoot, source)} 的地址无法解析：${href}`);
    return;
  }
  const target = mapUrlPath(pathname);
  if (target === null) {
    errors.push(`[链接] ${relative(siteRoot, source)} 指向手册站点之外的站内地址：${href}`);
    return;
  }
  if (!existsSync(target)) {
    errors.push(`[链接] ${relative(siteRoot, source)} 的站内目标不存在：${href}`);
  }
}

if (!existsSync(siteRoot)) {
  console.error('还没有手册构建结果，请先运行 npm run build');
  process.exit(1);
}

for (const locale of LOCALES) {
  const localeRoot = join(siteRoot, locale);
  const pages = ['index', ...TOPICS].map((name) => join(localeRoot, `${name}.html`));
  for (const page of pages) {
    if (!existsSync(page)) {
      errors.push(`[${locale}] 缺少页面：${relative(siteRoot, page)}`);
    }
  }
  if (!existsSync(localeRoot)) {
    continue;
  }
  const files = walk(localeRoot);
  for (const file of files) {
    if (/\.(mp4|webm|mov|m4v|gif)$/i.test(file)) {
      errors.push(`[${locale}] 首版手册不能包含视频或 GIF：${relative(siteRoot, file)}`);
    }
  }
  const htmlFiles = files.filter((file) => file.endsWith('.html'));
  for (const file of htmlFiles) {
    const html = readFileSync(file, 'utf8');
    const hrefs = [...html.matchAll(/\shref="([^"]+)"/g)].map((match) => match[1]);
    for (const href of hrefs) {
      checkInternalLink(file, href);
    }
    let chapterScreenshots = 0;
    for (const match of html.matchAll(/<img\b[^>]*>/gi)) {
      const tag = match[0];
      const src = /\ssrc="([^"]+)"/.exec(tag)?.[1];
      const alt = /\salt="([^"]*)"/.exec(tag)?.[1]?.trim() ?? '';
      if (src === undefined) {
        errors.push(`[截图] ${relative(siteRoot, file)} 的 img 缺少 src`);
        continue;
      }
      if (src.includes(`/manual/${locale}/manual/`)) {
        chapterScreenshots++;
        checkInternalLink(file, src);
        if (alt === '') {
          errors.push(`[截图] ${relative(siteRoot, file)} 的截图缺少 alt 说明：${src}`);
        }
      }
    }
    const relativeHtml = relative(siteRoot, file).replaceAll('\\', '/');
    const isChapter = !relativeHtml.endsWith(`${locale}/index.html`) && !relativeHtml.endsWith(`${locale}/404.html`);
    if (isChapter && chapterScreenshots === 0) {
      errors.push(`[截图] ${locale} ${relative(siteRoot, file)} 没有带编号标注的当前界面截图`);
    }
    if (html.includes('flowink-language-switch') && !html.includes('flowink-language-switch-desktop')) {
      errors.push(`[${locale}] ${relative(siteRoot, file)} 缺少语言切换链接`);
    }
  }

  const switchHtml = existsSync(pages[0]) ? readFileSync(pages[0], 'utf8') : '';
  if (!switchHtml.includes('flowink-language-switch')) {
    errors.push(`[${locale}] 首页缺少语言切换链接`);
  }
  const other = locale === 'zh-CN' ? 'en' : 'zh-CN';
  if (!switchHtml.includes(`/FlowInk/manual/${other}/`)) {
    errors.push(`[${locale}] 语言切换没有指向 ${other}`);
  }

  const searchIndexes = files.filter((file) => /localSearchIndex/i.test(file) && file.endsWith('.js'));
  if (searchIndexes.length === 0) {
    errors.push(`[${locale}] 没有生成全文搜索索引`);
  } else {
    const text = readFileSync(searchIndexes[0], 'utf8');
    const expected = locale === 'zh-CN' ? '备份' : 'backup';
    if (!text.includes(expected)) {
      errors.push(`[${locale}] 搜索索引中没有找到“${expected}”相关内容`);
    }
  }
}

const landing = join(siteRoot, 'index.html');
if (!existsSync(landing)) {
  errors.push('缺少手册语言入口页 index.html');
} else {
  const html = readFileSync(landing, 'utf8');
  for (const locale of LOCALES) {
    if (!html.includes(`./${locale}/`)) {
      errors.push(`语言入口页缺少 ${locale}`);
    }
  }
}

const rootIndex = join(root, 'site-dist', 'index.html');
if (!existsSync(rootIndex)) {
  errors.push('缺少站点根入口 index.html（/FlowInk/ 不能 404）');
} else {
  const html = readFileSync(rootIndex, 'utf8');
  if (!html.includes('./manual/')) {
    errors.push('站点根入口没有指向 manual/ 手册入口');
  }
}

if (errors.length > 0) {
  for (const error of errors) {
    console.error(error);
  }
  console.error(`手册站点检查失败：${errors.length} 条问题`);
  process.exit(1);
}

console.log(`手册站点检查通过：${LOCALES.length} 种语言，${TOPICS.length} 个主题，根入口、链接、标注截图与搜索索引均已核对`);
