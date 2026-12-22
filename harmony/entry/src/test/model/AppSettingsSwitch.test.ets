import { describe, it } from '@ohos/hypium';
import { eq } from '../TestSupport';
import { AppSettings, switchStateOf } from '../../main/ets/common/AppSettings';

/**
 * 设置开关的界面显示值。回归背景：设置页曾经把部分开关的显示写死为关闭，
 * 用户打开「滑动删除」「即时搜索」等开关后偏好已保存、界面却仍显示关闭。
 */
export default function appSettingsSwitchTest() {
  describe('AppSettingsSwitchTest', () => {
    it('defaultsFollowSpecDefaults', 0, () => {
      const settings = new AppSettings();
      eq(switchStateOf(settings, 'settings_swipe_to_trash'), false, '滑动删除默认关闭');
      eq(switchStateOf(settings, 'settings_instant_search'), false, '即时搜索默认关闭');
      eq(switchStateOf(settings, 'settings_notification_vibration'), true, '振动默认开启');
      eq(switchStateOf(settings, 'settings_notification_service_listener'), false, '常驻通知默认关闭');
      eq(switchStateOf(settings, 'settings_enable_swipe'), true, '滑动笔记默认开启');
    });

    it('reflectsSavedValuesForEverySwitchKey', 0, () => {
      const settings = new AppSettings();
      settings.swipeToTrash = true;
      settings.instantSearch = true;
      settings.vibration = false;
      settings.notificationPersistence = true;
      eq(switchStateOf(settings, 'settings_swipe_to_trash'), true, '滑动删除保存后显示开启');
      eq(switchStateOf(settings, 'settings_instant_search'), true, '即时搜索保存后显示开启');
      eq(switchStateOf(settings, 'settings_notification_vibration'), false, '振动保存后显示关闭');
      eq(switchStateOf(settings, 'settings_notification_service_listener'), true, '常驻通知保存后显示开启');
    });

    it('unknownKeysDisplayOff', 0, () => {
      const settings = new AppSettings();
      eq(switchStateOf(settings, 'not_a_setting_key'), false, '未知键显示关闭而不是崩溃');
    });
  });
}
