import { common } from '@kit.AbilityKit';
import { i18n } from '@kit.LocalizationKit';
import {
  getBooleanSetting,
  getSetting,
  initializePreferences,
  setBooleanSetting,
  setSetting,
} from 'data';
import {
  SETTING_ATTACHMENTS_ON_BOTTOM,
  SETTING_COLORS_APP,
  SETTING_DYNAMIC_MENU,
  SETTING_LANGUAGE,
  SETTING_NAVDRAWER_ON_EXIT,
  SETTING_NOTIFICATION_SNOOZE_DELAY,
  SETTING_PRETTIFIED_DATES,
  SETTING_SHOW_CATEGORY_COUNT,
  SETTING_SHOW_UNCATEGORIZED,
  SETTING_SORTING_COLUMN,
  SETTING_ENABLE_FILE_LOGGING,
  SETTING_ENABLE_SWIPE,
  SETTING_AUTO_LOCATION,
  SETTING_INSTANT_SEARCH,
  SETTING_SWIPE_TO_TRASH,
  SETTING_FAB_EXPANSION_BEHAVIOR,
  SETTING_CHECKED_ITEMS_BEHAVIOR,
  SETTING_KEEP_CHECKED,
  SETTING_KEEP_CHECKMARKS,
  SETTING_PASSWORD_ACCESS,
  SETTING_ACRA_ENABLE,
  SETTING_NOTIFICATION_VIBRATION,
  SETTING_NOTIFICATION_SERVICE_LISTENER,
} from 'data';
import { resolveEffectiveLanguageTag } from '../model/LocaleCatalog';

/**
 * 界面读取的设置项。值在启动时一次性读进来，改动后立即写回并更新这里的字段，
 * 页面用 `@Local` 之外的 `AppStorageV2` 共享同一个实例（见 `pages/Index.ets`）。
 */
@ObservedV2
export class AppSettings {
  @Trace language: string = '';
  @Trace colorScheme: string = 'strip';
  @Trace sortingColumn: string = 'title';
  @Trace dynamicMenu: boolean = true;
  @Trace showCategoryCount: boolean = true;
  @Trace showUncategorized: boolean = false;
  @Trace openDrawerOnExit: boolean = false;
  @Trace prettifiedDates: boolean = true;
  @Trace attachmentsOnBottom: boolean = false;
  @Trace enableSwipe: boolean = true;
  @Trace autoLocation: boolean = false;
  @Trace snoozeDelay: string = '10';
  @Trace fileLogging: boolean = false;
  @Trace instantSearch: boolean = false;
  @Trace fabExpansionBehavior: boolean = false;
  @Trace swipeToTrash: boolean = false;
  @Trace checkedBehavior: string = '0';
  @Trace keepCheckedOnConvert: boolean = true;
  @Trace keepMarksOnConvert: boolean = true;
  /** 允许免密码访问：开启后锁定的笔记在列表里照常显示正文与缩略图。 */
  @Trace passwordAccess: boolean = false;
  /** 提醒通知的振动开关。 */
  @Trace vibration: boolean = true;
  /** 重启后恢复通知监听。 */
  @Trace notificationPersistence: boolean = false;
  /** 错误报告（安卓版 acra.enable）：端口没有上报实现，只保留设置项。 */
  @Trace errorReporting: boolean = true;
}

let context: common.Context | null = null;

/** 记住应用上下文，供后续写入设置用。 */
export function initializeSettings(appContext: common.Context): void {
  context = appContext;
}

function requireContext(): common.Context {
  if (context === null) {
    throw new Error('设置尚未初始化');
  }
  return context;
}

/** 从首选项读出全部设置项。 */
export async function loadSettings(): Promise<AppSettings> {
  await initializePreferences(requireContext());
  const settings = new AppSettings();
  settings.language = await getSetting(SETTING_LANGUAGE);
  settings.colorScheme = await getSetting(SETTING_COLORS_APP);
  settings.sortingColumn = await getSetting(SETTING_SORTING_COLUMN);
  settings.dynamicMenu = await getBooleanSetting(SETTING_DYNAMIC_MENU);
  settings.showCategoryCount = await getBooleanSetting(SETTING_SHOW_CATEGORY_COUNT);
  settings.showUncategorized = await getBooleanSetting(SETTING_SHOW_UNCATEGORIZED);
  settings.openDrawerOnExit = await getBooleanSetting(SETTING_NAVDRAWER_ON_EXIT);
  settings.prettifiedDates = await getBooleanSetting(SETTING_PRETTIFIED_DATES);
  settings.attachmentsOnBottom = await getBooleanSetting(SETTING_ATTACHMENTS_ON_BOTTOM);
  settings.enableSwipe = await getBooleanSetting(SETTING_ENABLE_SWIPE);
  settings.autoLocation = await getBooleanSetting(SETTING_AUTO_LOCATION);
  settings.snoozeDelay = await getSetting(SETTING_NOTIFICATION_SNOOZE_DELAY);
  settings.fileLogging = await getBooleanSetting(SETTING_ENABLE_FILE_LOGGING);
  settings.instantSearch = await getBooleanSetting(SETTING_INSTANT_SEARCH);
  settings.fabExpansionBehavior = await getBooleanSetting(SETTING_FAB_EXPANSION_BEHAVIOR);
  settings.swipeToTrash = await getBooleanSetting(SETTING_SWIPE_TO_TRASH);
  settings.checkedBehavior = await getSetting(SETTING_CHECKED_ITEMS_BEHAVIOR);
  settings.keepCheckedOnConvert = await getBooleanSetting(SETTING_KEEP_CHECKED);
  settings.keepMarksOnConvert = await getBooleanSetting(SETTING_KEEP_CHECKMARKS);
  settings.passwordAccess = await getBooleanSetting(SETTING_PASSWORD_ACCESS);
  settings.vibration = await getBooleanSetting(SETTING_NOTIFICATION_VIBRATION);
  settings.notificationPersistence = await getBooleanSetting(SETTING_NOTIFICATION_SERVICE_LISTENER);
  settings.errorReporting = await getBooleanSetting(SETTING_ACRA_ENABLE);
  return settings;
}

/**
 * 切换界面语言，立即生效（不需要重启）。空字符串表示跟随系统，
 * 此时用系统的语言调 `setLanguage`，效果与跟随系统一致。
 */
export async function changeLanguage(settings: AppSettings, language: string): Promise<void> {
  settings.language = language;
  await setSetting(SETTING_LANGUAGE, language);
  const target = resolveEffectiveLanguageTag(language, i18n.System.getSystemLocale());
  i18n.System.setAppPreferredLanguage(target);
  await requireContext().getApplicationContext().setLanguage(target);
}

/** 修改一个开关型设置项。 */
export async function changeSwitch(settings: AppSettings, key: string, value: boolean): Promise<void> {
  await setBooleanSetting(key, value);
  switch (key) {
    case SETTING_DYNAMIC_MENU:
      settings.dynamicMenu = value;
      break;
    case SETTING_SHOW_CATEGORY_COUNT:
      settings.showCategoryCount = value;
      break;
    case SETTING_SHOW_UNCATEGORIZED:
      settings.showUncategorized = value;
      break;
    case SETTING_NAVDRAWER_ON_EXIT:
      settings.openDrawerOnExit = value;
      break;
    case SETTING_PRETTIFIED_DATES:
      settings.prettifiedDates = value;
      break;
    case SETTING_ATTACHMENTS_ON_BOTTOM:
      settings.attachmentsOnBottom = value;
      break;
    case SETTING_ENABLE_SWIPE:
      settings.enableSwipe = value;
      break;
    case SETTING_AUTO_LOCATION:
      settings.autoLocation = value;
      break;
    case SETTING_ENABLE_FILE_LOGGING:
      settings.fileLogging = value;
      break;
    case SETTING_INSTANT_SEARCH:
      settings.instantSearch = value;
      break;
    case SETTING_FAB_EXPANSION_BEHAVIOR:
      settings.fabExpansionBehavior = value;
      break;
    case SETTING_SWIPE_TO_TRASH:
      settings.swipeToTrash = value;
      break;
    case SETTING_KEEP_CHECKED:
      settings.keepCheckedOnConvert = value;
      break;
    case SETTING_KEEP_CHECKMARKS:
      settings.keepMarksOnConvert = value;
      break;
    case SETTING_ACRA_ENABLE:
      settings.errorReporting = value;
      break;
    case SETTING_PASSWORD_ACCESS:
      settings.passwordAccess = value;
      break;
    case SETTING_NOTIFICATION_VIBRATION:
      settings.vibration = value;
      break;
    case SETTING_NOTIFICATION_SERVICE_LISTENER:
      settings.notificationPersistence = value;
      break;
    default:
      break;
  }
}

/**
 * 开关型设置项的界面显示值。集中在这里而不是页面里，避免新增开关时漏掉显示分支，
 * 导致“已保存但开关永远显示关闭”。
 */
export function switchStateOf(settings: AppSettings, key: string): boolean {
  switch (key) {
    case SETTING_DYNAMIC_MENU:
      return settings.dynamicMenu;
    case SETTING_SHOW_CATEGORY_COUNT:
      return settings.showCategoryCount;
    case SETTING_SHOW_UNCATEGORIZED:
      return settings.showUncategorized;
    case SETTING_NAVDRAWER_ON_EXIT:
      return settings.openDrawerOnExit;
    case SETTING_PRETTIFIED_DATES:
      return settings.prettifiedDates;
    case SETTING_ATTACHMENTS_ON_BOTTOM:
      return settings.attachmentsOnBottom;
    case SETTING_ENABLE_SWIPE:
      return settings.enableSwipe;
    case SETTING_AUTO_LOCATION:
      return settings.autoLocation;
    case SETTING_ENABLE_FILE_LOGGING:
      return settings.fileLogging;
    case SETTING_ACRA_ENABLE:
      return settings.errorReporting;
    case SETTING_FAB_EXPANSION_BEHAVIOR:
      return settings.fabExpansionBehavior;
    case SETTING_SWIPE_TO_TRASH:
      return settings.swipeToTrash;
    case SETTING_INSTANT_SEARCH:
      return settings.instantSearch;
    case SETTING_NOTIFICATION_VIBRATION:
      return settings.vibration;
    case SETTING_NOTIFICATION_SERVICE_LISTENER:
      return settings.notificationPersistence;
    case SETTING_PASSWORD_ACCESS:
      return settings.passwordAccess;
    default:
      return false;
  }
}

/** 修改排序方式。 */
export async function changeSorting(settings: AppSettings, column: string): Promise<void> {
  settings.sortingColumn = column;
  await setSetting(SETTING_SORTING_COLUMN, column);
}

/**
 * 应用启动时按设置切换语言。要在窗口与页面加载完成之后调用。
 *
 * “跟随系统”也显式设置一次，因为系统语言可能是尚未启用的语言；由语言目录把
 * 它映射到已启用语言（未匹配时英文），不能把这个选择交给资源系统随部分译文走。
 */
export async function applyLanguageSetting(settings: AppSettings): Promise<void> {
  const target = resolveEffectiveLanguageTag(settings.language, i18n.System.getSystemLocale());
  i18n.System.setAppPreferredLanguage(target);
  await requireContext().getApplicationContext().setLanguage(target);
}
