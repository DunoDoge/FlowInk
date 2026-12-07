import { Attachment, containsAttachment } from './Attachment';
import { Category, sameCategory } from './Category';

/**
 * 笔记。字段含义与安卓版一致；可以取值为空的字段在安卓版是可空对象，这里用“类型 | null”表示。
 *
 * 两份附件列表的约定沿用安卓版：attachments 是当前的附件；attachmentsOld 在保存前被设为
 * 上一次已保存的附件，用来算出本次移除了哪些。
 */
export class Note {
  title: string = '';
  content: string = '';
  /** 标识，首次创建时刻的毫秒时间戳，共 13 位。尚未保存的新笔记为 null。 */
  creation: number | null = null;
  lastModification: number | null = null;
  archived: boolean = false;
  trashed: boolean = false;
  /** 提醒时间，毫秒时间戳的字符串形式；没有提醒时为 null。 */
  alarm: string | null = null;
  reminderFired: boolean = false;
  recurrenceRule: string | null = null;
  latitude: number | null = null;
  longitude: number | null = null;
  address: string | null = null;
  category: Category | null = null;
  locked: boolean = false;
  checklist: boolean = false;
  attachments: Attachment[] = [];
  attachmentsOld: Attachment[] = [];
  /** 本次使用过程中已经通过密码验证，只存在于内存里，不入库。 */
  passwordChecked: boolean = false;
  /**
   * 是否置顶到通知栏。这是鸿蒙版新增的字段：安卓版在重启后不恢复置顶，这里把它持久化。
   * 它决定笔记是否需要保存，但和分类、归档等状态一样不算内容变化，不更新修改时间。
   */
  pinned: boolean = false;

  /** 标识的字符串形式。 */
  get id(): string | null {
    return this.creation === null ? null : String(this.creation);
  }

  /** 复制一份。附件元素与分类对象按安卓版的做法共用引用，只有列表本身是新的。 */
  copy(copyOldAttachments: boolean = false): Note {
    const note = new Note();
    note.title = this.title;
    note.content = this.content;
    note.creation = this.creation;
    note.lastModification = this.lastModification;
    note.archived = this.archived;
    note.trashed = this.trashed;
    note.alarm = this.alarm;
    note.reminderFired = this.reminderFired;
    note.recurrenceRule = this.recurrenceRule;
    note.latitude = this.latitude;
    note.longitude = this.longitude;
    note.address = this.address;
    note.category = this.category;
    note.locked = this.locked;
    note.checklist = this.checklist;
    note.attachments = this.attachments.slice();
    note.attachmentsOld = copyOldAttachments ? this.attachmentsOld.slice() : [];
    note.passwordChecked = this.passwordChecked;
    note.pinned = this.pinned;
    return note;
  }

  /** 把除附件列表以外的全部字段从另一条笔记复制过来。 */
  assignFrom(other: Note): void {
    this.title = other.title;
    this.content = other.content;
    this.creation = other.creation;
    this.lastModification = other.lastModification;
    this.archived = other.archived;
    this.trashed = other.trashed;
    this.alarm = other.alarm;
    this.reminderFired = other.reminderFired;
    this.recurrenceRule = other.recurrenceRule;
    this.latitude = other.latitude;
    this.longitude = other.longitude;
    this.address = other.address;
    this.category = other.category;
    this.locked = other.locked;
    this.checklist = other.checklist;
    this.passwordChecked = other.passwordChecked;
    this.pinned = other.pinned;
  }

  /**
   * 两条笔记是否相同。与安卓版一致：比较标题、正文、创建与修改时间、归档、回收站、提醒时间、
   * 重复规则、经纬度、地址、锁定、分类、是否清单；不比较“提醒是否已触发”和附件。
   */
  sameAs(other: Note | null): boolean {
    return other !== null
      && this.title === other.title
      && this.content === other.content
      && this.creation === other.creation
      && this.lastModification === other.lastModification
      && this.archived === other.archived
      && this.trashed === other.trashed
      && this.alarm === other.alarm
      && this.recurrenceRule === other.recurrenceRule
      && this.latitude === other.latitude
      && this.longitude === other.longitude
      && this.address === other.address
      && this.locked === other.locked
      && sameCategory(this.category, other.category)
      && this.checklist === other.checklist;
  }

  /** 两条笔记的附件列表是否逐条相同（按标识比较，顺序也要一致）。 */
  sameAttachments(other: Note | null): boolean {
    if (other === null || this.attachments.length !== other.attachments.length) {
      return false;
    }
    return this.attachments.every((attachment, index) => attachment.sameAs(other.attachments[index]));
  }

  /** 与另一条笔记相比是否有变化。保存时用它判断是否需要写数据库。 */
  isChanged(other: Note | null): boolean {
    if (other === null) {
      return true;
    }
    return !this.sameAs(other) || this.pinned !== other.pinned || !this.sameAttachments(other);
  }

  /**
   * 是否是一条空笔记：标题、正文、附件都为空，而且从未被修改过（修改时间为空），
   * 也不带归档、回收站、提醒、位置、锁定、清单等任何状态。
   */
  isEmpty(): boolean {
    const empty = new Note();
    empty.creation = this.creation;
    empty.category = this.category;
    return !this.isChanged(empty);
  }

  addAttachment(attachment: Attachment): void {
    this.attachments.push(attachment);
  }

  removeAttachment(attachment: Attachment): void {
    this.attachments = this.attachments.filter((candidate) => !candidate.sameAs(attachment));
  }

  /** 记下当前已保存的附件，供保存时计算差量。 */
  backupAttachments(): void {
    this.attachmentsOld = this.attachments.slice();
  }

  /** 已保存的附件里，哪些已从当前列表中移除。 */
  removedAttachments(): Attachment[] {
    return this.attachmentsOld.filter((old) => !containsAttachment(this.attachments, old));
  }

  /** 已保存的附件里，哪些是当前列表中没有的。 */
  addedAttachments(): Attachment[] {
    return this.attachments.filter((attachment) => !containsAttachment(this.attachmentsOld, attachment));
  }
}
