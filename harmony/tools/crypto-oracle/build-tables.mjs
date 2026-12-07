import { readFileSync, writeFileSync, statSync } from 'node:fs';

/**
 * 从 Bouncy Castle 的 DESEngine 里取出 FIPS 46-3 的置换表，生成 ArkTS 常量。
 *
 * 用法：node tools/crypto-oracle/build-tables.mjs <DESEngine.java 的路径> [输出文件]
 *   DESEngine.java 来自 bcprov 的 sources jar：org/bouncycastle/crypto/engines/DESEngine.java
 *   默认输出 domain/src/main/ets/backup/DesTables.ets。
 */
const enginePath = process.argv[2];
if (enginePath === undefined) {
  console.error('用法：node tools/crypto-oracle/build-tables.mjs <DESEngine.java 的路径> [输出文件]');
  process.exit(1);
}
const output = process.argv[3] ?? 'domain/src/main/ets/backup/DesTables.ets';
const source = readFileSync(enginePath, 'utf8');

function table(name) {
  const pattern = new RegExp(`${name}\\s*=\\s*\\{([\\s\\S]*?)\\};`);
  const match = pattern.exec(source);
  if (match === null) {
    throw new Error(`找不到 ${name}`);
  }
  const body = match[1].replace(/\/\*[\s\S]*?\*\//g, '');
  const values = body.split(',')
    .map((item) => item.replace(/\/\/.*$/gm, '').trim())
    .filter((item) => item.length > 0)
    // Java 里的 0200 是八进制
    .map((item) => (/^0[0-7]+$/.test(item) ? parseInt(item, 8) : Number(item)));
  if (values.some((value) => Number.isNaN(value))) {
    throw new Error(`${name} 里有无法解析的值`);
  }
  return values;
}

function emitNumberList(name, type, values, comment) {
  const lines = [];
  lines.push(`/** ${comment} */`);
  lines.push(`export const ${name}: ${type}[] = [`);
  for (let i = 0; i < values.length; i += 12) {
    lines.push('  ' + values.slice(i, i + 12).join(', ') + ',');
  }
  lines.push('];');
  lines.push('');
  return lines.join('\n');
}

const blocks = [];
blocks.push('/**');
blocks.push(' * DES 用的置换表与 S 盒，取自 FIPS PUB 46-3，按位运算实现时用的展开形式。');
blocks.push(' * 由 tools/crypto-oracle/build-tables.mjs 生成，请勿手改。');
blocks.push(' */');
blocks.push('');
blocks.push(emitNumberList('BYTE_BIT', 'number', table('bytebit'), '一个字里每个二进制位对应的权值。'));
blocks.push(emitNumberList('BIG_BYTE', 'number', table('bigbyte'), '24 位密钥压缩时用到的权值。'));
blocks.push(emitNumberList('PC1', 'number', table('pc1'), '密钥置换 PC-1。'));
blocks.push(emitNumberList('PC2', 'number', table('pc2'), '密钥压缩置换 PC-2。'));
blocks.push(emitNumberList('TOT_ROT', 'number', table('totrot'), '每一轮密钥左移的位数。'));
for (let index = 1; index <= 8; index++) {
  blocks.push(emitNumberList(`SP${index}`, 'number', table(`SP${index}`),
    `第 ${index} 个 S 盒与 P 置换合并后的展开表。`));
}

writeFileSync(output, blocks.join('\n'));
console.log('已生成', output, statSync(output).size, '字节');
