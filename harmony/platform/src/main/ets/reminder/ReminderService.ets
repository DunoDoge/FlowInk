import { common } from '@kit.AbilityKit';
import { notificationManager } from '@kit.NotificationKit';
import { reminderAgentManager } from '@kit.BackgroundTasksKit';

/**
 * 代理提醒与通知授权（任务 9.1、9.3）。系统代理提醒在设备重启后仍会到点触发；
 * 应用只负责登记与取消，登记表由调用方维护（见 `model/ReminderRegistry.ets`）。
 * 需要系统能力与代理提醒权益，只能在真机上验证。
 */

export const REMINDER_TYPE_CALENDAR: number = reminderAgentManager.ReminderType.REMINDER_TYPE_CALENDAR;
export const REMINDER_TYPE_ALARM: number = reminderAgentManager.ReminderType.REMINDER_TYPE_ALARM;

/** 提醒的按钮：关闭与稍后提醒。 */
export class ReminderButtons {
  /** 是否提供“稍后提醒”按钮。 */
  snooze: boolean = true;
  /** 稍后提醒的间隔，秒。 */
  snoozeInterval: number = 300;
  /** 最多可稍后提醒的次数。 */
  snoozeTimes: number = 3;
}

/** 一条提醒请求。 */
export class ReminderSpec {
  /** 触发时间的时间戳。 */
  at: number = 0;
  title: string = '';
  content: string = '';
  /** 过期后的提示文字。 */
  expiredContent: string = '';
  /** 关联的笔记标识，点击通知时带回。 */
  noteId: number = 0;
  /** 重复的天数间隔：1 表示每天，7 表示每周；0 表示不重复。 */
  repeatDays: number = 0;
  buttons: ReminderButtons = new ReminderButtons();
}

/** 是否已获得通知授权。 */
export async function isNotificationEnabled(): Promise<boolean> {
  return notificationManager.isNotificationEnabled();
}

/**
 * 请求通知授权。用户拒绝后返回 false，界面据此提示并引导到系统设置（任务 9.1）。
 */
export async function requestNotificationPermission(context: common.UIAbilityContext): Promise<boolean> {
  try {
    await notificationManager.requestEnableNotification(context);
    return await notificationManager.isNotificationEnabled();
  } catch (error) {
    return false;
  }
}

function localDateTime(at: number): reminderAgentManager.LocalDateTime {
  const date = new Date(at);
  const value: reminderAgentManager.LocalDateTime = {
    year: date.getFullYear(),
    month: date.getMonth() + 1,
    day: date.getDate(),
    hour: date.getHours(),
    minute: date.getMinutes(),
    second: date.getSeconds(),
  };
  return value;
}

/** 登记一条提醒，返回系统给的提醒标识；失败时返回 -1。 */
export async function publishReminder(context: common.UIAbilityContext, spec: ReminderSpec): Promise<number> {
  try {
    const request: reminderAgentManager.ReminderRequestCalendar = {
      reminderType: reminderAgentManager.ReminderType.REMINDER_TYPE_CALENDAR,
      dateTime: localDateTime(spec.at),
      title: spec.title,
      content: spec.content,
      expiredContent: spec.expiredContent,
      snoozeTimes: spec.buttons.snooze ? spec.buttons.snoozeTimes : 0,
      timeInterval: spec.buttons.snoozeInterval,
      ringDuration: 5,
      actionButton: [
        {
          title: 'close',
          type: reminderAgentManager.ActionButtonType.ACTION_BUTTON_TYPE_CLOSE,
        },
        {
          title: 'snooze',
          type: reminderAgentManager.ActionButtonType.ACTION_BUTTON_TYPE_SNOOZE,
        },
      ],
      wantAgent: {
        pkgName: context.applicationInfo.name,
        abilityName: 'EntryAbility',
        parameters: { noteId: spec.noteId },
      },
    };
    if (spec.repeatDays > 0) {
      request.repeatDays = [spec.repeatDays];
    }
    return await reminderAgentManager.publishReminder(request);
  } catch (error) {
    return -1;
  }
}

/** 取消一条提醒。 */
export async function cancelReminder(reminderId: number): Promise<void> {
  try {
    await reminderAgentManager.cancelReminder(reminderId);
  } catch (error) {
    // 提醒已经不存在时忽略
  }
}

/** 取消本应用的全部提醒。 */
export async function cancelAllReminders(): Promise<void> {
  try {
    await reminderAgentManager.cancelAllReminders();
  } catch (error) {
    // 没有提醒时忽略
  }
}

/** 当前仍然有效的提醒数量。 */
export async function validReminderCount(): Promise<number> {
  try {
    const reminders = await reminderAgentManager.getValidReminders();
    return reminders.length;
  } catch (error) {
    return 0;
  }
}
