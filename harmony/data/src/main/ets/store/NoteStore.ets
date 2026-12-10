import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { Attachment, Category, Note } from 'domain';
import { CREATE_STATEMENTS, DATABASE_NAME, DATABASE_VERSION, upgradeStatements } from './Schema';
import { AttachmentRow, CategoryRow, NoteRow } from './Rows';
import {
  NoteSection,
  SortColumn,
  SqlQuery,
  allAttachmentsQuery,
  attachmentsQuery,
  categoriesQuery,
  listNotesQuery,
  noteByIdQuery,
  notesWithLocationQuery,
  scheduledRemindersQuery,
  searchQuery,
  tagQuery,
  uncompletedChecklistQuery,
} from './Queries';
import { WidgetConfig } from './WidgetConfig';
import { CLEAR_TAGS_SQL, INSERT_TAG_SQL, LIST_TAGS_SQL, tagsToRegister } from './TagRegistry';

/**
 * 关系型数据库的读写。SQL 文本全部来自 `Schema.ets` 与 `Queries.ets`（纯逻辑，已单测），
 * 这里只负责执行、绑定参数与转换结果。
 *
 * 需要系统能力，本地单测无法加载，因此只能在设备上验证。
 */

let store: relationalStore.RdbStore | null = null;

function requireStore(): relationalStore.RdbStore {
  if (store === null) {
    throw new Error('数据库尚未初始化');
  }
  return store;
}

/** 打开数据库、建表，并在版本变化时执行升级语句。 */
export async function initializeDatabase(context: common.Context): Promise<void> {
  const config: relationalStore.StoreConfig = {
    name: DATABASE_NAME,
    securityLevel: relationalStore.SecurityLevel.S1,
  };
  const opened = await relationalStore.getRdbStore(context, config);
  for (const statement of CREATE_STATEMENTS) {
    await opened.executeSql(statement);
  }
  const installedVersion = opened.version;
  if (installedVersion < DATABASE_VERSION) {
    for (const statement of upgradeStatements(installedVersion)) {
      await opened.executeSql(statement);
    }
    opened.version = DATABASE_VERSION;
  }
  store = opened;
}

/** 关闭数据库（退出应用或测试结束时）。 */
export async function closeDatabase(): Promise<void> {
  if (store !== null) {
    await store.close();
    store = null;
  }
}

function stringAt(resultSet: relationalStore.ResultSet, name: string): string {
  const index = resultSet.getColumnIndex(name);
  return resultSet.isColumnNull(index) ? '' : resultSet.getString(index);
}

function numberAt(resultSet: relationalStore.ResultSet, name: string): number {
  const index = resultSet.getColumnIndex(name);
  return resultSet.isColumnNull(index) ? 0 : resultSet.getDouble(index);
}

function longAt(resultSet: relationalStore.ResultSet, name: string): number {
  const index = resultSet.getColumnIndex(name);
  return resultSet.isColumnNull(index) ? 0 : resultSet.getLong(index);
}

function optionalStringAt(resultSet: relationalStore.ResultSet, name: string): string | null {
  const index = resultSet.getColumnIndex(name);
  return resultSet.isColumnNull(index) ? null : resultSet.getString(index);
}

function optionalDoubleAt(resultSet: relationalStore.ResultSet, name: string): number | null {
  const index = resultSet.getColumnIndex(name);
  return resultSet.isColumnNull(index) ? null : resultSet.getDouble(index);
}

function optionalLongAt(resultSet: relationalStore.ResultSet, name: string): number | null {
  const index = resultSet.getColumnIndex(name);
  return resultSet.isColumnNull(index) ? null : resultSet.getLong(index);
}

function booleanAt(resultSet: relationalStore.ResultSet, name: string): boolean {
  return longAt(resultSet, name) === 1;
}

/** 从结果集当前行读出笔记（含分类的三列，不含附件）。 */
function readNote(resultSet: relationalStore.ResultSet): Note {
  const row = new NoteRow();
  row.creation = longAt(resultSet, 'creation');
  row.lastModification = longAt(resultSet, 'last_modification');
  row.title = stringAt(resultSet, 'title');
  row.content = stringAt(resultSet, 'content');
  row.archived = booleanAt(resultSet, 'archived');
  row.trashed = booleanAt(resultSet, 'trashed');
  row.alarm = optionalStringAt(resultSet, 'alarm');
  row.reminderFired = booleanAt(resultSet, 'reminder_fired');
  row.recurrenceRule = optionalStringAt(resultSet, 'recurrence_rule');
  row.latitude = optionalDoubleAt(resultSet, 'latitude');
  row.longitude = optionalDoubleAt(resultSet, 'longitude');
  row.address = optionalStringAt(resultSet, 'address');
  row.locked = booleanAt(resultSet, 'locked');
  row.checklist = booleanAt(resultSet, 'checklist');
  row.pinned = booleanAt(resultSet, 'pinned');
  row.dirty = booleanAt(resultSet, 'dirty');
  row.categoryId = optionalLongAt(resultSet, 'category_id');
  row.categoryName = optionalStringAt(resultSet, 'name');
  row.categoryDescription = optionalStringAt(resultSet, 'description');
  row.categoryColor = optionalStringAt(resultSet, 'color');
  return row.toNote();
}

function readAttachment(resultSet: relationalStore.ResultSet): Attachment {
  const row = new AttachmentRow();
  row.attachmentId = longAt(resultSet, 'attachment_id');
  row.noteId = longAt(resultSet, 'note_id');
  row.uri = stringAt(resultSet, 'uri');
  row.name = optionalStringAt(resultSet, 'name');
  row.size = longAt(resultSet, 'size');
  row.length = longAt(resultSet, 'length');
  row.mimeType = stringAt(resultSet, 'mime_type');
  return row.toAttachment();
}

/** 执行一次查询并读出全部笔记，同时补齐各自的附件。 */
async function queryNotes(query: SqlQuery): Promise<Note[]> {
  const resultSet = await requireStore().querySql(query.sql, query.args);
  const notes: Note[] = [];
  try {
    while (resultSet.goToNextRow()) {
      const note = readNote(resultSet);
      note.attachments = await attachmentsOf(note.creation ?? 0);
      notes.push(note);
    }
  } finally {
    resultSet.close();
  }
  return notes;
}

/** 列表页的一次查询。 */
export function listNotes(section: NoteSection, sortColumn: SortColumn, categoryId: number,
  filterPastReminders: boolean, now: number, filterArchivedInCategories: boolean = false): Promise<Note[]> {
  return queryNotes(listNotesQuery(section, sortColumn, categoryId, filterPastReminders, now,
    filterArchivedInCategories));
}

/** 关键字搜索。 */
export function searchNotes(section: NoteSection, pattern: string, categoryId: number,
  sortColumn: SortColumn): Promise<Note[]> {
  return queryNotes(searchQuery(section, pattern, categoryId, sortColumn));
}

/** 按标签查询。 */
export function notesByTag(tag: string, inTrash: boolean, sortColumn: SortColumn): Promise<Note[]> {
  return queryNotes(tagQuery(tag, inTrash, sortColumn));
}

/** 含有未完成清单项的笔记。 */
export function notesWithUncompletedChecklist(inTrash: boolean, sortColumn: SortColumn): Promise<Note[]> {
  return queryNotes(uncompletedChecklistQuery(inTrash, sortColumn));
}

/** 带位置的笔记。 */
export function notesWithLocation(sortColumn: SortColumn): Promise<Note[]> {
  return queryNotes(notesWithLocationQuery(sortColumn));
}

/** 需要重新登记提醒的笔记。 */
export function notesWithReminders(): Promise<Note[]> {
  return queryNotes(scheduledRemindersQuery());
}

/** 单条笔记；不存在时返回 null。 */
export async function noteById(creation: number): Promise<Note | null> {
  const notes = await queryNotes(noteByIdQuery(creation));
  return notes.length === 0 ? null : notes[0];
}

/** 一条笔记的附件。 */
export async function attachmentsOf(noteId: number): Promise<Attachment[]> {
  const query = attachmentsQuery(noteId);
  const resultSet = await requireStore().querySql(query.sql, query.args);
  const attachments: Attachment[] = [];
  try {
    while (resultSet.goToNextRow()) {
      attachments.push(readAttachment(resultSet));
    }
  } finally {
    resultSet.close();
  }
  return attachments;
}

/** 全部附件，用于统计与备份。 */
export async function allAttachments(): Promise<Attachment[]> {
  const query = allAttachmentsQuery();
  const resultSet = await requireStore().querySql(query.sql);
  const attachments: Attachment[] = [];
  try {
    while (resultSet.goToNextRow()) {
      attachments.push(readAttachment(resultSet));
    }
  } finally {
    resultSet.close();
  }
  return attachments;
}

/** 保存一次的结果：这次从数据库里删掉的附件文件名，调用方据此删除文件。 */
export class SaveOutcome {
  /** 被删除的附件的文件名。 */
  removedFiles: string[] = [];
}

function noteValues(row: NoteRow): relationalStore.ValuesBucket {
  const values: relationalStore.ValuesBucket = {};
  values['creation'] = row.creation;
  values['last_modification'] = row.lastModification;
  values['title'] = row.title;
  values['content'] = row.content;
  values['archived'] = row.archived ? 1 : 0;
  values['trashed'] = row.trashed ? 1 : 0;
  values['alarm'] = row.alarm;
  values['reminder_fired'] = row.reminderFired ? 1 : 0;
  values['recurrence_rule'] = row.recurrenceRule;
  values['latitude'] = row.latitude;
  values['longitude'] = row.longitude;
  values['address'] = row.address;
  values['category_id'] = row.categoryId;
  values['locked'] = row.locked ? 1 : 0;
  values['checklist'] = row.checklist ? 1 : 0;
  values['pinned'] = row.pinned ? 1 : 0;
  values['dirty'] = row.dirty ? 1 : 0;
  return values;
}

function attachmentValues(row: AttachmentRow): relationalStore.ValuesBucket {
  const values: relationalStore.ValuesBucket = {};
  values['attachment_id'] = row.attachmentId;
  values['note_id'] = row.noteId;
  values['uri'] = row.uri;
  values['name'] = row.name;
  values['size'] = row.size;
  values['length'] = row.length;
  values['mime_type'] = row.mimeType;
  return values;
}

/**
 * 在一个事务里保存一条笔记：写笔记行、写入附件、删除已从列表里移除的附件。
 * 事务提交后由调用方删除 `removedFiles` 对应的文件（D3：提交后再做清理与通知）。
 */
export async function saveNote(note: Note, dirty: boolean): Promise<SaveOutcome> {
  const rdb = requireStore();
  const outcome = new SaveOutcome();
  const noteId = note.creation ?? 0;
  if (noteId === 0) {
    throw new Error('笔记还没有标识，不能保存');
  }
  rdb.beginTransaction();
  try {
    await rdb.insert('notes', noteValues(NoteRow.fromNote(note, dirty)), relationalStore.ConflictResolution.ON_CONFLICT_REPLACE);
    for (const attachment of note.attachments) {
      const attachmentId = attachment.id ?? noteId;
      attachment.id = attachmentId;
      await rdb.insert('attachments', attachmentValues(AttachmentRow.fromAttachment(attachment, noteId)),
        relationalStore.ConflictResolution.ON_CONFLICT_REPLACE);
    }
    const removed = note.removedAttachments();
    for (const attachment of removed) {
      if (attachment.id !== null) {
        await rdb.executeSql('DELETE FROM attachments WHERE attachment_id = ?', [attachment.id]);
      }
      outcome.removedFiles.push(attachment.uriPath);
    }
    note.backupAttachments();
    rdb.commit();
  } catch (error) {
    rdb.rollBack();
    const reason = error instanceof Error ? error.message : String(error);
    throw new Error(`保存笔记失败：${reason}`);
  }
  return outcome;
}

/** 删除一条笔记及其附件记录，返回要删除的附件文件名。 */
export async function deleteNote(creation: number): Promise<string[]> {
  const rdb = requireStore();
  const attachments = await attachmentsOf(creation);
  const files: string[] = [];
  for (const attachment of attachments) {
    files.push(attachment.uriPath);
  }
  await rdb.executeSql('DELETE FROM attachments WHERE note_id = ?', [creation]);
  await rdb.executeSql('DELETE FROM notes WHERE creation = ?', [creation]);
  return files;
}

/** 全部笔记，含回收站，用于统计与备份。 */
export async function allNotes(): Promise<Note[]> {
  return queryNotes(allNotesQuery());
}

/** 全部笔记的查询（不分区）。 */
export function allNotesQuery(): SqlQuery {
  const query = new SqlQuery();
  query.sql = 'SELECT n.creation,n.last_modification,n.title,n.content,n.archived,n.trashed,n.alarm,'
    + 'n.reminder_fired,n.recurrence_rule,n.latitude,n.longitude,n.address,n.locked,n.checklist,n.pinned,'
    + 'n.dirty,n.category_id,c.name,c.description,c.color FROM notes n'
    + ' LEFT JOIN categories c ON n.category_id = c.category_id';
  return query;
}

/** 全部分类，带笔记数量。 */
export async function categories(): Promise<Category[]> {
  const query = categoriesQuery();
  const resultSet = await requireStore().querySql(query.sql);
  const result: Category[] = [];
  try {
    while (resultSet.goToNextRow()) {
      const row = new CategoryRow();
      row.categoryId = longAt(resultSet, 'category_id');
      row.name = stringAt(resultSet, 'name');
      row.description = stringAt(resultSet, 'description');
      row.color = stringAt(resultSet, 'color');
      result.push(row.toCategory(resultSet.getLong(resultSet.getColumnIndex('note_count'))));
    }
  } finally {
    resultSet.close();
  }
  return result;
}

/** 新增或更新一个分类。 */
export async function saveCategory(category: Category): Promise<void> {
  const row = CategoryRow.fromCategory(category);
  if (row.categoryId === 0) {
    throw new Error('分类还没有标识');
  }
  const values: relationalStore.ValuesBucket = {};
  values['category_id'] = row.categoryId;
  values['name'] = row.name;
  values['description'] = row.description;
  values['color'] = row.color;
  await requireStore().insert('categories', values, relationalStore.ConflictResolution.ON_CONFLICT_REPLACE);
}

/** 删除一个分类；分类下的笔记变为未分类。 */
export async function deleteCategory(categoryId: number): Promise<void> {
  const rdb = requireStore();
  await rdb.executeSql('UPDATE notes SET category_id = NULL WHERE category_id = ?', [categoryId]);
  await rdb.executeSql('DELETE FROM categories WHERE category_id = ?', [categoryId]);
}

/** 某个分区里的笔记数量，用于侧边栏的计数。 */
export async function countNotes(section: NoteSection, categoryId: number): Promise<number> {
  const query = listNotesQuery(section, SortColumn.Title, categoryId, false, 0);
  const resultSet = await requireStore().querySql(`SELECT COUNT(*) AS total FROM (${query.sql})`);
  try {
    return resultSet.goToNextRow() ? resultSet.getLong(resultSet.getColumnIndex('total')) : 0;
  } finally {
    resultSet.close();
  }
}

/** 读一个卡片的配置；没有时返回 null。 */
export async function widgetConfig(widgetId: string): Promise<WidgetConfig | null> {
  const resultSet = await requireStore().querySql('SELECT config FROM widget_config WHERE widget_id = ?', [widgetId]);
  try {
    if (!resultSet.goToNextRow()) {
      return null;
    }
    const config = WidgetConfig.decode(resultSet.getString(resultSet.getColumnIndex('config')));
    if (config !== null) {
      config.widgetId = widgetId;
    }
    return config;
  } finally {
    resultSet.close();
  }
}

/** 写一个卡片的配置。 */
export async function saveWidgetConfig(config: WidgetConfig): Promise<void> {
  const values: relationalStore.ValuesBucket = {};
  values['widget_id'] = config.widgetId;
  values['config'] = config.encode();
  values['enabled'] = config.enabled ? 1 : 0;
  await requireStore().insert('widget_config', values, relationalStore.ConflictResolution.ON_CONFLICT_REPLACE);
}

/** 删除一个卡片的配置。 */
export async function deleteWidgetConfig(widgetId: string): Promise<void> {
  await requireStore().executeSql('DELETE FROM widget_config WHERE widget_id = ?', [widgetId]);
}

/** 全部已注册标签，按注册顺序（首个引用出现的顺序）；没有时返回空数组。 */
export async function listTags(): Promise<string[]> {
  const resultSet = await requireStore().querySql(LIST_TAGS_SQL);
  const tags: string[] = [];
  try {
    while (resultSet.goToNextRow()) {
      tags.push(resultSet.getString(resultSet.getColumnIndex('text')));
    }
  } finally {
    resultSet.close();
  }
  return tags;
}

/**
 * 注册标签（任务 2.2、2.3）：去重后逐个写入，已存在的忽略。
 * 移除笔记里的标签不会删除注册表条目，只有 clearAllData 才清空。
 */
export async function registerTags(tags: string[]): Promise<void> {
  const toRegister = tagsToRegister(tags);
  if (toRegister.length === 0) {
    return;
  }
  const rdb = requireStore();
  rdb.beginTransaction();
  try {
    for (const tag of toRegister) {
      await rdb.executeSql(INSERT_TAG_SQL, [tag]);
    }
    rdb.commit();
  } catch (error) {
    rdb.rollBack();
    const reason = error instanceof Error ? error.message : String(error);
    throw new Error(`注册标签失败：${reason}`);
  }
}

/** 清空标签注册表。 */
export async function clearTags(): Promise<void> {
  await requireStore().executeSql(CLEAR_TAGS_SQL);
}

/** 清空全部数据（任务 12.5）：删除笔记、附件、分类、卡片配置与标签注册表的记录。 */
export async function clearAllData(): Promise<void> {
  const rdb = requireStore();
  rdb.beginTransaction();
  try {
    await rdb.executeSql('DELETE FROM attachments');
    await rdb.executeSql('DELETE FROM notes');
    await rdb.executeSql('DELETE FROM categories');
    await rdb.executeSql('DELETE FROM widget_config');
    await rdb.executeSql(CLEAR_TAGS_SQL);
    rdb.commit();
  } catch (error) {
    rdb.rollBack();
    const reason = error instanceof Error ? error.message : String(error);
    throw new Error(`清空数据失败：${reason}`);
  }
}
