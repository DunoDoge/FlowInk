/**
 * 设置项的名称与默认值。键名沿用安卓版的写法，便于与上游对照；默认值取自安卓版的设置页定义。
 * 这里只描述设置项本身，读写由 `Preferences.ets` 用 preferences 完成。
 */

export enum SettingKind {
  Boolean = 0,
  String = 1,
  Number = 2,
}

export class SettingSpec {
  key: string = '';
  kind: SettingKind = SettingKind.String;
  /** 默认值的文本形式；布尔值写 "true"/"false"。 */
  defaultValue: string = '';

  constructor(key: string = '', kind: SettingKind = SettingKind.String, defaultValue: string = '') {
    this.key = key;
    this.kind = kind;
    this.defaultValue = defaultValue;
  }
}

export const SETTING_LANGUAGE: string = 'settings_language';
export const SETTING_SORTING_COLUMN: string = 'sorting_column';
export const SETTING_CHECKED_ITEMS_BEHAVIOR: string = 'settings_checked_items_behavior';
export const SETTING_INSTANT_SEARCH: string = 'settings_instant_search';
export const SETTING_ENABLE_SWIPE: string = 'settings_enable_swipe';
export const SETTING_SWIPE_TO_TRASH: string = 'settings_swipe_to_trash';
export const SETTING_AUTO_LOCATION: string = 'settings_auto_location';
export const SETTING_MAX_VIDEO_SIZE: string = 'settings_max_video_size';
export const SETTING_COLORS_APP: string = 'settings_colors_app';
export const SETTING_FAB_EXPANSION_BEHAVIOR: string = 'settings_fab_expansion_behavior';
export const SETTING_ATTACHMENTS_ON_BOTTOM: string = 'settings_attachments_on_bottom';
export const SETTING_PRETTIFIED_DATES: string = 'settings_prettified_dates';
export const SETTING_DYNAMIC_MENU: string = 'settings_dynamic_menu';
export const SETTING_SHOW_CATEGORY_COUNT: string = 'settings_show_category_count';
export const SETTING_SHOW_UNCATEGORIZED: string = 'settings_show_uncategorized';
export const SETTING_FILTER_PAST_REMINDERS: string = 'settings_filter_past_reminders';
export const SETTING_NAVDRAWER_ON_EXIT: string = 'settings_navdrawer_on_exit';
export const SETTING_NOTIFICATION_VIBRATION: string = 'settings_notification_vibration';
export const SETTING_NOTIFICATION_RINGTONE: string = 'settings_notification_ringtone';
export const SETTING_NOTIFICATION_SNOOZE_DELAY: string = 'settings_notification_snooze_delay';
export const SETTING_NOTIFICATION_SERVICE_LISTENER: string = 'settings_notification_service_listener';
export const SETTING_PASSWORD: string = 'settings_password';
export const SETTING_PASSWORD_ACCESS: string = 'settings_password_access';
export const SETTING_PASSWORD_QUESTION: string = 'settings_password_question';
export const SETTING_PASSWORD_ANSWER: string = 'settings_password_answer';
export const SETTING_ENABLE_FILE_LOGGING: string = 'settings_enable_file_logging';
export const SETTING_ACRA_ENABLE: string = 'acra.enable';
export const SETTING_BACKUP_FOLDER_URI: string = 'backup_folder';
export const SETTING_TOUR_COMPLETE: string = 'pref_tour_complete';
export const SETTING_LAST_UPDATE_CHECK: string = 'last_update_check';
export const SETTING_KEEP_CHECKED: string = 'keep_checked';
export const SETTING_KEEP_CHECKMARKS: string = 'show_checkmarks';
export const SETTING_REMINDER_REGISTRY: string = 'reminder_registry';
export const SETTING_CARD_REGISTRY: string = 'card_registry';
/**
 * 最近添加的列表卡片实例标识：桌面长按“编辑”未带实例参数时用它兜底定位。
 * 这是应用内部状态，不出现在设置页，因此不放进 SETTINGS（设置页要求列出全部设置项）。
 */
export const SETTING_LAST_LIST_FORM_ID: string = 'last_list_form_id';

/** 全部设置项。默认值与安卓版设置页的 `android:defaultValue` 一致；安卓版没有写默认值的按空字符串。 */
export const SETTINGS: SettingSpec[] = [
  new SettingSpec(SETTING_LANGUAGE, SettingKind.String, ''),
  new SettingSpec(SETTING_SORTING_COLUMN, SettingKind.String, 'title'),
  new SettingSpec(SETTING_CHECKED_ITEMS_BEHAVIOR, SettingKind.String, '0'),
  new SettingSpec(SETTING_INSTANT_SEARCH, SettingKind.Boolean, 'false'),
  new SettingSpec(SETTING_ENABLE_SWIPE, SettingKind.Boolean, 'true'),
  new SettingSpec(SETTING_SWIPE_TO_TRASH, SettingKind.Boolean, 'false'),
  new SettingSpec(SETTING_AUTO_LOCATION, SettingKind.Boolean, 'false'),
  new SettingSpec(SETTING_MAX_VIDEO_SIZE, SettingKind.String, ''),
  new SettingSpec(SETTING_COLORS_APP, SettingKind.String, 'strip'),
  new SettingSpec(SETTING_FAB_EXPANSION_BEHAVIOR, SettingKind.Boolean, 'false'),
  new SettingSpec(SETTING_ATTACHMENTS_ON_BOTTOM, SettingKind.Boolean, 'false'),
  new SettingSpec(SETTING_PRETTIFIED_DATES, SettingKind.Boolean, 'true'),
  new SettingSpec(SETTING_DYNAMIC_MENU, SettingKind.Boolean, 'true'),
  new SettingSpec(SETTING_SHOW_CATEGORY_COUNT, SettingKind.Boolean, 'true'),
  new SettingSpec(SETTING_SHOW_UNCATEGORIZED, SettingKind.Boolean, 'false'),
  new SettingSpec(SETTING_FILTER_PAST_REMINDERS, SettingKind.Boolean, 'false'),
  new SettingSpec(SETTING_NAVDRAWER_ON_EXIT, SettingKind.Boolean, 'false'),
  new SettingSpec(SETTING_NOTIFICATION_VIBRATION, SettingKind.Boolean, 'true'),
  new SettingSpec(SETTING_NOTIFICATION_RINGTONE, SettingKind.String, ''),
  new SettingSpec(SETTING_NOTIFICATION_SNOOZE_DELAY, SettingKind.String, '10'),
  new SettingSpec(SETTING_NOTIFICATION_SERVICE_LISTENER, SettingKind.Boolean, 'false'),
  new SettingSpec(SETTING_PASSWORD, SettingKind.String, ''),
  new SettingSpec(SETTING_PASSWORD_ACCESS, SettingKind.Boolean, 'false'),
  new SettingSpec(SETTING_PASSWORD_QUESTION, SettingKind.String, ''),
  new SettingSpec(SETTING_PASSWORD_ANSWER, SettingKind.String, ''),
  new SettingSpec(SETTING_ENABLE_FILE_LOGGING, SettingKind.Boolean, 'false'),
  new SettingSpec(SETTING_ACRA_ENABLE, SettingKind.Boolean, 'true'),
  new SettingSpec(SETTING_BACKUP_FOLDER_URI, SettingKind.String, ''),
  new SettingSpec(SETTING_TOUR_COMPLETE, SettingKind.Boolean, 'false'),
  new SettingSpec(SETTING_LAST_UPDATE_CHECK, SettingKind.String, '0'),
  new SettingSpec(SETTING_KEEP_CHECKED, SettingKind.Boolean, 'true'),
  new SettingSpec(SETTING_KEEP_CHECKMARKS, SettingKind.Boolean, 'true'),
  new SettingSpec(SETTING_REMINDER_REGISTRY, SettingKind.String, '{}'),
  new SettingSpec(SETTING_CARD_REGISTRY, SettingKind.String, '[]'),
];

/** 分类分区里“隐藏归档笔记”的开关键：安卓版按分类各存一份。 */
export function filterArchivedInCategoriesKey(categoryId: number): string {
  return `settings_filter_archived_in_categories_${categoryId}`;
}

/** 某个键的默认值；未知的键返回 null。 */
export function defaultOf(key: string): string | null {
  const spec = SETTINGS.find((candidate) => candidate.key === key);
  return spec === undefined ? null : spec.defaultValue;
}

/** 某个键的种类；未知的键按字符串处理。 */
export function kindOf(key: string): SettingKind {
  const spec = SETTINGS.find((candidate) => candidate.key === key);
  return spec === undefined ? SettingKind.String : spec.kind;
}

/** 把设置项的文本值解析成布尔值；无法识别时用默认值。 */
export function parseBooleanSetting(value: string | null, key: string): boolean {
  if (value === null) {
    return defaultOf(key) === 'true';
  }
  return value === 'true' || value === '1';
}

/** 把设置项的文本值解析成整数；无法识别时用默认值。 */
export function parseNumberSetting(value: string | null, key: string, fallback: number): number {
  if (value !== null && /^-?\d+$/.test(value)) {
    return Number(value);
  }
  const defaultValue = defaultOf(key);
  return defaultValue !== null && /^-?\d+$/.test(defaultValue) ? Number(defaultValue) : fallback;
}
