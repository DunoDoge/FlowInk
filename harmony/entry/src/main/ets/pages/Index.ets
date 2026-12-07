import { common } from '@kit.AbilityKit';
import { bundleManager } from '@kit.AbilityKit';
import { AppHint, AppTitleBar, immersiveState, setImmersiveEnabled } from '../components/CommonComponents';
import {
  AppSettings,
  changeSorting,
  applyLanguageSetting,
  initializeSettings,
  loadSettings,
} from '../common/AppSettings';
import {
  ReminderSpec,
  cancelPinnedNote,
  logInfo,
  initializeLogging,
  publishReminder,
  requestNotificationPermission,
  setFileLogging,
} from 'platform';
import {
  NoteSection,
  getBooleanSetting,
  getSetting,
  hasPassword,
  initializeDatabase,
  initializePreferences,
  listNotes,
  noteById,
  notesByTag,
  notesWithUncompletedChecklist,
  saveNote,
  searchNotes,
  setSetting,
  deleteNote,
} from 'data';
import { SETTING_LAST_UPDATE_CHECK, SETTING_REMINDER_REGISTRY, SETTING_TOUR_COMPLETE } from 'data';
import { Attachment, Note, mergeNotes } from 'domain';
import { isDebugVersion, shouldShowChangelog, shouldShowTour } from '../model/Onboarding';
import { shouldRequirePasswordOnStart } from '../model/LockRules';
import {
  SORT_OPTIONS,
  SortOption,
  NoteListItem,
  ListItemOptions,
  SwipeAction,
  colorModeOf,
  listItemOf,
  sortColumnOf,
  swipeAction,
  viewModeOf,
} from '../model/ListModel';
import { UndoEntry, UndoKind, UndoState, snapshotOf } from '../model/Undo';
import { ReminderRegistry } from '../model/ReminderRegistry';
import { isAcceptableReminder } from '../model/ReminderRules';
import { refreshCards as refreshWidgetCards } from '../common/CardRefresh';

/**
 * 主界面（任务 4.1、4.2、4.3 与任务组 5）：侧边栏加笔记列表。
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
  @Local drawerOpen: boolean = false;
  @Local fabExpanded: boolean = false;
  @Local notes: Note[] = [];
  @Local selectedIds: number[] = [];
  @Local searching: boolean = false;
  @Local searchText: string = '';
  @Local undoMessage: string = '';
  @Local mergeVisible: boolean = false;
  @Local bulkReminderVisible: boolean = false;
  @Local bulkAt: number = 0;
  private undo: UndoState = new UndoState();
  private context: common.UIAbilityContext | null = null;

  aboutToAppear(): void {
    this.bootstrap();
  }

  onPageShow(): void {
    this.consumeLaunchIntent();
    this.refreshCards();
  }

  /** 数据变化后刷新已添加的卡片（任务 11.3）。 */
  private async refreshCards(): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    await refreshWidgetCards(context);
  }

  /** 处理启动来源留下的意图（任务 10.2、10.3、10.4）。 */
  private consumeLaunchIntent(): void {
    const noteId = AppStorage.get<number>('flowink.pendingNote');
    if (noteId !== undefined) {
      AppStorage.delete('flowink.pendingNote');
      this.getUIContext().getRouter().pushUrl({ url: 'pages/EditPage', params: { noteId: noteId } });
      return;
    }
    if (AppStorage.get<boolean>('flowink.pendingNewNote') === true) {
      AppStorage.delete('flowink.pendingNewNote');
      this.getUIContext().getRouter().pushUrl({ url: 'pages/EditPage', params: {} });
      return;
    }
    if (AppStorage.get<boolean>('flowink.pendingTakePhoto') === true) {
      AppStorage.delete('flowink.pendingTakePhoto');
      this.getUIContext().getRouter().pushUrl({ url: 'pages/EditPage', params: { capture: 'photo' } });
      return;
    }
    const tag = AppStorage.get<string>('flowink.pendingTag');
    if (tag !== undefined) {
      AppStorage.delete('flowink.pendingTag');
      this.searchText = tag;
      this.searching = true;
      this.reload();
    }
  }

  aboutToDisappear(): void {
    this.commitUndo();
  }

  private async bootstrap(): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.context = context;
    initializeLogging(context);
    initializeSettings(context);
    await initializePreferences(context);
    this.settings = await loadSettings();
    applyLanguageSetting(this.settings);
    setFileLogging(this.settings.fileLogging);
    setImmersiveEnabled(this.settings.immersiveEffects);
    await initializeDatabase(context);
    logInfo('Index', '主界面已就绪');
    // 设置了密码且未允许免验证时，启动先要求输入密码（任务 8.2）
    const passwordSet = await hasPassword(context);
    const accessWithoutPassword = await getBooleanSetting('settings_password_access');
    if (shouldRequirePasswordOnStart(passwordSet, accessWithoutPassword)) {
      this.getUIContext().getRouter().pushUrl({ url: 'pages/PasswordPage', params: { unlock: true } });
    }
    await this.routeOnboarding();
    await this.reload();
  }

  private async routeOnboarding(): Promise<void> {
    const info = bundleManager.getBundleInfoForSelfSync(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT);
    const debug = isDebugVersion(info.versionName);
    const tourComplete = await getBooleanSetting(SETTING_TOUR_COMPLETE);
    if (shouldShowTour(tourComplete, debug)) {
      this.getUIContext().getRouter().pushUrl({ url: 'pages/TourPage' });
      return;
    }
    const lastVersion = await getSetting(SETTING_LAST_UPDATE_CHECK);
    if (shouldShowChangelog(lastVersion, info.versionName, debug)) {
      this.getUIContext().getRouter().pushUrl({ url: 'pages/ChangelogPage' });
      return;
    }
    if (lastVersion !== info.versionName) {
      await setSetting(SETTING_LAST_UPDATE_CHECK, info.versionName);
    }
  }

  private listOptions(): ListItemOptions {
    const options = new ListItemOptions();
    options.viewMode = viewModeOf(false);
    options.colorMode = colorModeOf(this.settings.colorScheme);
    options.prettifiedDates = this.settings.prettifiedDates;
    options.sortColumn = sortColumnOf(this.settings.sortingColumn);
    return options;
  }

  private itemOf(note: Note): NoteListItem {
    return listItemOf(note, this.listOptions(), Date.now());
  }

  private async reload(): Promise<void> {
    const sort = sortColumnOf(this.settings.sortingColumn);
    const text = this.searchText.trim();
    if (this.searching && text !== '') {
      this.notes = await searchNotes(this.section, text, this.categoryId, sort);
    } else {
      this.notes = await listNotes(this.section, sort, this.categoryId, false, Date.now());
    }
  }

  private async changeSection(section: NoteSection, categoryId: number): Promise<void> {
    this.commitUndo();
    this.section = section;
    this.categoryId = categoryId;
    this.selectedIds = [];
    this.drawerOpen = false;
    await this.reload();
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      SideBarContainer(SideBarContainerType.Overlay) {
        this.sidebar()
        this.content()
      }
      .showSideBar(this.drawerOpen)
      .onChange((shown: boolean) => {
        this.drawerOpen = shown;
      })
      .sideBarWidth('72%')
      .minContentWidth('60%')
      .width('100%')
      .height('100%')

      Button('+')
        .width(56)
        .height(56)
        .borderRadius(28)
        .margin({ right: 24, bottom: 24 })
        .onClick(() => {
          this.openNewNote();
        })

      if (this.undoMessage !== '') {
        this.undoBar()
      }
    }
    .width('100%')
    .height('100%')
    .bindSheet(this.bulkReminderVisible, this.bulkReminderSheet(), {
      height: SheetSize.FIT_CONTENT,
      onDisappear: () => {
        this.bulkReminderVisible = false;
      },
    })
    .bindSheet(this.mergeVisible, this.mergeSheet(), {
      height: SheetSize.FIT_CONTENT,
      onDisappear: () => {
        this.mergeVisible = false;
      },
    })
  }

  @Builder
  sidebar() {
    Column() {
      Row() {
        Text($r('app.string.app_name'))
          .fontSize(22)
          .fontWeight(FontWeight.Medium)
          .layoutWeight(1)
        Button($r('app.string.edit_tag'))
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .onClick(() => {
            this.getUIContext().getRouter().pushUrl({ url: 'pages/CategoryPage' });
          })
      }
      .width('100%')
      .padding({ left: 20, right: 8, top: 8, bottom: 8 })
      List() {
        ListItem() {
          this.menuRow($r('app.string.notes'), this.section === NoteSection.Notes)
        }
        .onClick(() => {
          this.changeSection(NoteSection.Notes, 0);
        })

        ListItem() {
          this.menuRow($r('app.string.reminders'), this.section === NoteSection.Reminders)
        }
        .onClick(() => {
          this.changeSection(NoteSection.Reminders, 0);
        })

        ListItem() {
          this.menuRow($r('app.string.archive'), this.section === NoteSection.Archive)
        }
        .onClick(() => {
          this.changeSection(NoteSection.Archive, 0);
        })

        ListItem() {
          this.menuRow($r('app.string.trash'), this.section === NoteSection.Trash)
        }
        .onClick(() => {
          this.changeSection(NoteSection.Trash, 0);
        })
      }
      .layoutWeight(1)
    }
    .backgroundColor($r('sys.color.ohos_id_color_sub_background'))
    .width('100%')
    .height('100%')
  }

  @Builder
  menuRow(title: Resource, selected: boolean) {
    Row() {
      Text(title)
        .fontSize(16)
        .fontWeight(selected ? FontWeight.Medium : FontWeight.Regular)
        .layoutWeight(1)
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 14, bottom: 14 })
    .backgroundColor(selected ? $r('sys.color.ohos_id_color_click_effect') : Color.Transparent)
  }

  @Builder
  content() {
    Column() {
      if (this.searching) {
        this.searchBar()
      } else if (this.selectedIds.length > 0) {
        this.selectionBar()
      } else {
        Row() {
          AppTitleBar({
            title: this.title(),
            actionLabel: $r('app.string.search'),
            onAction: () => {
              this.searching = true;
            },
          })
            .layoutWeight(1)
          Button($r('app.string.sort'))
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .bindMenu(this.sortMenu)
        }
        .width('100%')
      }

      if (this.notes.length === 0) {
        Column() {
          AppHint({ text: $r('app.string.no_items_in_list') })
        }
        .layoutWeight(1)
        .width('100%')
        .justifyContent(FlexAlign.Center)
      } else {
        List() {
          ForEach(this.notes, (note: Note) => {
            ListItem() {
              this.noteRow(note)
            }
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
          }, (note: Note) => String(note.creation))
        }
        .layoutWeight(1)
        .width('100%')
        .onTouch(() => {
          this.commitUndo();
        })
      }
    }
    .width('100%')
    .height('100%')
  }

  /** 排序菜单：菜单本身也按沉浸光感开关决定材质（任务 13.1）。 */
  @Builder
  sortMenu() {
    Column() {
      ForEach(SORT_OPTIONS, (option: SortOption) => {
        Text($r('app.strarray.sortable_columns_human_readable', option.index))
          .fontSize(15)
          .width('100%')
          .padding({ left: 16, right: 16, top: 12, bottom: 12 })
          .onClick(() => {
            changeSorting(this.settings, option.value);
            this.reload();
          })
      }, (option: SortOption) => option.value)
    }
    .width(200)
    .backgroundBlurStyle(immersiveState.enabled ? BlurStyle.COMPONENT_ULTRA_THICK : BlurStyle.NONE)
  }

  @Builder
  searchBar() {
    Row() {
      TextInput({ text: this.searchText, placeholder: $r('app.string.search') })
        .layoutWeight(1)
        .height(40)
        .onChange((value: string) => {
          this.searchText = value;
          if (this.settings.instantSearch) {
            this.reload();
          }
        })
        .onSubmit(() => {
          this.reload();
        })
      Button($r('app.string.cancel'))
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .onClick(() => {
          this.searching = false;
          this.searchText = '';
          this.reload();
        })
    }
    .width('100%')
    .height(56)
    .padding({ left: 16, right: 8 })
    .backgroundBlurStyle(immersiveState.enabled ? BlurStyle.COMPONENT_ULTRA_THICK : BlurStyle.NONE)
  }

  @Builder
  selectionBar() {
    Row() {
      Button($r('app.string.cancel'))
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .onClick(() => {
          this.selectedIds = [];
        })
      Text(`${this.selectedIds.length}`)
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .layoutWeight(1)
        .textAlign(TextAlign.Center)
      Button($r('app.string.select_all'))
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .onClick(() => {
          this.selectedIds = this.notes.map((note: Note) => note.creation ?? 0);
        })
      Button($r('app.string.archive'))
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .onClick(() => {
          this.archiveSelected(true);
        })
      Button($r('app.string.trash'))
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .onClick(() => {
          this.trashSelected(true);
        })
      Button($r('app.string.reminder'))
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .onClick(() => {
          this.bulkAt = Date.now() + 60 * 60 * 1000;
          this.bulkReminderVisible = true;
        })
      if (this.selectedIds.length > 1) {
        Button($r('app.string.merge'))
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .onClick(() => {
            this.mergeVisible = true;
          })
      }
    }
    .width('100%')
    .height(56)
    .padding({ left: 8, right: 8 })
  }

  @Builder
  noteRow(note: Note) {
    Row() {
      if (this.selectedIds.length > 0) {
        Checkbox()
          .select(this.selectedIds.includes(note.creation ?? 0))
          .margin({ right: 8 })
      }
      Column() {
        Text(this.itemOf(note).title)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
        if (this.itemOf(note).content !== '') {
          Text(this.itemOf(note).content)
            .fontSize(14)
            .fontColor($r('sys.color.ohos_id_color_secondary'))
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
            .margin({ top: 4 })
        }
        Row() {
          Text(this.itemOf(note).timeText)
            .fontSize(12)
            .fontColor($r('sys.color.ohos_id_color_tertiary'))
          if (this.itemOf(note).checklistText !== '') {
            Text(` ☑ ${this.itemOf(note).checklistText}`)
              .fontSize(12)
              .fontColor($r('sys.color.ohos_id_color_tertiary'))
          }
          if (this.itemOf(note).reminderText !== '') {
            Text(` ⏰ ${this.itemOf(note).reminderText}`)
              .fontSize(12)
              .fontColor($r('sys.color.ohos_id_color_tertiary'))
          }
        }
        .margin({ top: 6 })
        .width('100%')
      }
      .layoutWeight(1)
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 12 })
    .backgroundColor(this.itemOf(note).background === '' ? Color.Transparent : this.itemOf(note).background)
  }

  @Builder
  swipeBuilder(note: Note) {
    Row() {
      Text(this.swipeLabel())
        .fontSize(14)
        .fontColor(Color.White)
        .padding({ left: 16, right: 16 })
    }
    .height('100%')
    .backgroundColor($r('sys.color.ohos_id_color_warning'))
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

  private async performSwipe(note: Note): Promise<void> {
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

  private async archiveNotes(notes: Note[], archive: boolean): Promise<void> {
    const snapshots = notes.map((note: Note) => snapshotOf(note));
    for (const note of notes) {
      note.archived = archive;
      note.lastModification = Date.now();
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
      note.lastModification = Date.now();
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
        .fontSize(20)
        .fontWeight(FontWeight.Medium)
        .width('100%')
        .margin({ bottom: 12 })
      Text(new Date(this.bulkAt).toLocaleString())
        .fontSize(16)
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
    const registry = ReminderRegistry.decode(await getSetting(SETTING_REMINDER_REGISTRY));
    for (const note of this.selectedNotes()) {
      note.alarm = String(this.bulkAt);
      await saveNote(this.context, note, true);
      if (!granted || note.locked) {
        continue;
      }
      const spec = new ReminderSpec();
      spec.at = this.bulkAt;
      spec.noteId = note.creation ?? 0;
      spec.title = note.title;
      spec.content = note.content;
      spec.expiredContent = note.content;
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

  @Builder
  mergeSheet() {
    Column() {
      Text($r('app.string.merge'))
        .fontSize(20)
        .fontWeight(FontWeight.Medium)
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
    let duplicated = 0;
    const merged = mergeNotes(selected, keepOriginals, (attachment: Attachment) => {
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

  @Builder
  undoBar() {
    Row() {
      Text($r('app.string.' + this.undoMessage))
        .fontSize(14)
        .layoutWeight(1)
        .fontColor(Color.White)
      Button($r('app.string.undo'))
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .fontColor(Color.White)
        .onClick(() => {
          this.undoLast();
        })
    }
    .width('100%')
    .padding({ left: 16, right: 8, top: 8, bottom: 8 })
    .backgroundColor($r('sys.color.ohos_id_color_emphasize'))
  }

  private title(): Resource {
    switch (this.section) {
      case NoteSection.Archive:
        return $r('app.string.archive');
      case NoteSection.Trash:
        return $r('app.string.trash');
      case NoteSection.Reminders:
        return $r('app.string.reminders');
      case NoteSection.Uncategorized:
        return $r('app.string.settings_show_uncategorized');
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

  private async archiveSelected(archive: boolean): Promise<void> {
    await this.archiveNotes(this.selectedNotes(), archive);
    this.selectedIds = [];
  }

  private async trashSelected(trash: boolean): Promise<void> {
    const notes = this.selectedNotes();
    await this.trashNotes(notes, trash);
    this.selectedIds = [];
  }

  private async trashNotes(notes: Note[], trash: boolean): Promise<void> {
    const snapshots = notes.map((note: Note) => snapshotOf(note));
    for (const note of notes) {
      note.trashed = trash;
      note.lastModification = Date.now();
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
