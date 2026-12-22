import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';
import { basename, dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

/**
 * 公共界面组件的代码检查清单（任务 4.11）：页面呈现标题栏时必须经由 `components/CommonComponents.ets`，
 * 不能各自拼一行标题。日后启用沉浸光感只需改公共组件这一处。
 */

const root = join(dirname(fileURLToPath(import.meta.url)), '..', '..');
const pagesDir = join(root, 'entry', 'src', 'main', 'ets', 'pages');

/**
 * 没有使用公共标题栏的页面：引导页是全屏的；分类页只承载内层的仅创建弹层；
 * 编辑、密码、提醒中转、统计和查看页使用各自主画布内的自有顶栏或沉浸布局。
 */
const PAGES_WITHOUT_TITLE_BAR = [
  'TourPage.ets', 'CategoryPage.ets', 'EditPage.ets', 'PasswordPage.ets', 'ReminderRelay.ets',
  'StatsPage.ets', 'ViewerPage.ets',
];

function pageFiles() {
  return readdirSync(pagesDir).filter((name) => name.endsWith('.ets'));
}

test('每个页面都引用公共组件', () => {
  for (const name of pageFiles()) {
    if (PAGES_WITHOUT_TITLE_BAR.includes(name)) {
      continue;
    }
    const source = readFileSync(join(pagesDir, name), 'utf8');
    assert.ok(source.includes("from '../components/CommonComponents'"),
      `${name} 应当引用 components/CommonComponents`);
  }
});

test('页面不自己拼返回按钮', () => {
  const forbidden = "Button($r('app.string.common_back'))";
  for (const name of pageFiles()) {
    const source = readFileSync(join(pagesDir, name), 'utf8');
    assert.ok(!source.includes(forbidden), `${name} 应当用 AppTitleBar 而不是自己拼返回按钮`);
  }
});

test('公共组件提供标题栏、列表行与提示', () => {
  const source = readFileSync(join(root, 'entry', 'src', 'main', 'ets', 'components', 'CommonComponents.ets'), 'utf8');
  for (const component of ['struct AppTitleBar', 'struct AppListItem', 'struct AppHint']) {
    assert.ok(source.includes(component), `缺少 ${component}`);
  }
});

test('引导页确实没有标题栏', () => {
  const source = readFileSync(join(pagesDir, 'TourPage.ets'), 'utf8');
  assert.ok(!source.includes('AppTitleBar'), '引导页保持全屏，不加标题栏');
});
