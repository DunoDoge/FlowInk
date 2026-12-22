import { common } from '@kit.AbilityKit';
import { bundleManager } from '@kit.AbilityKit';
import { i18n } from '@kit.LocalizationKit';
import { curves, promptAction, window } from '@kit.ArkUI';
import { AppHint } from '../components/CommonComponents';
import { CenteredDialog } from '../components/CenteredDialog';
import { CategoryEditor, CategoryEditorController } from '../components/CategoryEditor';
import {
  AppSettings,
  changeSorting,
  applyLanguageSetting,
  initializeSettings,
  loadSettings,
} from '../common/AppSettings';
import {
  ReminderSpec,
  ShareRecord,
  cancelPinnedNote,
  fileUriOf,
  logInfo,
  initializeLogging,
  publishReminder,
  requestNotificationPermission,
  setFileLogging,
  share,
} from 'platform';
import {
  ENVELOPE_PREFIX,
  NoteSection,
  allNotes,
  attachmentPath,
  categories,
  countNotes,
  decryptContent,
  encryptContent,
  filterArchivedInCategoriesKey,
  getBooleanSetting,
  getSetting,
  hasPassword,
  initializeDatabase,
  initializePreferences,
  isUnlocked,
  listNotes,
  listTags,
  noteById,
  notesByTag,
  notesWithUncompletedChecklist,
  offDataChanged,
  onDataChanged,
  registerTags,
  saveNote,
  searchNotes,
  setBooleanSetting,
  setSetting,
  deleteNote,
} from 'data';
import {
  SETTING_FAB_EXPANSION_BEHAVIOR, SETTING_FILTER_PAST_REMINDERS, SETTING_LAST_UPDATE_CHECK,
  SETTING_PASSWORD_ACCESS, SETTING_REMINDER_REGISTRY, SETTING_SHOW_CATEGORY_COUNT, SETTING_TOUR_COMPLETE,
} from 'data';
import {
  Attachment,
  Category,
  Note,
  Tag,
  mergeNotes,
  mergeTagCatalog,
  planTagging,
  preselectedTagIndexes,
  removeTags,
  tagLabel,
} from 'domain';
import BuildProfile from 'entry/BuildProfile';
import { shouldShowChangelog, shouldShowTour } from '../model/Onboarding';
import { currentLayoutDirection } from '../common/LanguageRuntime';
import { RELEASE_NOTES } from '../model/ReleaseNotes';
import { shouldRequirePasswordOnStart } from '../model/LockRules';
import {
  SORT_OPTIONS,
  SortOption,
  DatePrefix,
  NoteListItem,
  ListItemOptions,
  SwipeAction,
  argbCss,
  colorModeOf,
  displayCopies,
  fabAllowed as fabVisible,
  listItemOf,
  maskingStateOf,
  noteRowKey,
  saveSourceOf,
  showsArchive as archiveVisible,
  showsUnarchive as unarchiveVisible,
  sortColumnOf,
  swipeAction,
  viewModeOf,
} from '../model/ListModel';
import { UndoEntry, UndoKind, UndoState, snapshotOf } from '../model/Undo';
import {
  MenuEntry,
  MenuOptions,
  SectionCount,
  buildMenu,
  visibleEntries,
} from '../model/Navigation';
import { ReminderRegistry } from '../model/ReminderRegistry';
import {
  DrawerCategoryRow,
  drawerCategoryColor,
  drawerCategoryRowKey,
  drawerCategoryRows,
  shouldResetNavigation,
} from '../model/DrawerCategories';
import { notificationText, reminderBodyOf } from '../model/NotificationRules';
import { isAcceptableReminder } from '../model/ReminderRules';
import { shareRecords } from '../model/ShareRules';
import { refreshCards as refreshWidgetCards } from '../common/CardRefresh';
import { localizedAppName } from '../common/AppName';
import {
  LAUNCH_EVENT,
  PENDING_NEW_NOTE,
  PENDING_OPEN_NOTE,
  PENDING_SHOW_LIST,
  PENDING_TAG,
  PENDING_TAKE_PHOTO,
} from '../entryability/ShareLaunch';
import {
  FAB_ANIMATION_DURATION,
  FAB_EDGE_MARGIN,
  FAB_MAIN_SIZE,
  FAB_MINI_RIGHT_MARGIN,
  FAB_MINI_SIZE,
  FabCommand,
  FabGesture,
  FabItem,
  fabCommand,
  fabMiniBottomMargin,
  fabTravel,
} from '../model/FabMenuRules';

/** 位移过冲，与安卓 OvershootInterpolator 的观感一致。 */
const FAB_OVERSHOOT_CURVE = curves.cubicBezierCurve(0.175, 0.885, 0.32, 1.275);

/** 一个快捷新建入口的展示信息，item 同时决定它的动作和动画位置。 */
class FabItemEntry {
  item: FabItem;
  icon: Resource;
  label: Resource;
  color: Resource;

  constructor(item: FabItem, icon: Resource, label: Resource, color: Resource) {
    this.item = item;
    this.icon = icon;
    this.label = label;
    this.color = color;
  }
}

/** 抽屉的一行入口（任务 13.2：顺序与图标对齐安卓版 arrays.xml）。 */
class DrawerEntry {
  section: NoteSection = NoteSection.Notes;
  categoryId: number = 0;
  icon: Resource = $r('app.media.ic_file_document_black_48dp');
  label: Resource = $r('app.string.notes');

  constructor(section: NoteSection, categoryId: number, icon: Resource, label: Resource) {
    this.section = section;
    this.categoryId = categoryId;
    this.icon = icon;
    this.label = label;
  }
}

/**
 * 主界面（任务 4.1、4.2、4.3 与任务组 5、任务组 13）：
 * 侧边栏加笔记列表。颜色、尺寸、字号与图标取自安卓版映射（docs/ui-baseline.md）。
 *
 * 列表的展示与操作规则在 `model/ListModel.ets`、`model/Undo.ets` 里（有主机单测）；
 * 这里负责取数、渲染与把操作写回数据库。
 */
@Entry
@ComponentV2
struct Index {
  @Local settings: AppSettings = new AppSettings();
  @Local section: NoteSection = NoteSection.Notes;
  @Local categoryId: number = 0;
  /** 分类分区的标题显示分类名（安卓版 Navigation.getCategory 的标题）。 */
  @Local categoryTitle: string = '';
  @Local drawerOpen: boolean = false;
  @Local fabExpanded: boolean = false;
  @Local expandedView: boolean = true;
  /** 原始笔记（保存路径只读它，锁定笔记的正文保持密文）。 */
  @Local notes: Note[] = [];
  /** 渲染用的展示副本：访问密码开启且已解锁时，锁定笔记的正文是解密后的明文。 */
  @Local displayNotes: Note[] = [];
  @Local selectedIds: number[] = [];
  @Local searching: boolean = false;
  @Local searchText: string = '';
  @Local undoMessage: string = '';
  @Local mergeVisible: boolean = false;
  @Local bulkReminderVisible: boolean = false;
  @Local bulkAt: number = 0;
  @Local bulkCategoryVisible: boolean = false;
  @Local bulkCategoryOptions: Category[] = [];
  @Local bulkTagsVisible: boolean = false;
  @Local bulkTagList: Tag[] = [];
  @Local bulkTagSelected: number[] = [];
  /** 排序菜单的文字，取自 `sortable_columns_human_readable` 数组资源。 */
  @Local sortLabels: string[] = [];
  /** 归档、提醒、回收站、未分类四个分区的笔记数量，驱动抽屉的动态菜单。 */
  @Local sectionCounts: SectionCount[] = [];
  /** 抽屉里的分类列表（数据层 `categories()` 的名称顺序）。 */
  @Local drawerCategories: Category[] = [];
  /** 抽屉里长按分类打开的编辑弹层。 */
  @Local categoryEditorVisible: boolean = false;
  @Local editingCategory: Category | null = null;
  /** 编辑弹层的返回键入口：系统返回先交给弹层关掉内层弹层。 */
  private categoryEditorController: CategoryEditorController = new CategoryEditorController();
  /** 提醒分区是否只看过期之前的提醒（安卓版 menu_filter / menu_filter_remove）。 */
  @Local filterPastReminders: boolean = false;
  /** 分类分区是否隐藏已归档笔记（安卓版 menu_filter_category，按分类各存一份设置）。 */
  @Local filterArchivedInCategory: boolean = false;
  private undo: UndoState = new UndoState();
  private context: common.UIAbilityContext | null = null;
  /** 被密码验证拦下、等着从密码页回来再执行的操作。 */
  private pendingGuardedAction: (() => void) | null = null;
  /** 首次加载完成前不响应页面回调，避免数据库/设置尚未初始化时取数。 */
  private bootstrapped: boolean = false;
  /** 上次 reload 时的遮蔽状态；从设置页或密码页回来时据此判断要不要重建列表。 */
  private lastMaskingState: string = '';
  /** 数据变化后卡片刷新的防抖定时器。 */
  private cardRefreshTimer: number = -1;
  /** 卡片/快捷方式意图的实时回调；留在前台时也在 onNewWant 后立刻消费。 */
  private launchHandler: () => void = () => {
    this.consumeLaunchIntent();
  };
  /** 数据变更回调：保存/归档/回收站/删除后刷新列表与卡片。 */
  private dataChangeHandler: () => void = () => {
    if (!this.bootstrapped) {
      return;
    }
    this.reload().catch(() => {
      logInfo('Index', '数据变化后刷新列表失败');
    });
    // 数据变化后立即刷新桌面卡片（设计 D5：约 300ms 防抖，避免连续操作重复推送）
    this.scheduleRefreshCards();
  };

  aboutToAppear(): void {
    this.loadSortLabels();
    this.bootstrap().catch(() => {
      logInfo('Index', '初始化失败');
    });
    const host = this.getUIContext().getHostContext() as common.UIAbilityContext;
    host.eventHub.on(LAUNCH_EVENT, this.launchHandler);
    this.subscribeDataChanges();
  }

  onPageShow(): void {
    this.fabExpanded = false;
    this.consumeLaunchIntent();
    // 在笔记页新建分类后回到列表：抽屉的分类行要立即出现
    if (this.bootstrapped) {
      this.routeOnboarding().catch(() => {
        logInfo('Index', '页面显示后检查导览与更新日志失败');
      });
      this.refreshDrawerCategories().catch(() => {
        logInfo('Index', '刷新抽屉分类失败');
      });
      this.syncShowCategoryCount().catch(() => {
        logInfo('Index', '同步分类计数设置失败');
      });
      this.refreshFabExpansionBehavior().catch(() => {
        logInfo('Index', '同步悬浮按钮设置失败');
      });
    }
    this.refreshPasswordAccess().catch(() => {
      logInfo('Index', '同步访问密码设置失败');
    });
    this.reloadIfMaskingChanged().catch(() => {
      logInfo('Index', '遮蔽状态变化后刷新失败');
    });
    // 页面可能被复用/重建过，重新订阅一次，保证数据变化时仍能刷新卡片
    this.subscribeDataChanges();
    this.refreshCards().catch(() => {
      logInfo('Index', '页面显示后刷新卡片失败');
    });
    this.resumeGuardedAction();
    this.applyStatusBar(this.selectedIds.length > 0);
  }

  /** 订阅数据变更事件；先清掉旧订阅，避免重建页面后回调叠加或丢失。 */
  private subscribeDataChanges(): void {
    offDataChanged();
    onDataChanged(this.dataChangeHandler);
  }

  /** 设置页改过“展开按钮的行为”后，列表页必须立刻使用新值（两个页面各有设置实例）。 */
  private async refreshFabExpansionBehavior(): Promise<void> {
    const value = await getBooleanSetting(SETTING_FAB_EXPANSION_BEHAVIOR);
    if (value !== this.settings.fabExpansionBehavior) {
      this.settings.fabExpansionBehavior = value;
    }
  }

  /** 设置页可能改过「访问时需输入密码」；回来后同步遮蔽规则并刷新卡片。 */
  private async refreshPasswordAccess(): Promise<void> {
    if (!this.bootstrapped) {
      return;
    }
    const access = await getBooleanSetting(SETTING_PASSWORD_ACCESS);
    if (access !== this.settings.passwordAccess) {
      this.settings.passwordAccess = access;
      await this.reload();
      // 卡片不展示锁定正文，但要让登记的签名随遮蔽状态更新，避免保留旧内容
      await this.refreshCards();
    }
  }

  /** 从密码页解锁回来（或关闭访问密码）时遮蔽状态变化，列表要立即重建，不能等重启。 */
  private async reloadIfMaskingChanged(): Promise<void> {
    if (!this.bootstrapped) {
      return;
    }
    if (this.maskingState() !== this.lastMaskingState) {
      await this.reload();
    }
  }

  /** 当前列表行的遮蔽状态（访问密码开关 + 本次是否已解锁）。 */
  private maskingState(): string {
    return maskingStateOf(this.settings.passwordAccess, isUnlocked());
  }

  /** 多选操作条出现时状态栏换成黑色（安卓版 ActionMode 的表现）。 */
  @Monitor('selectedIds')
  onSelectionChanged(): void {
    this.applyStatusBar(this.selectedIds.length > 0);
  }

  /** 多选、撤销条、抽屉或不可用分区出现时，快捷菜单统一收起（安卓版隐藏 FAB 前先收起）。 */
  @Monitor('selectedIds', 'drawerOpen', 'section', 'undoMessage')
  onFabEnvironmentChanged(): void {
    if (!this.fabAllowed()) {
      this.fabExpanded = false;
    }
  }

  private async applyStatusBar(selecting: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    const argb = context.resourceManager.getColorSync($r('app.color.colorPrimaryDark').id);
    const primaryDark = `#${argb.toString(16).padStart(8, '0').toUpperCase()}`;
    const mainWindow = await window.getLastWindow(context);
    mainWindow.setWindowSystemBarProperties({
      statusBarColor: selecting ? '#FF000000' : primaryDark,
      statusBarContentColor: '#FFFFFFFF',
    });
  }

  /** 数组资源不能直接交给 Text，取出来存成普通字符串。 */
  private loadSortLabels(): void {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.sortLabels = context.resourceManager
      .getStringArrayValueSync($r('app.strarray.sortable_columns_human_readable'));
  }

  /** 数据变化后刷新已添加的卡片（任务 11.3）。 */
  private async refreshCards(): Promise<void> {
    if (!this.bootstrapped) {
      return;
    }
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    await refreshWidgetCards(context);
  }

  /** 防抖的卡片刷新：一次数据变化（含批量操作）只推送最后一次。 */
  private scheduleRefreshCards(): void {
    if (this.cardRefreshTimer !== -1) {
      clearTimeout(this.cardRefreshTimer);
    }
    this.cardRefreshTimer = setTimeout(() => {
      this.cardRefreshTimer = -1;
      this.refreshCards().catch(() => {
        logInfo('Index', '刷新卡片失败');
      });
    }, 300);
  }

  /** 处理启动来源留下的意图（任务 10.2、10.3、10.4）。 */
  private consumeLaunchIntent(): void {
    if (AppStorage.get<boolean>(PENDING_SHOW_LIST) === true) {
      AppStorage.delete(PENDING_SHOW_LIST);
      const top = this.getUIContext().getRouter().getState();
      if (top !== undefined && top.name !== 'Index') {
        this.getUIContext().getRouter().back({ url: 'pages/Index' });
      }
      return;
    }
    const noteId = AppStorage.get<number>(PENDING_OPEN_NOTE);
    if (noteId !== undefined) {
      AppStorage.delete(PENDING_OPEN_NOTE);
      this.getUIContext().getRouter().pushUrl({ url: 'pages/EditPage', params: { noteId: noteId } });
      return;
    }
    if (AppStorage.get<boolean>(PENDING_NEW_NOTE) === true) {
      AppStorage.delete(PENDING_NEW_NOTE);
      this.getUIContext().getRouter().pushUrl({ url: 'pages/EditPage', params: {} });
      return;
    }
    if (AppStorage.get<boolean>(PENDING_TAKE_PHOTO) === true) {
      AppStorage.delete(PENDING_TAKE_PHOTO);
      this.getUIContext().getRouter().pushUrl({ url: 'pages/EditPage', params: { capture: 'photo' } });
      return;
    }
    const tag = AppStorage.get<string>(PENDING_TAG);
    if (tag !== undefined) {
      AppStorage.delete(PENDING_TAG);
      this.searchText = tag;
      this.searching = true;
      this.reload();
    }
  }

  aboutToDisappear(): void {
    this.commitUndo();
    if (this.cardRefreshTimer !== -1) {
      clearTimeout(this.cardRefreshTimer);
      this.cardRefreshTimer = -1;
    }
    const host = this.getUIContext().getHostContext() as common.UIAbilityContext;
    host.eventHub.off(LAUNCH_EVENT, this.launchHandler);
    offDataChanged();
  }

  private async bootstrap(): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.context = context;
    initializeLogging(context);
    initializeSettings(context);
    await initializePreferences(context);
    this.settings = await loadSettings();
    await applyLanguageSetting(this.settings);
    setFileLogging(this.settings.fileLogging);
    await initializeDatabase(context);
    this.filterPastReminders = await getBooleanSetting(SETTING_FILTER_PAST_REMINDERS);
    logInfo('Index', '主界面已就绪');
    this.bootstrapped = true;
    // 设置了密码且打开了「访问时需输入密码」时，启动先要求输入密码（任务 8.2，安卓 MainActivity.checkPassword）
    const passwordSet = await hasPassword(context);
    const requestPasswordOnAccess = await getBooleanSetting(SETTING_PASSWORD_ACCESS);
    if (shouldRequirePasswordOnStart(passwordSet, requestPasswordOnAccess)) {
      this.getUIContext().getRouter().pushUrl({
        url: 'pages/PasswordPage',
        params: { unlock: true, startup: true },
      });
    }
    await this.routeOnboarding();
    await this.reload();
    // 冷启动时 onPageShow 通常早于 bootstrap 完成，被 bootstrapped 守卫跳过；这里补一次卡片刷新
    try {
      await this.refreshCards();
    } catch (error) {
      logInfo('Index', '启动后刷新卡片失败');
    }
  }

  private async routeOnboarding(): Promise<void> {
    const info = bundleManager.getBundleInfoForSelfSync(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT);
    const debug = BuildProfile.DEBUG;
    const tourComplete = await getBooleanSetting(SETTING_TOUR_COMPLETE);
    if (shouldShowTour(tourComplete, debug)) {
      this.getUIContext().getRouter().pushUrl({ url: 'pages/TourPage' });
      return;
    }
    const lastVersion = await getSetting(SETTING_LAST_UPDATE_CHECK);
    if (shouldShowChangelog(lastVersion, info.versionName, debug, RELEASE_NOTES.length > 1)) {
      this.getUIContext().getRouter().pushUrl({ url: 'pages/ChangelogPage' });
      return;
    }
    if (lastVersion !== info.versionName) {
      await setSetting(SETTING_LAST_UPDATE_CHECK, info.versionName);
    }
  }

  private listOptions(): ListItemOptions {
    const options = new ListItemOptions();
    options.viewMode = viewModeOf(this.expandedView);
    options.colorMode = colorModeOf(this.settings.colorScheme);
    options.prettifiedDates = this.settings.prettifiedDates;
    options.sortColumn = sortColumnOf(this.settings.sortingColumn);
    options.section = this.section;
    options.passwordAccess = this.settings.passwordAccess;
    options.locale = i18n.System.getAppPreferredLanguage();
    return options;
  }

  private itemOf(note: Note): NoteListItem {
    return listItemOf(note, this.listOptions(), Date.now());
  }

  private async reload(): Promise<void> {
    const sort = sortColumnOf(this.settings.sortingColumn);
    const text = this.searchText.trim();
    let loaded: Note[];
    if (this.searching && text !== '') {
      loaded = await searchNotes(this.section, text, this.categoryId, sort);
    } else {
      loaded = await listNotes(this.section, sort, this.categoryId, this.filterPastReminders, Date.now(),
        this.section === NoteSection.Category && this.filterArchivedInCategory);
    }
    this.notes = loaded;
    // 展示副本只用于渲染：保存路径（归档/回收站/分类/撤销等）继续用 this.notes 里的原始笔记，
    // 避免把解密后的明文写回锁定笔记（设计 D1）。
    const decrypted = new Map<string, string>();
    if (this.settings.passwordAccess && isUnlocked()) {
      for (const note of loaded) {
        if (!note.locked || !note.content.startsWith(ENVELOPE_PREFIX)) {
          continue;
        }
        const plain = await decryptContent(note.content);
        if (plain !== null) {
          decrypted.set(note.content, plain);
        }
      }
    }
    this.displayNotes = displayCopies(loaded, this.settings.passwordAccess, isUnlocked(), decrypted);
    this.lastMaskingState = this.maskingState();
    await this.refreshSectionCounts();
    await this.refreshDrawerCategories();
  }

  /** 设置页可能改过「显示分类计数」；回到列表时同步，抽屉的徽标立即跟着变。 */
  private async syncShowCategoryCount(): Promise<void> {
    const show = await getBooleanSetting(SETTING_SHOW_CATEGORY_COUNT);
    if (show !== this.settings.showCategoryCount) {
      this.settings.showCategoryCount = show;
    }
  }

  /** 抽屉里的分类行随列表一起刷新（保存、删除分类后计数与名称都会变）。 */
  private async refreshDrawerCategories(): Promise<void> {
    this.drawerCategories = await categories();
  }

  /** 各分区的笔记数量，供动态菜单决定隐藏哪些空入口（安卓版 DynamicNavigationLookupTable）。 */
  private async refreshSectionCounts(): Promise<void> {
    const sections: number[] = [NoteSection.Archive, NoteSection.Reminders, NoteSection.Trash, NoteSection.Uncategorized];
    const counts: SectionCount[] = [];
    for (const section of sections) {
      const counted = new SectionCount();
      counted.section = section;
      counted.count = await countNotes(section, 0);
      counts.push(counted);
    }
    this.sectionCounts = counts;
  }

  private async changeSection(section: NoteSection, categoryId: number): Promise<void> {
    this.commitUndo();
    this.section = section;
    this.categoryId = categoryId;
    this.categoryTitle = '';
    this.selectedIds = [];
    this.drawerOpen = false;
    // 分类的“隐藏归档”按分类各存一份，切换后读回该分类的设置
    if (section === NoteSection.Category) {
      const list = await categories();
      const found = list.find((category: Category) => category.id === categoryId);
      this.categoryTitle = found === undefined ? '' : found.name;
      this.filterArchivedInCategory = await getBooleanSetting(filterArchivedInCategoriesKey(categoryId));
    } else {
      this.filterArchivedInCategory = false;
    }
    await this.reload();
  }

  /** 抽屉入口（任务 13.5）：顺序与安卓版 arrays.xml 一致——Notes、Archive、Reminders、Trash、Uncategorized。 */
  private drawerEntries(): DrawerEntry[] {
    const options = new MenuOptions();
    options.dynamic = this.settings.dynamicMenu;
    options.showUncategorized = this.settings.showUncategorized;
    const visible = visibleEntries(buildMenu(this.sectionCounts, [], options))
      .map((entry: MenuEntry) => entry.section);
    const all: DrawerEntry[] = [
      new DrawerEntry(NoteSection.Notes, 0, $r('app.media.ic_file_document_black_48dp'), $r('app.string.notes')),
      new DrawerEntry(NoteSection.Archive, 0, $r('app.media.ic_archive_black_48dp'), $r('app.string.archive')),
      new DrawerEntry(NoteSection.Reminders, 0, $r('app.media.ic_alarm_black_48dp'), $r('app.string.reminders')),
      new DrawerEntry(NoteSection.Trash, 0, $r('app.media.ic_delete_black_48dp'), $r('app.string.trash')),
      new DrawerEntry(NoteSection.Uncategorized, 0,
        $r('app.media.ic_folder_open_black_48dp'), $r('app.string.settings_show_uncategorized')),
    ];
    return all.filter((entry: DrawerEntry) => visible.includes(entry.section));
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      SideBarContainer(SideBarContainerType.Overlay) {
        this.sidebar()
        this.content()
      }
      .showSideBar(this.drawerOpen)
      .showControlButton(false)
      .onChange((shown: boolean) => {
        this.drawerOpen = shown;
      })
      .sideBarWidth($r('app.float.navigation_drawer_width'))
      .minContentWidth('60%')
      .width('100%')
      .height('100%')

      if (this.anyIndexSheet()) {
        CenteredDialog({
          cardWidth: '80%',
          maxCardHeight: '80%',
          onDismiss: () => {
            this.closeIndexSheets();
          },
        }) {
          this.indexSheetBody()
        }
      }

      // 长按抽屉分类打开的编辑弹层：放在最外层 Stack，遮罩才能同时盖住内容区与抽屉
      if (this.categoryEditorVisible && this.editingCategory !== null) {
        CategoryEditor({
          initialCategory: this.editingCategory,
          createOnly: false,
          controller: this.categoryEditorController,
          onSaved: (category: Category) => {
            this.closeCategoryEditor();
            this.onCategorySaved(category).catch(() => {
              logInfo('Index', '分类保存后刷新失败');
            });
          },
          onDeleted: (categoryId: number) => {
            this.closeCategoryEditor();
            this.onCategoryDeleted(categoryId).catch(() => {
              logInfo('Index', '分类删除后刷新失败');
            });
          },
          onCancel: () => {
            this.closeCategoryEditor();
          },
        })
      }
    }
    .width('100%')
    .height('100%')
    .direction(currentLayoutDirection())
  }

  /** 关闭抽屉里的分类编辑弹层。 */
  private closeCategoryEditor(): void {
    this.categoryEditorVisible = false;
    this.editingCategory = null;
  }

  private openCategoryEditor(category: Category): void {
    this.commitUndo();
    this.editingCategory = category;
    this.categoryEditorVisible = true;
  }

  /** 改名或改色后刷新分类行与列表（每行的分类色条取笔记里的分类副本）；正在浏览该分类时同步标题。 */
  private async onCategorySaved(category: Category): Promise<void> {
    if (this.section === NoteSection.Category && this.categoryId === (category.id ?? 0)) {
      this.categoryTitle = category.name;
    }
    await this.reload();
  }

  /** 删除分类后：删的是当前分类就回「笔记」，否则只刷新抽屉与列表。 */
  private async onCategoryDeleted(categoryId: number): Promise<void> {
    if (shouldResetNavigation(this.section, this.categoryId, categoryId)) {
      await this.changeSection(NoteSection.Notes, 0);
      return;
    }
    await this.reload();
  }

  private anyIndexSheet(): boolean {
    return this.bulkCategoryVisible || this.bulkTagsVisible || this.bulkReminderVisible || this.mergeVisible;
  }

  private closeIndexSheets(): void {
    this.bulkCategoryVisible = false;
    this.bulkTagsVisible = false;
    this.bulkReminderVisible = false;
    this.mergeVisible = false;
  }

  /** 列表页四个半模态共用一个 bindSheet（同组件多次 bindSheet 只有最后一个生效）。 */
  @Builder
  indexSheetBody() {
    if (this.bulkCategoryVisible) {
      this.bulkCategorySheet()
    } else if (this.bulkTagsVisible) {
      this.bulkTagsSheet()
    } else if (this.bulkReminderVisible) {
      this.bulkReminderSheet()
    } else {
      this.mergeSheet()
    }
  }

  @Builder
  sidebar() {
    Column() {
      Stack({ alignContent: Alignment.BottomStart }) {
        Image($r('app.media.material_wall'))
          .width('100%')
          .height('100%')
          .objectFit(ImageFit.Cover)
        Text($r('app.string.app_name'))
          .fontSize($r('app.float.drawer_title_size'))
          .fontColor($r('app.color.white'))
          .padding({ left: 16, bottom: 8 })
      }
      .width('100%')
      .height($r('app.float.navigation_drawer_image_height'))

      List() {
        ForEach(this.drawerEntries(), (entry: DrawerEntry) => {
          ListItem() {
            this.menuRow(entry.label, entry.icon, this.section === entry.section && this.categoryId === entry.categoryId)
          }
          .onClick(() => {
            this.changeSection(entry.section, entry.categoryId);
          })
        }, (entry: DrawerEntry) => `${entry.section}${entry.categoryId}`)

        // 分类直接列在分区入口之后（安卓 CategoryMenuTask）：点击过滤，长按编辑
        ForEach(this.categoryRows(), (row: DrawerCategoryRow) => {
          ListItem() {
            this.categoryRow(row)
          }
          .onClick(() => {
            this.changeSection(NoteSection.Category, row.category.id ?? 0);
          })
          .gesture(LongPressGesture().onAction(() => {
            this.openCategoryEditor(row.category);
          }))
        }, (row: DrawerCategoryRow) => drawerCategoryRowKey(row, this.isCategorySelected(row)))
      }
      .layoutWeight(1)
      .width('100%')

      // 设置入口固定在底部；分类全部在上部列表里随抽屉滚动
      List() {
        ListItem() {
          this.menuRow($r('app.string.settings'), $r('app.media.ic_settings_black_36dp'), false)
        }
        .onClick(() => {
          this.drawerOpen = false;
          this.getUIContext().getRouter().pushUrl({ url: 'pages/SettingsPage' });
        })
      }
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.navigation_bg'))
    .shadow({ radius: 24, color: '#66000000', offsetX: 8, offsetY: 0 })
  }

  /** 抽屉分类行的数据：名称顺序沿用数据层，徽标开关来自「显示分类计数」设置。 */
  private categoryRows(): DrawerCategoryRow[] {
    return drawerCategoryRows(this.drawerCategories, this.settings.showCategoryCount);
  }

  private isCategorySelected(row: DrawerCategoryRow): boolean {
    return this.section === NoteSection.Category && this.categoryId === (row.category.id ?? 0);
  }

  /**
   * 抽屉里的分类行（drawer_list_item.xml）：48vp 行高、28vp 文件夹图标按分类色着色、
   * 16fp 名称（选中加粗并取分类色）、右侧计数徽标（`colorPrimary` 圆角底 + 白色 11fp）。
   */
  @Builder
  categoryRow(row: DrawerCategoryRow) {
    Row() {
      Image($r('app.media.ic_folder_special_white_24dp'))
        .width($r('app.float.navigation_drawer_icon_size'))
        .height($r('app.float.navigation_drawer_icon_size'))
        // PNG 图标按分类色着色：fillColor 只对 SVG 生效，PNG 用同色 colorFilter（API 26）
        .colorFilter(argbCss(drawerCategoryColor(row.category)))
      Text(row.category.name)
        .fontSize($r('app.float.text_big'))
        .fontWeight(this.isCategorySelected(row) ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.isCategorySelected(row)
          ? argbCss(drawerCategoryColor(row.category))
          : $r('app.color.drawer_text'))
        .layoutWeight(1)
        .height('100%')
        .padding({ left: $r('app.float.icon_text_margin'), right: 8 })
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      if (row.showBadge) {
        Text(String(row.category.count))
          .fontSize($r('app.float.text_small'))
          .fontColor($r('app.color.white'))
          .backgroundColor($r('app.color.colorPrimary'))
          .borderRadius($r('app.float.category_count_badge_radius'))
          .padding({
            left: $r('app.float.category_count_badge_padding_horizontal'),
            right: $r('app.float.category_count_badge_padding_horizontal'),
            top: $r('app.float.category_count_badge_padding_vertical'),
            bottom: $r('app.float.category_count_badge_padding_vertical'),
          })
      }
    }
    .width('100%')
    .height($r('app.float.navigation_drawer_line_height'))
    .padding({ left: 16, right: 16 })
  }

  /** 抽屉行（drawer_list_item.xml）：行高 48vp、图标 28vp、文字 16sp。 */
  @Builder
  menuRow(label: Resource, icon: Resource, selected: boolean) {
    Row() {
      Image(icon)
        .width($r('app.float.navigation_drawer_icon_size'))
        .height($r('app.float.navigation_drawer_icon_size'))
        .renderMode(selected ? ImageRenderMode.Template : ImageRenderMode.Original)
        .fillColor(selected ? $r('app.color.colorPrimaryDark') : Color.Transparent)
      Text(label)
        .fontSize($r('app.float.text_big'))
        .fontWeight(selected ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(selected ? $r('app.color.colorPrimaryDark') : $r('app.color.drawer_text'))
        .layoutWeight(1)
        .height('100%')
        .padding({ left: $r('app.float.icon_text_margin'), right: 16 })
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
    .height($r('app.float.navigation_drawer_line_height'))
    .padding({ left: 16, right: 16 })
  }

  /**
   * 内容区：工具栏 + 列表 + 悬浮按钮 + 撤销条。
   * 抽屉打开时叠加半透明蒙层（对齐安卓 DrawerLayout 默认 0x99000000 蒙层），
   * 点击蒙层收起抽屉；悬浮按钮与撤销条位于蒙层之下，随内容一起被遮罩。
   */
  @Builder
  content() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        if (this.searching) {
          this.searchBar()
        } else if (this.selectedIds.length > 0) {
          this.selectionBar()
        } else {
          this.titleBar()
        }

        if (this.displayNotes.length === 0) {
          Column() {
            AppHint({ text: $r('app.string.no_items_in_list') })
          }
          .layoutWeight(1)
          .width('100%')
          .justifyContent(FlexAlign.Center)
        } else {
          List() {
            ForEach(this.displayNotes, (note: Note) => {
              ListItem() {
                this.noteRow(note, this.itemOf(note))
              }
              .margin({ bottom: $r('app.float.list_divider') })
              .swipeAction({ end: this.swipeBuilder(note) })
              .onClick(() => {
                this.commitUndo();
                if (this.selectedIds.length > 0) {
                  this.toggleSelection(note);
                } else {
                  this.openNote(note);
                }
              })
              .gesture(LongPressGesture().onAction(() => {
                this.toggleSelection(note);
              }))
            }, (note: Note) => noteRowKey(note, this.maskingState()))
          }
          .layoutWeight(1)
          .width('100%')
          .padding({
            left: $r('app.float.list_padding'),
            right: $r('app.float.list_padding'),
            top: $r('app.float.padding_half'),
          })
          .onTouch(() => {
            this.commitUndo();
          })
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor($r('app.color.gray_bg'))

      if (this.fabAllowed()) {
        ForEach(this.fabItems(), (entry: FabItemEntry) => {
          this.fabMini(entry)
        }, (entry: FabItemEntry) => entry.item.toString())
        this.fabMain()
      }

      if (this.undoMessage !== '') {
        this.undoBar()
      }

      if (this.drawerOpen) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor('#99000000')
          .transition(TransitionEffect.OPACITY.animation({ duration: 250 }))
          .onClick(() => {
            this.drawerOpen = false;
          })
      }
    }
    .width('100%')
    .height('100%')
  }

  /** 列表标题栏（toolbar.xml + menu_list.xml）：主色底、白字，右侧依次是搜索、排序与更多选项。 */
  @Builder
  titleBar() {
    Row() {
      Image($r('app.media.ic_drawer'))
        .width($r('app.float.menu_icon_size'))
        .height($r('app.float.menu_icon_size'))
        .margin({ left: 16, right: 16 })
        .onClick(() => {
          this.drawerOpen = true;
        })
      Text(this.title())
        .fontSize($r('app.float.toolbar_title_size'))
        .fontWeight(FontWeight.Medium)
        .fontColor(Color.White)
        .layoutWeight(1)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Image($r('app.media.ic_search_white_24dp'))
        .width($r('app.float.menu_icon_size'))
        .height($r('app.float.menu_icon_size'))
        .margin({ left: 12, right: 12 })
        .onClick(() => {
          this.searching = true;
        })
      if (this.section !== NoteSection.Reminders) {
        // 提醒分区不显示排序入口（安卓版 setActionItemsVisibility）
        Image($r('app.media.ic_sort_white_24dp'))
          .width($r('app.float.menu_icon_size'))
          .height($r('app.float.menu_icon_size'))
          .margin({ left: 12, right: 12 })
          .bindMenu(this.sortMenu)
      }
      Image($r('app.media.ic_more_vert'))
        .width($r('app.float.menu_icon_size'))
        .height($r('app.float.menu_icon_size'))
        .margin({ left: 8, right: 8 })
        .bindMenu(this.overflowMenu)
    }
    .width('100%')
    .height($r('app.float.toolbar_height'))
    .backgroundColor($r('app.color.colorPrimary'))
  }

  /** 排序菜单（menu_list.xml 的 menu_sort 子菜单）：四项单选，选中项是强调色实心圆加白点。 */
  @Builder
  sortMenu() {
    Column() {
      ForEach(SORT_OPTIONS, (option: SortOption) => {
        Row() {
          Text(this.sortLabels[option.index] ?? '')
            .fontSize($r('app.float.text_big'))
            .fontColor($r('app.color.text_color'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
          Stack() {
            Circle({ width: 18, height: 18 })
              .fill(this.settings.sortingColumn === option.value
                ? $r('app.color.colorAccent') : Color.Transparent)
              .stroke(this.settings.sortingColumn === option.value
                ? $r('app.color.colorAccent') : $r('app.color.radio_unchecked'))
              .strokeWidth(2)
            if (this.settings.sortingColumn === option.value) {
              Circle({ width: 8, height: 8 })
                .fill(Color.White)
            }
          }
          .width(20)
          .height(20)
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 12, bottom: 12 })
        .onClick(() => {
          changeSorting(this.settings, option.value);
          this.reload();
        })
      }, (option: SortOption) => option.value)
    }
    .width(177)
    .borderRadius(8)
    .backgroundColor($r('app.color.dialog_background'))
  }

  /** 更多选项菜单（menu_list.xml 里 showAsAction="never" 的项）：视图切换，回收站里多一项清空回收站。 */
  @Builder
  overflowMenu() {
    Column() {
      if (this.section === NoteSection.Reminders) {
        Text(this.filterPastReminders
          ? $r('app.string.remove_filter_old_reminders') : $r('app.string.filter_old_reminders'))
          .fontSize($r('app.float.text_big'))
          .fontColor($r('app.color.text_color'))
          .width('100%')
          .padding({ left: 16, right: 16, top: 12, bottom: 12 })
          .textAlign(TextAlign.Start)
          .onClick(() => {
            this.toggleFilterPastReminders();
          })
      }
      if (this.section === NoteSection.Category) {
        Text(this.filterArchivedInCategory
          ? $r('app.string.remove_filter_archived') : $r('app.string.filter_archived'))
          .fontSize($r('app.float.text_big'))
          .fontColor($r('app.color.text_color'))
          .width('100%')
          .padding({ left: 16, right: 16, top: 12, bottom: 12 })
          .textAlign(TextAlign.Start)
          .onClick(() => {
            this.toggleFilterArchivedInCategory();
          })
      }
      Text(this.expandedView ? $r('app.string.contracted_view') : $r('app.string.expanded_view'))
        .fontSize($r('app.float.text_big'))
        .fontColor($r('app.color.text_color'))
        .width('100%')
        .padding({ left: 16, right: 16, top: 12, bottom: 12 })
        .textAlign(TextAlign.Start)
        .onClick(() => {
          this.expandedView = !this.expandedView;
        })
      if (this.section === NoteSection.Trash) {
        Text($r('app.string.empty_trash'))
          .fontSize($r('app.float.text_big'))
          .fontColor($r('app.color.text_color'))
          .width('100%')
          .padding({ left: 16, right: 16, top: 12, bottom: 12 })
          .textAlign(TextAlign.Start)
          .onClick(() => {
            this.confirmEmptyTrash();
          })
      }
    }
    .width(177)
    .borderRadius(8)
    .backgroundColor($r('app.color.dialog_background'))
  }

  @Builder
  searchBar() {
    Row() {
      Image($r('app.media.ic_arrow_back'))
        .width($r('app.float.menu_icon_size'))
        .height($r('app.float.menu_icon_size'))
        .margin({ left: 16 })
        .onClick(() => {
          this.searching = false;
          this.searchText = '';
          this.reload();
        })
      TextInput({ text: this.searchText, placeholder: $r('app.string.search') })
        .layoutWeight(1)
        .height(40)
        .fontSize($r('app.float.text_big'))
        .fontColor(Color.White)
        .placeholderColor($r('app.color.white_overlay'))
        .placeholderFont({ size: $r('app.float.text_big') })
        .backgroundColor(Color.Transparent)
        .margin({ left: 12 })
        .onChange((value: string) => {
          this.searchText = value;
          if (this.settings.instantSearch) {
            this.reload();
          }
        })
        .onSubmit(() => {
          this.reload();
        })
      Image($r('app.media.ic_cancel_white_24dp'))
        .width($r('app.float.menu_icon_size'))
        .height($r('app.float.menu_icon_size'))
        .margin({ left: 12, right: 16 })
        .onClick(() => {
          this.searching = false;
          this.searchText = '';
          this.reload();
        })
    }
    .width('100%')
    .height($r('app.float.toolbar_height'))
    .backgroundColor($r('app.color.colorPrimary'))
  }

  /**
   * 多选操作栏（安卓版上下文操作条 ModeCallback + prepareActionModeMenu）：
   * colorPrimaryDark 底、白色图标。常驻图标依次是分享（仅单选）、分类、标签；
   * 添加提醒、全选、合并、归档、移入回收站按 orderInCategory 收在更多选项里。
   * 回收站里只剩还原、彻底删除与全选。
   */
  @Builder
  selectionBar() {
    Row() {
      Image($r('app.media.ic_arrow_back'))
        .width($r('app.float.menu_icon_size'))
        .height($r('app.float.menu_icon_size'))
        .margin({ left: 16, right: 16 })
        .onClick(() => {
          this.selectedIds = [];
        })
      Text(`${this.selectedIds.length}`)
        .fontSize($r('app.float.toolbar_title_size'))
        .fontWeight(FontWeight.Medium)
        .fontColor(Color.White)
        .layoutWeight(1)
        .maxLines(1)
      if (this.section === NoteSection.Trash) {
        // 回收站里只有“还原”与“永久删除”（安卓版 menu_untrash / menu_delete）
        Image($r('app.media.ic_undelete_white_24dp'))
          .width($r('app.float.menu_icon_size'))
          .height($r('app.float.menu_icon_size'))
          .margin({ left: 12 })
          .onClick(() => {
            this.withPasswordOnSelection(() => {
              this.trashSelected(false);
            });
          })
        Image($r('app.media.ic_cancel_white_24dp'))
          .width($r('app.float.menu_icon_size'))
          .height($r('app.float.menu_icon_size'))
          .margin({ left: 12 })
          .onClick(() => {
            this.withPasswordOnSelection(() => {
              this.confirmDeleteSelected();
            });
          })
        Image($r('app.media.ic_more_vert'))
          .width($r('app.float.menu_icon_size'))
          .height($r('app.float.menu_icon_size'))
          .margin({ left: 12, right: 16 })
          .bindMenu(this.trashCabMenu)
      } else {
        if (this.selectedIds.length === 1) {
          Image($r('app.media.ic_share_white_24dp'))
            .width($r('app.float.menu_icon_size'))
            .height($r('app.float.menu_icon_size'))
            .margin({ left: 12 })
            .onClick(() => {
              this.withPasswordOnSelection(() => {
                this.shareSelected();
              });
            })
        }
        Image($r('app.media.ic_folder_special_white_24dp'))
          .width($r('app.float.menu_icon_size'))
          .height($r('app.float.menu_icon_size'))
          .margin({ left: 12 })
          .onClick(() => {
            this.withPasswordOnSelection(() => {
              this.openBulkCategories();
            });
          })
        Image($r('app.media.ic_loyalty_white_24dp'))
          .width($r('app.float.menu_icon_size'))
          .height($r('app.float.menu_icon_size'))
          .margin({ left: 12 })
          .onClick(() => {
            this.withPasswordOnSelection(() => {
              this.openBulkTags();
            });
          })
        Image($r('app.media.ic_more_vert'))
          .width($r('app.float.menu_icon_size'))
          .height($r('app.float.menu_icon_size'))
          .margin({ left: 12, right: 16 })
          .bindMenu(this.cabMenu)
      }
    }
    .width('100%')
    .height($r('app.float.toolbar_height'))
    .backgroundColor($r('app.color.colorPrimaryDark'))
  }

  /** 多选操作栏的更多选项，按安卓版 orderInCategory 排列。 */
  @Builder
  cabMenu() {
    Column() {
      this.cabMenuRow($r('app.string.add_reminder'), () => {
        this.withPasswordOnSelection(() => {
          this.bulkAt = Date.now() + 60 * 60 * 1000;
          this.bulkReminderVisible = true;
        });
      })
      this.cabMenuRow($r('app.string.select_all'), () => {
        this.selectAll();
      })
      if (this.selectedIds.length > 1) {
        this.cabMenuRow($r('app.string.merge'), () => {
          this.mergeVisible = true;
        })
      }
      if (this.showArchive()) {
        this.cabMenuRow($r('app.string.archive'), () => {
          this.withPasswordOnSelection(() => {
            this.archiveSelected(true);
          });
        })
      }
      if (this.showUnarchive()) {
        this.cabMenuRow($r('app.string.unarchive'), () => {
          this.withPasswordOnSelection(() => {
            this.archiveSelected(false);
          });
        })
      }
      this.cabMenuRow($r('app.string.trash'), () => {
        this.withPasswordOnSelection(() => {
          this.trashSelected(true);
        });
      })
    }
    .width(177)
    .borderRadius(8)
    .backgroundColor($r('app.color.dialog_background'))
  }

  /** 回收站里多选操作栏的更多选项：只剩全选。 */
  @Builder
  trashCabMenu() {
    Column() {
      this.cabMenuRow($r('app.string.select_all'), () => {
        this.selectAll();
      })
    }
    .width(177)
    .borderRadius(8)
    .backgroundColor($r('app.color.dialog_background'))
  }

  @Builder
  cabMenuRow(label: Resource, action: () => void) {
    Text(label)
      .fontSize($r('app.float.text_big'))
      .fontColor($r('app.color.text_color'))
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 12 })
      .textAlign(TextAlign.Start)
      .onClick(() => {
        action();
      })
  }

  /** 全选当前列表里的全部笔记（安卓版 selectAllNotes）。 */
  private selectAll(): void {
    this.selectedIds = this.notes.map((note: Note) => note.creation ?? 0);
  }

  /**
   * 安卓版 requestPassword：笔记里有锁定笔记且本次还没验证过密码时先跳密码页，
   * 验证通过后立刻接着做原来的操作（ModeCallback.onActionItemClicked 的回调）。
   * 没有锁定笔记或已经验证过就直接执行。
   */
  private withPassword(notes: Note[], action: () => void): void {
    const locked = notes.some((note: Note) => note.locked);
    if (!locked || isUnlocked()) {
      action();
      return;
    }
    this.pendingGuardedAction = action;
    this.getUIContext().getRouter().pushUrl({ url: 'pages/PasswordPage', params: { unlock: true } });
  }

  /** 所选笔记里的操作入口：多选操作条与批量弹层都走这里。 */
  private withPasswordOnSelection(action: () => void): void {
    this.withPassword(this.selectedNotes(), action);
  }

  /** 从密码页回来：验证通过就补做刚才被拦下的操作。 */
  private resumeGuardedAction(): void {
    const action = this.pendingGuardedAction;
    this.pendingGuardedAction = null;
    if (action !== null && isUnlocked()) {
      action();
    }
  }

  /** 提醒分区里“只看过期之前的提醒”开关（安卓版 filterReminders）。 */
  private async toggleFilterPastReminders(): Promise<void> {
    this.filterPastReminders = !this.filterPastReminders;
    await setBooleanSetting(SETTING_FILTER_PAST_REMINDERS, this.filterPastReminders);
    await this.reload();
  }

  /** 分类分区里“隐藏已归档笔记”开关（安卓版 menu_filter_category，按分类各存一份）。 */
  private async toggleFilterArchivedInCategory(): Promise<void> {
    this.filterArchivedInCategory = !this.filterArchivedInCategory;
    await setBooleanSetting(filterArchivedInCategoriesKey(this.categoryId), this.filterArchivedInCategory);
    await this.reload();
  }

  /** 清空回收站（安卓版 menu_empty_trash → emptyTrash）。 */
  private confirmEmptyTrash(): void {
    this.getUIContext().showAlertDialog({
      title: $r('app.string.empty_trash'),
      message: $r('app.string.empty_trash_confirmation'),
      primaryButton: {
        value: $r('app.string.cancel'),
        action: () => {
        },
      },
      secondaryButton: {
        value: $r('app.string.ok'),
        action: () => {
          this.withPassword(this.notes, () => {
            this.emptyTrash();
          });
        },
      },
    });
  }

  private async emptyTrash(): Promise<void> {
    if (this.context === null) {
      return;
    }
    for (const note of this.notes) {
      await deleteNote(this.context, note.creation ?? 0);
    }
    this.selectedIds = [];
    promptAction.showToast({ message: $r('app.string.note_deleted') });
    await this.reload();
  }

  /** 归档入口是否出现（安卓版 prepareActionModeMenu 的 showArchive）。 */
  private showArchive(): boolean {
    const selected = this.selectedNotes();
    const firstArchived = selected.length > 0 && selected[0].archived;
    return archiveVisible(this.section, selected.length, firstArchived);
  }

  /** 取消归档入口是否出现（安卓版 prepareActionModeMenu 的 showUnarchive）。 */
  private showUnarchive(): boolean {
    const selected = this.selectedNotes();
    const firstArchived = selected.length > 0 && selected[0].archived;
    return unarchiveVisible(this.section, selected.length, firstArchived);
  }

  /**
   * 列表卡片（note_layout_expanded.xml / note_layout.xml）。
   * 展开视图：标题贴顶、正文占满中间、底部一行是日期加状态图标，右侧是 100vp 的附件缩略图。
   * 紧凑视图：状态图标在标题行右侧，日期右对齐，没有缩略图。
   */
  @Builder
  noteRow(note: Note, item: NoteListItem) {
    Row() {
      if (this.selectedIds.length > 0) {
        Checkbox()
          .select(this.selectedIds.includes(note.creation ?? 0))
          .margin({ left: 8, right: 8 })
      }
      Column() {
        Row() {
          Text(item.title)
            .fontSize($r('app.float.text_big'))
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_color'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
          if (!this.expandedView) {
            this.stateIcons(note, item, true)
          }
        }
        .width('100%')

        Text(item.content)
          .fontSize($r('app.float.text_normal'))
          .fontColor($r('app.color.text_color'))
          .maxLines(this.expandedView ? 2 : 1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
          .visibility(item.content === '' ? Visibility.Hidden : Visibility.Visible)

        Blank()

        Row() {
          if (this.expandedView) {
            Text() {
              if (item.timePrefix !== DatePrefix.None) {
                Span(this.datePrefix(item.timePrefix))
                Span(' ')
              }
              if (item.timePrefix !== DatePrefix.NoReminderSet) {
                Span(item.timeText)
              }
            }
            .fontSize($r('app.float.text_small'))
            .fontColor($r('app.color.list_note_dates'))
            .margin({ right: 15 })
            .opacity(0.6)
            this.stateIcons(note, item, false)
          } else {
            Blank()
            Text() {
              if (item.timePrefix !== DatePrefix.None) {
                Span(this.datePrefix(item.timePrefix))
                Span(' ')
              }
              if (item.timePrefix !== DatePrefix.NoReminderSet) {
                Span(item.timeText)
              }
            }
            .fontSize($r('app.float.text_small'))
            .fontColor($r('app.color.list_note_dates'))
            .opacity(0.6)
          }
        }
        .width('100%')
        .alignItems(VerticalAlign.Bottom)
      }
      .layoutWeight(1)
      .height('100%')
      .padding({
        left: $r('app.float.note_layout_padding_start'),
        right: 16,
        top: $r('app.float.note_layout_padding_v'),
        bottom: $r('app.float.note_layout_padding_v'),
      })

      if (this.expandedView && item.thumbnailFile !== '' && this.context !== null) {
        Image(`file://${attachmentPath(this.context, item.thumbnailFile)}`)
          .width($r('app.float.note_item_min_height_inner'))
          .height('100%')
          .objectFit(ImageFit.Cover)
      }
    }
    .width('100%')
    .height(this.expandedView
      ? $r('app.float.note_item_min_height')
      : $r('app.float.note_item_min_height_reduced'))
    .backgroundColor(this.selectedIds.includes(note.creation ?? 0)
      ? $r('app.color.list_bg_selected')
      : (item.background === '' ? $r('app.color.list_bg') : item.background))
    .border({
      width: { left: $r('app.float.category_marker_width'), bottom: 2 },
      color: { left: item.categoryColor === null ? Color.Transparent : argbCss(item.categoryColor), bottom: $r('app.color.note_divider') },
    })
  }

  /** 日期文字前面的说明（安卓版 TextHelper.getDateText）。 */
  private datePrefix(prefix: DatePrefix): Resource {
    if (prefix === DatePrefix.Creation) {
      return $r('app.string.creation');
    }
    if (prefix === DatePrefix.AlarmSetOn) {
      return $r('app.string.alarm_set_on');
    }
    if (prefix === DatePrefix.NoReminderSet) {
      return $r('app.string.no_reminder_set');
    }
    return $r('app.string.last_update');
  }

  /**
   * 状态小图标（15vp、60% 不透明度）：提醒、位置、归档、附件、锁定。
   * 附件图标只在紧凑视图出现；展开视图改用右侧的缩略图。
   */
  @Builder
  stateIcons(note: Note, item: NoteListItem, inTitleRow: boolean) {
    if (item.hasReminder) {
      Image($r('app.media.ic_alarm_black_48dp'))
        .width($r('app.float.note_icon_size'))
        .height($r('app.float.note_icon_size'))
        .opacity(0.6)
    }
    if (item.hasLocation) {
      Image($r('app.media.ic_pin_drop_black_18dp'))
        .width($r('app.float.note_icon_size'))
        .height($r('app.float.note_icon_size'))
        .opacity(0.6)
    }
    if (note.archived) {
      Image($r('app.media.ic_archive_black_18dp'))
        .width($r('app.float.note_icon_size'))
        .height($r('app.float.note_icon_size'))
        .opacity(0.6)
    }
    if (inTitleRow && item.attachmentCount > 0) {
      Image($r('app.media.ic_attachment_black_18dp'))
        .width($r('app.float.note_icon_size'))
        .height($r('app.float.note_icon_size'))
        .opacity(0.6)
    }
    if (item.masked) {
      Image($r('app.media.ic_lock_black_24dp'))
        .width($r('app.float.note_icon_size'))
        .height($r('app.float.note_icon_size'))
        .opacity(0.6)
    }
  }

  @Builder
  swipeBuilder(note: Note) {
    Row() {
      Text(this.swipeLabel())
        .fontSize($r('app.float.text_big'))
        .fontColor(Color.White)
        .padding({ left: 16, right: 16 })
    }
    .height('100%')
    .backgroundColor($r('app.color.colorAccent'))
    .onClick(() => {
      this.performSwipe(note);
    })
  }

  private swipeLabel(): Resource {
    const action = swipeAction(this.section, this.settings.enableSwipe, this.settings.swipeToTrash);
    if (action === SwipeAction.Restore) {
      return $r('app.string.note_untrashed');
    }
    if (action === SwipeAction.RemoveCategory) {
      return $r('app.string.remove_category');
    }
    if (action === SwipeAction.Archive) {
      return $r('app.string.archive');
    }
    return $r('app.string.trash');
  }

  /**
   * 滑动操作：列表行拿到的可能是解密后的展示副本，绝不能把它交给保存路径。
   * 先按标识从当前原始笔记里取回密文版本，再走密码守卫与归档/回收站/移除分类。
   */
  private performSwipe(note: Note): void {
    const raw = saveSourceOf(this.notes, note);
    if (raw === null) {
      return;
    }
    this.withPassword([raw], () => {
      this.applySwipe(raw).catch(() => {
        logInfo('Index', '滑动操作保存失败');
      });
    });
  }

  private async applySwipe(note: Note): Promise<void> {
    const action = swipeAction(this.section, this.settings.enableSwipe, this.settings.swipeToTrash);
    if (action === SwipeAction.Archive) {
      await this.archiveNotes([note], true);
    } else if (action === SwipeAction.Trash) {
      await this.trashNotes([note], true);
    } else if (action === SwipeAction.Restore) {
      await this.trashNotes([note], false);
    } else if (action === SwipeAction.RemoveCategory) {
      await this.removeCategory([note]);
    }
  }

  /**
   * 悬浮按钮在哪些状态下不显示（安卓版 isFabAllowed）：
   * 多选操作条、撤销条、抽屉打开时隐藏；归档、提醒、回收站分区里始终隐藏。
   */
  private fabAllowed(): boolean {
    return fabVisible(this.section, this.selectedIds.length, this.undoMessage !== '', this.drawerOpen);
  }

  /** 快捷菜单的三个入口，顺序对应 fab.xml：相机、清单、文本笔记。 */
  private fabItems(): FabItemEntry[] {
    return [
      new FabItemEntry(FabItem.Camera, $r('app.media.camera_white'), $r('app.string.photo'),
        $r('app.color.action_color')),
      new FabItemEntry(FabItem.Checklist, $r('app.media.checklist_white'), $r('app.string.checklist'),
        $r('app.color.colorPrimary')),
      new FabItemEntry(FabItem.TextNote, $r('app.media.text_box_white'), $r('app.string.text_note'),
        $r('app.color.colorAccent')),
    ];
  }

  /**
   * 悬浮主按钮（fab.xml）：colorAccent，三个子按钮按最终位置叠放在内容区右下角。
   * 主按钮与子按钮都是内容区 Stack 的直接子节点，收起时只有主按钮自身挡住列表。
   */
  @Builder
  fabMain() {
    Stack() {
      Image($r('app.media.ic_add'))
        .width(24)
        .height(24)
        .rotate({ angle: this.fabExpanded ? 135 : 0 })
        .animation({ duration: FAB_ANIMATION_DURATION, curve: FAB_OVERSHOOT_CURVE })
        .hitTestBehavior(HitTestMode.None)
    }
    .width(FAB_MAIN_SIZE)
    .height(FAB_MAIN_SIZE)
    .borderRadius($r('app.float.fab_radius_normal'))
    .backgroundColor($r('app.color.colorAccent'))
    .shadow({ radius: 6, color: '#66000000', offsetX: 0, offsetY: 3 })
    .margin({ right: FAB_EDGE_MARGIN, bottom: FAB_EDGE_MARGIN })
    .gesture(GestureGroup(GestureMode.Exclusive,
      LongPressGesture().onAction(() => {
        this.onFabGesture(FabGesture.LongPress);
      }),
      TapGesture().onAction(() => {
        this.onFabGesture(FabGesture.ShortPress);
      })
    ))
  }

  /** 子按钮点击：先收起菜单，再进入对应入口。 */
  private activateFabItem(item: FabItem): void {
    this.collapseFab();
    if (item === FabItem.Camera) {
      this.getUIContext().getRouter().pushUrl({ url: 'pages/EditPage', params: { capture: 'photo' } });
    } else if (item === FabItem.Checklist) {
      this.getUIContext().getRouter().pushUrl({ url: 'pages/EditPage', params: { checklist: true } });
    } else {
      this.openNewNote();
    }
  }

  /** 主按钮的短按/长按统一走纯规则，菜单展开时两种手势都只收起。 */
  private onFabGesture(gesture: FabGesture): void {
    const command = fabCommand(this.fabExpanded, this.settings.fabExpansionBehavior, gesture);
    if (command === FabCommand.OpenTextNote) {
      this.collapseFab();
      this.openNewNote();
      return;
    }
    this.fabExpanded = command === FabCommand.Expand;
  }

  private collapseFab(): void {
    this.fabExpanded = false;
  }

  /**
   * 迷你悬浮按钮：左侧白底标签（fab_labels_background 九宫格）加 40vp 圆钮。
   * 位移放在外层、透明度放在内层，两个属性各自使用一条动画曲线。
   */
  @Builder
  fabMini(entry: FabItemEntry) {
    Row() {
      Row() {
        Text(entry.label)
          .fontSize($r('app.float.text_normal'))
          .fontColor($r('app.color.text_color'))
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .backgroundColor($r('app.color.white'))
          .borderRadius(4)
          .shadow({ radius: 4, color: '#33000000', offsetX: 0, offsetY: 1 })
          .margin({ right: 8 })
          .hitTestBehavior(this.fabExpanded ? HitTestMode.Default : HitTestMode.None)
        Stack() {
          Image(entry.icon)
            .width(20)
            .height(20)
            .hitTestBehavior(this.fabExpanded ? HitTestMode.Default : HitTestMode.None)
        }
        .width(FAB_MINI_SIZE)
        .height(FAB_MINI_SIZE)
        .borderRadius($r('app.float.fab_radius_mini'))
        .backgroundColor(entry.color)
        .shadow({ radius: 6, color: '#66000000', offsetX: 0, offsetY: 3 })
        .hitTestBehavior(this.fabExpanded ? HitTestMode.Default : HitTestMode.None)
      }
      .opacity(this.fabExpanded ? 1 : 0)
      .animation({ duration: FAB_ANIMATION_DURATION, curve: Curve.LinearOutSlowIn })
      .hitTestBehavior(this.fabExpanded ? HitTestMode.Default : HitTestMode.None)
    }
    .height(FAB_MINI_SIZE)
    .margin({ right: FAB_MINI_RIGHT_MARGIN, bottom: fabMiniBottomMargin(entry.item) })
    .translate({ y: this.fabExpanded ? 0 : fabTravel(entry.item) })
    .animation({ duration: FAB_ANIMATION_DURATION, curve: FAB_OVERSHOOT_CURVE })
    .hitTestBehavior(this.fabExpanded ? HitTestMode.Default : HitTestMode.None)
    .onClick(() => {
      if (this.fabExpanded) {
        this.activateFabItem(entry.item);
      }
    })
  }

  private async archiveNotes(notes: Note[], archive: boolean): Promise<void> {
    const snapshots = notes.map((note: Note) => snapshotOf(note));
    for (const note of notes) {
      note.archived = archive;
      if (this.context !== null) {
        await saveNote(this.context, note, true);
      }
    }
    this.undoMessage = archive ? 'note_archived' : 'note_unarchived';
    this.undo.remember(new UndoEntry(UndoKind.Archive, snapshots, this.undoMessage));
    await this.reload();
  }

  private async removeCategory(notes: Note[]): Promise<void> {
    const snapshots = notes.map((note: Note) => snapshotOf(note));
    for (const note of notes) {
      note.category = null;
      if (this.context !== null) {
        await saveNote(this.context, note, true);
      }
    }
    this.undoMessage = 'notes_category_removed';
    this.undo.remember(new UndoEntry(UndoKind.Uncategorize, snapshots, this.undoMessage));
    await this.reload();
  }

  @Builder
  bulkReminderSheet() {
    Column() {
      Text($r('app.string.set_reminder'))
        .fontSize($r('app.float.text_big'))
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_color'))
        .width('100%')
        .margin({ bottom: 12 })
      Text(new Date(this.bulkAt).toLocaleString())
        .fontSize($r('app.float.text_big'))
        .fontColor($r('app.color.text_color'))
        .width('100%')
      Row() {
        Button($r('app.string.date'))
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .onClick(() => {
            const selected = new Date(this.bulkAt);
            DatePickerDialog.show({
              selected: selected,
              onDateAccept: (value: Date) => {
                const next = new Date(this.bulkAt);
                next.setFullYear(value.getFullYear(), value.getMonth(), value.getDate());
                this.bulkAt = next.getTime();
              },
            });
          })
        Button($r('app.string.time'))
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .onClick(() => {
            const selected = new Date(this.bulkAt);
            TimePickerDialog.show({
              selected: selected,
              onAccept: (value: TimePickerResult) => {
                const next = new Date(this.bulkAt);
                next.setHours(value.hour, value.minute, 0, 0);
                this.bulkAt = next.getTime();
              },
            });
          })
      }
      .width('100%')
      Row() {
        Blank()
        Button($r('app.string.cancel'))
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .onClick(() => {
            this.bulkReminderVisible = false;
          })
        Button($r('app.string.ok'))
          .onClick(() => {
            this.applyBulkReminder();
          })
      }
      .width('100%')
      .margin({ top: 16 })
    }
    .width('100%')
    .padding(24)
    .alignItems(HorizontalAlign.Start)
  }

  /** 给选中的笔记设置同一个提醒（任务 9.7）。 */
  private async applyBulkReminder(): Promise<void> {
    if (this.context === null) {
      return;
    }
    if (!isAcceptableReminder(this.bulkAt, Date.now())) {
      this.bulkReminderVisible = false;
      return;
    }
    const granted = await requestNotificationPermission(this.context);
    const appName = localizedAppName(this.context);
    const registry = ReminderRegistry.decode(await getSetting(SETTING_REMINDER_REGISTRY));
    for (const note of this.selectedNotes()) {
      note.alarm = String(this.bulkAt);
      await saveNote(this.context, note, true);
      if (!granted) {
        continue;
      }
      const spec = new ReminderSpec();
      // 锁定笔记同样登记提醒，但通知正文用标题兜底，避免密文/私密正文外露
      const text = notificationText(note, true, appName);
      spec.at = this.bulkAt;
      spec.noteId = note.creation ?? 0;
      spec.title = text.title;
      spec.content = reminderBodyOf(text);
      spec.expiredContent = spec.content;
      const reminderId = await publishReminder(this.context, spec);
      if (reminderId >= 0) {
        registry.put(note.creation ?? 0, reminderId);
      }
    }
    await setSetting(SETTING_REMINDER_REGISTRY, registry.encode());
    this.bulkReminderVisible = false;
    this.selectedIds = [];
    await this.reload();
  }

  /** 批量设置分类（安卓版 categorizeNotes）：列出全部分类，外加“移除分类”。 */
  @Builder
  bulkCategorySheet() {
    Column() {
      Text($r('app.string.categorize_as'))
        .fontSize($r('app.float.text_big'))
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_color'))
        .width('100%')
        .margin({ bottom: 12 })
      List() {
        ListItem() {
          Text($r('app.string.remove_category'))
            .fontSize($r('app.float.text_normal'))
            .fontColor($r('app.color.text_color'))
            .width('100%')
            .padding({ top: 12, bottom: 12 })
            .onClick(() => {
              this.applyBulkCategory(null);
            })
        }

        ForEach(this.bulkCategoryOptions, (category: Category) => {
          ListItem() {
            Text(category.name)
              .fontSize($r('app.float.text_normal'))
              .fontColor($r('app.color.text_color'))
              .width('100%')
              .padding({ top: 12, bottom: 12 })
              .onClick(() => {
                this.applyBulkCategory(category);
              })
          }
        }, (category: Category) => String(category.id))
      }
      .width('100%')
      .constraintSize({ maxHeight: 360 })
    }
    .width('100%')
    .padding(24)
    .alignItems(HorizontalAlign.Start)
  }

  private async openBulkCategories(): Promise<void> {
    this.bulkCategoryOptions = await categories();
    this.bulkCategoryVisible = true;
  }

  /**
   * 把所选笔记统一改成一个分类。分类不属于内容变化，不更新修改时间
   * （安卓版 NoteProcessorCategorize 走 updateNote(note, false)）。
   */
  private async applyBulkCategory(category: Category | null): Promise<void> {
    this.bulkCategoryVisible = false;
    if (this.context === null) {
      return;
    }
    for (const note of this.selectedNotes()) {
      note.category = category;
      await saveNote(this.context, note, true);
    }
    this.selectedIds = [];
    await this.reload();
  }

  /** 批量设置标签（安卓版 tagNotes）：多选已有标签，确认后按 planTagging 增删。 */
  @Builder
  bulkTagsSheet() {
    Column() {
      Text($r('app.string.select_tags'))
        .fontSize($r('app.float.text_big'))
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_color'))
        .width('100%')
        .margin({ bottom: 12 })
      List() {
        ForEach(this.bulkTagList, (tag: Tag, index: number) => {
          ListItem() {
            Row() {
              Checkbox()
                .select(this.bulkTagSelected.includes(index))
                .onChange((checked: boolean) => {
                  this.toggleBulkTag(index, checked);
                })
              Text(tagLabel(tag))
                .fontSize($r('app.float.text_normal'))
                .fontColor($r('app.color.text_color'))
                .layoutWeight(1)
                .margin({ left: 8 })
            }
            .width('100%')
            .padding({ top: 8, bottom: 8 })
          }
        }, (tag: Tag, index: number) => `${index}`)
      }
      .width('100%')
      .constraintSize({ maxHeight: 360 })
      Row() {
        Blank()
        Button($r('app.string.cancel'))
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .onClick(() => {
            this.bulkTagsVisible = false;
          })
        Button($r('app.string.ok'))
          .onClick(() => {
            this.applyBulkTags();
          })
      }
      .width('100%')
      .margin({ top: 8 })
    }
    .width('100%')
    .padding(24)
    .alignItems(HorizontalAlign.Start)
  }

  private async openBulkTags(): Promise<void> {
    const notes = await allNotes();
    const registry = await listTags();
    // 注册表 ∪ 当前笔记派生目录；打开时把新派生标签写回注册表（设计 D2 的惰性回填）
    this.bulkTagList = mergeTagCatalog(registry, notes);
    // 回填失败只影响“移除最后一个引用后仍可见”的持久性，不应阻断本次标签弹层
    try {
      await registerTags(this.bulkTagList.map((tag: Tag) => tag.text));
    } catch (error) {
      logInfo('Index', '标签注册表回填失败');
    }
    if (this.bulkTagList.length === 0) {
      // 安卓版：确实一个标签都没有时退出多选并提示；注册表里保留的标签不受影响
      this.selectedIds = [];
      promptAction.showToast({ message: $r('app.string.no_tags_created') });
      return;
    }
    this.bulkTagSelected = preselectedTagIndexes(await this.notesForTagSelection(),
      this.bulkTagList.map((tag: Tag) => tag.text));
    this.bulkTagsVisible = true;
  }

  private toggleBulkTag(index: number, checked: boolean): void {
    if (checked) {
      this.bulkTagSelected = this.bulkTagSelected.concat([index]);
    } else {
      this.bulkTagSelected = this.bulkTagSelected.filter((candidate) => candidate !== index);
    }
  }

  private async applyBulkTags(): Promise<void> {
    this.bulkTagsVisible = false;
    if (this.context === null) {
      return;
    }
    const texts = this.bulkTagList.map((tag: Tag) => tag.text);
    const registered: string[] = [];
    let skipped = 0;
    for (const listed of this.selectedNotes()) {
      // 用数据库里的最新内容，避免列表里的是旧快照
      const stored = await noteById(listed.creation ?? 0);
      const note = stored === null ? listed : stored;
      let plain = note.content;
      if (note.locked) {
        if (!isUnlocked()) {
          skipped++;
          continue;
        }
        if (note.content.startsWith('ENC1:')) {
          const decrypted = await decryptContent(note.content);
          if (decrypted === null) {
            skipped++;
            continue;
          }
          plain = decrypted;
        }
      }
      const taggingNote = note.copy();
      taggingNote.content = plain;
      const result = planTagging(texts, this.bulkTagSelected, taggingNote);
      let content = removeTags(plain, result.tagsToRemove) ?? plain;
      if (result.tagsToAdd !== '') {
        content = `${content} ${result.tagsToAdd}`;
        // 移除标签不删注册表条目；新增标签写回注册表（任务 2.3）
        for (const added of result.tagsToAdd.split(' ')) {
          registered.push(added);
        }
      }
      if (note.locked) {
        // 锁定笔记必须重新加密后再写库，绝不能把明文或残缺密文存回去
        const cipher = await encryptContent(content);
        if (cipher === null) {
          skipped++;
          continue;
        }
        note.content = cipher;
      } else {
        note.content = content;
      }
      note.lastModification = Date.now();
      await saveNote(this.context, note, true);
    }
    try {
      await registerTags(registered);
    } catch (error) {
      logInfo('Index', '标签注册失败');
    }
    this.selectedIds = [];
    promptAction.showToast({
      message: skipped > 0 ? $r('app.string.locked_notes_need_unlock') : $r('app.string.tags_added'),
    });
    await this.reload();
  }

  /** 分享选中的笔记（安卓版 share）：只允许单选。 */
  private async shareSelected(): Promise<void> {
    if (this.context === null) {
      return;
    }
    const context = this.context;
    const notes = this.selectedNotes();
    if (notes.length !== 1) {
      return;
    }
    const selected = notes[0];
    const stored = await noteById(selected.creation ?? 0);
    const note = stored === null ? selected : stored;
    if (note.locked) {
      // 锁定笔记分享前必须解锁并解密正文，否则分享出去的是 ENC1 密文
      if (!isUnlocked()) {
        promptAction.showToast({ message: $r('app.string.locked_notes_need_unlock') });
        return;
      }
      if (note.content.startsWith('ENC1:')) {
        const plain = await decryptContent(note.content);
        if (plain === null) {
          promptAction.showToast({ message: $r('app.string.password_unlock_failed') });
          return;
        }
        note.content = plain;
      }
    }
    const specs = shareRecords(note, true, (path: string) => fileUriOf(attachmentPath(context, path)));
    if (specs.length === 0) {
      promptAction.showToast({ message: $r('app.string.empty_note_not_shared') });
      return;
    }
    this.selectedIds = [];
    const records: ShareRecord[] = [];
    for (const spec of specs) {
      const record = new ShareRecord();
      record.utd = spec.utd;
      record.title = spec.title;
      record.content = spec.content;
      record.uri = spec.uri;
      records.push(record);
    }
    // 系统分享面板一次携带明文文本与全部附件（任务 4.2、4.3）
    const shared = await share(context, records);
    if (!shared) {
      promptAction.showToast({ message: $r('app.string.no_application_can_perform_this_action') });
    }
  }

  @Builder
  mergeSheet() {
    Column() {
      Text($r('app.string.merge'))
        .fontSize($r('app.float.text_big'))
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_color'))
        .width('100%')
        .margin({ bottom: 12 })
      Button($r('app.string.keep_original_notes'))
        .width('100%')
        .margin({ bottom: 8 })
        .onClick(() => {
          this.mergeSelected(true);
        })
      Button($r('app.string.delete_original_notes'))
        .width('100%')
        .onClick(() => {
          this.mergeSelected(false);
        })
    }
    .width('100%')
    .padding(24)
    .alignItems(HorizontalAlign.Start)
  }

  /**
   * 合并选中的笔记（任务 6.10）：保留原笔记时给附件建副本（共用文件），
   * 不保留时合并后删除原笔记。合并结果保存后打开编辑页。
   */
  private async mergeSelected(keepOriginals: boolean): Promise<void> {
    this.mergeVisible = false;
    if (this.context === null || this.selectedIds.length < 2) {
      return;
    }
    const selected = this.selectedNotes();
    // 合并会拼接正文：锁定笔记必须先解密成副本再合并，合并结果再整体加密，
    // 否则合并后的正文会夹带 ENC1: 密文并被编辑页/列表当成普通正文展示。
    const sources: Note[] = [];
    for (const note of selected) {
      if (!note.locked || !note.content.startsWith(ENVELOPE_PREFIX)) {
        sources.push(note);
        continue;
      }
      const plain = isUnlocked() ? await decryptContent(note.content) : null;
      if (plain === null) {
        promptAction.showToast({ message: $r('app.string.password_unlock_failed') });
        return;
      }
      const copy = note.copy();
      copy.content = plain;
      sources.push(copy);
    }
    let duplicated = 0;
    const merged = mergeNotes(sources, keepOriginals, (attachment: Attachment) => {
      duplicated++;
      const copy = attachment.copy();
      copy.id = Date.now() + duplicated;
      copy.noteId = null;
      return copy;
    });
    let id = Date.now();
    while (await noteById(id) !== null) {
      id++;
    }
    merged.creation = id;
    merged.lastModification = id;
    if (merged.locked) {
      const cipher = await encryptContent(merged.content);
      if (cipher === null) {
        promptAction.showToast({ message: $r('app.string.password_unlock_failed') });
        return;
      }
      merged.content = cipher;
    }
    await saveNote(this.context, merged, true);
    if (!keepOriginals) {
      for (const note of selected) {
        await deleteNote(this.context, note.creation ?? 0);
      }
    }
    this.selectedIds = [];
    await this.reload();
    this.getUIContext().getRouter().pushUrl({ url: 'pages/EditPage', params: { noteId: id } });
  }

  /** 撤销条（undobar.xml + styles.xml）：#323232 底、"撤销" #4CAF50。 */
  @Builder
  undoBar() {
    Row() {
      Text($r('app.string.' + this.undoMessage))
        .fontSize($r('app.float.text_medium'))
        .fontColor(Color.White)
        .layoutWeight(1)
        .margin({ left: 16 })
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Text($r('app.string.undo'))
        .fontSize($r('app.float.text_medium'))
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.card_undobar_material_text_color'))
        .padding({ left: 16, right: 16 })
        .onClick(() => {
          this.undoLast();
        })
    }
    .width('100%')
    .height($r('app.float.undobar_height'))
    .margin({ left: 16, right: 16, bottom: $r('app.float.undobar_margin_bottom') })
    .backgroundColor($r('app.color.card_undobar_material_background_color'))
  }

  private title(): ResourceStr {
    switch (this.section) {
      case NoteSection.Archive:
        return $r('app.string.archive');
      case NoteSection.Trash:
        return $r('app.string.trash');
      case NoteSection.Reminders:
        return $r('app.string.reminders');
      case NoteSection.Uncategorized:
        return $r('app.string.settings_show_uncategorized');
      case NoteSection.Category:
        return this.categoryTitle === '' ? $r('app.string.notes') : this.categoryTitle;
      default:
        return $r('app.string.notes');
    }
  }

  /** 打开一条笔记的编辑页。 */
  private openNote(note: Note): void {
    this.getUIContext().getRouter().pushUrl({
      url: 'pages/EditPage',
      params: { noteId: note.creation ?? 0 },
    });
  }

  /** 新建笔记；在分类分区里新建时带上分类。 */
  private openNewNote(): void {
    const params: Record<string, number> = {};
    if (this.section === NoteSection.Category) {
      params['categoryId'] = this.categoryId;
    }
    this.getUIContext().getRouter().pushUrl({ url: 'pages/EditPage', params: params });
  }

  private toggleSelection(note: Note): void {
    const id = note.creation ?? 0;
    if (id === 0) {
      return;
    }
    if (this.selectedIds.includes(id)) {
      this.selectedIds = this.selectedIds.filter((candidate) => candidate !== id);
    } else {
      this.selectedIds = this.selectedIds.concat([id]);
    }
  }

  private selectedNotes(): Note[] {
    return this.notes.filter((note: Note) => this.selectedIds.includes(note.creation ?? 0));
  }

  /**
   * 批量标签的预选源：必须与 `applyBulkTags` 使用同一份内容。
   * 已解锁时把锁定笔记解密成副本再预选，否则访问密码关闭但本次已解锁时会用列表里的
   * 密文副本预选，导致锁定笔记的既有标签在确认时被当作“未勾选”移除。
   */
  private async notesForTagSelection(): Promise<Note[]> {
    const selected = this.selectedNotes();
    if (!isUnlocked()) {
      return selected;
    }
    const decrypted = new Map<string, string>();
    for (const note of selected) {
      if (!note.locked || !note.content.startsWith(ENVELOPE_PREFIX)) {
        continue;
      }
      const plain = await decryptContent(note.content);
      if (plain !== null) {
        decrypted.set(note.content, plain);
      }
    }
    return displayCopies(selected, true, true, decrypted);
  }

  private async archiveSelected(archive: boolean): Promise<void> {
    await this.archiveNotes(this.selectedNotes(), archive);
    this.selectedIds = [];
  }

  private async trashSelected(trash: boolean): Promise<void> {
    const notes = this.selectedNotes();
    await this.trashNotes(notes, trash);
    this.selectedIds = [];
  }

  /** 回收站里多选后的永久删除（安卓版 deleteNotes）：先弹确认对话框。 */
  private confirmDeleteSelected(): void {
    this.getUIContext().showAlertDialog({
      title: $r('app.string.delete'),
      message: $r('app.string.delete_note_confirmation'),
      primaryButton: {
        value: $r('app.string.cancel'),
        action: () => {
        },
      },
      secondaryButton: {
        value: $r('app.string.ok'),
        action: () => {
          this.deleteSelected();
        },
      },
    });
  }

  private async deleteSelected(): Promise<void> {
    if (this.context === null) {
      return;
    }
    for (const id of this.selectedIds) {
      await deleteNote(this.context, id);
    }
    this.selectedIds = [];
    promptAction.showToast({ message: $r('app.string.note_deleted') });
    await this.reload();
  }

  private async trashNotes(notes: Note[], trash: boolean): Promise<void> {
    const snapshots = notes.map((note: Note) => snapshotOf(note));
    for (const note of notes) {
      note.trashed = trash;
      if (this.context !== null) {
        await saveNote(this.context, note, true);
      }
    }
    for (const note of notes) {
      if (trash) {
        await cancelPinnedNote(note.creation ?? 0);
      }
    }
    this.undoMessage = trash ? 'note_trashed' : 'note_untrashed';
    this.undo.remember(new UndoEntry(UndoKind.Trash, snapshots, this.undoMessage));
    await this.reload();
  }

  private async undoLast(): Promise<void> {
    const entry = this.undo.undo();
    this.undoMessage = '';
    if (entry === null || this.context === null) {
      return;
    }
    for (const snapshot of entry.snapshots) {
      const note = this.notes.find((candidate: Note) => candidate.creation === snapshot.noteId);
      if (note === undefined) {
        continue;
      }
      note.archived = snapshot.archived;
      note.trashed = snapshot.trashed;
      note.alarm = snapshot.alarm;
      note.recurrenceRule = snapshot.recurrenceRule;
      if (snapshot.categoryId === null) {
        note.category = null;
      }
      await saveNote(this.context, note, true);
    }
    await this.reload();
  }

  /** 提交变更：撤销条收起（变更在操作时已经写库）。 */
  private commitUndo(): void {
    if (this.undo.hasPending()) {
      this.undo.commit();
      this.undoMessage = '';
    }
  }

  onBackPress(): boolean {
    if (this.categoryEditorVisible) {
      // 编辑弹层内部还有颜色/删除确认弹层：先让弹层关最上层，再关整张卡片
      if (!this.categoryEditorController.handleBack()) {
        this.closeCategoryEditor();
      }
      return true;
    }
    if (this.anyIndexSheet()) {
      this.closeIndexSheets();
      return true;
    }
    if (this.searching) {
      this.searching = false;
      this.searchText = '';
      this.reload();
      return true;
    }
    if (this.selectedIds.length > 0) {
      this.selectedIds = [];
      return true;
    }
    if (this.fabExpanded) {
      this.fabExpanded = false;
      return true;
    }
    if (this.drawerOpen) {
      this.drawerOpen = false;
      return true;
    }
    if (this.settings.openDrawerOnExit) {
      this.drawerOpen = true;
      return true;
    }
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    context.terminateSelf();
    return true;
  }
}
