/**
 * 路径过滤的回归保护：针对仓库里实际的工作流文件，核对“改哪类文件触发哪个工作流”。
 * 这是对 GitHub 路径过滤语义的离线模拟，真实触发结果以推送后的运行为准。
 */
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { isTriggeredBy, parseOnBlock, patternToRegExp } from '../lib/ci-paths.mjs';

const workflowsDir = join(dirname(fileURLToPath(import.meta.url)), '..', '..', '..', '.github', 'workflows');
const readWorkflow = (name) => readFileSync(join(workflowsDir, name), 'utf8');

const CI = readWorkflow('main.yml');
const CODEQL = readWorkflow('codeql-analysis.yml');
const HARMONY = readWorkflow('harmony.yml');
const MANUAL = readWorkflow('manual.yml');

/** 返回这批改动会触发的工作流名称。 */
function triggeredBy(changedFiles, event = 'push') {
  return [CI, CODEQL, HARMONY, MANUAL]
    .filter((workflow) => isTriggeredBy(workflow, event, changedFiles))
    .map((workflow) => /^name:\s*(.+)$/m.exec(workflow)[1].replace(/["']/g, ''));
}

test('通配符写法转正则', () => {
  expect('harmony/**', ['harmony/a.ets', 'harmony/entry/x/y.json'], ['harmonyX/a', 'omniNotes/harmony/a']);
  expect('.github/workflows/harmony.yml', ['.github/workflows/harmony.yml'], ['.github/workflows/main.yml']);
  expect('harmony/*', ['harmony/README.md'], ['harmony/entry/build-profile.json5']);
  assert.throws(() => patternToRegExp('harmony/[a-z].yml'), /未支持/);
});

function expect(pattern, matched, unmatched) {
  const regExp = patternToRegExp(pattern);
  for (const file of matched) {
    assert.ok(regExp.test(file), `${pattern} 应当匹配 ${file}`);
  }
  for (const file of unmatched) {
    assert.ok(!regExp.test(file), `${pattern} 不应当匹配 ${file}`);
  }
}

test('解析 on 块：列表形式没有路径过滤', () => {
  assert.deepEqual(parseOnBlock('name: x\non: [push, pull_request]\njobs:\n  a:\n'), { push: {}, pull_request: {} });
});

test('解析 on 块：事件下的路径过滤、分支与注释', () => {
  const parsed = parseOnBlock(readFileSync(join(workflowsDir, 'codeql-analysis.yml'), 'utf8'));
  assert.deepEqual(parsed.push['paths-ignore'], ['harmony/**', 'openspec/**']);
  assert.equal(parsed.push.branches, '[develop]');
  assert.deepEqual(parsed.pull_request['paths-ignore'], ['harmony/**', 'openspec/**']);
});

test('只改 harmony/ 时只触发鸿蒙工作流', () => {
  assert.deepEqual(triggeredBy(['harmony/entry/src/main/ets/pages/Index.ets', 'harmony/domain/Index.ets']), ['HarmonyOS CI']);
});

test('只改 openspec/ 时只触发鸿蒙工作流', () => {
  assert.deepEqual(triggeredBy(['openspec/changes/port-omninotes-to-harmonyos/tasks.md']), ['HarmonyOS CI']);
});

test('只改 omniNotes/ 时只触发安卓工作流', () => {
  assert.deepEqual(triggeredBy(['omniNotes/src/main/java/it/feio/android/omninotes/OmniNotes.java']), ['CI', 'CodeQL']);
});

test('改到根目录文件时不触发鸿蒙工作流', () => {
  assert.deepEqual(triggeredBy(['README.md', 'build.gradle']), ['CI', 'CodeQL']);
});

test('前缀相同但不在目录内的路径不算', () => {
  assert.deepEqual(triggeredBy(['harmony-notes.md', 'openspec-tools.txt']), ['CI', 'CodeQL']);
});

test('同时改两套工程时两边都触发', () => {
  assert.deepEqual(triggeredBy(['harmony/entry/oh-package.json5', 'omniNotes/build.gradle']), ['CI', 'CodeQL', 'HarmonyOS CI']);
});

test('改鸿蒙工作流自身时触发鸿蒙工作流，不被安卓工作流忽略', () => {
  assert.deepEqual(triggeredBy(['.github/workflows/harmony.yml']), ['CI', 'CodeQL', 'HarmonyOS CI']);
});

test('只改在线手册时触发鸿蒙检查和手册发布工作流', () => {
  assert.deepEqual(triggeredBy(['harmony/manual/zh-CN/notes.md']), ['HarmonyOS CI', 'FlowInk manual']);
});

test('改手册工作流自身时触发手册工作流，不影响安卓构建路径', () => {
  assert.deepEqual(triggeredBy(['.github/workflows/manual.yml']), ['CI', 'CodeQL', 'FlowInk manual']);
});

test('同一套判定对 pull_request 事件同样成立', () => {
  assert.deepEqual(triggeredBy(['harmony/README.md'], 'pull_request'), ['HarmonyOS CI']);
  // 这里不模拟分支过滤，所以 CodeQL 对 pull_request 也算作触发
  assert.deepEqual(triggeredBy(['omniNotes/README.md'], 'pull_request'), ['CI', 'CodeQL']);
});

test('不在触发条件里的事件不触发', () => {
  assert.equal(isTriggeredBy('on:\n  push:\n    paths:\n      - harmony/**\n', 'schedule', ['harmony/a']), false);
});

test('事件不带路径过滤时总是触发', () => {
  assert.equal(isTriggeredBy('on: [push]\n', 'push', ['a/b.md']), true);
  assert.equal(isTriggeredBy('on:\n  push:\n    branches:\n      - develop\n', 'push', ['omniNotes/a']), true);
});
