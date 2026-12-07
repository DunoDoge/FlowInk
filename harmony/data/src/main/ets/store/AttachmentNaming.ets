import {
  MIME_TYPE_AUDIO,
  MIME_TYPE_AUDIO_EXT,
  MIME_TYPE_CONTACT_EXT,
  MIME_TYPE_FILES,
  MIME_TYPE_IMAGE,
  MIME_TYPE_IMAGE_EXT,
  MIME_TYPE_SKETCH,
  MIME_TYPE_SKETCH_EXT,
  MIME_TYPE_VIDEO,
  MIME_TYPE_VIDEO_EXT,
} from 'domain';
import { formatDate, ATTACHMENT_NAME_FORMAT } from 'domain';

/**
 * 附件的文件名。与安卓版一致：时间戳（年月日_时分秒_毫秒）加扩展名，附件都放在同一个目录里。
 * 只算名字，不碰文件系统。
 */

/** 类别对应的扩展名。 */
export function extensionForMime(mimeType: string, sourceName: string | null): string {
  switch (mimeType) {
    case MIME_TYPE_IMAGE:
      return MIME_TYPE_IMAGE_EXT;
    case MIME_TYPE_AUDIO:
      return MIME_TYPE_AUDIO_EXT;
    case MIME_TYPE_VIDEO:
      return MIME_TYPE_VIDEO_EXT;
    case MIME_TYPE_SKETCH:
      return MIME_TYPE_SKETCH_EXT;
    case MIME_TYPE_FILES:
      break;
    default:
      return '';
  }
  // 文件类附件沿用源文件的扩展名；没有扩展名时用通讯录的扩展名兜底
  if (sourceName !== null) {
    const dot = sourceName.lastIndexOf('.');
    if (dot >= 0 && dot < sourceName.length - 1) {
      return sourceName.substring(dot);
    }
  }
  return MIME_TYPE_CONTACT_EXT;
}

/**
 * 生成附件文件名。与安卓版一样用当前时刻到毫秒作为名字；
 * 同一毫秒里多次生成时在后面加 `-1`、`-2`，避免互相覆盖（安卓版会直接覆盖）。
 */
export function attachmentFileName(timestamp: number, extension: string, exists: (name: string) => boolean): string {
  const base = formatDate(timestamp, ATTACHMENT_NAME_FORMAT);
  let name = `${base}${extension}`;
  let suffix = 0;
  while (exists(name)) {
    suffix++;
    name = `${base}-${suffix}${extension}`;
  }
  return name;
}

/** 文件名是否在附件目录里（不含路径分隔符与上跳）。 */
export function isSafeAttachmentName(name: string): boolean {
  return name !== '' && name !== '.' && name !== '..' && !name.includes('/') && !name.includes('\\');
}
