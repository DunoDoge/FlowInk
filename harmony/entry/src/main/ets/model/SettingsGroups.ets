import {
  SETTING_ACRA_ENABLE,
  SETTING_ATTACHMENTS_ON_BOTTOM,
  SETTING_AUTO_LOCATION,
  SETTING_CHECKED_ITEMS_BEHAVIOR,
  SETTING_COLORS_APP,
  SETTING_DYNAMIC_MENU,
  SETTING_ENABLE_FILE_LOGGING,
  SETTING_ENABLE_SWIPE,
  SETTING_FAB_EXPANSION_BEHAVIOR,
  SETTING_INSTANT_SEARCH,
  SETTING_LANGUAGE,
  SETTING_MAX_VIDEO_SIZE,
  SETTING_NAVDRAWER_ON_EXIT,
  SETTING_NOTIFICATION_RINGTONE,
  SETTING_NOTIFICATION_SERVICE_LISTENER,
  SETTING_NOTIFICATION_SNOOZE_DELAY,
  SETTING_NOTIFICATION_VIBRATION,
  SETTING_PASSWORD,
  SETTING_PASSWORD_ACCESS,
  SETTING_PRETTIFIED_DATES,
  SETTING_SHOW_CATEGORY_COUNT,
  SETTING_SHOW_UNCATEGORIZED,
  SETTING_SORTING_COLUMN,
  SETTING_SWIPE_TO_TRASH,
} from 'data';

/**
 * 设置页的分组与条目。根页是「首选项」下的六个分组行，进分组才是各开关；
 * 帮助与关于直接挂在根页。测试版只在 AppTest 真正可用后才会作为第三个信息分组出现，
 * 当前不显示任何测试版条目。流墨自有信息入口使用 flowink_* 资源。
 */

export enum SettingsItemKind {
  /** 开关。 */
  Switch = 0,
  /** 列表选择（单选）。 */
  Choice = 1,
  /** 文本输入。 */
  Text = 2,
  /** 只有标题、点了跳转。 */
  Action = 3,
}

export class SettingsItem {
  /** 设置项的键；跳转类条目为空。 */
  key: string = '';
  /** 标题的资源名。 */
  titleResource: string = '';
  /** 说明的资源名；没有说明时为空。 */
  summaryResource: string = '';
  kind: SettingsItemKind = SettingsItemKind.Switch;
  /** 需要输入密码才能打开的设置项。 */
  requiresPassword: boolean = false;

  constructor(key: string = '', titleResource: string = '', kind: SettingsItemKind = SettingsItemKind.Switch,
    summaryResource: string = '', requiresPassword: boolean = false) {
    this.key = key;
    this.titleResource = titleResource;
    this.kind = kind;
    this.summaryResource = summaryResource;
    this.requiresPassword = requiresPassword;
  }
}

export class SettingsGroup {
  /** 分组的资源名。 */
  titleResource: string = '';
  items: SettingsItem[] = [];
}

/** 「首选项」下的六个分组，顺序与安卓版一致；根页只显示这六行。 */
export const PREFERENCE_GROUPS: SettingsGroup[] = [
  group('settings_screen_data', [
    item('settings_sync_import_export', 'settings_sync_import_export', SettingsItemKind.Action),
    item(SETTING_PASSWORD, 'settings_password', SettingsItemKind.Action, '', true),
    item(SETTING_PASSWORD_ACCESS, 'settings_password_access', SettingsItemKind.Switch, '', true),
    item('', 'settings_reset_all_data', SettingsItemKind.Action),
  ]),
  group('settings_screen_interface', [
    item(SETTING_LANGUAGE, 'flowink_language', SettingsItemKind.Choice),
    item(SETTING_COLORS_APP, 'colors_app', SettingsItemKind.Choice),
    item(SETTING_FAB_EXPANSION_BEHAVIOR, 'settings_fab_expansion_behavior', SettingsItemKind.Switch),
    item(SETTING_ATTACHMENTS_ON_BOTTOM, 'settings_attachments_on_bottom', SettingsItemKind.Switch),
    item(SETTING_PRETTIFIED_DATES, 'settings_prettified_dates', SettingsItemKind.Switch),
  ]),
  group('settings_screen_navigation', [
    item(SETTING_DYNAMIC_MENU, 'settings_dynamic_menu', SettingsItemKind.Switch),
    item(SETTING_SHOW_CATEGORY_COUNT, 'settings_show_category_count', SettingsItemKind.Switch),
    item(SETTING_SHOW_UNCATEGORIZED, 'settings_show_uncategorized', SettingsItemKind.Switch),
    item(SETTING_NAVDRAWER_ON_EXIT, 'settings_navdrawer_on_exit', SettingsItemKind.Switch),
  ]),
  group('settings_screen_behaviors', [
    item(SETTING_CHECKED_ITEMS_BEHAVIOR, 'settings_checked_items_behavior', SettingsItemKind.Choice),
    item(SETTING_INSTANT_SEARCH, 'settings_instant_search', SettingsItemKind.Switch),
    item(SETTING_ENABLE_SWIPE, 'settings_enable_swipe', SettingsItemKind.Switch),
    item(SETTING_SWIPE_TO_TRASH, 'settings_swipe_to_trash', SettingsItemKind.Switch),
    item(SETTING_AUTO_LOCATION, 'settings_auto_location', SettingsItemKind.Switch),
    item(SETTING_MAX_VIDEO_SIZE, 'settings_max_video_size', SettingsItemKind.Text),
  ]),
  group('settings_screen_notifications', [
    item(SETTING_NOTIFICATION_VIBRATION, 'settings_enable_vibration', SettingsItemKind.Switch),
    item(SETTING_NOTIFICATION_RINGTONE, 'settings_notification_ringtone', SettingsItemKind.Text),
    item(SETTING_NOTIFICATION_SNOOZE_DELAY, 'settings_notification_snooze_delay', SettingsItemKind.Text),
    item(SETTING_NOTIFICATION_SERVICE_LISTENER, 'settings_notification_enable_boot_persistence', SettingsItemKind.Switch),
  ]),
  group('settings_screen_privacy', [
    item(SETTING_ACRA_ENABLE, 'settings_error_reporting', SettingsItemKind.Switch),
    item(SETTING_ENABLE_FILE_LOGGING, 'settings_enable_file_logging', SettingsItemKind.Switch),
  ]),
];

/** 「关于」分组，挂在根页；条目使用流墨自有文案。 */
export const ABOUT_ITEMS: SettingsItem[] = [
  item('', 'flowink_about_changelog', SettingsItemKind.Action),
  item('', 'flowink_about_statistics', SettingsItemKind.Action),
  item('', 'flowink_about_title', SettingsItemKind.Action),
];

/** 「帮助」分组：流墨在线用户手册与应用导览。 */
export const HELP_ITEMS: SettingsItem[] = [
  item('', 'flowink_help_manual', SettingsItemKind.Action, 'flowink_help_manual_summary'),
  item('', 'flowink_help_tour', SettingsItemKind.Action, 'flowink_help_tour_summary'),
];

/**
 * 全部可导航分组（六个偏好分组加帮助、关于）。保留这个总表给单测做归属与入口检查。
 */
export const SETTINGS_GROUPS: SettingsGroup[] = PREFERENCE_GROUPS
  .concat([group('flowink_help', HELP_ITEMS), group('flowink_about', ABOUT_ITEMS)]);

/** 全部可导航条目（含帮助），用于动作清单与自有文案检查。 */
export function actionItems(): SettingsItem[] {
  const items: SettingsItem[] = [];
  for (const group of SETTINGS_GROUPS) {
    items.push(...group.items);
  }
  return items;
}

function item(key: string, titleResource: string, kind: SettingsItemKind, summaryResource: string = '',
  requiresPassword: boolean = false): SettingsItem {
  return new SettingsItem(key, titleResource, kind, summaryResource, requiresPassword);
}

function group(titleResource: string, items: SettingsItem[]): SettingsGroup {
  const result = new SettingsGroup();
  result.titleResource = titleResource;
  result.items = items;
  return result;
}

/** 全部设置项的键，按页面顺序。 */
export function allSettingKeys(): string[] {
  const keys: string[] = [];
  for (const group of SETTINGS_GROUPS) {
    for (const item of group.items) {
      if (item.key !== '') {
        keys.push(item.key);
      }
    }
  }
  return keys;
}

/**
 * 不在设置页里出现、由别处读写的键：排序在列表页的菜单里选，密保问题与答案在设置密码的弹窗里填，
 * 引导是否看完与最近检查更新的时间都是内部状态。“按分类隐藏归档”每个分类一份，也不在设置页。
 */
export const INTERNAL_SETTING_KEYS: string[] = [
  'sorting_column',
  'settings_password_question',
  'settings_password_answer',
  'pref_tour_complete',
  'last_update_check',
  // 备份文件夹由“同步和备份”子页读写，不在设置页里单独出现
  'backup_folder',
  // 清单转回文本时的两个选项，在转换弹窗里勾选，表单现在设置页
  'keep_checked',
  'show_checkmarks',
  // 代理提醒的登记表，由提醒功能内部维护
  'reminder_registry',
  'card_registry',
  // 提醒分区的“只看未过期提醒”开关，在列表页的更多选项里切换
  'settings_filter_past_reminders',
];

/** 设置页里没有出现、但数据层定义过的键（用于检查遗漏）。 */
export function missingSettingKeys(defined: string[]): string[] {
  const shown = new Set<string>(allSettingKeys());
  return defined.filter((key) => !shown.has(key) && !INTERNAL_SETTING_KEYS.includes(key)
    && !key.startsWith('settings_filter_archived_in_categories_'));
}
