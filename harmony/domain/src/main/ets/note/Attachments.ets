import { Attachment, MIME_TYPE_AUDIO, MIME_TYPE_FILES, MIME_TYPE_IMAGE, MIME_TYPE_SKETCH, MIME_TYPE_VIDEO } from './Attachment';

/**
 * 附件的分类、显示与地址格式（任务组 7）。
 * 地址格式化与“是不是坐标”的判断照搬安卓版 `GeocodeHelper`（含 `GeocodeHelperTest` 的用例）。
 */

export enum AttachmentKind {
  Image = 0,
  Video = 1,
  Audio = 2,
  Sketch = 3,
  File = 4,
}

/** 附件属于哪一类。 */
export function kindOf(attachment: Attachment): AttachmentKind {
  switch (attachment.mimeType) {
    case MIME_TYPE_IMAGE:
      return AttachmentKind.Image;
    case MIME_TYPE_VIDEO:
      return AttachmentKind.Video;
    case MIME_TYPE_AUDIO:
      return AttachmentKind.Audio;
    case MIME_TYPE_SKETCH:
      return AttachmentKind.Sketch;
    case MIME_TYPE_FILES:
      return AttachmentKind.File;
    default:
      return AttachmentKind.File;
  }
}

/**
 * 文件大小的可读写法，与安卓版一致：commons-io 2.16.1 的 `FileUtils.byteCountToDisplaySize`
 * 从大到小找第一个整除后大于 0 的单位，只写整数、不带小数；不足 1 KB 时写 “N bytes”。
 */
export function formatFileSize(bytes: number): string {
  const units: string[] = ['EB', 'PB', 'TB', 'GB', 'MB', 'KB'];
  for (let i = 0; i < units.length; i++) {
    const value = Math.floor(bytes / Math.pow(1024, units.length - i));
    if (value > 0) {
      return `${value} ${units[i]}`;
    }
  }
  return `${bytes} bytes`;
}

function isBlank(text: string | null): boolean {
  return text === null || text.trim() === '';
}

/**
 * 拼出最好读的地址：有完整地址行就用它，否则用“街道, 城市”，都没有时返回空字符串。
 * 与安卓版 `GeocodeHelper.formatAddress` 一致。
 */
export function formatAddress(addressLine: string | null, thoroughfare: string | null, locality: string | null): string {
  if (!isBlank(addressLine)) {
    return addressLine as string;
  }
  const parts: string[] = [];
  if (!isBlank(thoroughfare)) {
    parts.push(thoroughfare as string);
  }
  if (!isBlank(locality)) {
    parts.push(locality as string);
  }
  return parts.join(', ');
}

/** 文本是不是“纬度, 经度”形式的坐标（与安卓版同一条正则）。 */
export function areCoordinates(text: string): boolean {
  return /^[-+]?([1-8]?\d(\.\d+)?|90(\.0+)?),\s*[-+]?(180(\.0+)?|((1[0-7]\d)|([1-9]?\d))(\.\d+)?)$/.test(text);
}

/** 逆地理编码失败时用坐标兜底显示的文本。 */
export function coordinatesText(latitude: number, longitude: number): string {
  return `${latitude}, ${longitude}`;
}

/**
 * 编辑涂鸦后替换原附件：按标识找到原附件，换成新附件（保持原来的顺序）。
 * 找不到时原样返回。
 */
export function replaceAttachment(attachments: Attachment[], updated: Attachment): Attachment[] {
  const result: Attachment[] = [];
  let replaced = false;
  for (const attachment of attachments) {
    if (!replaced && attachment.sameAs(updated)) {
      result.push(updated);
      replaced = true;
    } else {
      result.push(attachment);
    }
  }
  return replaced ? result : attachments.slice();
}

/** 只有图片、涂鸦与视频能作为缩略图显示在笔记上。 */
export function hasThumbnail(attachment: Attachment): boolean {
  const kind = kindOf(attachment);
  return kind === AttachmentKind.Image || kind === AttachmentKind.Sketch || kind === AttachmentKind.Video;
}

/** 按扩展名判断附件类型（安卓版由内容解析器给出 MIME 类型，这里按常见后缀归类）。 */
export function mimeTypeOfName(name: string): string {
  const lower = name.toLowerCase();
  const dot = lower.lastIndexOf('.');
  const extension = dot < 0 ? '' : lower.substring(dot);
  if (['.mp4', '.mov', '.3gp', '.mkv', '.webm', '.avi'].includes(extension)) {
    return MIME_TYPE_VIDEO;
  }
  if (['.jpg', '.jpeg', '.png', '.gif', '.webp', '.bmp'].includes(extension)) {
    return MIME_TYPE_IMAGE;
  }
  if (['.amr', '.m4a', '.mp3', '.wav', '.aac', '.ogg', '.flac'].includes(extension)) {
    return MIME_TYPE_AUDIO;
  }
  return MIME_TYPE_FILES;
}
