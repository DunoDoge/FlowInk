import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import {
  ContentSecurityError,
  base64Decode,
  base64Encode,
  decrypt,
  encrypt,
  isEncrypted,
  md5Hex,
  utf8Decode,
  utf8Encode,
  validatePath,
} from '../../main/ets/backup/AndroidCrypto';
import {
  CRYPTO_CASES,
  CRYPTO_PASSWORD,
  CRYPTO_PASSWORD_MD5,
  MD5_LEADING_ZERO_PADDED,
  MD5_LEADING_ZERO_TEXT,
  MD5_LEADING_ZERO_UNPADDED,
} from './AndroidCryptoOracle';

/** 安卓版 SecurityTest 里那段长文本，用来验证“解密明文不会出错”。 */
const EXAMPLE_TEXT = 'Lorem ipsum dolor sit amet, consectetur adipisicing elit, sed do eiusmod tempor'
  + ' incididunt ut labore et dolore magna aliqua.';

function throwsSecurityError(action: () => void, label: string): void {
  let thrown = false;
  try {
    action();
  } catch (error) {
    thrown = error instanceof ContentSecurityError;
  }
  ok(thrown, label);
}

/**
 * 与安卓版兼容的加解密。等价于安卓 SecurityTest（该测试在真机测试里，本地用固定样本替代），
 * 固定样本取自 Java 的 DES/ECB/PKCS5Padding、MessageDigest 与安卓 Base64.DEFAULT。
 */
export default function androidCryptoTest() {
  describe('AndroidCryptoTest', () => {
    it('utf8RoundTrips', 0, () => {
      const samples: string[] = ['', 'abc', '中文', 'emoji 😀', 'a\tb\nc', '\u00e9\u4e2d\ud83d\ude00'];
      for (const sample of samples) {
        eq(utf8Decode(utf8Encode(sample)), sample, `UTF-8 往返：${sample}`);
      }
      eq(utf8Encode('中').length, 3, '中文占 3 字节');
      eq(utf8Encode('😀').length, 4, 'emoji 占 4 字节');
    });

    it('md5DoesNotPadLeadingZeros', 0, () => {
      // 安卓版用 Integer.toHexString(0xFF & b)，小于 16 的字节只有一位
      eq(md5Hex('note0'), MD5_LEADING_ZERO_UNPADDED, '不补零的写法');
      ok(MD5_LEADING_ZERO_UNPADDED.length < MD5_LEADING_ZERO_PADDED.length, '比常见写法短');
      ok(MD5_LEADING_ZERO_PADDED.startsWith(MD5_LEADING_ZERO_UNPADDED.substring(0, 22)), '前 22 位相同');
      eq(MD5_LEADING_ZERO_TEXT, 'note0', '样本输入');
    });

    it('md5MatchesJava', 0, () => {
      eq(md5Hex(CRYPTO_PASSWORD), CRYPTO_PASSWORD_MD5, '安卓测试用的密码');
      // 空字符串的摘要以 00 开头：不补零时写成 “0”，所以比常见的 32 位少两个字符
      eq(md5Hex(''), 'd41d8cd98f0b24e980998ecf8427e', '空字符串');
      eq(md5Hex('abc'), '90150983cd24fb0d6963f7d28e17f72', '标准样本');
    });

    it('encryptMatchesJava', 0, () => {
      // 逐字节对照 Java 的 DES/ECB/PKCS5Padding 与安卓 Base64.DEFAULT
      for (const item of CRYPTO_CASES) {
        eq(encrypt(item.text, CRYPTO_PASSWORD), item.cipher, `加密：${item.text === '' ? '空字符串' : item.text}`);
      }
    });

    it('decryptMatchesJava', 0, () => {
      for (const item of CRYPTO_CASES) {
        eq(decrypt(item.cipher, CRYPTO_PASSWORD), item.text, `解密：${item.text === '' ? '空字符串' : item.text}`);
      }
    });

    it('encryptThenDecryptRoundTrips', 0, () => {
      const text = '往返测试：round trip ✅';
      const cipher = encrypt(text, CRYPTO_PASSWORD);
      ok(cipher !== text, '密文与明文不同');
      eq(decrypt(cipher, CRYPTO_PASSWORD), text, '解回原文');
    });

    it('encryptWithWrongPasswordDoesNotReturnPlainText', 0, () => {
      // 安卓版 decrypt 的第二个断言：错误密码解出来的不是原文
      const cipher = encrypt(EXAMPLE_TEXT, CRYPTO_PASSWORD);
      ok(decrypt(cipher, `zaza${CRYPTO_PASSWORD}`) !== EXAMPLE_TEXT, '错误密码解不出原文');
    });

    it('decryptOfPlainTextReturnsItUnchanged', 0, () => {
      // 安卓版 decryptUnencrypted：明文不是合法密文时原样返回，不抛异常
      eq(decrypt(EXAMPLE_TEXT, CRYPTO_PASSWORD), EXAMPLE_TEXT, '不像密文时原样返回');
      eq(decrypt('', CRYPTO_PASSWORD), '', '空字符串原样返回');
    });

    it('shortPasswordLeavesValueUnchanged', 0, () => {
      // 密码不足 8 字节时 DESKeySpec 抛异常，安卓版原样返回
      eq(encrypt('hello', 'short'), 'hello', '密码太短不加密');
      eq(decrypt('hello', 'short'), 'hello', '密码太短不解密');
    });

    it('isEncryptedTellsCipherFromPlainText', 0, () => {
      const cipher = encrypt('secret', CRYPTO_PASSWORD);
      ok(isEncrypted(cipher, CRYPTO_PASSWORD), '密文');
      ok(!isEncrypted('plain text', CRYPTO_PASSWORD), '明文');
    });

    it('base64MatchesAndroidDefault', 0, () => {
      // 每 76 个字符换行，最后一行也带换行
      const text = CRYPTO_CASES[3].cipher;
      const lines = text.split('\n');
      ok(lines.length > 2, '长密文分成多行');
      for (let i = 0; i < lines.length - 2; i++) {
        eq(lines[i].length, 76, `第 ${i + 1} 行 76 个字符`);
      }
      ok(lines[lines.length - 2].length > 0 && lines[lines.length - 2].length <= 76, '最后一行不超过 76 个字符');
      eq(lines[lines.length - 1], '', '以换行结尾');
      eq(base64Encode(utf8Encode('')), '', '空内容编码为空字符串');
      eq(base64Encode([0x4f, 0x6d, 0x6e, 0x69]), 'T21uaQ==\n', '需要补足时的写法');
    });

    it('base64DecodeIgnoresWhitespaceAndRejectsGarbage', 0, () => {
      eq(base64Decode('T21u\naQ==')?.length, 4, '换行不影响解码');
      eq(base64Decode('T21uaQ==')?.join(','), '79,109,110,105', '解出的字节');
      eq(base64Decode('T21u aQ==')?.length, 4, '空格不影响解码');
      ok(base64Decode('T21uaQ!') === null, '非法字符返回 null');
      ok(base64Decode('T21uaQ=') === null, '长度不对返回 null');
      eq(base64Decode('T21uaQ==')?.length, 4, '正常输入');
    });

    it('validatePathRejectsPrivateStorage', 0, () => {
      // 安卓版 SecurityTest 的三条校验
      throwsSecurityError(() => validatePath('file:///data/data/it.feio.android.omninotes.foss/shared_prefs/'
        + 'it.feio.android.omninotes.foss_preferences.xml'), '指向应用私有目录');
      throwsSecurityError(() => validatePath('file:///storage/emulated/0/../../../data/data/'
        + 'it.feio.android.omninotes.foss/shared_prefs/it.feio.android.omninotes.foss_preferences.xml'),
        '含上跳路径');
      throwsSecurityError(() => validatePath('file:////////data/data/it.feio.android.omninotes.foss/shared_prefs/'
        + 'it.feio.android.omninotes.foss_preferences.xml'), '连续斜杠也要合并');
    });

    it('validatePathAcceptsAttachmentPaths', 0, () => {
      const valid: string[] = [
        '/images/screenshot/16844742322307525633366385236595.jpg',
        'file:///storage/emulated/0/Android/data/it.feio.android.omninotes.foss/files/1620000000000.jpg',
        'attachments/1620000000000.jpg',
        '',
      ];
      for (const path of valid) {
        validatePath(path);
      }
      ok(true, '正常路径不抛错');
    });

    it('validatePathRejectsNull', 0, () => {
      throwsSecurityError(() => validatePath(null), '路径为空');
    });
  });
}
