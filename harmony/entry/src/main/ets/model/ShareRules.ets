import { Attachment, Note, MIME_TYPE_FILES, MIME_TYPE_IMAGE, MIME_TYPE_VIDEO } from 'domain';
import { ENVELOPE_PREFIX } from 'data';

/**
 * 分享与系统入口的规则（任务组 10）：分享什么、能不能分享、收到分享后怎么建笔记、
 * 应用链接指向哪里。都可以在主机上单测。
 */

/** 一次分享的内容。 */
export class SharePayload {
  /** 分享的文字（标题与正文）。 */
  text: string = '';
  /** 要一起分享的附件文件名。 */
  attachments: string[] = [];
  /** 是否可以分享。 */
  shareable: boolean = false;
}

/** 空笔记不能分享；锁定笔记要先通过密码验证（任务 10.1）。 */
export function sharePayload(note: Note, passwordVerified: boolean): SharePayload {
  const payload = new SharePayload();
  const empty = note.title === '' && note.content === '' && note.attachments.length === 0;
  if (empty) {
    return payload;
  }
  if (note.locked && !passwordVerified) {
    return payload;
  }
  payload.text = note.title === '' ? note.content : `${note.title}\n\n${note.content}`;
  for (const attachment of note.attachments) {
    payload.attachments.push(attachment.uriPath);
  }
  payload.shareable = true;
  return payload;
}

/** 分享给系统面板的一条记录：文本用 content，附件用 uri。 */
export class ShareRecordSpec {
  /** 统一类型描述（UTD），与 `uniformTypeDescriptor.UniformDataType` 的取值一致。 */
  utd: string = '';
  /** 文本记录或附件记录的标题。 */
  title: string = '';
  /** 文本记录的明文内容；附件记录为空。 */
  content: string = '';
  /** 附件记录的文件 URI；文本记录为空。 */
  uri: string = '';
}

/** 纯文本的 UTD。 */
export const UTD_TEXT: string = 'general.plain-text';
export const UTD_IMAGE: string = 'general.image';
export const UTD_VIDEO: string = 'general.video';
export const UTD_AUDIO: string = 'general.audio';
export const UTD_FILE: string = 'general.file';

/** 按附件的 MIME 类型给出统一类型描述；不认识的一律按文件。 */
export function utdOfMimeType(mimeType: string): string {
  if (mimeType.startsWith('image/')) {
    return UTD_IMAGE;
  }
  if (mimeType.startsWith('video/')) {
    return UTD_VIDEO;
  }
  if (mimeType.startsWith('audio/')) {
    return UTD_AUDIO;
  }
  return UTD_FILE;
}

/**
 * 一次分享的全部记录（任务 4.1）：第一条是明文文本记录（标题 + 正文），
 * 之后每个附件一条（UTD + 文件 URI）。同一次系统分享面板携带全部记录（BATCH）。
 *
 * - 空笔记、锁定且未验证的笔记不产生任何记录（调用方提示不可分享）。
 * - 锁定笔记的正文必须已经解密；仍是 `ENC1:` 密文时绝不生成文本记录。
 * @param fileUriOf 把附件路径转成文件 URI 的函数，注入以便主机单测
 */
export function shareRecords(note: Note, passwordVerified: boolean,
  fileUriOf: (path: string) => string): ShareRecordSpec[] {
  const records: ShareRecordSpec[] = [];
  const empty = note.title === '' && note.content === '' && note.attachments.length === 0;
  if (empty) {
    return records;
  }
  if (note.locked && !passwordVerified) {
    return records;
  }
  // 只有锁定笔记才把 ENC1: 当密文；普通笔记里恰好以该前缀开头的正文不能丢
  const cipher = note.locked && note.content.startsWith(ENVELOPE_PREFIX);
  if (!cipher && (note.title !== '' || note.content !== '')) {
    const text = new ShareRecordSpec();
    text.utd = UTD_TEXT;
    text.title = note.title;
    text.content = note.content;
    records.push(text);
  }
  for (const attachment of note.attachments) {
    const record = new ShareRecordSpec();
    record.utd = utdOfMimeType(attachment.mimeType);
    record.title = attachment.name ?? attachment.fileName();
    record.uri = fileUriOf(attachment.uriPath);
    records.push(record);
  }
  return records;
}

/** 收到系统分享的文字后，怎么填进一条新笔记。 */
export function noteFromSharedText(subject: string, text: string): Note {
  const note = new Note();
  note.title = subject;
  note.content = text;
  // 只分享了标题时，把标题当正文，避免出现只有标题的空笔记
  if (text === '' && subject !== '') {
    note.title = '';
    note.content = subject;
  }
  return note;
}

/** 收到分享的文件时，按扩展名判断类别（任务 10.2）。 */
export function attachmentForSharedFile(fileName: string, size: number): Attachment {
  const lower = fileName.toLowerCase();
  let mimeType = MIME_TYPE_FILES;
  if (lower.endsWith('.jpg') || lower.endsWith('.jpeg') || lower.endsWith('.png') || lower.endsWith('.webp')) {
    mimeType = MIME_TYPE_IMAGE;
  } else if (lower.endsWith('.mp4') || lower.endsWith('.mov')) {
    mimeType = MIME_TYPE_VIDEO;
  }
  const attachment = new Attachment();
  attachment.uriPath = fileName;
  attachment.mimeType = mimeType;
  attachment.size = size;
  return attachment;
}

/** 应用链接的类型。 */
export enum AppLinkKind {
  None = 0,
  Note = 1,
  Tag = 2,
}

/** 解析后的应用链接。 */
export class AppLink {
  kind: AppLinkKind = AppLinkKind.None;
  noteId: number = 0;
  tag: string = '';
}

/**
 * 解析应用链接（任务 10.3）：`flowink://note/<标识>` 打开笔记，
 * `flowink://tag/<标签>` 打开标签筛选。认不出来时返回 None。
 */
export function parseAppLink(uri: string): AppLink {
  const link = new AppLink();
  const prefix = 'flowink://';
  if (!uri.startsWith(prefix)) {
    return link;
  }
  const rest = uri.substring(prefix.length);
  if (rest.startsWith('note/')) {
    const id = Number(rest.substring('note/'.length));
    if (Number.isFinite(id) && id > 0) {
      link.kind = AppLinkKind.Note;
      link.noteId = id;
    }
  } else if (rest.startsWith('tag/')) {
    const tag = decodeURIComponent(rest.substring('tag/'.length));
    if (tag !== '') {
      link.kind = AppLinkKind.Tag;
      link.tag = tag.startsWith('#') ? tag : `#${tag}`;
    }
  }
  return link;
}

/** 静态快捷方式的动作（任务 10.4）。 */
export enum ShortcutAction {
  None = 0,
  NewNote = 1,
  TakePhoto = 2,
}

/** 从 Want 的 action 或参数判断走了哪个快捷方式。 */
export function shortcutOf(action: string | null, parameter: string | null): ShortcutAction {
  const value = parameter === null ? action : parameter;
  if (value === null) {
    return ShortcutAction.None;
  }
  if (value === 'newNote') {
    return ShortcutAction.NewNote;
  }
  if (value === 'takePhoto') {
    return ShortcutAction.TakePhoto;
  }
  return ShortcutAction.None;
}
