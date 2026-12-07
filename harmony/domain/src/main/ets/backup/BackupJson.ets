import { Attachment } from '../note/Attachment';
import { Category } from '../note/Category';
import { Note } from '../note/Note';
import { JsonKind, JsonValue, jsonDouble, jsonString, parseJson } from './Json';

/**
 * 备份里单条笔记的 JSON，字段名与安卓版（Gson 序列化 Note）一致，
 * 两个版本导出的备份可以互相导入。读的时候按 Gson 的习惯宽容处理：
 * 数字与字符串可以互相顶替、布尔值接受 "true"/"1" 之类的写法、不认识的字段忽略。
 */

/** 字符串字段：数字与布尔值也当成文本读（Gson 就是这样处理的）。 */
function stringField(object: JsonValue, key: string): string | null {
  const value = object.get(key);
  if (value === null) {
    return null;
  }
  switch (value.kind) {
    case JsonKind.String:
      return value.stringValue;
    case JsonKind.Number:
      return String(value.numberValue);
    case JsonKind.Boolean:
      return value.booleanValue ? 'true' : 'false';
    default:
      return null;
  }
}

/** 整数字段：接受数字与数字字符串。 */
function longField(object: JsonValue, key: string): number | null {
  const value = object.get(key);
  if (value === null) {
    return null;
  }
  if (value.kind === JsonKind.Number) {
    return Number.isInteger(value.numberValue) ? value.numberValue : Math.trunc(value.numberValue);
  }
  if (value.kind === JsonKind.String) {
    const text = value.stringValue.trim();
    return /^-?\d+$/.test(text) ? Number(text) : null;
  }
  return null;
}

/** 小数字段：接受数字与数字字符串。 */
function doubleField(object: JsonValue, key: string): number | null {
  const value = object.get(key);
  if (value === null) {
    return null;
  }
  if (value.kind === JsonKind.Number) {
    return value.numberValue;
  }
  if (value.kind === JsonKind.String) {
    const text = value.stringValue.trim();
    if (text === '') {
      return null;
    }
    const parsed = Number(text);
    return Number.isFinite(parsed) ? parsed : null;
  }
  return null;
}

/** 布尔字段：接受 true/false、字符串形式的 true/false 与 1/0（比 Gson 略宽容）。 */
function booleanField(object: JsonValue, key: string): boolean | null {
  const value = object.get(key);
  if (value === null) {
    return null;
  }
  if (value.kind === JsonKind.Boolean) {
    return value.booleanValue;
  }
  if (value.kind === JsonKind.Number) {
    return value.numberValue !== 0;
  }
  if (value.kind === JsonKind.String) {
    const text = value.stringValue.trim().toLowerCase();
    if (text === 'true' || text === '1') {
      return true;
    }
    if (text === 'false' || text === '0') {
      return false;
    }
  }
  return null;
}

/** 分类的 JSON：id、name、description、color、count。空值不写。 */
function categoryToJson(category: Category): string {
  const fields: string[] = [];
  if (category.id !== null) {
    fields.push(`"id":${category.id}`);
  }
  fields.push(`"name":${jsonString(category.name)}`);
  fields.push(`"description":${jsonString(category.description)}`);
  fields.push(`"color":${jsonString(category.color)}`);
  fields.push(`"count":${category.count}`);
  return `{${fields.join(',')}}`;
}

/** 附件的 JSON：id、uriPath、name、size、length、mime_type（字段名带下划线，与安卓版一致）。 */
function attachmentToJson(attachment: Attachment): string {
  const fields: string[] = [];
  if (attachment.id !== null) {
    fields.push(`"id":${attachment.id}`);
  }
  fields.push(`"uriPath":${jsonString(attachment.uriPath)}`);
  if (attachment.name !== null) {
    fields.push(`"name":${jsonString(attachment.name)}`);
  }
  fields.push(`"size":${attachment.size}`);
  fields.push(`"length":${attachment.length}`);
  fields.push(`"mime_type":${jsonString(attachment.mimeType)}`);
  return `{${fields.join(',')}}`;
}

/**
 * 把一条笔记写成备份用的 JSON。字段名与安卓版一致；值为空的字段不写（Gson 的默认做法），
 * attachmentsList 始终写出（安卓版里是空列表而不是 null）。
 */
export function noteToJson(note: Note): string {
  const fields: string[] = [];
  fields.push(`"title":${jsonString(note.title)}`);
  fields.push(`"content":${jsonString(note.content)}`);
  if (note.creation !== null) {
    fields.push(`"creation":${note.creation}`);
  }
  if (note.lastModification !== null) {
    fields.push(`"lastModification":${note.lastModification}`);
  }
  fields.push(`"archived":${note.archived}`);
  fields.push(`"trashed":${note.trashed}`);
  if (note.alarm !== null) {
    fields.push(`"alarm":${jsonString(note.alarm)}`);
  }
  fields.push(`"reminderFired":${note.reminderFired}`);
  if (note.recurrenceRule !== null) {
    fields.push(`"recurrenceRule":${jsonString(note.recurrenceRule)}`);
  }
  if (note.latitude !== null) {
    fields.push(`"latitude":${jsonDouble(note.latitude)}`);
  }
  if (note.longitude !== null) {
    fields.push(`"longitude":${jsonDouble(note.longitude)}`);
  }
  if (note.address !== null) {
    fields.push(`"address":${jsonString(note.address)}`);
  }
  if (note.category !== null) {
    fields.push(`"baseCategory":${categoryToJson(note.category)}`);
  }
  fields.push(`"locked":${note.locked}`);
  fields.push(`"checklist":${note.checklist}`);
  const attachments: string[] = [];
  for (const attachment of note.attachments) {
    attachments.push(attachmentToJson(attachment));
  }
  fields.push(`"attachmentsList":[${attachments.join(',')}]`);
  // 安卓版的 Note 类比 BaseNote 多这个字段，Gson 会照常写出
  fields.push(`"passwordChecked":${note.passwordChecked}`);
  return `{${fields.join(',')}}`;
}

/** 取路径的最后一段，作为附件的文件名。 */
function fileNameOf(path: string): string {
  const separator = path.lastIndexOf('/');
  return separator < 0 ? path : path.substring(separator + 1);
}

function categoryFromJson(value: JsonValue): Category {
  const category = new Category();
  category.id = longField(value, 'id');
  const name = stringField(value, 'name');
  category.name = name === null ? '' : name;
  const description = stringField(value, 'description');
  category.description = description === null ? '' : description;
  const color = stringField(value, 'color');
  category.color = color === null ? '' : color;
  const count = longField(value, 'count');
  category.count = count === null ? 0 : count;
  return category;
}

function attachmentFromJson(value: JsonValue): Attachment {
  const attachment = new Attachment();
  attachment.id = longField(value, 'id');
  const path = stringField(value, 'uriPath');
  // 安卓版存的是完整 URI，这里只留文件名，与笔记模型一致
  attachment.uriPath = path === null ? '' : fileNameOf(path);
  attachment.name = stringField(value, 'name');
  const size = longField(value, 'size');
  attachment.size = size === null ? 0 : size;
  const length = longField(value, 'length');
  attachment.length = length === null ? 0 : length;
  const mimeType = stringField(value, 'mime_type');
  attachment.mimeType = mimeType === null ? '' : mimeType;
  return attachment;
}

/** 解析一条笔记的 JSON。不是对象或语法不对时返回 null。 */
export function noteFromJson(text: string): Note | null {
  const root = parseJson(text);
  if (root === null || root.kind !== JsonKind.Object) {
    return null;
  }
  const note = new Note();
  const title = stringField(root, 'title');
  note.title = title === null ? '' : title;
  const content = stringField(root, 'content');
  note.content = content === null ? '' : content;
  note.creation = longField(root, 'creation');
  note.lastModification = longField(root, 'lastModification');
  const archived = booleanField(root, 'archived');
  note.archived = archived === true;
  const trashed = booleanField(root, 'trashed');
  note.trashed = trashed === true;
  note.alarm = stringField(root, 'alarm');
  const reminderFired = booleanField(root, 'reminderFired');
  note.reminderFired = reminderFired === true;
  note.recurrenceRule = stringField(root, 'recurrenceRule');
  note.latitude = doubleField(root, 'latitude');
  note.longitude = doubleField(root, 'longitude');
  note.address = stringField(root, 'address');
  const category = root.get('baseCategory');
  if (category !== null && category.kind === JsonKind.Object) {
    note.category = categoryFromJson(category);
  }
  const locked = booleanField(root, 'locked');
  note.locked = locked === true;
  const checklist = booleanField(root, 'checklist');
  note.checklist = checklist === true;
  const attachments = root.get('attachmentsList');
  if (attachments !== null && attachments.kind === JsonKind.Array) {
    for (const item of attachments.items) {
      if (item.kind === JsonKind.Object) {
        note.addAttachment(attachmentFromJson(item));
      }
    }
  }
  const passwordChecked = booleanField(root, 'passwordChecked');
  note.passwordChecked = passwordChecked === true;
  return note;
}

/**
 * 分类颜色转成安卓的 ARGB 整数。安卓版存的是带符号的十进制整数（如 -16777216），
 * 也兼容旧版的 “#RRGGBB” 与 “#AARRGGBB” 写法。认不出来时返回 null。
 */
export function parseCategoryColor(color: string | null): number | null {
  if (color === null || color.trim() === '') {
    return null;
  }
  const text = color.trim();
  if (/^-?\d+$/.test(text)) {
    return Number(text);
  }
  if (/^#[0-9a-fA-F]{6}$/.test(text)) {
    return (0xff000000 | parseInt(text.substring(1), 16)) | 0;
  }
  if (/^#[0-9a-fA-F]{8}$/.test(text)) {
    return parseInt(text.substring(1), 16) | 0;
  }
  return null;
}
