import { Attachment } from './Attachment';
import { Note } from './Note';

/** 合并笔记时写在不同笔记正文之间的分隔线。 */
export const MERGED_NOTES_SEPARATOR: string = '----------------------';

function nonEmpty(text: string | null): boolean {
  return text !== null && text.length > 0;
}

/**
 * 把一条笔记的内容追加到合并后的正文上。第一条笔记不带标题，后面的每条笔记先写自己的标题。
 * 返回追加后的正文。
 */
export function appendNoteContent(note: Note, content: string, includeTitle: boolean): string {
  let result = content;
  if (result.length > 0 && (nonEmpty(note.title) || nonEmpty(note.content))) {
    result += `\n\n${MERGED_NOTES_SEPARATOR}\n\n`;
  }
  if (includeTitle && nonEmpty(note.title)) {
    result += note.title;
  }
  if (nonEmpty(note.title) && nonEmpty(note.content)) {
    result += '\n\n';
  }
  if (nonEmpty(note.content)) {
    result += note.content;
  }
  return result;
}

/**
 * 把多条笔记合并成一条新笔记（安卓版 NotesHelper.mergeNotes）。
 * - 标题、归档状态与分类取第一条笔记
 * - 正文按列表顺序拼接，从第二条起带上各自的标题，正文之间用分隔线隔开
 * - 附件全部并入；保留原笔记时通过 duplicateAttachment 为每个附件建立副本（共用同一个文件）
 * - 只要有一条锁定，合并结果就是锁定的
 * - 提醒时间与重复规则取第一条带提醒的笔记；位置取第一条带位置的笔记
 */
export function mergeNotes(notes: Note[], keepOriginalNotes: boolean, duplicateAttachment: (attachment: Attachment) => Attachment): Note {
  const merged = new Note();
  merged.title = notes[0].title;
  merged.archived = notes[0].archived;
  merged.category = notes[0].category;
  let content = '';
  let includeTitle = false;
  for (const note of notes) {
    content = appendNoteContent(note, content, includeTitle);
    merged.locked = merged.locked || note.locked;
    if (nonEmpty(note.alarm) && merged.alarm === null) {
      merged.alarm = note.alarm;
      merged.recurrenceRule = note.recurrenceRule;
    }
    if (merged.latitude === null) {
      merged.latitude = note.latitude;
    }
    if (merged.longitude === null) {
      merged.longitude = note.longitude;
    }
    for (const attachment of note.attachments) {
      merged.addAttachment(keepOriginalNotes ? duplicateAttachment(attachment) : attachment);
    }
    includeTitle = true;
  }
  merged.content = content;
  return merged;
}

/** 两条笔记是否是同一条（标识相同）。任一条没有标识时不是。 */
export function haveSameId(note: Note, other: Note | null): boolean {
  return other !== null && other.creation !== null && other.creation === note.creation;
}
