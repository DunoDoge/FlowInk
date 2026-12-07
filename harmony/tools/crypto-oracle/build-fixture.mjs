import { readFileSync, writeFileSync, statSync } from 'node:fs';

/**
 * 把 CryptoOracle 生成的 crypto.tsv 转成 ArkTS 夹具。
 * 用法：node tools/crypto-oracle/build-fixture.mjs <crypto.tsv> [输出文件]
 */
const input = process.argv[2];
if (input === undefined) {
  console.error('用法：node tools/crypto-oracle/build-fixture.mjs <crypto.tsv> [输出文件]');
  process.exit(1);
}
const target = process.argv[3] ?? 'domain/src/test/backup/AndroidCryptoOracle.ets';

/** 还原 Java 端的转义：\n、\\、\'、\uXXXX。 */
function unescapeJava(text) {
  return text.replace(/\\(u[0-9a-fA-F]{4}|.)/g, (all, escape) => {
    if (escape.length === 5 && escape.startsWith('u')) {
      return String.fromCharCode(parseInt(escape.substring(1), 16));
    }
    switch (escape) {
      case 'n':
        return '\n';
      case 't':
        return '\t';
      case 'r':
        return '\r';
      default:
        return escape;
    }
  });
}

const lines = readFileSync(input, 'utf8').trim().split('\n');
const cases = [];
let password = '';
let md5 = '';
let leadingZero = null;
for (const line of lines) {
  const parts = line.split('\t');
  if (parts[0] === 'password') {
    password = unescapeJava(parts[1]);
  } else if (parts[0] === 'md5') {
    md5 = parts[1];
  } else if (parts[0] === 'case') {
    cases.push({ text: unescapeJava(parts[1]), cipher: unescapeJava(parts[2]) });
  } else if (parts[0] === 'leadingZero') {
    leadingZero = { text: unescapeJava(parts[1]), unpadded: parts[2], padded: parts[3] };
  }
}

const quote = (value) => JSON.stringify(value);
const output = [];
output.push('/**');
output.push(' * 安卓兼容加解密的对照数据：Java 的 DES/ECB/PKCS5Padding、MessageDigest 与安卓 Base64.DEFAULT');
output.push(' * 的实际输出。由 tools/crypto-oracle/ 生成，请勿手改。');
output.push(' */');
output.push('');
output.push('/** 安卓 SecurityTest 里用的密码。 */');
output.push(`export const CRYPTO_PASSWORD: string = ${quote(password)};`);
output.push('');
output.push('/** 该密码的 MD5 文本形式，与安卓版一样不补前导零。 */');
output.push(`export const CRYPTO_PASSWORD_MD5: string = ${quote(md5)};`);
output.push('');
output.push('/** 一个明文及其对应的密文（安卓 Base64.DEFAULT 写法）。 */');
output.push('export class CryptoCase {');
output.push("  text: string = '';");
output.push("  cipher: string = '';");
output.push('}');
output.push('');
output.push('export const CRYPTO_CASES: CryptoCase[] = [');
for (const item of cases) {
  output.push(`  { text: ${quote(item.text)}, cipher: ${quote(item.cipher)} },`);
}
output.push('];');
output.push('');
if (leadingZero !== null) {
  output.push('/** 摘要里有前导零字节的输入：不补零的写法比补零的写法少一个字符。 */');
  output.push(`export const MD5_LEADING_ZERO_TEXT: string = ${quote(leadingZero.text)};`);
  output.push(`export const MD5_LEADING_ZERO_UNPADDED: string = ${quote(leadingZero.unpadded)};`);
  output.push(`export const MD5_LEADING_ZERO_PADDED: string = ${quote(leadingZero.padded)};`);
  output.push('');
}

writeFileSync(target, output.join('\n'));
console.log('已生成', target, statSync(target).size, '字节', cases.length, '个加解密用例');
