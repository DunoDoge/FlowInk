/**
 * 锁定笔记正文的存储格式。
 *
 * 鸿蒙版用 `ENC1:` 前缀标记自己加密的内容；安卓版遗留的密文没有前缀（是 DES 的 Base64）。
 * 这样导入导出时可以区分两者，安卓版导出时再按安卓的规则重新加密。
 *
 * 只做“前缀 + Base64”的编解码，真正的加解密在 `StrongCrypto.ets` 里用系统能力完成。
 */

/** 鸿蒙版加密正文的前缀。 */
export const ENVELOPE_PREFIX: string = 'ENC1:';

const BASE64_ALPHABET: string = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';

/** 不带换行的 Base64。 */
export function base64Of(bytes: number[] | Uint8Array): string {
  let result = '';
  for (let i = 0; i < bytes.length; i += 3) {
    const remaining = bytes.length - i;
    const first = bytes[i];
    const second = remaining > 1 ? bytes[i + 1] : 0;
    const third = remaining > 2 ? bytes[i + 2] : 0;
    result += BASE64_ALPHABET.charAt(first >> 2);
    result += BASE64_ALPHABET.charAt(((first & 0x03) << 4) | (second >> 4));
    result += remaining > 1 ? BASE64_ALPHABET.charAt(((second & 0x0f) << 2) | (third >> 6)) : '=';
    result += remaining > 2 ? BASE64_ALPHABET.charAt(third & 0x3f) : '=';
  }
  return result;
}

/** 不带换行的 Base64 解码；不合法时返回 null。 */
export function bytesOfBase64(text: string): number[] | null {
  const codes: number[] = [];
  let padding = 0;
  for (let i = 0; i < text.length; i++) {
    const char = text.charAt(i);
    if (char === '=' ) {
      padding++;
      continue;
    }
    if (padding > 0) {
      return null;
    }
    const index = BASE64_ALPHABET.indexOf(char);
    if (index < 0) {
      return null;
    }
    codes.push(index);
  }
  if (padding > 2 || (padding > 0 ? (codes.length + padding) % 4 !== 0 : codes.length % 4 === 1)) {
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

/** 一段正文是否由鸿蒙版加密而来。 */
export function isEncryptedContent(content: string): boolean {
  return content.startsWith(ENVELOPE_PREFIX);
}

/** 解开后的正文内容：初始向量与密文（含 GCM 的校验值）。 */
export class ContentEnvelope {
  /** 12 字节的初始向量。 */
  iv: number[] = [];
  cipher: number[] = [];
}

/** 把初始向量与密文拼成存储用的字符串。 */
export function encodeEnvelope(envelope: ContentEnvelope): string {
  return ENVELOPE_PREFIX + base64Of(envelope.iv.concat(envelope.cipher));
}

/** 解析存储用的字符串；不是鸿蒙版的格式或长度不对时返回 null。 */
export function decodeEnvelope(content: string): ContentEnvelope | null {
  if (!isEncryptedContent(content)) {
    return null;
  }
  const bytes = bytesOfBase64(content.substring(ENVELOPE_PREFIX.length));
  if (bytes === null || bytes.length < 12 + 16) {
    return null;
  }
  const envelope = new ContentEnvelope();
  envelope.iv = bytes.slice(0, 12);
  envelope.cipher = bytes.slice(12);
  return envelope;
}
