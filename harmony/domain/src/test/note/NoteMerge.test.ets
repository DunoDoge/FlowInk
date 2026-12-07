import { describe, it } from '@ohos/hypium';
import { eq, eqList, ok } from '../TestSupport';
import { Attachment } from '../../main/ets/note/Attachment';
import { Category } from '../../main/ets/note/Category';
import { Note } from '../../main/ets/note/Note';
import { countOccurrences } from '../../main/ets/note/ChecklistCodec';
import { MERGED_NOTES_SEPARATOR, appendNoteContent, haveSameId, mergeNotes } from '../../main/ets/note/NoteMerge';

/**
 * 笔记合并。等价于安卓版 NotesHelperTest 里关于标识与合并的用例，
 * 以及 spec `note-editing` 的“合并笔记”。
 */
export default function noteMergeTest() {
  describe('NoteMergeTest', () => {
    it('haveSameIdFailsForDifferentNotes', 0, () => {
      ok(!haveSameId(note(1, 'test title', 'test content'), note(2, 'test title', 'test content')), '标识不同就不是同一条');
      ok(!haveSameId(note(1, 'test title', 'test content'), null), '没有另一条时可比较的对象不存在');
      ok(!haveSameId(new Note(), note(1, 'a', 'b')), '没有标识的笔记不与任何笔记相同');
    });

    it('haveSameIdSucceedsForSameId', 0, () => {
      ok(haveSameId(note(3, 'test title', 'test content'), note(3, 'different test title', 'different test content')),
        '标识相同就是同一条，即使标题与正文不同');
    });

    it('mergingNotesDoesntDuplicateFirstTitle', 0, () => {
      // 安卓版 mergingNotesDoesntDuplicateFirstTitle
      const merged = mergeNotes([note(4, 'test title 1', ''), note(5, 'test title 2', '')], false, sameAttachment);
      eq(merged.title, 'test title 1', '标题取第一条笔记');
      ok(!merged.content.includes('test title 1'), '第一条笔记的标题不写进正文');
    });

    it('mergeNotes', 0, () => {
      // 安卓版 mergeNotes：三条都有标题和正文
      const notes: Note[] = [];
      for (let i = 0; i < 3; i++) {
        notes.push(note(10 + i, `Merged note ${i} title`, `Merged note ${i} content`));
      }
      const merged = mergeNotes(notes, false, sameAttachment);
      eq(merged.title, 'Merged note 0 title', '标题取第一条笔记');
      eq(merged.content,
        `\n\nMerged note 0 content\n\n${MERGED_NOTES_SEPARATOR}\n\n` +
        `Merged note 1 title\n\nMerged note 1 content\n\n${MERGED_NOTES_SEPARATOR}\n\n` +
        'Merged note 2 title\n\nMerged note 2 content', '正文按顺序拼接，从第二条起带标题');
      eq(countOccurrences(merged.content, MERGED_NOTES_SEPARATOR), 2, '分隔线比笔记数少一');
    });

    it('mergeKeepsAllAttachmentsWithoutTouchingTheOriginals', 0, () => {
      // spec `note-editing`“合并后删除原笔记”：附件直接并入，不复制
      const first = note(1, 'a', 'a');
      const second = note(2, 'b', 'b');
      const firstAttachment = new Attachment(11, '11.jpg', 'image/jpeg');
      const secondAttachment = new Attachment(12, '12.jpg', 'image/jpeg');
      first.addAttachment(firstAttachment);
      second.addAttachment(secondAttachment);
      const merged = mergeNotes([first, second], false, sameAttachment);
      eqList(merged.attachments.map((attachment) => attachment.uriPath), ['11.jpg', '12.jpg'], '附件按笔记顺序并入');
      ok(merged.attachments[0] === firstAttachment, '不保留原笔记时附件是同一个对象');
      eq(first.attachments.length, 1, '原笔记的附件不被移走');
      eq(second.attachments.length, 1, '原笔记的附件不被移走');
    });

    it('mergeDuplicatesAttachmentsWhenKeepingTheOriginals', 0, () => {
      // spec `note-editing`“合并后保留原笔记”：原笔记留着，所以每个附件要另建一份（共用同一个文件）
      const first = note(1, 'a', 'a');
      first.addAttachment(new Attachment(11, '11.jpg', 'image/jpeg'));
      first.addAttachment(new Attachment(12, '12.jpg', 'image/jpeg'));
      const second = note(2, 'b', 'b');
      second.addAttachment(new Attachment(13, '13.mp4', 'video/mp4'));
      let duplicated = 0;
      const merged = mergeNotes([first, second], true, (attachment: Attachment): Attachment => {
        duplicated++;
        return new Attachment(100 + duplicated, attachment.uriPath, attachment.mimeType);
      });
      eq(duplicated, 3, '每个附件各建一份副本');
      eqList(merged.attachments.map((attachment) => String(attachment.id)), ['101', '102', '103'], '副本有自己的标识');
      eqList(merged.attachments.map((attachment) => attachment.uriPath), ['11.jpg', '12.jpg', '13.mp4'], '副本共用原来的文件');
      eq(first.attachments.length, 2, '原笔记的附件保持不变');
    });

    it('mergeTakesTitleArchiveAndCategoryFromTheFirstNote', 0, () => {
      const work = new Category(1, 'Work', 'w', '#111111');
      const home = new Category(2, 'Home', 'h', '#222222');
      const first = note(1, 'first', '1');
      first.archived = false;
      first.category = work;
      const second = note(2, 'second', '2');
      second.archived = true;
      second.category = home;
      const merged = mergeNotes([first, second], false, sameAttachment);
      eq(merged.title, 'first', '标题');
      ok(!merged.archived, '归档状态');
      ok(merged.category === work, '分类');
    });

    it('mergeCombinesLockedReminderAndLocation', 0, () => {
      const first = note(1, 'first', '1');
      first.alarm = '';
      first.latitude = 1.1;
      const second = note(2, 'second', '2');
      second.locked = true;
      second.longitude = 2.2;
      const third = note(3, 'third', '3');
      third.alarm = '1700000000000';
      third.recurrenceRule = 'FREQ=DAILY';
      third.latitude = 3.3;
      third.longitude = 3.3;
      const merged = mergeNotes([first, second, third], false, sameAttachment);
      ok(merged.locked, '只要有一条锁定，结果就是锁定的');
      eq(merged.alarm, '1700000000000', '提醒取第一条带提醒的笔记，空字符串不算');
      eq(merged.recurrenceRule, 'FREQ=DAILY', '重复规则跟随那条笔记');
      eq(merged.latitude, 1.1, '纬度取第一条带位置的');
      eq(merged.longitude, 2.2, '经度取第一条带位置的');
    });

    it('appendContentSeparatesNotesOnlyWhenSomethingWasAlreadyWritten', 0, () => {
      const empty = note(1, '', '');
      eq(appendNoteContent(empty, '', false), '', '全是空的笔记什么都不写');
      eq(appendNoteContent(note(2, 'only title', ''), '', true), 'only title', '只有标题时只写标题');
      eq(appendNoteContent(note(3, '', 'only content'), '', false), 'only content', '只有正文时不加空行');
      eq(appendNoteContent(note(4, 'both', 'content'), '', true), 'both\n\ncontent', '标题与正文之间空一行');
      eq(appendNoteContent(note(5, 'second', 'row'), 'first', true), `first\n\n${MERGED_NOTES_SEPARATOR}\n\nsecond\n\nrow`,
        '已有内容时先用分隔线隔开');
    });
  });
}

function sameAttachment(attachment: Attachment): Attachment {
  return attachment;
}

function note(id: number, title: string, content: string): Note {
  const note = new Note();
  note.creation = id;
  note.title = title;
  note.content = content;
  return note;
}
