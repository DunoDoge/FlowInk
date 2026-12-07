import { readFileSync, writeFileSync, statSync } from 'node:fs';

/**
 * 把 RRuleOracle 生成的 rrule.tsv 转成 ArkTS 夹具。
 * 用法：node tools/recurrence-oracle/build-fixture.mjs <rrule.tsv> [输出文件]
 */
const input = process.argv[2];
if (input === undefined) {
  console.error('用法：node tools/recurrence-oracle/build-fixture.mjs <rrule.tsv> [输出文件]');
  process.exit(1);
}
const target = process.argv[3] ?? 'domain/src/test/time/RecurrenceOracle.ets';

const text = readFileSync(input, 'utf8');
const seedTimes = [];
const cases = [];
for (const line of text.split('\n')) {
  if (line.startsWith('# seed ')) {
    seedTimes.push(line.split(' ')[3]);
    continue;
  }
  if (line === '' || line.startsWith('#')) {
    continue;
  }
  const cells = line.split('\t');
  cases.push({
    seed: Number(cells[0]),
    mode: Number(cells[1]),
    rule: cells[2],
    expected: cells[3] === '0' ? '' : cells[4],
  });
}

const quote = (text_) => "'" + text_.replace(/\\/g, '\\\\').replace(/'/g, "\\'") + "'";
const lines = [];
lines.push('/**');
lines.push(' * 重复规则的对照数据：安卓版 ical4j 3.0.11 经 RecurrenceHelper 计算的实际结果。');
lines.push(' * 由 tools/recurrence-oracle/ 生成，请勿手改。');
lines.push(' * 种子时间与结果都用本地时间表示，比较时也只比较本地时间，因此与运行机器的时区无关。');
lines.push(' */');
lines.push('');
lines.push('/** 种子时间（本地），格式为 yyyyMMddTHHmmss.SSS。 */');
lines.push('export const RECURRENCE_SEEDS: string[] = [');
lines.push('  ' + seedTimes.map(quote).join(', ') + ',');
lines.push('];');
lines.push('');
lines.push('/** 一条对照用例：种子序号、模式（0 表示提醒在未来，1 表示已过去 3 天）、规则与期望结果。 */');
lines.push('export class RecurrenceCase {');
lines.push('  seed: number = 0;');
lines.push('  mode: number = 0;');
lines.push("  rule: string = '';");
lines.push('  /** 期望的下一次提醒时刻（本地时间）；空字符串表示没有下一次。 */');
lines.push("  expected: string = '';");
lines.push('}');
lines.push('');
lines.push('export const RECURRENCE_CASES: RecurrenceCase[] = [');
for (const item of cases) {
  lines.push(`  { seed: ${item.seed}, mode: ${item.mode}, rule: ${quote(item.rule)}, expected: ${quote(item.expected)} },`);
}
lines.push('];');

writeFileSync(target, lines.join('\n') + '\n');
console.log('已生成', target, statSync(target).size, '字节', cases.length, '条用例');
