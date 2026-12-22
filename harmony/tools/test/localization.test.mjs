import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';
import {
  findDuplicateResourceNames,
  hasBrandLeak,
  parseLocaleCatalog,
  placeholdersOf,
} from '../lib/localization.mjs';

const toolsDir = join(dirname(fileURLToPath(import.meta.url)), '..');
const script = join(toolsDir, 'check-localization.mjs');

function writeJson(path, entries) {
  mkdirSync(dirname(path), { recursive: true });
  writeFileSync(path, `${JSON.stringify({ string: entries }, null, 2)}\n`);
}

function fixture() {
  const root = mkdtempSync(join(tmpdir(), 'flowink-l10n-'));
  const resources = join(root, 'AppScope', 'resources');
  writeJson(join(resources, 'base', 'element', 'string.json'), [{ name: 'flowink_hello', value: 'Hello %s' }]);
  writeJson(join(resources, 'en_US', 'element', 'string.json'), []);
  writeJson(join(resources, 'zh_CN', 'element', 'string.json'), [{ name: 'flowink_hello', value: '你好 %s' }]);
  writeJson(join(resources, 'de_DE', 'element', 'string.json'), []);
  const catalog = join(root, 'entry', 'src', 'main', 'ets', 'model', 'LocaleCatalog.ets');
  mkdirSync(dirname(catalog), { recursive: true });
  writeFileSync(catalog, [
    'export const APP_LOCALES: AppLocale[] = [',
    "  new AppLocale('en', 'en_US', 'en', 'ltr', true),",
    "  new AppLocale('zh-Hans', 'zh_CN', 'zh-CN', 'ltr', true),",
    "  new AppLocale('de-DE', 'de_DE', '', 'ltr', false),",
    '];',
    '',
  ].join('\n'));
  return root;
}

function run(root, extra = []) {
  return spawnSync(process.execPath, [script, '--root', root, ...extra], { encoding: 'utf8' });
}

function setZh(root, entries) {
  writeJson(join(root, 'AppScope', 'resources', 'zh_CN', 'element', 'string.json'), entries);
}

test('抽离占位符、旧品牌与重名的纯规则', () => {
  assert.deepEqual(placeholdersOf('已导出 %d 条，跳过 %d 条；%1$s'), ['%1$s', '%d', '%d']);
  assert.equal(hasBrandLeak('flowink_help', '欢迎使用 Omni Notes'), true);
  assert.equal(hasBrandLeak('flowink_about_upstream_text', 'Based on Omni-Notes'), false);
  assert.equal(hasBrandLeak('flowink_help', '欢迎使用流墨'), false);
  const raw = '{"string":[{"name":"a","value":"x"},{"name":"a","value":"y"}]}';
  assert.deepEqual(findDuplicateResourceNames(raw), ['a']);
});

test('语言目录解析启用状态与限定词', () => {
  const parsed = parseLocaleCatalog([
    "new AppLocale('en', 'en_US', 'en', 'ltr', true),",
    "new AppLocale('zh-Hans', 'zh_CN', 'zh-CN', 'ltr', true),",
    "new AppLocale('ar-SA', 'ar_SA', '', 'rtl', false),",
  ].join('\n'));
  assert.equal(parsed.length, 3);
  assert.equal(parsed[2].direction, 'rtl');
  assert.equal(parsed.filter((locale) => locale.enabled).length, 2);
});

test('完整基线检查通过，并生成可区分语言状态的报告', () => {
  const root = fixture();
  try {
    const result = run(root);
    assert.equal(result.status, 0, result.stderr);
    const report = readFileSync(join(root, 'docs', 'flowink-localization-report.md'), 'utf8');
    assert.match(report, /已启用语言：en（en_US）、zh-Hans（zh_CN）/);
    assert.match(report, /\| de_DE \| de-DE \| 0\/1 \| 否 \|/);
    assert.match(report, /自动检查问题：0 条/);
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
});

test('缺译、坏占位符与旧品牌名使检查失败并指出文件和键', () => {
  const cases = [
    {
      entries: [],
      message: /\[zh_CN\] flowink_hello: 缺少简体中文译文/,
    },
    {
      entries: [{ name: 'flowink_hello', value: '你好 %d' }],
      message: /\[zh_CN\] flowink_hello: 格式占位符与英文不一致/,
    },
    {
      entries: [{ name: 'flowink_hello', value: '欢迎使用 OmniNotes %s' }],
      message: /\[zh_CN\] flowink_hello: 含旧上游品牌名/,
    },
  ];
  for (const testCase of cases) {
    const root = fixture();
    try {
      setZh(root, testCase.entries);
      const result = run(root);
      assert.notEqual(result.status, 0, '问题样例必须以非零状态退出');
      assert.match(result.stderr, testCase.message);
    } finally {
      rmSync(root, { recursive: true, force: true });
    }
  }
});

test('候选语言补充译文后报告需更新，--check 能发现过期报告', () => {
  const root = fixture();
  try {
    assert.equal(run(root).status, 0);
    assert.equal(run(root, ['--check']).status, 0);
    writeJson(join(root, 'AppScope', 'resources', 'de_DE', 'element', 'string.json'), [
      { name: 'flowink_hello', value: 'Hallo %s' },
    ]);
    const stale = run(root, ['--check']);
    assert.notEqual(stale.status, 0);
    assert.match(stale.stderr, /本地化报告需要重新生成/);
    assert.equal(run(root).status, 0);
    assert.equal(run(root, ['--check']).status, 0);
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
});
