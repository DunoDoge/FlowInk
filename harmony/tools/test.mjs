/**
 * 本地单测入口：运行 hvigorw test，并按测试结果文件判定成败。
 *
 * hvigorw test 在用例失败时仍然以退出码 0 结束并打印 BUILD SUCCESSFUL，所以不能靠退出码判定。
 * 这里解析每个模块的 test_result.txt：有用例失败、出错，或某个模块没有产出新的结果文件时，
 * 以非零状态退出。编译失败时原样输出 hvigor 的日志并沿用其退出码。
 *
 * 用法：node tools/test.mjs [--module domain,data]
 */
import { existsSync, readFileSync, readdirSync, statSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const RESULT_FILE = join('.test', 'default', 'intermediates', 'test', 'coverage_data', 'test_result.txt');
const SUMMARY_LINE = /^Tests run: (\d+), Failure: (\d+), Error: (\d+), Pass: (\d+), Ignore: (\d+)/m;

function parseArgs(argv) {
  const options = { modules: [] };
  for (let i = 0; i < argv.length; i++) {
    if (argv[i] === '--module' && argv[i + 1]) {
      options.modules = argv[i + 1].split(',').map((name) => name.trim()).filter(Boolean);
      i++;
    } else {
      console.error(`未知参数：${argv[i]}`);
      process.exit(2);
    }
  }
  return options;
}

/** 含有 src/test/List.test.ets 的一级目录即是一个带本地单测的模块。 */
function modulesWithLocalTests() {
  return readdirSync(root, { withFileTypes: true })
    .filter((entry) => entry.isDirectory() && existsSync(join(root, entry.name, 'src', 'test', 'List.test.ets')))
    .map((entry) => entry.name);
}

function readSummary(module, startedAt) {
  const path = join(root, module, RESULT_FILE);
  if (!existsSync(path) || statSync(path).mtimeMs < startedAt) {
    return { module, missing: true };
  }
  const text = readFileSync(path, 'utf8');
  const match = SUMMARY_LINE.exec(text);
  if (!match) {
    return { module, missing: true };
  }
  const failures = [];
  const testLine = /^test=(.+)$/;
  const resultLine = /^result=(Failure|Error)$/;
  let currentTest = '';
  for (const line of text.split('\n')) {
    const test = testLine.exec(line);
    if (test) {
      currentTest = test[1];
      continue;
    }
    if (resultLine.test(line)) {
      failures.push(currentTest);
    }
  }
  return {
    module,
    missing: false,
    run: Number(match[1]),
    failure: Number(match[2]),
    error: Number(match[3]),
    pass: Number(match[4]),
    ignore: Number(match[5]),
    failures,
  };
}

function main() {
  const options = parseArgs(process.argv.slice(2));
  const modules = options.modules.length > 0 ? options.modules : modulesWithLocalTests();
  if (modules.length === 0) {
    console.error('没有找到带本地单测的模块');
    process.exit(2);
  }

  const hvigorArgs = ['test', '-p', 'coverage=false', '--no-daemon'];
  if (options.modules.length > 0) {
    hvigorArgs.push('-p', `module=${modules.join(',')}`);
  }
  const startedAt = Date.now();
  const run = spawnSync('hvigorw', hvigorArgs, { cwd: root, encoding: 'utf8', shell: true });
  if (run.status !== 0) {
    console.log(run.stdout);
    console.error(run.stderr);
    console.error(`hvigorw 以状态 ${run.status} 结束，未能完成测试`);
    process.exit(run.status ?? 1);
  }

  const summaries = modules.map((module) => readSummary(module, startedAt));
  const totals = { run: 0, failure: 0, error: 0, pass: 0, ignore: 0 };
  let broken = false;
  for (const summary of summaries) {
    if (summary.missing) {
      broken = true;
      console.error(`[${summary.module}] 没有产出测试结果文件，测试可能未执行`);
      continue;
    }
    totals.run += summary.run;
    totals.failure += summary.failure;
    totals.error += summary.error;
    totals.pass += summary.pass;
    totals.ignore += summary.ignore;
    console.log(`[${summary.module}] 运行 ${summary.run}，通过 ${summary.pass}，失败 ${summary.failure}，出错 ${summary.error}，忽略 ${summary.ignore}`);
    for (const name of summary.failures) {
      console.error(`[${summary.module}] 未通过：${name}`);
    }
  }
  console.log(`本地单测合计：运行 ${totals.run}，通过 ${totals.pass}，失败 ${totals.failure}，出错 ${totals.error}，忽略 ${totals.ignore}`);
  process.exit(broken || totals.failure > 0 || totals.error > 0 ? 1 : 0);
}

main();
