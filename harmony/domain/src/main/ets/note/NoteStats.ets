import { Attachment, MIME_TYPE_AUDIO, MIME_TYPE_FILES, MIME_TYPE_IMAGE, MIME_TYPE_SKETCH, MIME_TYPE_VIDEO } from './Attachment';
import { WordCounter } from '../count/WordCounter';
import { countCheckedItems, countUncheckedItems } from './ChecklistCodec';
import { Note } from './Note';
import { parseAlarm } from '../time/DateRules';
import { retrieveTags } from '../tag/Tags';

/** 一条笔记的统计信息（安卓版 StatsSingleNote）。 */
export class NoteInfo {
  tags: number = 0;
  words: number = 0;
  chars: number = 0;
  /** 附件总数；在整体统计里是全部附件的数量。 */
  attachments: number = 0;
  images: number = 0;
  videos: number = 0;
  audioRecordings: number = 0;
  sketches: number = 0;
  files: number = 0;
  categoryName: string | null = null;
  /** 清单项总数；只在单条笔记的统计里有意义。 */
  checklistItems: number = 0;
  /** 已勾选的清单项数；只在单条笔记的统计里有意义。 */
  checklistCompletedItems: number = 0;
}

/** 全部笔记的统计信息（安卓版 Stats）。文字、标签与附件各项是所有笔记的合计。 */
export class Stats extends NoteInfo {
  notesActive: number = 0;
  notesArchived: number = 0;
  notesTrashed: number = 0;
  /** 提醒时间已过的提醒数。 */
  reminders: number = 0;
  /** 提醒时间还没到的提醒数。 */
  remindersFuture: number = 0;
  /** 清单笔记的数量。 */
  checklists: number = 0;
  /** 锁定的笔记数。 */
  locked: number = 0;
  categories: number = 0;
  /** 带位置的笔记数。 */
  locations: number = 0;
  wordsMax: number = 0;
  /** 平均每条笔记的字数，向下取整。 */
  wordsAvg: number = 0;
  charsMax: number = 0;
  /** 平均每条笔记的字符数，向下取整。 */
  charsAvg: number = 0;

  get notesTotal(): number {
    return this.notesActive + this.notesArchived + this.notesTrashed;
  }
}

function addAttachmentCounts(attachments: Attachment[], info: NoteInfo): void {
  for (const attachment of attachments) {
    if (attachment.mimeType === MIME_TYPE_IMAGE) {
      info.images++;
    } else if (attachment.mimeType === MIME_TYPE_VIDEO) {
      info.videos++;
    } else if (attachment.mimeType === MIME_TYPE_AUDIO) {
      info.audioRecordings++;
    } else if (attachment.mimeType === MIME_TYPE_SKETCH) {
      info.sketches++;
    } else if (attachment.mimeType === MIME_TYPE_FILES) {
      info.files++;
    }
    info.attachments++;
  }
}

/**
 * 一条笔记的统计信息（安卓版 NotesHelper.getNoteInfo）。
 * 清单笔记的清单项数按正文里的勾选标记计数，所以没有以标记开头的行不计入。
 */
export function getNoteInfo(note: Note, counter: WordCounter): NoteInfo {
  const info = new NoteInfo();
  if (note.checklist) {
    info.checklistCompletedItems = countCheckedItems(note.content);
    info.checklistItems = info.checklistCompletedItems + countUncheckedItems(note.content);
  }
  info.tags = retrieveTags(note).size;
  info.words = counter.countWords(note);
  info.chars = counter.countChars(note);
  addAttachmentCounts(note.attachments, info);
  if (note.category !== null) {
    info.categoryName = note.category.name;
  }
  return info;
}

/**
 * 信息页“已完成清单项”一栏的文字：“已勾选数 (百分比)”（安卓版 getChecklistCompletionState）。
 * 百分比按单精度计算后四舍五入，与安卓版一致。
 */
export function checklistCompletionLabel(info: NoteInfo): string {
  const ratio = Math.fround(info.checklistCompletedItems / info.checklistItems);
  // 没有清单项时按 0% 显示
  const percentage = info.checklistItems > 0 ? Math.round(Math.fround(ratio * 100)) : 0;
  return `${info.checklistCompletedItems} (${percentage}%)`;
}

/**
 * 全部笔记的统计信息（安卓版 DbHelper.getStats）。
 *
 * - 每条笔记只计入回收站、归档、活跃中的一类，回收站优先
 * - 提醒时间大于 0 才算提醒，再按是否晚于 now 分成“还没到”与“已过”
 * - 位置只看经度：有值且不为 0
 * - 平均值是合计除以笔记数，向下取整；没有笔记时为 0
 *
 * @param notes          全部笔记，含回收站里的
 * @param attachments    全部附件
 * @param categoryCount  分类数
 * @param now            “现在”的时间戳，用来区分提醒是否已过
 * @param counter        字数与字符数的统计规则
 */
export function computeStats(notes: Note[], attachments: Attachment[], categoryCount: number, now: number,
  counter: WordCounter): Stats {
  const stats = new Stats();
  stats.categories = categoryCount;
  let totalWords = 0;
  let totalChars = 0;
  for (const note of notes) {
    if (note.trashed) {
      stats.notesTrashed++;
    } else if (note.archived) {
      stats.notesArchived++;
    } else {
      stats.notesActive++;
    }
    const alarm = parseAlarm(note.alarm);
    if (alarm > 0) {
      if (alarm > now) {
        stats.remindersFuture++;
      } else {
        stats.reminders++;
      }
    }
    if (note.checklist) {
      stats.checklists++;
    }
    if (note.locked) {
      stats.locked++;
    }
    stats.tags += retrieveTags(note).size;
    if (note.longitude !== null && note.longitude !== 0) {
      stats.locations++;
    }
    const words = counter.countWords(note);
    const chars = counter.countChars(note);
    if (words > stats.wordsMax) {
      stats.wordsMax = words;
    }
    if (chars > stats.charsMax) {
      stats.charsMax = chars;
    }
    totalWords += words;
    totalChars += chars;
  }
  stats.words = totalWords;
  stats.chars = totalChars;
  const divisor = notes.length > 0 ? notes.length : 1;
  stats.wordsAvg = Math.trunc(totalWords / divisor);
  stats.charsAvg = Math.trunc(totalChars / divisor);
  addAttachmentCounts(attachments, stats);
  return stats;
}
