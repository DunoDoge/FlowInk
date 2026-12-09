/**
 * 列表查询用的 SQL 片段。只拼字符串，不执行，因此可以在主机上单测。
 *
 * 查询条件照搬安卓版 `DbHelper` 的各段 WHERE：同一个分区（笔记、归档、回收站、提醒、
 * 未分类、分类）看到哪些笔记、按什么排序，都与安卓版一致。
 * 取值一律用 `?` 占位，由执行方绑定参数。
 */

/** 列表的分区。 */
export enum NoteSection {
  Notes = 0,
  Archive = 1,
  Trash = 2,
  Reminders = 3,
  Uncategorized = 4,
  Category = 5,
}

/** 排序依据，对应设置里的“排序方式”。 */
export enum SortColumn {
  Title = 0,
  LastModification = 1,
  Creation = 2,
  Reminder = 3,
}

/** 一段查询：SQL 文本与按顺序绑定的参数。 */
export class SqlQuery {
  sql: string = '';
  args: string[] = [];
}

const NOTE_COLUMNS: string = 'creation,last_modification,title,content,archived,trashed,alarm,'
  + 'reminder_fired,recurrence_rule,latitude,longitude,address,locked,checklist,pinned,dirty,category_id';

/** 与安卓版一样把分类的三列一起查出，避免每条笔记再查一次分类。 */
const NOTE_SELECT: string = `SELECT n.${NOTE_COLUMNS.replace(/,/g, ',n.')}`
  + ',c.name,c.description,c.color FROM notes n LEFT JOIN categories c ON n.category_id = c.category_id';

/** 分区条件。值都写死在语句里（分区与分类标识由调用方决定，不是用户输入）。 */
function sectionCondition(section: NoteSection, categoryId: number): string {
  switch (section) {
    case NoteSection.Archive:
      return 'n.archived = 1 AND n.trashed IS NOT 1';
    case NoteSection.Trash:
      return 'n.trashed = 1';
    case NoteSection.Reminders:
      return 'n.archived IS NOT 1 AND n.trashed IS NOT 1';
    case NoteSection.Uncategorized:
      return '(n.category_id IS NULL OR n.category_id = 0) AND n.trashed IS NOT 1';
    case NoteSection.Category:
      return `n.category_id = ${categoryId} AND n.trashed IS NOT 1`;
    default:
      return 'n.archived IS NOT 1 AND n.trashed IS NOT 1';
  }
}

/** 提醒分区里是否只看还没到的提醒；安卓版的设置项默认不过滤。 */
function remindersCondition(section: NoteSection, filterPastReminders: boolean, now: number): string {
  if (section !== NoteSection.Reminders) {
    return '';
  }
  return filterPastReminders ? ` AND n.alarm >= ${now}` : ' AND n.alarm IS NOT NULL';
}

/** 排序：标题（标题拼正文）、修改时间、创建时间、提醒时间；提醒分区强制按提醒时间。 */
function orderBy(section: NoteSection, sortColumn: SortColumn): string {
  const column = section === NoteSection.Reminders ? SortColumn.Reminder : sortColumn;
  switch (column) {
    case SortColumn.Creation:
      return 'ORDER BY n.creation DESC';
    case SortColumn.LastModification:
      return 'ORDER BY n.last_modification DESC';
    case SortColumn.Reminder:
      // 没有提醒的排在最后
      return 'ORDER BY IFNULL(n.alarm, 0) ASC';
    default:
      return "ORDER BY (n.title||n.content) COLLATE NOCASE ASC";
  }
}

/**
 * 列表页的一次查询。
 * @param section             当前分区
 * @param sortColumn          排序方式
 * @param categoryId          分类分区里的分类标识，其他分区忽略
 * @param filterPastReminders 提醒分区里是否只看还没到的提醒
 * @param now                 当前时间，用于上面的过滤
 * @param filterArchivedInCategories 分类分区是否隐藏已归档笔记（安卓版按分类各存一份设置）
 */
export function listNotesQuery(section: NoteSection, sortColumn: SortColumn, categoryId: number,
  filterPastReminders: boolean, now: number, filterArchivedInCategories: boolean = false): SqlQuery {
  const query = new SqlQuery();
  const archivedFilter = section === NoteSection.Category && filterArchivedInCategories
    ? ' AND n.archived IS NOT 1' : '';
  query.sql = `${NOTE_SELECT} WHERE ${sectionCondition(section, categoryId)}${archivedFilter}`
    + `${remindersCondition(section, filterPastReminders, now)} ${orderBy(section, sortColumn)}`;
  return query;
}

/** 转义 LIKE 里的特殊字符，与安卓版一样用反斜杠作转义符。 */
export function escapeLike(pattern: string): string {
  return pattern.replace(/[\\%_]/g, '\\$&');
}

/**
 * 关键字搜索。锁定的笔记只匹配标题（正文是密文），未锁定的标题与正文都匹配。
 * 分区与分类条件与列表页一致。
 */
export function searchQuery(section: NoteSection, pattern: string, categoryId: number, sortColumn: SortColumn): SqlQuery {
  const query = new SqlQuery();
  const like = escapeLike(pattern);
  query.args = [`%${like}%`, `%${like}%`, `%${like}%`];
  query.sql = `${NOTE_SELECT} WHERE ${sectionCondition(section, categoryId)}`
    + " AND ((n.locked IS NOT 1 AND (n.title LIKE ? ESCAPE '\\' OR n.content LIKE ? ESCAPE '\\'))"
    + " OR (n.locked = 1 AND n.title LIKE ? ESCAPE '\\'))"
    + ` ${orderBy(section, sortColumn)}`;
  return query;
}

/** 按标签查询：标签出现在标题或正文里；锁定的笔记只看标题；回收站的笔记只在回收站里出现。 */
export function tagQuery(tag: string, inTrash: boolean, sortColumn: SortColumn): SqlQuery {
  const query = new SqlQuery();
  const like = `%${escapeLike(tag)}%`;
  query.args = [like, like, like];
  query.sql = `${NOTE_SELECT} WHERE ((n.locked IS NOT 1 AND (n.content LIKE ? ESCAPE '\\' OR n.title LIKE ? ESCAPE '\\'))`
    + " OR (n.locked = 1 AND n.title LIKE ? ESCAPE '\\'))"
    + ` AND n.trashed IS ${inTrash ? '1' : 'NOT 1'} ${orderBy(NoteSection.Notes, sortColumn)}`;
  return query;
}

/** 含有未完成清单项的笔记。 */
export function uncompletedChecklistQuery(inTrash: boolean, sortColumn: SortColumn): SqlQuery {
  const query = new SqlQuery();
  query.sql = `${NOTE_SELECT} WHERE n.checklist = 1 AND n.content LIKE '%[ ] %'`
    + ` AND n.trashed IS ${inTrash ? '1' : 'NOT 1'} ${orderBy(NoteSection.Notes, sortColumn)}`;
  return query;
}

/** 带位置的笔记。 */
export function notesWithLocationQuery(sortColumn: SortColumn): SqlQuery {
  const query = new SqlQuery();
  query.sql = `${NOTE_SELECT} WHERE n.longitude IS NOT NULL AND n.longitude != 0 ${orderBy(NoteSection.Notes, sortColumn)}`;
  return query;
}

/** 需要（重新）登记提醒的笔记：有提醒、未归档、不在回收站。 */
export function scheduledRemindersQuery(): SqlQuery {
  const query = new SqlQuery();
  query.sql = `${NOTE_SELECT} WHERE n.alarm IS NOT NULL AND n.archived IS NOT 1 AND n.trashed IS NOT 1`;
  return query;
}

/** 一条笔记的全部附件。 */
export function attachmentsQuery(noteId: number): SqlQuery {
  const query = new SqlQuery();
  query.args = [String(noteId)];
  query.sql = 'SELECT attachment_id,note_id,uri,name,size,length,mime_type FROM attachments'
    + ' WHERE note_id = ? ORDER BY attachment_id ASC';
  return query;
}

/** 全部附件，用于统计。 */
export function allAttachmentsQuery(): SqlQuery {
  const query = new SqlQuery();
  query.sql = 'SELECT attachment_id,note_id,uri,name,size,length,mime_type FROM attachments';
  return query;
}

/** 全部分类，带各自的笔记数量（不含回收站）。 */
export function categoriesQuery(): SqlQuery {
  const query = new SqlQuery();
  query.sql = 'SELECT c.category_id,c.name,c.description,c.color,'
    + '(SELECT COUNT(*) FROM notes n WHERE n.category_id = c.category_id AND n.trashed IS NOT 1) AS note_count'
    + ' FROM categories c ORDER BY IFNULL(NULLIF(c.name, \'\'),\'zzzzzzzz\') COLLATE NOCASE';
  return query;
}

/** 单条笔记。 */
export function noteByIdQuery(creation: number): SqlQuery {
  const query = new SqlQuery();
  query.args = [String(creation)];
  query.sql = `${NOTE_SELECT} WHERE n.creation = ?`;
  return query;
}
