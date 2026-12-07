import { desDecrypt, desEncrypt } from './Des';

/**
 * 与安卓版 Security.kt 兼容的算法：不补零的 MD5、DES 加解密、备份路径校验。
 * 只用来读写安卓版留下的数据（备份文件、加密的笔记正文），新数据用数据层的强加密。
 *
 * 与安卓版的一处差别：安卓版出错时把原文当结果返回，这里也这样返回，
 * 另外提供 isEncrypted 用来判断一段内容是不是密文。
 */

/** 把文本按 UTF-8 编码成字节。 */
export function utf8Encode(text: string): number[] {
  const bytes: number[] = [];
  for (let i = 0; i < text.length; i++) {
    let code = text.charCodeAt(i);
    if (code >= 0xd800 && code <= 0xdbff && i + 1 < text.length) {
      const low = text.charCodeAt(i + 1);
      if (low >= 0xdc00 && low <= 0xdfff) {
        code = 0x10000 + ((code - 0xd800) << 10) + (low - 0xdc00);
        i++;
      }
    }
    if (code < 0x80) {
      bytes.push(code);
    } else if (code < 0x800) {
      bytes.push(0xc0 | (code >> 6), 0x80 | (code & 0x3f));
    } else if (code < 0x10000) {
      bytes.push(0xe0 | (code >> 12), 0x80 | ((code >> 6) & 0x3f), 0x80 | (code & 0x3f));
    } else {
      bytes.push(0xf0 | (code >> 18), 0x80 | ((code >> 12) & 0x3f), 0x80 | ((code >> 6) & 0x3f),
        0x80 | (code & 0x3f));
    }
  }
  return bytes;
}

/** 把 UTF-8 字节还原成文本。不合法的字节按 Java 的做法换成替代字符，不报错。 */
export function utf8Decode(bytes: number[]): string {
  let result = '';
  let i = 0;
  while (i < bytes.length) {
    const first = bytes[i];
    let code = 0;
    let extra = 0;
    if (first < 0x80) {
      code = first;
    } else if (first >= 0xc2 && first <= 0xdf) {
      code = first & 0x1f;
      extra = 1;
    } else if (first >= 0xe0 && first <= 0xef) {
      code = first & 0x0f;
      extra = 2;
    } else if (first >= 0xf0 && first <= 0xf4) {
      code = first & 0x07;
      extra = 3;
    } else {
      result += '\ufffd';
      i++;
      continue;
    }
    if (i + extra >= bytes.length) {
      result += '\ufffd';
      break;
    }
    let valid = true;
    for (let k = 1; k <= extra; k++) {
      const next = bytes[i + k];
      if ((next & 0xc0) !== 0x80) {
        valid = false;
        break;
      }
      code = (code << 6) | (next & 0x3f);
    }
    if (!valid || code > 0x10ffff || (code >= 0xd800 && code <= 0xdfff)) {
      result += '\ufffd';
      i++;
      continue;
    }
    result += String.fromCodePoint(code);
    i += extra + 1;
  }
  return result;
}

const MD5_SHIFTS: number[] = [
  7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22,
  5, 9, 14, 20, 5, 9, 14, 20, 5, 9, 14, 20, 5, 9, 14, 20,
  4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23,
  6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21,
];

/** 由正弦值算出的 64 个常数，与标准里写好的表相同。 */
function md5Constants(): number[] {
  const constants: number[] = [];
  for (let i = 0; i < 64; i++) {
    constants.push(Math.floor(Math.abs(Math.sin(i + 1)) * 4294967296) | 0);
  }
  return constants;
}

const MD5_CONSTANTS: number[] = md5Constants();

function rotateLeft(value: number, bits: number): number {
  return (value << bits) | (value >>> (32 - bits));
}

/** MD5 的 16 字节摘要。 */
export function md5Bytes(input: number[]): number[] {
  const message = input.slice();
  message.push(0x80);
  while (message.length % 64 !== 56) {
    message.push(0);
  }
  const bitLength = input.length * 8;
  const low = bitLength % 4294967296;
  const high = Math.floor(bitLength / 4294967296);
  for (let i = 0; i < 4; i++) {
    message.push((low >>> (8 * i)) & 0xff);
  }
  for (let i = 0; i < 4; i++) {
    message.push((high >>> (8 * i)) & 0xff);
  }
  let a0 = 0x67452301;
  let b0 = 0xefcdab89 | 0;
  let c0 = 0x98badcfe | 0;
  let d0 = 0x10325476;
  for (let offset = 0; offset < message.length; offset += 64) {
    const words: number[] = [];
    for (let j = 0; j < 16; j++) {
      const base = offset + j * 4;
      words.push(message[base] | (message[base + 1] << 8) | (message[base + 2] << 16) | (message[base + 3] << 24));
    }
    let a = a0;
    let b = b0;
    let c = c0;
    let d = d0;
    for (let i = 0; i < 64; i++) {
      let f: number;
      let g: number;
      if (i < 16) {
        f = (b & c) | (~b & d);
        g = i;
      } else if (i < 32) {
        f = (d & b) | (~d & c);
        g = (5 * i + 1) % 16;
      } else if (i < 48) {
        f = b ^ c ^ d;
        g = (3 * i + 5) % 16;
      } else {
        f = c ^ (b | ~d);
        g = (7 * i) % 16;
      }
      const sum = (a + f + MD5_CONSTANTS[i] + words[g]) | 0;
      const rotated = (b + rotateLeft(sum, MD5_SHIFTS[i])) | 0;
      a = d;
      d = c;
      c = b;
      b = rotated;
    }
    a0 = (a0 + a) | 0;
    b0 = (b0 + b) | 0;
    c0 = (c0 + c) | 0;
    d0 = (d0 + d) | 0;
  }
  const digest: number[] = [];
  for (const word of [a0, b0, c0, d0]) {
    digest.push(word & 0xff, (word >>> 8) & 0xff, (word >>> 16) & 0xff, (word >>> 24) & 0xff);
  }
  return digest;
}

/**
 * 与安卓版一致的 MD5 文本形式：每个字节写成十六进制，但不去掉前导零。
 * 所以结果可能只有 30 位或 31 位，而不是常见的 32 位。
 */
export function md5Hex(text: string): string {
  let result = '';
  for (const byte of md5Bytes(utf8Encode(text))) {
    result += (byte & 0xff).toString(16);
  }
  return result;
}

const BASE64_ALPHABET: string = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
const BASE64_LINE_LENGTH: number = 76;

/**
 * 与安卓 Base64.DEFAULT 一致的编码：每 76 个字符换行，行尾是 \n，最后一行也有换行。
 */
export function base64Encode(bytes: number[]): string {
  let raw = '';
  for (let i = 0; i < bytes.length; i += 3) {
    const remaining = bytes.length - i;
    const first = bytes[i];
    const second = remaining > 1 ? bytes[i + 1] : 0;
    const third = remaining > 2 ? bytes[i + 2] : 0;
    raw += BASE64_ALPHABET.charAt(first >> 2);
    raw += BASE64_ALPHABET.charAt(((first & 0x03) << 4) | (second >> 4));
    raw += remaining > 1 ? BASE64_ALPHABET.charAt(((second & 0x0f) << 2) | (third >> 6)) : '=';
    raw += remaining > 2 ? BASE64_ALPHABET.charAt(third & 0x3f) : '=';
  }
  let result = '';
  for (let i = 0; i < raw.length; i += BASE64_LINE_LENGTH) {
    result += raw.substring(i, i + BASE64_LINE_LENGTH) + '\n';
  }
  return result;
}

/**
 * 与安卓 Base64.decode(..., DEFAULT) 一致的解码：忽略空白，字母表外的字符、补位不完整或长度不对时返回 null。
 */
export function base64Decode(text: string): number[] | null {
  const codes: number[] = [];
  let padding = 0;
  for (let i = 0; i < text.length; i++) {
    const char = text.charAt(i);
    if (char === ' ' || char === '\t' || char === '\n' || char === '\r') {
      continue;
    }
    if (char === '=') {
      padding++;
      continue;
    }
    if (padding > 0) {
      // 补位字符只能出现在最后
      return null;
    }
    const index = BASE64_ALPHABET.indexOf(char);
    if (index < 0) {
      return null;
    }
    codes.push(index);
  }
  if (padding > 2) {
    return null;
  }
  if (padding > 0 ? (codes.length + padding) % 4 !== 0 : codes.length % 4 === 1) {
    return null;
  }
  const bytes: number[] = [];
  for (let i = 0; i < codes.length; i += 4) {
    const remaining = codes.length - i;
    const first = codes[i];
    const second = remaining > 1 ? codes[i + 1] : 0;
    const third = remaining > 2 ? codes[i + 2] : 0;
    const fourth = remaining > 3 ? codes[i + 3] : 0;
    bytes.push((first << 2) | (second >> 4));
    if (remaining > 2) {
      bytes.push(((second & 0x0f) << 4) | (third >> 2));
    }
    if (remaining > 3) {
      bytes.push(((third & 0x03) << 6) | fourth);
    }
  }
  return bytes;
}

/**
 * 加密（安卓版 Security.encrypt）。密钥取密码 UTF-8 字节的前 8 个；
 * 密码太短或出错时原样返回。
 */
export function encrypt(value: string, password: string): string {
  const key = utf8Encode(password);
  if (key.length < 8) {
    return value;
  }
  const cipher = desEncrypt(utf8Encode(value), key);
  return cipher === null ? value : base64Encode(cipher);
}

/**
 * 解密（安卓版 Security.decrypt）。不是合法密文时原样返回；
 * 密码不对时 DES 的填充检查会失败，同样原样返回。
 */
export function decrypt(value: string, password: string): string {
  const key = utf8Encode(password);
  if (key.length < 8) {
    return value;
  }
  const cipher = base64Decode(value);
  if (cipher === null) {
    return value;
  }
  const clear = desDecrypt(cipher, key);
  return clear === null ? value : utf8Decode(clear);
}

/**
 * 一段内容是不是用这个密码加密过的。安卓版没有这样的判断，
 * 这里依据“解密后与原内容不同”来区分明文与密文。
 */
export function isEncrypted(value: string, password: string): boolean {
  return decrypt(value, password) !== value;
}

/** 路径不安全（指向应用私有目录或含上跳）时抛出的错误。 */
export class ContentSecurityError extends Error {
  constructor(message: string) {
    super(message);
    this.name = 'ContentSecurityError';
  }
}

/** 取 URI 里的路径部分，并把连续的斜杠合并成一个。 */
function pathOf(path: string): string {
  const schemeEnd = path.indexOf('://');
  let result = path;
  if (schemeEnd > 0) {
    const afterScheme = path.substring(schemeEnd + 3);
    const slash = afterScheme.indexOf('/');
    result = slash < 0 ? '' : afterScheme.substring(slash);
  }
  return result.replace(/\/+/g, '/');
}

/**
 * 校验备份里的路径（安卓版 Security.validatePath）：指向 /data 或含 ../ 时拒绝。
 * 不安全时抛出 ContentSecurityError。
 */
export function validatePath(path: string | null): void {
  if (path === null) {
    throw new ContentSecurityError('路径为空');
  }
  const normalized = pathOf(path);
  if (normalized.startsWith('/data') || normalized.includes('../')) {
    throw new ContentSecurityError('不安全的路径');
  }
}
