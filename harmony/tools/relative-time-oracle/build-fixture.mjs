import { readFileSync, writeFileSync, statSync } from 'node:fs';

/**
 * 把 Oracle.java 生成的 oracle.tsv 转成 ArkTS 夹具。
 * 用法：node tools/relative-time-oracle/build-fixture.mjs <oracle.tsv> [输出文件]
 */
const input = process.argv[2];
if (input === undefined) {
  console.error('用法：node tools/relative-time-oracle/build-fixture.mjs <oracle.tsv> [输出文件]');
  process.exit(1);
}
const target = process.argv[3] ?? 'domain/src/test/time/RelativeTimeOracle.ets';

const rows = readFileSync(input, 'utf8').trim().split('\n');
const columns = rows.map((row) => row.split('\t'));
const deltas = [0, 1000, -1000, 60000, -60000, 300000, -300000, 300001, -300001, 600000, -600000,
  3600000, -3600000, 86400000, -86400000, 86400001, -86400001, 90000000, -90000000, 604800000,
  -604800000, 2629743830, -2629743830, 31556925960, -31556925960, 315569259747, -315569259747,
  3155692597470, -3155692597470, 31556926000000, -31556926000000, 315569260000000, -315569260000000];

const quote = (text) => "'" + text.replace(/\\/g, '\\\\').replace(/'/g, "\\'") + "'";
const lines = [];
lines.push('/**');
lines.push(' * 相对时间的对照数据：安卓版 prettytime 3.2.7.Final 的实际输出。');
lines.push(' * 由 tools/relative-time-oracle/ 生成（参照时间 1700000000000），请勿手改。');
lines.push(' * 每一行是一种语言在 ORACLE_DELTAS 各时间差下的结果，用于验证 RelativeTime 与安卓版一致。');
lines.push(' */');
lines.push('');
lines.push('/** 与参照时间的时间差，毫秒。 */');
lines.push('export const ORACLE_DELTAS: number[] = [');
lines.push('  ' + deltas.join(', ') + ',');
lines.push('];');
lines.push('');
lines.push('/** 各种语言的结果，与 ORACLE_DELTAS 一一对应。 */');
lines.push('export const ORACLE_RESULTS: string[][] = [');
for (const cells of columns) {
  if (cells.length !== deltas.length + 1) {
    throw new Error(`列数不对：${cells[0]}`);
  }
  lines.push('  // ' + cells[0]);
  lines.push('  [' + cells.slice(1).map(quote).join(', ') + '],');
}
lines.push('];');
lines.push('');
lines.push('/** 与 ORACLE_RESULTS 各行对应的语言代码。 */');
lines.push('export const ORACLE_LOCALES: string[] = [');
lines.push('  ' + columns.map((cells) => quote(cells[0])).join(', ') + ',');
lines.push('];');

writeFileSync(target, lines.join('\n') + '\n');
console.log('已生成', target, statSync(target).size, '字节');
