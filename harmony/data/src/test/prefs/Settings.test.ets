import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import {
  SETTINGS,
  SETTING_AUTO_LOCATION,
  SETTING_ENABLE_SWIPE,
  SETTING_NOTIFICATION_SNOOZE_DELAY,
  SETTING_PRETTIFIED_DATES,
  SETTING_SHOW_UNCATEGORIZED,
  SETTING_SORTING_COLUMN,
  SettingKind,
  defaultOf,
  filterArchivedInCategoriesKey,
  kindOf,
  parseBooleanSetting,
  parseNumberSetting,
} from '../../main/ets/prefs/Settings';

/** 设置项的名称、默认值与取值解析。 */
export default function settingsTest() {
  describe('SettingsTest', () => {
    it('hasNoDuplicateKeys', 0, () => {
      const seen = new Set<string>();
      for (const spec of SETTINGS) {
        ok(!seen.has(spec.key), `键不重复：${spec.key}`);
        seen.add(spec.key);
      }
    });

    it('usesTheAndroidDefaults', 0, () => {
      // 默认值取自安卓版设置页的 android:defaultValue
      eq(defaultOf(SETTING_SORTING_COLUMN), 'title', '按标题排序');
      eq(defaultOf(SETTING_ENABLE_SWIPE), 'true', '默认允许滑动');
      eq(defaultOf(SETTING_AUTO_LOCATION), 'false', '默认不自动定位');
      eq(defaultOf(SETTING_PRETTIFIED_DATES), 'true', '默认显示相对时间');
      eq(defaultOf(SETTING_SHOW_UNCATEGORIZED), 'false', '默认不显示未分类');
      eq(defaultOf(SETTING_NOTIFICATION_SNOOZE_DELAY), '10', '默认延后 10 分钟');
      ok(defaultOf('不存在的键') === null, '未知的键没有默认值');
    });

    it('knowsEachSettingKind', 0, () => {
      eq(kindOf(SETTING_ENABLE_SWIPE), SettingKind.Boolean, '开关');
      eq(kindOf(SETTING_SORTING_COLUMN), SettingKind.String, '列表选择');
      eq(kindOf('不存在的键'), SettingKind.String, '未知的键按字符串处理');
    });

    it('parsesBooleans', 0, () => {
      ok(parseBooleanSetting('true', SETTING_ENABLE_SWIPE), '字符串 true');
      ok(!parseBooleanSetting('false', SETTING_ENABLE_SWIPE), '字符串 false');
      ok(parseBooleanSetting('1', SETTING_ENABLE_SWIPE), '字符串 1');
      ok(parseBooleanSetting(null, SETTING_ENABLE_SWIPE), '没有值时用默认值 true');
      ok(!parseBooleanSetting(null, SETTING_AUTO_LOCATION), '没有值时用默认值 false');
    });

    it('parsesNumbers', 0, () => {
      eq(parseNumberSetting('15', SETTING_NOTIFICATION_SNOOZE_DELAY, 10), 15, '正常数字');
      eq(parseNumberSetting(null, SETTING_NOTIFICATION_SNOOZE_DELAY, 0), 10, '没有值时用默认值');
      eq(parseNumberSetting('abc', SETTING_NOTIFICATION_SNOOZE_DELAY, 0), 10, '非法值用默认值');
      eq(parseNumberSetting('abc', '不存在的键', 5), 5, '未知的键用调用方给的兜底值');
    });

    it('keepsCategoryFlagsPerCategory', 0, () => {
      // 安卓版按分类各存一份“隐藏归档笔记”的开关
      eq(filterArchivedInCategoriesKey(7), 'settings_filter_archived_in_categories_7', '按分类标识区分');
      ok(filterArchivedInCategoriesKey(7) !== filterArchivedInCategoriesKey(8), '不同分类互不影响');
    });
  });
}
