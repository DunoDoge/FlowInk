import { describe, it } from '@ohos/hypium';
import { eq, eqList, ok } from '../TestSupport';
import { Attachment } from '../../main/ets/note/Attachment';
import {
  AttachmentKind,
  areCoordinates,
  coordinatesText,
  formatAddress,
  formatFileSize,
  hasThumbnail,
  kindOf,
  replaceAttachment,
} from '../../main/ets/note/Attachments';

/**
 * 附件的分类、大小与地址格式。地址部分对应安卓 `GeocodeHelperTest` 的等价用例。
 */
export default function attachmentsTest() {
  describe('AttachmentsTest', () => {
    it('classifiesAttachmentsByMimeType', 0, () => {
      eq(kindOf(new Attachment(1, 'a.jpg', 'image/jpeg')), AttachmentKind.Image, '图片');
      eq(kindOf(new Attachment(2, 'a.mp4', 'video/mp4')), AttachmentKind.Video, '视频');
      eq(kindOf(new Attachment(3, 'a.amr', 'audio/amr')), AttachmentKind.Audio, '录音');
      eq(kindOf(new Attachment(4, 'a.png', 'image/png')), AttachmentKind.Sketch, '涂鸦');
      eq(kindOf(new Attachment(5, 'a.pdf', 'file/*')), AttachmentKind.File, '文件');
      eq(kindOf(new Attachment(6, 'a.bin', 'application/octet-stream')), AttachmentKind.File, '不认识的按文件');
    });

    it('showsThumbnailsOnlyForVisualAttachments', 0, () => {
      ok(hasThumbnail(new Attachment(1, 'a.jpg', 'image/jpeg')), '图片有缩略图');
      ok(hasThumbnail(new Attachment(2, 'a.png', 'image/png')), '涂鸦有缩略图');
      ok(hasThumbnail(new Attachment(3, 'a.mp4', 'video/mp4')), '视频有缩略图');
      ok(!hasThumbnail(new Attachment(4, 'a.amr', 'audio/amr')), '录音没有缩略图');
      ok(!hasThumbnail(new Attachment(5, 'a.pdf', 'file/*')), '文件没有缩略图');
    });

    it('formatsFileSizes', 0, () => {
      eq(formatFileSize(0), '0 B', '零');
      eq(formatFileSize(512), '512 B', '字节');
      eq(formatFileSize(2048), '2 KB', '千字节');
      eq(formatFileSize(1536), '1.5 KB', '一位小数');
      eq(formatFileSize(5 * 1024 * 1024), '5 MB', '兆字节');
    });

    it('formatsAddressLikeAndroid', 0, () => {
      // 安卓 GeocodeHelperTest 的五条用例
      eq(formatAddress('Via Roma 1, Firenze', 'Via Roma', 'Firenze'), 'Via Roma 1, Firenze', '有完整地址行');
      eq(formatAddress(null, 'Via Roma', 'Firenze'), 'Via Roma, Firenze', '退回街道与城市');
      eq(formatAddress('', null, 'Firenze'), 'Firenze', '只有城市');
      eq(formatAddress(' ', 'Via Roma', null), 'Via Roma', '只有街道');
      eq(formatAddress(null, null, null), '', '什么都没有');
      eq(formatAddress('', '', ''), '', '都是空字符串');
    });

    it('recognizesCoordinates', 0, () => {
      // 安卓 GeocodeHelperTest.areCoordinates
      ok(areCoordinates('43.799328, 11.171552'), '正坐标');
      ok(areCoordinates('-43.799328, -11.171552'), '负坐标');
      ok(!areCoordinates('Via Roma 1, Firenze'), '地址不是坐标');
      ok(!areCoordinates('91.0, 0.0'), '纬度超范围');
      ok(!areCoordinates('0.0, 181.0'), '经度超范围');
    });

    it('fallsBackToCoordinatesText', 0, () => {
      // spec `note-attachments`：地址取不到时用坐标兜底
      eq(coordinatesText(43.799328, 11.171552), '43.799328, 11.171552', '坐标文本');
      ok(areCoordinates(coordinatesText(43.799328, 11.171552)), '兜底文本本身也能被认成坐标');
    });

    it('replacesAnEditedSketchInPlace', 0, () => {
      const first = new Attachment(1, 'a.png', 'image/png');
      const second = new Attachment(2, 'b.pdf', 'file/*');
      const updated = new Attachment(1, 'a.png', 'image/png');
      updated.length = 123;
      const result = replaceAttachment([first, second], updated);
      eq(result.length, 2, '数量不变');
      ok(result[0] === updated, '同标识的附件被替换');
      eq(result[1].id, 2, '其余顺序不变');
    });

    it('keepsTheListWhenNothingMatches', 0, () => {
      const first = new Attachment(1, 'a.png', 'image/png');
      const result = replaceAttachment([first], new Attachment(9, 'z.png', 'image/png'));
      eq(result.length, 1, '找不到时不新增');
      eqList(result.map((item: Attachment) => String(item.id)), ['1'], '原样返回');
    });
  });
}
