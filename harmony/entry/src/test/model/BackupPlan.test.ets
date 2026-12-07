import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import { Attachment, Note } from 'domain';
import {
  ATTACHMENTS_DIR,
  NOMEDIA_FILE,
  backupFileName,
  idsToOverwrite,
  noteIdFromFileName,
  planAttachments,
  planExport,
  planImport,
} from '../../main/ets/model/BackupPlan';

function note(id: number, title: string): Note {
  const created = new Note();
  created.creation = id;
  created.title = title;
  created.content = `${title} 的正文`;
  return created;
}

/** 备份导出与导入的规划（任务 12.3、12.4）。 */
export default function backupPlanTest() {
  describe('BackupPlanTest', () => {
    it('usesTheAndroidDirectoryLayout', 0, () => {
      // spec `note-backup-migration`：.nomedia + 每笔记一个 13 位 .json + files 目录
      eq(NOMEDIA_FILE, '.nomedia', '占位文件');
      eq(ATTACHMENTS_DIR, 'files', '附件目录');
      eq(backupFileName(1700000000000), '1700000000000.json', '文件名是 13 位标识');
    });

    it('plansEveryNoteAndDeduplicatesAttachments', 0, () => {
      const first = note(1700000000001, '一');
      first.addAttachment(new Attachment(1, 'a.jpg', 'image/jpeg'));
      const second = note(1700000000002, '二');
      second.addAttachment(new Attachment(2, 'a.jpg', 'image/jpeg'));
      second.addAttachment(new Attachment(3, 'b.pdf', 'file/*'));
      const plan = planExport([first, second], false);
      eq(plan.items.length, 2, '两条笔记各一个文件');
      eq(plan.attachments.join(','), 'a.jpg,b.pdf', '附件去重并排序');
      ok(!plan.items[0].needsEncryption, '未锁定的不加密');
    });

    it('skipsLockedNotesWithoutAPassword', 0, () => {
      // 任务 12.3：取消输入密码时锁定笔记不导出并计数
      const locked = note(1700000000003, '机密');
      locked.locked = true;
      const ordinary = note(1700000000004, '普通');
      const without = planExport([locked, ordinary], false);
      eq(without.items.length, 1, '锁定笔记被跳过');
      eq(without.skippedLocked, 1, '记下跳过一条');
      const withPassword = planExport([locked, ordinary], true);
      eq(withPassword.items.length, 2, '提供密码后照常导出');
      ok(withPassword.items[0].needsEncryption || withPassword.items[1].needsEncryption, '锁定笔记要加密');
    });

    it('parsesNoteFileNames', 0, () => {
      eq(noteIdFromFileName('1700000000001.json'), 1700000000001, '正常文件名');
      eq(noteIdFromFileName('123.json'), 0, '不是 13 位');
      eq(noteIdFromFileName('1700000000001.txt'), 0, '扩展名不对');
      eq(noteIdFromFileName('.nomedia'), 0, '占位文件');
    });

    it('plansImportsAndKeepsUnknownFiles', 0, () => {
      const plan = planImport(['1700000000002.json', '.nomedia', '1700000000001.json', 'notes.txt']);
      eq(plan.files.length, 2, '两个笔记文件');
      eq(plan.files[0].noteId, 1700000000001, '按标识排序');
      eq(plan.unrecognized.join(','), '.nomedia,notes.txt', '认不出的文件记下来');
    });

    it('matchesAttachmentsByFileName', 0, () => {
      // spec：附件文件缺失时笔记仍导入，缺失的附件单独报告
      const attachments = [new Attachment(1, 'a.jpg', 'image/jpeg'), new Attachment(2, 'b.jpg', 'image/jpeg')];
      const result = planAttachments(attachments, ['a.jpg']);
      eq(result.copied.join(','), 'a.jpg', '找到的附件');
      eq(result.missing.join(','), 'b.jpg', '缺失的附件');
    });

    it('overwritesOnlySameIdsOnImport', 0, () => {
      // spec：标识相同的覆盖，其余现有笔记不变（导入合并）
      eq(idsToOverwrite([1, 2, 3], [2, 3, 4]).join(','), '2,3', '只覆盖已有标识');
      eq(idsToOverwrite([], [1, 2]).length, 0, '空设备没有覆盖');
    });
  });
}
