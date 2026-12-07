import { BIG_BYTE, BYTE_BIT, PC1, PC2, SP1, SP2, SP3, SP4, SP5, SP6, SP7, SP8, TOT_ROT } from './DesTables';

/**
 * DES（ECB 模式，PKCS5 填充），用于读写安卓版加密过的笔记正文。
 * 算法与 javacrypto 的 "DES"（即 DES/ECB/PKCS5Padding）一致，轮函数用展开的 S 盒写成，
 * 与经典实现（Bouncy Castle 的 DESEngine）相同。
 */

const BLOCK_SIZE: number = 8;

/** 由 8 字节密钥算出 32 个 24 位子密钥（16 轮，每轮两个），与经典实现一致。 */
function generateWorkingKey(encrypting: boolean, key: number[]): number[] {
  const workingKey: number[] = [];
  for (let i = 0; i < 32; i++) {
    workingKey.push(0);
  }
  const pc1m: boolean[] = [];
  const pcr: boolean[] = [];
  for (let i = 0; i < 56; i++) {
    pc1m.push(false);
    pcr.push(false);
  }
  for (let j = 0; j < 56; j++) {
    const position = PC1[j];
    pc1m[j] = (key[position >>> 3] & BYTE_BIT[position & 7]) !== 0;
  }
  for (let i = 0; i < 16; i++) {
    const m = (encrypting ? i : 15 - i) << 1;
    const n = m + 1;
    workingKey[m] = 0;
    workingKey[n] = 0;
    for (let j = 0; j < 28; j++) {
      let l = j + TOT_ROT[i];
      if (l >= 28) {
        l -= 28;
      }
      pcr[j] = pc1m[l];
    }
    for (let j = 28; j < 56; j++) {
      let l = j + TOT_ROT[i];
      if (l >= 56) {
        l -= 28;
      }
      pcr[j] = pc1m[l];
    }
    for (let j = 0; j < 24; j++) {
      if (pcr[PC2[j]]) {
        workingKey[m] |= BIG_BYTE[j];
      }
      if (pcr[PC2[j + 24]]) {
        workingKey[n] |= BIG_BYTE[j];
      }
    }
  }
  for (let i = 0; i < 32; i += 2) {
    const first = workingKey[i];
    const second = workingKey[i + 1];
    workingKey[i] = ((first & 0x00fc0000) << 6) | ((first & 0x00000fc0) << 10) |
      ((second & 0x00fc0000) >>> 10) | ((second & 0x00000fc0) >>> 6);
    workingKey[i + 1] = ((first & 0x0003f000) << 12) | ((first & 0x0000003f) << 16) |
      ((second & 0x0003f000) >>> 4) | (second & 0x0000003f);
  }
  return workingKey;
}

/** 加密或解密一个 8 字节分组。 */
function desFunc(workingKey: number[], input: number[], offset: number, output: number[], outOffset: number): void {
  let left = (input[offset] << 24) | (input[offset + 1] << 16) | (input[offset + 2] << 8) | input[offset + 3];
  let right = (input[offset + 4] << 24) | (input[offset + 5] << 16) | (input[offset + 6] << 8) | input[offset + 7];
  let work = ((left >>> 4) ^ right) & 0x0f0f0f0f;
  right ^= work;
  left ^= work << 4;
  work = ((left >>> 16) ^ right) & 0x0000ffff;
  right ^= work;
  left ^= work << 16;
  work = ((right >>> 2) ^ left) & 0x33333333;
  left ^= work;
  right ^= work << 2;
  work = ((right >>> 8) ^ left) & 0x00ff00ff;
  left ^= work;
  right ^= work << 8;
  right = (right << 1) | (right >>> 31);
  work = (left ^ right) & 0xaaaaaaaa;
  left ^= work;
  right ^= work;
  left = (left << 1) | (left >>> 31);
  for (let round = 0; round < 8; round++) {
    let fval: number;
    work = (right << 28) | (right >>> 4);
    work ^= workingKey[round * 4];
    fval = SP7[work & 0x3f];
    fval |= SP5[(work >>> 8) & 0x3f];
    fval |= SP3[(work >>> 16) & 0x3f];
    fval |= SP1[(work >>> 24) & 0x3f];
    work = right ^ workingKey[round * 4 + 1];
    fval |= SP8[work & 0x3f];
    fval |= SP6[(work >>> 8) & 0x3f];
    fval |= SP4[(work >>> 16) & 0x3f];
    fval |= SP2[(work >>> 24) & 0x3f];
    left ^= fval;
    work = (left << 28) | (left >>> 4);
    work ^= workingKey[round * 4 + 2];
    fval = SP7[work & 0x3f];
    fval |= SP5[(work >>> 8) & 0x3f];
    fval |= SP3[(work >>> 16) & 0x3f];
    fval |= SP1[(work >>> 24) & 0x3f];
    work = left ^ workingKey[round * 4 + 3];
    fval |= SP8[work & 0x3f];
    fval |= SP6[(work >>> 8) & 0x3f];
    fval |= SP4[(work >>> 16) & 0x3f];
    fval |= SP2[(work >>> 24) & 0x3f];
    right ^= fval;
  }
  right = (right << 31) | (right >>> 1);
  work = (left ^ right) & 0xaaaaaaaa;
  left ^= work;
  right ^= work;
  left = (left << 31) | (left >>> 1);
  work = ((left >>> 8) ^ right) & 0x00ff00ff;
  right ^= work;
  left ^= work << 8;
  work = ((left >>> 2) ^ right) & 0x33333333;
  right ^= work;
  left ^= work << 2;
  work = ((right >>> 16) ^ left) & 0x0000ffff;
  left ^= work;
  right ^= work << 16;
  work = ((right >>> 4) ^ left) & 0x0f0f0f0f;
  left ^= work;
  right ^= work << 4;
  output[outOffset] = (right >>> 24) & 0xff;
  output[outOffset + 1] = (right >>> 16) & 0xff;
  output[outOffset + 2] = (right >>> 8) & 0xff;
  output[outOffset + 3] = right & 0xff;
  output[outOffset + 4] = (left >>> 24) & 0xff;
  output[outOffset + 5] = (left >>> 16) & 0xff;
  output[outOffset + 6] = (left >>> 8) & 0xff;
  output[outOffset + 7] = left & 0xff;
}

function fill(count: number): number[] {
  const result: number[] = [];
  for (let i = 0; i < count; i++) {
    result.push(0);
  }
  return result;
}

/**
 * 加密并补足到 8 字节的倍数（PKCS5）。密钥不足 8 字节时返回 null，
 * 与 Java 的 DESKeySpec 抛出的 InvalidKeyException 对应。
 */
export function desEncrypt(clear: number[], keyBytes: number[]): number[] | null {
  if (keyBytes.length < BLOCK_SIZE) {
    return null;
  }
  const key = keyBytes.slice(0, BLOCK_SIZE);
  const workingKey = generateWorkingKey(true, key);
  const padding = BLOCK_SIZE - clear.length % BLOCK_SIZE;
  const input = clear.slice();
  for (let i = 0; i < padding; i++) {
    input.push(padding);
  }
  const output = fill(input.length);
  for (let offset = 0; offset < input.length; offset += BLOCK_SIZE) {
    desFunc(workingKey, input, offset, output, offset);
  }
  return output;
}

/**
 * 解密并去掉填充。密文不是 8 字节的倍数、填充不合法或密钥不足 8 字节时返回 null，
 * 与 Java 的 BadPaddingException、IllegalBlockSizeException、InvalidKeyException 对应。
 */
export function desDecrypt(cipher: number[], keyBytes: number[]): number[] | null {
  if (keyBytes.length < BLOCK_SIZE || cipher.length === 0 || cipher.length % BLOCK_SIZE !== 0) {
    return null;
  }
  const key = keyBytes.slice(0, BLOCK_SIZE);
  const workingKey = generateWorkingKey(false, key);
  const output = fill(cipher.length);
  for (let offset = 0; offset < cipher.length; offset += BLOCK_SIZE) {
    desFunc(workingKey, cipher, offset, output, offset);
  }
  const padding = output[output.length - 1];
  if (padding < 1 || padding > BLOCK_SIZE) {
    return null;
  }
  for (let i = output.length - padding; i < output.length; i++) {
    if (output[i] !== padding) {
      return null;
    }
  }
  return output.slice(0, output.length - padding);
}
