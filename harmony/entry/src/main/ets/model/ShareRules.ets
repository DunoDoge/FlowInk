import { Attachment, Note, MIME_TYPE_FILES, MIME_TYPE_IMAGE, MIME_TYPE_VIDEO } from 'domain';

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
