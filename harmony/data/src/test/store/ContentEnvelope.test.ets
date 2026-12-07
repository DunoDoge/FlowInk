import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import {
  ContentEnvelope,
  ENVELOPE_PREFIX,
  base64Of,
  bytesOfBase64,
  decodeEnvelope,
  encodeEnvelope,
  isEncryptedContent,
} from '../../main/ets/store/ContentEnvelope';

/**
 * 锁定正文的存储格式：`ENC1:` 前缀加不带换行的 Base64。
 * 只用来看格式；真正的 AES-256-GCM 由系统能力完成（设备端用例覆盖）。
 */
export default function contentEnvelopeTest() {
  describe('ContentEnvelopeTest', () => {
    it('roundTripsIvAndCipher', 0, () => {
      const envelope = new ContentEnvelope();
      envelope.iv = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];
      envelope.cipher = [16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32];

      const encoded = encodeEnvelope(envelope);
      ok(encoded.startsWith(ENVELOPE_PREFIX), '带版本前缀');
      ok(isEncryptedContent(encoded), '能认出是自己加密的');

      const decoded = decodeEnvelope(encoded);
      ok(decoded !== null, '可以解析');
      const restored = decoded as ContentEnvelope;
      eq(restored.iv.join(','), envelope.iv.join(','), '初始向量');
      eq(restored.cipher.join(','), envelope.cipher.join(','), '密文');
    });

    it('doesNotMistakeAndroidCiphertextForOurs', 0, () => {
      // 安卓版遗留的密文是 DES 的 Base64，没有前缀
      ok(!isEncryptedContent('WKgeYOQsWwHmOLMd4irZX5cKYcf22bfRK0YxoqRWYqUSg2rhP7c4yfNnR+FiahxI'),
        '没有前缀就不算鸿蒙版的密文');
      ok(decodeEnvelope('WKgeYOQsWwHmOLMd4irZX5cKYcf22bfRK0YxoqRWYqUSg2rhP7c4yfNnR+FiahxI') === null,
        '解析不出信封格式');
    });

    it('rejectsToShortOrBrokenPayloads', 0, () => {
      ok(decodeEnvelope('ENC1:') === null, '没有内容');
      ok(decodeEnvelope('ENC1:AAAA') === null, '长度不足（至少 12 字节初始向量与 16 字节校验值）');
      ok(decodeEnvelope('ENC1:!!!!') === null, '不是 Base64');
    });

    it('encodesBase64WithoutLineBreaks', 0, () => {
      const encoded = base64Of([79, 109, 110, 105]);
      eq(encoded, 'T21uaQ==', '标准 Base64');
      ok(!encoded.includes('\n'), '不换行');
      eq(bytesOfBase64('T21uaQ==')?.join(','), '79,109,110,105', '解码还原');
      ok(bytesOfBase64('T21uaQ!') === null, '非法字符');
      ok(bytesOfBase64('T21uaQ=') === null, '补位不完整');
      eq(bytesOfBase64('')?.length, 0, '空字符串解出空字节');
    });
  });
}
