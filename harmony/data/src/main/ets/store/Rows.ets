import { Attachment, Category, Note } from 'domain';

/**
 * 数据库一行与领域对象之间的转换。只处理值，不碰数据库本身，因此可以在主机上单测。
 * 列名与 `Schema.ets` 一致；分类的三列来自与 categories 表的连接（与安卓版一样一次查出）。
 */
export class NoteRow {
  creation: number = 0;
  lastModification: number = 0;
  title: string = '';
  content: string = '';
  archived: boolean = false;
  trashed: boolean = false;
  alarm: string | null = null;
  reminderFired: boolean = false;
  recurrenceRule: string | null = null;
  latitude: number | null = null;
  longitude: number | null = null;
  address: string | null = null;
  categoryId: number | null = null;
  categoryName: string | null = null;
  categoryDescription: string | null = null;
  categoryColor: string | null = null;
  locked: boolean = false;
  checklist: boolean = false;
  pinned: boolean = false;
  /** 本地有尚未同步的修改。 */
  dirty: boolean = false;

  /** 由一条笔记生成一行。附件的增删由附件表单独处理。 */
  static fromNote(note: Note, dirty: boolean): NoteRow {
    const row = new NoteRow();
    row.creation = note.creation ?? 0;
    row.lastModification = note.lastModification ?? 0;
    row.title = note.title;
    row.content = note.content;
    row.archived = note.archived;
    row.trashed = note.trashed;
    row.alarm = note.alarm;
    row.reminderFired = note.reminderFired;
    row.recurrenceRule = note.recurrenceRule;
    row.latitude = note.latitude;
    row.longitude = note.longitude;
    row.address = note.address;
    row.categoryId = note.category === null ? null : note.category.id;
    row.locked = note.locked;
    row.checklist = note.checklist;
    row.pinned = note.pinned;
    row.dirty = dirty;
    return row;
  }

  /** 由一行生成笔记。附件由调用方补齐。 */
  toNote(): Note {
    const note = new Note();
    note.creation = this.creation;
    note.lastModification = this.lastModification;
    note.title = this.title;
    note.content = this.content;
    note.archived = this.archived;
    note.trashed = this.trashed;
    note.alarm = this.alarm;
    note.reminderFired = this.reminderFired;
    note.recurrenceRule = this.recurrenceRule;
    note.latitude = this.latitude;
    note.longitude = this.longitude;
    note.address = this.address;
    note.locked = this.locked;
    note.checklist = this.checklist;
    note.pinned = this.pinned;
    if (this.categoryId !== null) {
      const category = new Category(this.categoryId, this.categoryName ?? '',
        this.categoryDescription ?? '', this.categoryColor ?? '');
      note.category = category;
    }
    return note;
  }
}

/** 附件表的一行。 */
export class AttachmentRow {
  attachmentId: number = 0;
  noteId: number = 0;
  /** 附件目录内的文件名。 */
  uri: string = '';
  name: string | null = null;
  size: number = 0;
  length: number = 0;
  mimeType: string = '';

  static fromAttachment(attachment: Attachment, noteId: number): AttachmentRow {
    const row = new AttachmentRow();
    row.attachmentId = attachment.id ?? 0;
    row.noteId = noteId;
    row.uri = attachment.uriPath;
    row.name = attachment.name;
    row.size = attachment.size;
    row.length = attachment.length;
    row.mimeType = attachment.mimeType;
    return row;
  }

  toAttachment(): Attachment {
    const attachment = new Attachment(this.attachmentId, this.uri, this.mimeType);
    attachment.noteId = this.noteId;
    attachment.name = this.name;
    attachment.size = this.size;
    attachment.length = this.length;
    return attachment;
  }
}

/** 分类表的一行。 */
export class CategoryRow {
  categoryId: number = 0;
  name: string = '';
  description: string = '';
  color: string = '';

  static fromCategory(category: Category): CategoryRow {
    const row = new CategoryRow();
    row.categoryId = category.id ?? 0;
    row.name = category.name;
    row.description = category.description;
    row.color = category.color;
    return row;
  }

  toCategory(count: number): Category {
    const category = new Category(this.categoryId, this.name, this.description, this.color);
    category.count = count;
    return category;
  }
}
