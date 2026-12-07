import { fileIo } from '@kit.CoreFileKit';
import { common } from '@kit.AbilityKit';
import { Attachment } from 'domain';
import { attachmentFileName, extensionForMime, isSafeAttachmentName } from '../store/AttachmentNaming';

/**
 * 附件的文件管理：所有附件平铺在应用沙箱的一个目录里，以时间戳命名。
 * 与安卓版不同，数据库里只存文件名，不存绝对路径。
 * 需要系统能力，只能在设备上验证。
 */

const ATTACHMENTS_DIRECTORY: string = 'attachments';

/** 附件目录的绝对路径。 */
export function attachmentsDirectory(context: common.Context): string {
  return `${context.filesDir}/${ATTACHMENTS_DIRECTORY}`;
}

/** 确保附件目录存在。 */
export function ensureAttachmentsDirectory(context: common.Context): void {
  const directory = attachmentsDirectory(context);
  if (!fileIo.accessSync(directory)) {
    fileIo.mkdirSync(directory);
  }
}

/** 附件的绝对路径。 */
export function attachmentPath(context: common.Context, fileName: string): string {
  return `${attachmentsDirectory(context)}/${fileName}`;
}

/** 目录里已有的文件名，用于生成不重复的名字。 */
export function existingAttachmentNames(context: common.Context): string[] {
  const directory = attachmentsDirectory(context);
  if (!fileIo.accessSync(directory)) {
    return [];
  }
  return fileIo.listFileSync(directory);
}

/**
 * 为一段新附件生成文件名（时间戳加扩展名）。
 * @param mimeType   附件类别
 * @param sourceName 源文件名，文件类附件用它取扩展名
 */
export function newAttachmentName(context: common.Context, mimeType: string, sourceName: string | null,
  now: number): string {
  const names = existingAttachmentNames(context);
  const taken = new Set<string>(names);
  return attachmentFileName(now, extensionForMime(mimeType, sourceName), (name) => taken.has(name));
}

/** 把外部文件复制进附件目录，返回新附件的文件名。 */
export function copyIntoAttachments(context: common.Context, sourcePath: string, fileName: string): string {
  if (!isSafeAttachmentName(fileName)) {
    throw new Error('附件文件名不合法');
  }
  ensureAttachmentsDirectory(context);
  const destination = attachmentPath(context, fileName);
  const input = fileIo.openSync(sourcePath, fileIo.OpenMode.READ_ONLY);
  try {
    const output = fileIo.openSync(destination, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY
      | fileIo.OpenMode.TRUNC);
    try {
      fileIo.copyFileSync(input.fd, output.fd);
    } finally {
      fileIo.closeSync(output);
    }
  } finally {
    fileIo.closeSync(input);
  }
  return fileName;
}

/** 删除一个附件文件；文件不存在时忽略。 */
export function deleteAttachmentFile(context: common.Context, fileName: string): void {
  if (!isSafeAttachmentName(fileName)) {
    return;
  }
  const path = attachmentPath(context, fileName);
  if (fileIo.accessSync(path)) {
    fileIo.unlinkSync(path);
  }
}

/** 删除一组附件文件。 */
export function deleteAttachmentFiles(context: common.Context, fileNames: string[]): void {
  for (const fileName of fileNames) {
    deleteAttachmentFile(context, fileName);
  }
}

/** 附件文件是否存在。 */
export function attachmentExists(context: common.Context, fileName: string): boolean {
  return isSafeAttachmentName(fileName) && fileIo.accessSync(attachmentPath(context, fileName));
}

/** 文件大小；取不到时返回 0。 */
export function attachmentSize(context: common.Context, fileName: string): number {
  if (!attachmentExists(context, fileName)) {
    return 0;
  }
  return fileIo.statSync(attachmentPath(context, fileName)).size;
}

/** 把笔记的附件补上文件大小（用于信息页与备份）。 */
export function refreshAttachmentSizes(context: common.Context, attachments: Attachment[]): void {
  for (const attachment of attachments) {
    if (attachment.size === 0) {
      attachment.size = attachmentSize(context, attachment.uriPath);
    }
  }
}
