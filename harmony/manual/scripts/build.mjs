import { spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { writeFallbackPages } from './locale-fallback.mjs';
import { TOPICS } from './manual-topics.mjs';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const cli = join(root, 'node_modules', 'vitepress', 'bin', 'vitepress.js');
const manifest = JSON.parse(readFileSync(join(root, 'locales.json'), 'utf8'));
if (!existsSync(cli)) {
  console.error('找不到 VitePress，请先在 harmony/manual 运行 npm install');
  process.exit(2);
}

for (const locale of manifest.locales) {
  const result = spawnSync(process.execPath, [cli, 'build', locale.code], { cwd: root, stdio: 'inherit' });
  if (result.status !== 0) {
    process.exit(result.status ?? 1);
  }
}

const landing = [
  '<!doctype html>',
  '<html lang="zh-CN">',
  '<head>',
  '  <meta charset="utf-8">',
  '  <meta name="viewport" content="width=device-width, initial-scale=1">',
  '  <meta name="theme-color" content="#16294A">',
  '  <title>流墨使用手册 · FlowInk User Manual</title>',
  '  <style>',
  '    body{margin:0;min-height:100vh;display:grid;place-items:center;background:#FFF9EE;color:#16294A;font:16px/1.7 system-ui,sans-serif}',
  '    main{max-width:34rem;padding:2rem}',
  '    h1{font-size:clamp(2rem,7vw,3.2rem);line-height:1.15;margin:0 0 1rem}',
  '    p{color:#53627A}',
  '    nav{display:flex;gap:.75rem;flex-wrap:wrap;margin-top:1.5rem}',
  '    a{display:inline-block;padding:.7rem 1.15rem;border-radius:999px;background:#16294A;color:#FFF9EE;text-decoration:none}',
  '    a:last-child{background:#2E7D77}',
  '  </style>',
  '</head>',
  '<body>',
  '  <main>',
  '    <h1>流墨使用手册<br>FlowInk User Manual</h1>',
  '    <p>按任务组织的流墨用户手册。请选择语言。</p>',
  '    <nav aria-label="手册语言">',
  '      <a href="./zh-CN/" hreflang="zh-CN" lang="zh-CN">简体中文</a>',
  '      <a href="./en/" hreflang="en" lang="en">English</a>',
  '    </nav>',
  '  </main>',
  '</body>',
  '</html>',
  '',
].join('\n');
const landingPath = join(root, 'site-dist', 'manual', 'index.html');
mkdirSync(dirname(landingPath), { recursive: true });
writeFileSync(landingPath, landing);
// GitHub Pages 的项目站点根是 /FlowInk/；发布产物根目录也放一个入口，
// 直接访问仓库根地址时进入 manual/，避免 404。
const rootRedirect = [
  '<!doctype html>',
  '<html lang="zh-CN">',
  '<head>',
  '  <meta charset="utf-8">',
  '  <meta name="viewport" content="width=device-width, initial-scale=1">',
  '  <meta name="theme-color" content="#16294A">',
  '  <meta http-equiv="refresh" content="0; url=./manual/">',
  '  <link rel="canonical" href="./manual/">',
  '  <title>流墨使用手册 · FlowInk User Manual</title>',
  '  <script>location.replace("./manual/" + location.search + location.hash);</script>',
  '</head>',
  '<body>',
  '  <p><a href="./manual/">打开流墨使用手册 · Open the FlowInk User Manual</a></p>',
  '</body>',
  '</html>',
  '',
].join('\n');
const rootIndexPath = join(root, 'site-dist', 'index.html');
mkdirSync(dirname(rootIndexPath), { recursive: true });
writeFileSync(rootIndexPath, rootRedirect);
const fallbackPages = writeFallbackPages(join(root, 'site-dist', 'manual'), {
  defaultLocale: manifest.defaultLocale,
  locales: manifest.locales,
  topics: ['index', ...TOPICS],
});
console.log(`手册站点已生成：${join(root, 'site-dist', 'manual')}`);
if (fallbackPages.length > 0) {
  console.log(`已为缺失主题生成 ${fallbackPages.length} 个英文回退入口`);
}
