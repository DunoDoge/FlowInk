import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import { Note } from 'domain';
import {
  notificationText,
  pinnedNeedsUpdate,
  reminderBodyAllowed,
  reminderBodyOf,
} from '../../main/ets/model/NotificationRules';

/** 通知内容与置顶通知的规则（任务 9.8、9.9）。 */
export default function notificationRulesTest() {
  describe('NotificationRulesTest', () => {
    it('usesTitleAndContent', 0, () => {
      const note = new Note();
      note.title = '标题';
      note.content = '正文';
      const text = notificationText(note, true, '流墨');
      eq(text.title, '标题', '标题');
      eq(text.body, '正文', '正文');
    });

    it('fallsBackToAppName', 0, () => {
      const note = new Note();
      eq(notificationText(note, true, 'FlowInk').title, 'FlowInk', '外文版没有标题时用 FlowInk');
      eq(notificationText(note, true, '流墨').title, '流墨', '中文版没有标题时用流墨');
    });

    it('hidesLockedContentWhenConfigured', 0, () => {
      // 任务 9.9：锁定笔记的通知不显示正文
      const note = new Note();
      note.title = '标题';
      note.content = '机密';
      note.locked = true;
      eq(notificationText(note, true, '流墨').body, '', '保护隐私时不显示正文');
      eq(notificationText(note, false, '流墨').body, '机密', '关闭保护后照常显示');
      ok(!reminderBodyAllowed(note, true), '提醒也不显示正文');
      ok(reminderBodyAllowed(note, false), '关闭保护后提醒显示正文');
      eq(reminderBodyOf(notificationText(note, true, '流墨')), '标题', '提醒正文用标题兜底，避免空 content');
      eq(reminderBodyOf(notificationText(note, false, '流墨')), '机密', '非锁定提醒照常显示正文');
    });

    it('updatesPinnedNotificationOnlyWhenTheContentChanged', 0, () => {
      // 任务 9.8：置顶通知使用当前编辑内容
      const note = new Note();
      note.title = '标题';
      note.content = '新正文';
      ok(pinnedNeedsUpdate('标题', '旧正文', note, true, '流墨'), '正文变了要更新');
      ok(!pinnedNeedsUpdate('标题', '新正文', note, true, '流墨'), '内容没变不更新');
      ok(pinnedNeedsUpdate('旧标题', '新正文', note, true, '流墨'), '标题变了要更新');
    });
  });
}
