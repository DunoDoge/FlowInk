import { notificationManager } from '@kit.NotificationKit';
import { common } from '@kit.AbilityKit';

/**
 * 置顶通知（任务 9.8）。把一条笔记固定在通知中心，内容随笔记更新；
 * 完成、移入回收站或删除时取消。需要通知授权，只能在真机验证。
 */

/** 置顶通知的标识：一条笔记一个，便于更新与取消。 */
export function pinnedNotificationId(noteId: number): number {
  return noteId % 2147483647;
}

/** 发布或更新置顶通知。 */
export async function publishPinnedNote(context: common.UIAbilityContext, noteId: number, title: string,
  body: string): Promise<boolean> {
  try {
    const request: notificationManager.NotificationRequest = {
      id: pinnedNotificationId(noteId),
      content: {
        notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_LONG_TEXT,
        longText: {
          title: title,
          text: body,
          additionalText: '',
          longText: body,
          briefText: body,
          expandedTitle: title,
        },
      },
      wantAgent: {
        pkgName: context.applicationInfo.name,
        abilityName: 'EntryAbility',
        parameters: { noteId: noteId, pinned: true },
      },
    };
    await notificationManager.publish(request);
    return true;
  } catch (error) {
    return false;
  }
}

/** 取消置顶通知。 */
export async function cancelPinnedNote(noteId: number): Promise<void> {
  try {
    await notificationManager.cancel(pinnedNotificationId(noteId));
  } catch (error) {
    // 通知不存在时忽略
  }
}

/** 取消全部通知。 */
export async function cancelAllNotifications(): Promise<void> {
  try {
    await notificationManager.cancelAll();
  } catch (error) {
    // 没有通知时忽略
  }
}
