import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import { attachmentFileName, extensionForMime, isSafeAttachmentName } from '../../main/ets/store/AttachmentNaming';

/** 附件文件名的生成规则（安卓版 StorageHelper.createNewAttachmentName）。 */
export default function attachmentNamingTest() {
  describe('AttachmentNamingTest', () => {
    it('namesFilesByTimestamp', 0, () => {
      const timestamp = new Date(2024, 0, 15, 10, 30, 45, 123).getTime();
      eq(attachmentFileName(timestamp, '.jpeg', () => false), '20240115_103045_123.jpeg', '年月日_时分秒_毫秒加扩展名');
    });

    it('avoidsOverwritingWithinTheSameMillisecond', 0, () => {
      // 安卓版会直接覆盖，这里加序号，避免同一毫秒的两张照片互相顶掉
      const timestamp = new Date(2024, 0, 15, 10, 30, 45, 123).getTime();
      const taken = new Set<string>(['20240115_103045_123.jpeg', '20240115_103045_123-1.jpeg']);
      eq(attachmentFileName(timestamp, '.jpeg', (name) => taken.has(name)), '20240115_103045_123-2.jpeg',
        '第三个从 -2 开始');
    });

    it('choosesExtensionsByMimeType', 0, () => {
      eq(extensionForMime('image/jpeg', null), '.jpeg', '图片');
      eq(extensionForMime('audio/amr', null), '.amr', '录音');
      eq(extensionForMime('video/mp4', null), '.mp4', '视频');
      eq(extensionForMime('image/png', null), '.png', '涂鸦');
    });

    it('keepsTheExtensionOfAttachedFiles', 0, () => {
      eq(extensionForMime('file/*', 'report.pdf'), '.pdf', '文件类沿用源文件扩展名');
      eq(extensionForMime('file/*', 'archive.tar.gz'), '.gz', '多段扩展名取最后一段');
      eq(extensionForMime('file/*', 'noextension'), '.vcf', '没有扩展名时用通讯录的扩展名兜底');
      eq(extensionForMime('file/*', null), '.vcf', '没有文件名时兜底');
      eq(extensionForMime('application/octet-stream', 'x.bin'), '', '不认识的类别不加扩展名');
    });

    it('rejectsUnsafeNames', 0, () => {
      ok(isSafeAttachmentName('20240115_103045_123.jpeg'), '普通文件名');
      ok(!isSafeAttachmentName(''), '空名字');
      ok(!isSafeAttachmentName('..'), '上跳');
      ok(!isSafeAttachmentName('a/b.jpg'), '含路径分隔符');
      ok(!isSafeAttachmentName('a\\b.jpg'), '含反斜杠');
    });
  });
}
