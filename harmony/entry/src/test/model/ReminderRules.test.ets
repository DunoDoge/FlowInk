import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import { Note } from 'domain';
import {
  PendingReminder,
  REMINDER_QUOTA,
  ReminderAction,
  actionForNote,
  isAcceptableReminder,
  planReminders,
  pinnedNotificationSurvivesReminder,
  reminderOf,
  snoozeUntil,
} from '../../main/ets/model/ReminderRules';

const NOW = 1700000000000;

/** 提醒与通知的规则（任务组 9）。 */
export default function reminderRulesTest() {
  describe('ReminderRulesTest', () => {
    it('registersTheNearestRemindersUpToTheQuota', 0, () => {
      // 任务 9.3：超出配额时只登记时间最近的若干条，其余计入提示
      const reminders: PendingReminder[] = [];
      for (let i = 0; i < REMINDER_QUOTA + 5; i++) {
        reminders.push(new PendingReminder(i, NOW + (i + 1) * 60000));
      }
      const plan = planReminders(reminders, NOW, REMINDER_QUOTA);
      eq(plan.scheduled.length, REMINDER_QUOTA, '只登记配额内的数量');
      eq(plan.dropped.length, 5, '超出五条');
      ok(plan.scheduled[0].at <= plan.scheduled[plan.scheduled.length - 1].at, '按时间从近到远');
    });

    it('dropsRemindersInThePast', 0, () => {
      const plan = planReminders([new PendingReminder(1, NOW - 1), new PendingReminder(2, NOW + 1)], NOW, 10);
      eq(plan.scheduled.length, 1, '过去的提醒不再登记');
      eq(plan.scheduled[0].noteId, 2, '留下的是将来的');
    });

    it('takesTheReminderFromTheNote', 0, () => {
      const note = new Note();
      note.creation = 7;
      note.alarm = String(NOW + 60000);
      const reminder = reminderOf(note);
      ok(reminder !== null, '有提醒');
      eq(reminder?.noteId, 7, '笔记标识');
      eq(reminder?.at, NOW + 60000, '提醒时间');
      note.trashed = true;
      ok(reminderOf(note) === null, '回收站里的笔记不登记');
      note.trashed = false;
      note.alarm = 'abc';
      ok(reminderOf(note) === null, '无效的提醒时间不登记');
    });

    it('snoozesByTheConfiguredMinutes', 0, () => {
      eq(snoozeUntil(NOW, 10), NOW + 10 * 60000, '按设置的分钟数延后');
      eq(snoozeUntil(NOW, 0), NOW + 10 * 60000, '设置无效时用 10 分钟');
    });

    it('rejectsRemindersInThePast', 0, () => {
      ok(isAcceptableReminder(NOW + 1, NOW), '将来可以');
      ok(!isAcceptableReminder(NOW, NOW), '现在不算将来');
      ok(!isAcceptableReminder(NOW - 1, NOW), '过去不行');
    });

    it('decidesWhatToDoWhenTheNoteChanges', 0, () => {
      eq(actionForNote(false, false, true, false), ReminderAction.Register, '正常笔记登记提醒');
      eq(actionForNote(true, false, true, false), ReminderAction.Cancel, '移入回收站取消');
      eq(actionForNote(true, true, true, false), ReminderAction.Cancel, '彻底删除取消');
      eq(actionForNote(false, false, false, false), ReminderAction.None, '没有提醒不用管');
      eq(actionForNote(false, false, true, true), ReminderAction.None, '锁定笔记不登记提醒');
    });

    it('keepsPinnedNotificationAlongsideReminders', 0, () => {
      // 任务 9.8：提醒与置顶互不顶替
      ok(pinnedNotificationSurvivesReminder(true), '置顶通知不会被提醒顶掉');
      ok(!pinnedNotificationSurvivesReminder(false), '没有置顶就没有要保留的');
    });
  });
}
