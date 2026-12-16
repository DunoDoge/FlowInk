import { Note } from 'domain';

/**
 * 通知内容的取用规则（任务 9.8、9.9）：
 * - 置顶通知使用“当前编辑内容”（保存后的最新标题与正文）
 * - 锁定笔记按隐私设置决定是否显示正文
 * - 振动与铃声由系统通知渠道控制，应用只传开关
 */

/** 一条通知的标题与正文。 */
export class NotificationText {
  title: string = '';
  body: string = '';
}

/** 取一条笔记的通知文字；锁定且保护隐私时不显示正文，没有标题时使用传入的当前语言应用名。 */
export function notificationText(note: Note, hideLockedContent: boolean, appName: string): NotificationText {
  const text = new NotificationText();
  text.title = note.title === '' ? appName : note.title;
  if (note.locked && hideLockedContent) {
    text.body = '';
  } else {
    text.body = note.content;
  }
  return text;
}

/** 置顶通知是否需要更新：内容或标题变了才重新发布。 */
export function pinnedNeedsUpdate(previousTitle: string, previousBody: string, note: Note,
  hideLockedContent: boolean, appName: string): boolean {
  const text = notificationText(note, hideLockedContent, appName);
  return text.title !== previousTitle || text.body !== previousBody;
}

/** 提醒到点时是否允许显示正文（锁定笔记按隐私设置）。 */
export function reminderBodyAllowed(note: Note, hideLockedContent: boolean): boolean {
  return !(note.locked && hideLockedContent);
}

/**
 * 提醒通知的正文：锁定笔记隐藏正文后为空，而系统提醒的 content 不能为空，
 * 因此用标题兜底；标题本身是锁定态允许展示的内容。
 */
export function reminderBodyOf(text: NotificationText): string {
  return text.body === '' ? text.title : text.body;
}
