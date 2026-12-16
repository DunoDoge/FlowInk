import { common } from '@kit.AbilityKit';
import { promptAction } from '@kit.ArkUI';
import {
  getSetting,
  initializeDatabase,
  initializePreferences,
  noteById,
  saveNote,
  setSetting,
} from 'data';
import { SETTING_REMINDER_REGISTRY } from 'data';
import { presetRecurrenceRule } from 'domain';
import { publishReminder, ReminderSpec, requestNotificationPermission } from 'platform';
import { isAcceptableReminder } from '../model/ReminderRules';
import { notificationText, reminderBodyOf } from '../model/NotificationRules';
import { ReminderRegistry } from '../model/ReminderRegistry';
import { localizedAppName } from '../common/AppName';

/**
 * 提醒动作的透明中转页（任务 9.5 的退路）：通知上的自定义动作无法在不拉起界面的情况下执行时，
 * 由这个页面接收参数、弹出时间选择器，确认后更新提醒并立刻退出。
 * 系统代理提醒自带的按钮只有“关闭”和“稍后提醒”，所以目前作为“添加提醒”动作的落点保留。
 */
@Entry
@ComponentV2
struct ReminderRelay {
  @Local at: number = Date.now() + 60 * 60 * 1000;
  @Local repeat: string = 'NONE';
  private noteId: number = 0;
  private appContext: common.UIAbilityContext | null = null;

  aboutToAppear(): void {
    this.load();
  }

  private async load(): Promise<void> {
    this.appContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
    await initializePreferences(this.appContext);
    await initializeDatabase(this.appContext);
    const params = this.getUIContext().getRouter().getParams() as RelayParams;
    this.noteId = params === undefined || params === null ? 0 : (params.noteId ?? 0);
    if (this.noteId !== 0) {
      const note = await noteById(this.noteId);
      if (note !== null && note.alarm !== null) {
        this.at = Number(note.alarm);
      }
    }
    this.pickDate();
  }

  build() {
    Column() {
      Text($r('app.string.set_reminder'))
        .fontSize(18)
        .margin({ top: 32 })
      Text(new Date(this.at).toLocaleString())
        .fontSize(16)
        .margin({ top: 12 })
      Button($r('app.string.ok'))
        .margin({ top: 24 })
        .onClick(() => {
          this.apply();
        })
      Button($r('app.string.cancel'))
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .onClick(() => {
          this.finish();
        })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Start)
    .alignItems(HorizontalAlign.Center)
  }

  private pickDate(): void {
    const selected = new Date(this.at);
    DatePickerDialog.show({
      selected: selected,
      onDateAccept: (value: Date) => {
        const next = new Date(this.at);
        next.setFullYear(value.getFullYear(), value.getMonth(), value.getDate());
        this.at = next.getTime();
        this.pickTime();
      },
      onCancel: () => {
        this.finish();
      },
    });
  }

  private pickTime(): void {
    const selected = new Date(this.at);
    TimePickerDialog.show({
      selected: selected,
      onAccept: (value: TimePickerResult) => {
        const next = new Date(this.at);
        next.setHours(value.hour, value.minute, 0, 0);
        this.at = next.getTime();
      },
      onCancel: () => {
        this.finish();
      },
    });
  }

  /** 更新提醒并退出。 */
  private async apply(): Promise<void> {
    if (this.appContext === null) {
      return;
    }
    if (!isAcceptableReminder(this.at, Date.now())) {
      promptAction.showToast({ message: $r('app.string.reminder_past_time') });
      return;
    }
    const note = await noteById(this.noteId);
    if (note === null) {
      this.finish();
      return;
    }
    note.alarm = String(this.at);
    note.recurrenceRule = this.repeat === 'NONE' ? null : presetRecurrenceRule(this.repeat);
    await saveNote(this.appContext, note, true);
    const granted = await requestNotificationPermission(this.appContext);
    if (granted) {
      const spec = new ReminderSpec();
      // 与下拉通知一致：锁定笔记只显示标题，不把正文（可能是密文或已解密的私密内容）写进通知
      const text = notificationText(note, true, localizedAppName(this.appContext));
      spec.at = this.at;
      spec.noteId = this.noteId;
      spec.title = text.title;
      spec.content = reminderBodyOf(text);
      spec.expiredContent = spec.content;
      const reminderId = await publishReminder(this.appContext, spec);
      if (reminderId >= 0) {
        const registry = ReminderRegistry.decode(await getSetting(SETTING_REMINDER_REGISTRY));
        registry.put(this.noteId, reminderId);
        await setSetting(SETTING_REMINDER_REGISTRY, registry.encode());
      }
    }
    this.finish();
  }

  private finish(): void {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    context.terminateSelf();
  }
}

class RelayParams {
  noteId?: number = undefined;
  action?: string = undefined;
}
