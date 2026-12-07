import { describe, it } from '@ohos/hypium';
import { eq, eqList, ok } from '../TestSupport';
import {
  Attachment,
  MIME_TYPE_AUDIO,
  MIME_TYPE_FILES,
  MIME_TYPE_IMAGE,
  MIME_TYPE_SKETCH,
  MIME_TYPE_VIDEO,
} from '../../main/ets/note/Attachment';
import { DefaultWordCounter } from '../../main/ets/count/WordCounter';
import { Category } from '../../main/ets/note/Category';
import { Note } from '../../main/ets/note/Note';
import { NoteInfo, checklistCompletionLabel, computeStats, getNoteInfo } from '../../main/ets/note/NoteStats';

const NOW = 1700000000000;
const counter = new DefaultWordCounter();

/**
 * 单条笔记的信息与全局统计。等价于安卓版 NotesHelperTest.getNoteInfo、
 * NoteInfosActivityTest.getChecklistCompletionState，以及 spec `note-editing` 的
 * “笔记信息”“全局统计”。
 */
export default function noteStatsTest() {
  describe('NoteStatsTest', () => {
    it('emptyNoteHasZeroInfo', 0, () => {
      // 安卓版 NotesHelperTest.getNoteInfo
      const info = getNoteInfo(new Note(), counter);
      eq(info.chars, 0, '字符数');
      eq(info.words, 0, '字数');
      eq(info.checklistCompletedItems, 0, '已完成的清单项');
      eq(info.attachments, 0, '附件');
    });

    it('checklistInfoShowsCompletedAndTotalItems', 0, () => {
      // spec `note-editing`“查看清单笔记信息”
      const note = new Note();
      note.checklist = true;
      note.content = '[ ] one\n[x] two\n[ ] three\n[x] four\n[ ] five';

      const info = getNoteInfo(note, counter);

      eq(info.checklistItems, 5, '清单项总数');
      eq(info.checklistCompletedItems, 2, '已勾选的清单项');
      eq(checklistCompletionLabel(info), '2 (40%)', '信息页的清单项一栏');
    });

    it('checklistCountsOnlyLinesWithMarks', 0, () => {
      const note = new Note();
      note.checklist = true;
      note.content = 'plain line\n[x] done';

      const info = getNoteInfo(note, counter);

      eq(info.checklistItems, 1, '不带标记的行不计入清单项');
      eq(info.checklistCompletedItems, 1, '已勾选的清单项');
    });

    it('completionPercentageRounds', 0, () => {
      // 安卓版 NoteInfosActivityTest
      const info = new NoteInfo();
      info.checklistItems = 42;
      info.checklistCompletedItems = 12;
      const label = checklistCompletionLabel(info);
      ok(label.includes('12'), '文字里有已勾选数');
      ok(label.includes('29%'), '文字里有四舍五入后的百分比');
      eq(label, '12 (29%)', '完整的文字');
      info.checklistItems = 0;
      info.checklistCompletedItems = 0;
      eq(checklistCompletionLabel(info), '0 (0%)', '没有清单项时按 0% 显示');
    });

    it('countsAttachmentsByKind', 0, () => {
      const note = new Note();
      note.addAttachment(new Attachment(1, '1.jpg', MIME_TYPE_IMAGE));
      note.addAttachment(new Attachment(2, '2.jpg', MIME_TYPE_IMAGE));
      note.addAttachment(new Attachment(3, '3.mp4', MIME_TYPE_VIDEO));
      note.addAttachment(new Attachment(4, '4.amr', MIME_TYPE_AUDIO));
      note.addAttachment(new Attachment(5, '5.png', MIME_TYPE_SKETCH));
      note.addAttachment(new Attachment(6, '6.pdf', MIME_TYPE_FILES));
      note.addAttachment(new Attachment(7, '7.bin', 'application/octet-stream'));

      const info = getNoteInfo(note, counter);

      eq(info.attachments, 7, '附件总数包含类别不认识的附件');
      eq(info.images, 2, '图片');
      eq(info.videos, 1, '视频');
      eq(info.audioRecordings, 1, '录音');
      eq(info.sketches, 1, '涂鸦');
      eq(info.files, 1, '文件');
    });

    it('reportsCategoryTagCountAndTextSize', 0, () => {
      const note = new Note();
      note.title = '#one title #two';
      note.content = 'Hello world';
      note.category = new Category(1, 'Work', 'w', '#111111');

      const info = getNoteInfo(note, counter);

      eq(info.categoryName, 'Work', '分类名');
      eq(info.tags, 2, '标题里的标签数');
      eq(info.words, 5, '字数：one、title、two、Hello、world');
      eq(info.chars, 23, '字符数：不含空格与换行');
    });

    it('plainNoteWithoutCategoryHasNoCategoryName', 0, () => {
      const info = getNoteInfo(new Note(), counter);
      ok(info.categoryName === null, '没有分类时分类名为空');
      eq(info.checklistItems, 0, '不是清单时没有清单项');
    });

    it('statsSummarizeEveryNoteState', 0, () => {
      const work = new Category(1, 'Work', 'w', '#111111');
      const home = new Category(2, 'Home', 'h', '#222222');
      const active = note('a b', 'c');
      active.alarm = String(NOW - 1000);
      active.longitude = 1.5;
      active.addAttachment(new Attachment(1, '1.jpg', MIME_TYPE_IMAGE));
      const archived = note('d', '');
      archived.archived = true;
      archived.alarm = String(NOW + 60000);
      archived.checklist = true;
      const trashed = note('#tag e', '');
      trashed.archived = true;
      trashed.trashed = true;
      trashed.locked = true;
      trashed.longitude = 0;
      const empty = note('', '');
      empty.alarm = '0';
      const attachments = [
        new Attachment(2, '2.mp4', MIME_TYPE_VIDEO),
        new Attachment(3, '3.mp4', MIME_TYPE_VIDEO),
        new Attachment(4, '4.pdf', MIME_TYPE_FILES),
      ];

      const stats = computeStats([active, archived, trashed, empty], attachments, 2, NOW, counter);

      eq(stats.notesActive, 2, '活跃笔记：正文为空但没归档也没进回收站的也算');
      eq(stats.notesArchived, 1, '归档笔记');
      eq(stats.notesTrashed, 1, '回收站优先于归档');
      eq(stats.notesTotal, 4, '笔记总数含回收站');
      eq(stats.reminders, 1, '提醒时间已过的');
      eq(stats.remindersFuture, 1, '提醒时间还没到的');
      eq(stats.checklists, 1, '清单笔记');
      eq(stats.locked, 1, '锁定笔记');
      eq(stats.categories, 2, '分类数');
      eq(stats.tags, 1, '标签数');
      eq(stats.locations, 1, '经度为 0 的不算带位置');
      eq(stats.words, 6, '字数合计：3 + 1 + 2 + 0');
      eq(stats.wordsMax, 3, '字数最大值');
      eq(stats.wordsAvg, 1, '字数平均值向下取整：6 / 4');
      eq(stats.chars, 9, '字符数合计：3 + 1 + 5 + 0（空格不算）');
      eq(stats.charsMax, 5, '字符数最大值');
      eq(stats.charsAvg, 2, '字符数平均值向下取整：9 / 4');
      eq(stats.attachments, 3, '附件总数');
      eq(stats.videos, 2, '视频数');
      eq(stats.files, 1, '文件数');
      eq(stats.images, 0, '图片数：笔记的附件不在附件列表里时不计');
    });

    it('statsIncludeTrashedNotes', 0, () => {
      // spec `note-editing`“统计包含回收站”
      const notes: Note[] = [note('a', 'a'), note('b', 'b')];
      for (let i = 0; i < 3; i++) {
        const trashed = note(`t${i}`, '');
        trashed.trashed = true;
        notes.push(trashed);
      }

      const stats = computeStats(notes, [], 0, NOW, counter);

      eq(stats.notesTotal, 5, '笔记总数包含回收站里的 3 条');
      eq(stats.notesTrashed, 3, '回收站里的笔记数');
      eq(stats.notesActive, 2, '活跃笔记数');
    });

    it('statsIgnoreInvalidAndZeroAlarms', 0, () => {
      const notes: Note[] = [];
      for (const alarm of ['abc', '0', '', '99999999999999999999']) {
        const created = note('a', '');
        created.alarm = alarm;
        notes.push(created);
      }
      const noAlarm = note('a', '');
      notes.push(noAlarm);

      const stats = computeStats(notes, [], 0, NOW, counter);

      eq(stats.reminders + stats.remindersFuture, 0, '格式不对或为 0 的提醒时间不算提醒');
    });

    it('emptyStatsAreAllZero', 0, () => {
      const stats = computeStats([], [], 0, NOW, counter);
      eq(stats.notesTotal, 0, '没有笔记');
      eq(stats.wordsAvg, 0, '没有笔记时平均值是 0，不出现除零');
      eq(stats.charsAvg, 0, '字符数平均值');
      eqList(
        [stats.words, stats.chars, stats.tags, stats.attachments, stats.reminders, stats.locked].map((value) => String(value)),
        ['0', '0', '0', '0', '0', '0'], '各项合计');
    });

    it('averageUsesTheNoteCountRoundedDown', 0, () => {
      // 3 条笔记共 7 个词：7 / 3 = 2.33 → 2
      const notes = [note('one two three', ''), note('four', ''), note('five six seven', '')];
      const stats = computeStats(notes, [], 0, NOW, counter);
      eq(stats.words, 7, '字数合计');
      eq(stats.wordsAvg, 2, '平均值向下取整');
      eq(stats.wordsMax, 3, '最大值');
    });
  });
}

function note(title: string, content: string): Note {
  const created = new Note();
  created.creation = 42;
  created.title = title;
  created.content = content;
  return created;
}
