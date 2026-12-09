import { common } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import {
  allAttachments,
  allNotes,
  attachmentsOf,
  getSetting,
  initializeDatabase,
  initializePreferences,
  saveNote,
} from 'data';
import { SETTING_PASSWORD } from 'data';
import {
  Attachment,
  Note,
  decrypt,
  encrypt,
  isEncrypted,
  noteFromJson,
  noteToJson,
  utf8Decode,
  utf8Encode,
} from 'domain';
import {
  ATTACHMENTS_DIR,
  NOMEDIA_FILE,
  planAttachments,
  planExport,
  planImport,
} from '../model/BackupPlan';

/**
 * 备份的文件流水线（任务 12.3、12.4）：导出时按计划写 `.nomedia`、每笔记一个 JSON 并把附件复制到
 * `files` 目录；导入时读目录里的 JSON、按字段兼容解析、解码锁定笔记（含二次加密）、
 * 按文件名复制附件，最后合并写库。需要文件系统与数据库，只能在设备上验证。
 */

/** 备份目录放在应用沙箱的 backup 下，按备份名建子目录。 */
export function backupRoot(context: common.Context): string {
  return `${context.filesDir}/backup`;
}

/** 导出结果。 */
export class ExportReport {
  notes: number = 0;
  attachments: number = 0;
  skippedLocked: number = 0;
  failures: string[] = [];
}

/** 导入结果。 */
export class ImportReport {
  notes: number = 0;
  attachments: number = 0;
  missingAttachments: string[] = [];
  failedFiles: string[] = [];
  lockedWithoutPassword: number = 0;
}

function ensureDir(path: string): void {
  if (!fileIo.accessSync(path)) {
    fileIo.mkdirSync(path);
  }
}

function writeText(path: string, text: string): void {
  const file = fileIo.openSync(path, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
  try {
    const bytes = new Uint8Array(utf8Encode(text));
    fileIo.writeSync(file.fd, bytes.buffer);
  } finally {
    fileIo.closeSync(file);
  }
}

function readText(path: string): string {
  const stat = fileIo.statSync(path);
  const buffer = new ArrayBuffer(stat.size);
  const file = fileIo.openSync(path, fileIo.OpenMode.READ_ONLY);
  try {
    fileIo.readSync(file.fd, buffer);
  } finally {
    fileIo.closeSync(file);
  }
  const bytes: number[] = [];
  const view = new Uint8Array(buffer);
  for (let i = 0; i < view.length; i++) {
    bytes.push(view[i]);
  }
  return utf8Decode(bytes);
}

/** 导出全部笔记到 backup/<名称> 目录（任务 12.3）。 */
export async function exportBackup(context: common.Context, name: string): Promise<ExportReport> {
  const report = new ExportReport();
  await initializePreferences(context);
  await initializeDatabase(context);
  const passwordHash = await getSetting(SETTING_PASSWORD);
  const notes = await allNotes();
  const plan = planExport(notes, passwordHash !== '');
  const root = `${backupRoot(context)}/${name}`;
  const filesDir = `${root}/${ATTACHMENTS_DIR}`;
  ensureDir(backupRoot(context));
  ensureDir(root);
  ensureDir(filesDir);
  writeText(`${root}/${NOMEDIA_FILE}`, '');
  report.skippedLocked = plan.skippedLocked;
  for (const item of plan.items) {
    const note = notes.find((candidate: Note) => candidate.creation === item.noteId);
    if (note === undefined) {
      continue;
    }
    const copy = note.copy(true);
    if (copy.locked && item.needsEncryption) {
      // 与安卓版一致：锁定笔记的正文用密码的 MD5 作为 DES 密钥加密后再写
      copy.content = encrypt(copy.content, passwordHash);
    }
    try {
      writeText(`${root}/${item.fileName}`, noteToJson(copy));
      report.notes++;
    } catch (error) {
      report.failures.push(item.fileName);
    }
  }
  for (const fileName of plan.attachments) {
    try {
      const source = `${context.filesDir}/attachments/${fileName}`;
      const target = `${filesDir}/${fileName}`;
      const input = fileIo.openSync(source, fileIo.OpenMode.READ_ONLY);
      try {
        const output = fileIo.openSync(target, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY
          | fileIo.OpenMode.TRUNC);
        try {
          fileIo.copyFileSync(input.fd, output.fd);
        } finally {
          fileIo.closeSync(output);
        }
      } finally {
        fileIo.closeSync(input);
      }
      report.attachments++;
    } catch (error) {
      report.failures.push(fileName);
    }
  }
  return report;
}

/** 从 backup/<名称> 目录导入（任务 12.4）。 */
export async function importBackup(context: common.Context, name: string): Promise<ImportReport> {
  const report = new ImportReport();
  await initializePreferences(context);
  await initializeDatabase(context);
  const passwordHash = await getSetting(SETTING_PASSWORD);
  const root = `${backupRoot(context)}/${name}`;
  if (!fileIo.accessSync(root)) {
    return report;
  }
  const filesDir = `${root}/${ATTACHMENTS_DIR}`;
  const backupFiles = fileIo.accessSync(filesDir) ? fileIo.listFileSync(filesDir) : [];
  const plan = planImport(fileIo.listFileSync(root));
  for (const file of plan.files) {
    let note: Note | null = null;
    try {
      note = noteFromJson(readText(`${root}/${file.fileName}`));
    } catch (error) {
      report.failedFiles.push(file.fileName);
      continue;
    }
    if (note === null) {
      report.failedFiles.push(file.fileName);
      continue;
    }
    if (note.locked) {
      if (passwordHash === '') {
        report.lockedWithoutPassword++;
      } else {
        const once = decrypt(note.content, passwordHash);
        note.content = isEncrypted(once, passwordHash) ? decrypt(once, passwordHash) : once;
      }
    }
    const attachmentPlan = planAttachments(note.attachments, backupFiles);
    report.missingAttachments = report.missingAttachments.concat(attachmentPlan.missing);
    const kept: Attachment[] = [];
    for (const attachment of note.attachments) {
      if (attachmentPlan.missing.includes(attachment.uriPath)) {
        continue;
      }
      try {
        const source = `${filesDir}/${attachment.uriPath}`;
        const target = `${context.filesDir}/attachments/${attachment.uriPath}`;
        ensureDir(`${context.filesDir}/attachments`);
        const input = fileIo.openSync(source, fileIo.OpenMode.READ_ONLY);
        try {
          const output = fileIo.openSync(target, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY
            | fileIo.OpenMode.TRUNC);
          try {
            fileIo.copyFileSync(input.fd, output.fd);
          } finally {
            fileIo.closeSync(output);
          }
        } finally {
          fileIo.closeSync(input);
        }
        kept.push(attachment);
        report.attachments++;
      } catch (error) {
        report.missingAttachments.push(attachment.uriPath);
      }
    }
    note.attachments = kept;
    // 导入保留原标识；同标识的笔记覆盖，其他笔记不动
    await saveNote(context, note, true);
    report.notes++;
  }
  return report;
}

/** 备份目录下已有的备份名。 */
export function existingBackups(context: common.Context): string[] {
  const root = backupRoot(context);
  if (!fileIo.accessSync(root)) {
    return [];
  }
  return fileIo.listFileSync(root).sort();
}

function removeDir(path: string): void {
  for (const name of fileIo.listFileSync(path)) {
    const child = `${path}/${name}`;
    if (fileIo.statSync(child).isDirectory()) {
      removeDir(child);
    } else {
      fileIo.unlinkSync(child);
    }
  }
  fileIo.rmdirSync(path);
}

/** 删除一个备份目录（安卓版「还原或删除备份」弹层里的删除）。 */
export function deleteBackup(context: common.Context, name: string): boolean {
  const target = `${backupRoot(context)}/${name}`;
  if (!fileIo.accessSync(target)) {
    return false;
  }
  try {
    removeDir(target);
    return true;
  } catch (error) {
    return false;
  }
}
