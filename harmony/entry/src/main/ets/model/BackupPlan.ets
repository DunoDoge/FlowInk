import { Attachment, Note } from 'domain';

/**
 * 备份导出与导入的规划（任务 12.3、12.4）：要写哪些笔记文件、要复制哪些附件、
 * 导入时哪些文件是笔记、哪些附件缺失、导入后怎么合并。都不碰文件系统，可在主机上单测。
 */

/** 备份目录里固定出现的文件名。 */
export const NOMEDIA_FILE: string = '.nomedia';
export const ATTACHMENTS_DIR: string = 'files';

/** 导出计划的一项。 */
export class ExportItem {
  noteId: number = 0;
  /** 备份里的文件名（13 位标识加 .json）。 */
  fileName: string = '';
  /** 是否需要先用密码加密正文（锁定笔记）。 */
  needsEncryption: boolean = false;
}

/** 导出计划。 */
export class ExportPlan {
  items: ExportItem[] = [];
  /** 要复制到 files 目录的附件文件名，去重后按名字排序。 */
  attachments: string[] = [];
  /** 因为没有密码而被跳过的锁定笔记数量。 */
  skippedLocked: number = 0;
}

/** 备份文件名：安卓版只识别 13 位数字的 JSON 文件名。 */
export function backupFileName(noteId: number): string {
  return `${noteId}.json`;
}

/**
 * 规划一次导出：全部笔记（含归档与回收站）各一个文件；附件按文件名去重后复制。
 * 锁定笔记在用户没有提供密码时跳过并计数（任务 12.3）。
 */
export function planExport(notes: Note[], hasPassword: boolean): ExportPlan {
  const plan = new ExportPlan();
  const attachmentNames = new Set<string>();
  for (const note of notes) {
    const noteId = note.creation ?? 0;
    if (noteId === 0) {
      continue;
    }
    if (note.locked && !hasPassword) {
      plan.skippedLocked++;
      continue;
    }
    const item = new ExportItem();
    item.noteId = noteId;
    item.fileName = backupFileName(noteId);
    item.needsEncryption = note.locked;
    plan.items.push(item);
    for (const attachment of note.attachments) {
      if (attachment.uriPath !== '') {
        attachmentNames.add(attachment.uriPath);
      }
    }
  }
  plan.attachments = Array.from(attachmentNames).sort();
  return plan;
}

/** 导入时的一个笔记文件。 */
export class ImportFile {
  fileName: string = '';
  noteId: number = 0;
}

/** 导入计划。 */
export class ImportPlan {
  /** 备份里的笔记文件，按标识升序。 */
  files: ImportFile[] = [];
  /** 认不出名字的文件（不是 13 位数字的 JSON）。 */
  unrecognized: string[] = [];
}

/** 备份里的笔记文件名：13 位数字加 .json。 */
export function noteIdFromFileName(fileName: string): number {
  const match = /^(\d{13})\.json$/.exec(fileName);
  return match === null ? 0 : Number(match[1]);
}

/** 规划一次导入：挑出笔记文件，其余记入 unrecognized（任务 12.4）。 */
export function planImport(fileNames: string[]): ImportPlan {
  const plan = new ImportPlan();
  for (const fileName of fileNames) {
    const noteId = noteIdFromFileName(fileName);
    if (noteId === 0) {
      plan.unrecognized.push(fileName);
      continue;
    }
    const file = new ImportFile();
    file.fileName = fileName;
    file.noteId = noteId;
    plan.files.push(file);
  }
  plan.files.sort((left, right) => left.noteId - right.noteId);
  return plan;
}

/** 附件的导入结果。 */
export class AttachmentImport {
  /** 能找到并复制的附件。 */
  copied: string[] = [];
  /** 备份里缺失的附件。 */
  missing: string[] = [];
}

/** 按文件名在备份的 files 目录里找每个附件；找不到的记入 missing（任务 12.4）。 */
export function planAttachments(attachments: Attachment[], backupFiles: string[]): AttachmentImport {
  const result = new AttachmentImport();
  const available = new Set<string>(backupFiles);
  for (const attachment of attachments) {
    if (attachment.uriPath === '') {
      continue;
    }
    if (available.has(attachment.uriPath)) {
      result.copied.push(attachment.uriPath);
    } else {
      result.missing.push(attachment.uriPath);
    }
  }
  return result;
}

/** 导入的合并方式：标识相同的笔记覆盖，其他现有笔记不动。 */
export function idsToOverwrite(existingIds: number[], importedIds: number[]): number[] {
  const existing = new Set<number>(existingIds);
  return importedIds.filter((id) => existing.has(id));
}
