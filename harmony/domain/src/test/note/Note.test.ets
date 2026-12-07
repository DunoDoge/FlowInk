import { describe, it } from '@ohos/hypium';
import { eq, eqList, ok } from '../TestSupport';
import { Attachment } from '../../main/ets/note/Attachment';
import { Category } from '../../main/ets/note/Category';
import { Note } from '../../main/ets/note/Note';

/**
 * 笔记模型的相等、变化与空笔记判定。
 * 行为取自安卓版 Omni-Notes-Commons 的 BaseNote（equals、isChanged、isEmpty），没有对应的安卓测试类，
 * 这里按其实现逐条固定下来。
 */
export default function noteModelTest() {
  describe('NoteModelTest', () => {
    it('sameIgnoresReminderFiredAndAttachments', 0, () => {
      const a = new Note();
      const b = new Note();
      a.reminderFired = true;
      a.addAttachment(new Attachment(1, 'a.jpg'));
      ok(a.sameAs(b), '提醒是否已触发与附件不参与相等比较');
    });

    it('sameComparesEveryOtherField', 0, () => {
      const base = new Note();
      base.title = 't';
      base.content = 'c';
      base.creation = 1700000000000;
      base.lastModification = 1700000000001;
      base.archived = true;
      base.trashed = true;
      base.alarm = '1700000500000';
      base.recurrenceRule = 'FREQ=DAILY';
      base.latitude = 1.5;
      base.longitude = 2.5;
      base.address = 'addr';
      base.category = new Category(1, 'A', 'a', '#111111');
      base.locked = true;
      base.checklist = true;
      ok(base.sameAs(base.copy()), '复制的笔记与原笔记相同');

      const differs: Note[] = [];
      const variants: ((note: Note) => void)[] = [
        (note: Note) => {
          note.title = 'x';
        },
        (note: Note) => {
          note.content = 'x';
        },
        (note: Note) => {
          note.creation = 1700000000002;
        },
        (note: Note) => {
          note.lastModification = 1700000000003;
        },
        (note: Note) => {
          note.archived = false;
        },
        (note: Note) => {
          note.trashed = false;
        },
        (note: Note) => {
          note.alarm = '1700000500001';
        },
        (note: Note) => {
          note.recurrenceRule = 'FREQ=WEEKLY';
        },
        (note: Note) => {
          note.latitude = 9;
        },
        (note: Note) => {
          note.longitude = 9;
        },
        (note: Note) => {
          note.address = 'other';
        },
        (note: Note) => {
          note.category = new Category(1, 'A', 'a', '#222222');
        },
        (note: Note) => {
          note.category = null;
        },
        (note: Note) => {
          note.locked = false;
        },
        (note: Note) => {
          note.checklist = false;
        },
      ];
      for (const vary of variants) {
        const variant = base.copy();
        vary(variant);
        differs.push(variant);
      }
      for (const variant of differs) {
        ok(!base.sameAs(variant), '任一字段不同就不相同');
      }
      ok(!base.sameAs(null), '与空引用不相同');
    });

    it('isChangedDetectsAttachmentsOrderAndPin', 0, () => {
      const a = new Note();
      const b = new Note();
      ok(!a.isChanged(b), '两条空笔记之间没有变化');
      b.addAttachment(new Attachment(1, 'a.jpg'));
      ok(b.isChanged(a), '附件被添加算变化');
      const c = a.copy();
      c.addAttachment(new Attachment(2, 'b.jpg'));
      c.addAttachment(new Attachment(1, 'a.jpg'));
      const d = a.copy();
      d.addAttachment(new Attachment(1, 'a.jpg'));
      d.addAttachment(new Attachment(2, 'b.jpg'));
      ok(c.isChanged(d), '附件顺序不同算变化');
      const e = a.copy();
      e.pinned = true;
      ok(e.isChanged(a), '置顶状态不同算变化');
    });

    it('isEmptyRequiresNoContentAndNoState', 0, () => {
      const fresh = new Note();
      ok(fresh.isEmpty(), '刚新建的笔记是空的');
      fresh.creation = 1700000000000;
      fresh.category = new Category(1, 'A', 'a', '#111111');
      ok(fresh.isEmpty(), '只有标识与分类的笔记仍然是空的');

      const withText = fresh.copy();
      withText.title = 'a';
      ok(!withText.isEmpty(), '有标题不是空笔记');
      const modified = fresh.copy();
      modified.lastModification = 1700000000000;
      ok(!modified.isEmpty(), '有修改时间不是空笔记');
      const checklist = fresh.copy();
      checklist.checklist = true;
      ok(!checklist.isEmpty(), '开了清单模式不是空笔记');
      const withAttachment = fresh.copy();
      withAttachment.addAttachment(new Attachment(1, 'a.jpg'));
      ok(!withAttachment.isEmpty(), '有附件不是空笔记');
      const archived = fresh.copy();
      archived.archived = true;
      ok(!archived.isEmpty(), '有归档状态不是空笔记');
    });

    it('copySharesAttachmentElementsButNotTheList', 0, () => {
      const original = new Note();
      const attachment = new Attachment(1, 'a.jpg');
      original.addAttachment(attachment);
      original.backupAttachments();
      const copy = original.copy(true);
      copy.addAttachment(new Attachment(2, 'b.jpg'));
      eq(original.attachments.length, 1, '原笔记的附件数量不变');
      ok(copy.attachments[0] === attachment, '副本共用同一个附件对象');
      eq(copy.attachmentsOld.length, 1, '按参数一并复制已保存的附件');
      eq(original.copy().attachmentsOld.length, 0, '默认不复制已保存的附件');
    });

    it('removedAndAddedAttachmentsAreComputedFromSavedList', 0, () => {
      const note = new Note();
      const kept = new Attachment(1, 'a.jpg');
      const removed = new Attachment(2, 'b.jpg');
      note.addAttachment(kept);
      note.addAttachment(removed);
      note.backupAttachments();
      note.removeAttachment(removed);
      note.addAttachment(new Attachment(3, 'c.jpg'));
      eqList(note.removedAttachments().map((item) => item.uriPath), ['b.jpg'], '本次移除的附件');
      eqList(note.addedAttachments().map((item) => item.uriPath), ['c.jpg'], '本次新增的附件');
    });

    it('attachmentFileNameIsTheLastPathSegment', 0, () => {
      eq(new Attachment(1, '20240115_103045_123.jpeg').fileName(), '20240115_103045_123.jpeg', '只有文件名');
      eq(new Attachment(1, '/storage/emulated/0/omninotes/files/20240115_103045_123.jpeg').fileName(),
        '20240115_103045_123.jpeg', '带路径时取最后一段');
    });
  });
}
