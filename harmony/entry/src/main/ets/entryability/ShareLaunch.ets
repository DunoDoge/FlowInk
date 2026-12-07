import { common, Want } from '@kit.AbilityKit';
import {
  initializeDatabase,
  initializePreferences,
  saveNote,
} from 'data';
import { Note } from 'domain';
import { parseAppLink, ShortcutAction, AppLinkKind, noteFromSharedText, shortcutOf } from '../model/ShareRules';
import { attachmentForSharedFile } from '../model/ShareRules';

/** 分享进来的文件先记一条附件（大小在复制时再补）。 */
function sharedAttachment(fileName: string) {
  const attachment = attachmentForSharedFile(fileName, 0);
  attachment.id = Date.now();
  return attachment;
}

/** 启动来源留下的意图，由主界面在显示时取走并导航。 */
export const PENDING_OPEN_NOTE: string = 'flowink.pendingNote';
export const PENDING_NEW_NOTE: string = 'flowink.pendingNewNote';
export const PENDING_TAKE_PHOTO: string = 'flowink.pendingTakePhoto';
export const PENDING_TAG: string = 'flowink.pendingTag';

/**
 * 处理启动来源（任务 10.2、10.3、10.4）：系统分享进来的文字、应用链接与静态快捷方式。
 * 分享进来的内容直接建成一条笔记，把标识放进 AppStorage，由主界面打开编辑页。
 */
export async function handleLaunch(context: common.UIAbilityContext, want: Want): Promise<void> {
  // 应用链接
  if (want.uri !== undefined && want.uri !== '') {
    const link = parseAppLink(want.uri);
    if (link.kind === AppLinkKind.Note) {
      AppStorage.setOrCreate<number>(PENDING_OPEN_NOTE, link.noteId);
      return;
    }
    if (link.kind === AppLinkKind.Tag) {
      AppStorage.setOrCreate<string>(PENDING_TAG, link.tag);
      return;
    }
  }

  // 静态快捷方式
  const parameters = want.parameters;
  const parameter = parameters === undefined || parameters === null
    ? null
    : (parameters['shortcut'] === undefined ? null : String(parameters['shortcut']));
  const shortcut = shortcutOf(want.action ?? null, parameter);
  if (shortcut === ShortcutAction.NewNote) {
    AppStorage.setOrCreate<boolean>(PENDING_NEW_NOTE, true);
    return;
  }
  if (shortcut === ShortcutAction.TakePhoto) {
    AppStorage.setOrCreate<boolean>(PENDING_TAKE_PHOTO, true);
    return;
  }

  // 系统分享进来的文字
  const action = want.action ?? '';
  if (action !== 'ohos.want.action.sendData' && action !== 'ohos.want.action.sendMultipleData') {
    return;
  }
  const subject = parameters === undefined || parameters === null || parameters['subject'] === undefined
    ? ''
    : String(parameters['subject']);
  const text = parameters === undefined || parameters === null || parameters['text'] === undefined
    ? ''
    : String(parameters['text']);
  // 多文件分享时系统把 URI 列表放在 uris 参数里，单个文件在 want.uri
  const sharedFiles: string[] = [];
  if (parameters !== undefined && parameters !== null && parameters['uris'] !== undefined) {
    const list = parameters['uris'] as string[];
    for (const uri of list) {
      sharedFiles.push(uri);
    }
  } else if (want.uri !== undefined && want.uri !== '') {
    sharedFiles.push(want.uri);
  }
  if (text === '' && subject === '' && sharedFiles.length === 0) {
    return;
  }
  await initializePreferences(context);
  await initializeDatabase(context);
  const note: Note = noteFromSharedText(subject, text);
  let id = Date.now();
  note.creation = id;
  note.lastModification = id;
  // 分享进来的文件先按文件名记成附件，复制进沙箱在编辑页补齐
  for (const uri of sharedFiles) {
    const name = uri.split('?')[0].substring(uri.split('?')[0].lastIndexOf('/') + 1);
    if (name !== '' && name !== uri) {
      note.addAttachment(sharedAttachment(name));
    }
  }
  await saveNote(context, note, true);
  AppStorage.setOrCreate<number>(PENDING_OPEN_NOTE, id);
}
