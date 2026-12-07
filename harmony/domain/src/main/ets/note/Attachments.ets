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

/** 文件大小的可读写法，如 “1.5 MB”。 */
export function formatFileSize(bytes: number): string {
  if (bytes < 1024) {
    return `${bytes} B`;
  }
  const units: string[] = ['KB', 'MB', 'GB', 'TB'];
  let value = bytes / 1024;
  let unitIndex = 0;
  while (value >= 1024 && unitIndex < units.length - 1) {
    value = value / 1024;
    unitIndex++;
  }
  const rounded = Math.round(value * 10) / 10;
  return `${rounded} ${units[unitIndex]}`;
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
