import { common } from '@kit.AbilityKit';
import { pasteboard } from '@kit.BasicServicesKit';
import { abilityAccessCtrl, Permissions } from '@kit.AbilityKit';
import { i18n } from '@kit.LocalizationKit';
import { LengthMetrics, promptAction } from '@kit.ArkUI';
import { ChecklistEditor } from '../components/ChecklistEditor';
import { CenteredDialog } from '../components/CenteredDialog';
import { VideoThumbnail } from '../components/VideoThumbnail';
import {
  allNotes,
  attachmentPath,
  attachmentSize,
  copyIntoAttachments,
  categories,
  newAttachmentName,
  initializeDatabase,
  initializePreferences,
  decryptContent,
  encryptContent,
  getBooleanSetting,
  getSetting,
  hasPassword,
  isUnlocked,
  listTags,
  noteById,
  registerTags,
  saveNote,
  setBooleanSetting,
  setSetting,
} from 'data';
import {
  SETTING_ATTACHMENTS_ON_BOTTOM,
  SETTING_COLORS_APP,
  SETTING_KEEP_CHECKED,
  SETTING_KEEP_CHECKMARKS,
  SETTING_PRETTIFIED_DATES,
  SETTING_REMINDER_REGISTRY,
} from 'data';
import {
  Note,
  NoteInfo,
  SaveBaselines,
  SaveDecision,
  checklistCompletionLabel,
  formatDate,
  getNoteInfo,
  planDiscard,
  planSave,
  noteToPersist,
  parseChecklist,
  serializeChecklist,
  ChecklistItem,
  ChecklistTextOptions,
  SAVED_CHECKLIST_OPTIONS,
  DefaultWordCounter,
  behaviorOf,
  toggleItem,
  Tag,
  mergeTagCatalog,
  planTagging,
  preselectedTagIndexes,
  removeTags,
  Category,
  LinkKind,
  LinkSpan,
  findLinks,
  linkTarget,
  Attachment,
  AttachmentKind,
  MIME_TYPE_CONTACT_EXT,
  MIME_TYPE_FILES,
  MIME_TYPE_AUDIO,
  MIME_TYPE_IMAGE,
  MIME_TYPE_SKETCH,
  MIME_TYPE_VIDEO,
  ATTACHMENT_NAME_FORMAT,
  formatFileSize,
  formatShortTime,
  parseDate,
  relativeTime,
  kindOf,
  mimeTypeOfName,
  coordinatesText,
  presetRecurrenceRule,
} from 'domain';
import {
  AudioRecorder,
  CaptureMode,
  MediaPlayer,
  ReminderSpec,
  cancelReminder,
  captureMedia,
  fileNameOfUri,
  getCurrentLocation,
  mapWant,
  pickFiles,
  cancelPinnedNote,
  publishPinnedNote,
  publishReminder,
  requestLocationPermission,
  requestNotificationPermission,
  ShareRecord,
  fileUriOf,
  logInfo,
  share,
  shareFile,
} from 'platform';
import { deleteAttachmentFiles } from 'data';
import { canSaveLockedContent } from '../model/LockRules';
import { currentAppLanguageIsRtl, currentLayoutDirection } from '../common/LanguageRuntime';
import { takeCreatedCategoryId } from '../model/CategoryPicker';
import { argbCss, colorModeOf, parseArgb, usesCategoryStrip } from '../model/ListModel';
import { ReminderRegistry } from '../model/ReminderRegistry';
import { notificationText, reminderBodyOf } from '../model/NotificationRules';
import { shareRecords } from '../model/ShareRules';
import { isAcceptableReminder, reminderOf, snoozeUntil } from '../model/ReminderRules';
import { localizedAppName } from '../common/AppName';

/**
 * 编辑页（任务组 6 的第一部分）：标题与正文编辑、离开或切后台时自动保存、空笔记不保存、
 * 无变化不保存、放弃更改、已删除的笔记不复活、分类/归档/回收站/锁定状态切换、信息面板、
 * 清单与纯文本互转、插入时间戳。
 *
 * 保存的判断全部来自领域层：`planSave` 决定要不要写、`noteToPersist` 决定写什么、
 * `SaveBaselines` 保存“上一次保存”的基线。数据层只负责把结果落库。
 */
@Entry
@ComponentV2
struct EditPage {
  @Local title: string = '';
  @Local content: string = '';
  @Local checklist: boolean = false;
  @Local archived: boolean = false;
  @Local trashed: boolean = false;
  @Local locked: boolean = false;
  @Local infoVisible: boolean = false;
  @Local info: NoteInfo = new NoteInfo();
  @Local ready: boolean = false;
  @Local items: ChecklistItem[] = [];
  @Local conversionVisible: boolean = false;
  @Local convertKeepChecked: boolean = true;
  @Local convertKeepMarks: boolean = true;
  private behavior: number = 0;
  @Local tagsVisible: boolean = false;
  @Local tagList: Tag[] = [];
  @Local tagSelected: number[] = [];
  @Local categoriesVisible: boolean = false;
  @Local categoryOptions: Category[] = [];
  @Local links: LinkSpan[] = [];
  @Local linkVisible: boolean = false;
  @Local selectedLink: LinkSpan = new LinkSpan();
  @Local attachmentSheetVisible: boolean = false;
  @Local attachmentActionsVisible: boolean = false;
  @Local actionAttachment: Attachment = new Attachment();
  @Local locationSheetVisible: boolean = false;
  @Local recording: boolean = false;
  @Local lockedContentHidden: boolean = false;
  @Local reminderVisible: boolean = false;
  @Local reminderAt: number = 0;
  @Local reminderRepeat: string = 'NONE';
  @Local pinned: boolean = false;
  @Local categoryStrip: string = '';
  /** 「分类配色」设置是否启用编辑页色条（任务 3.2）。 */
  private stripEnabled: boolean = false;
  /** 页面重新创建、尚未加载完就收到新建分类结果时，等加载完再消费。 */
  private consumeOnReady: boolean = false;
  @Local creationLabel: string = '';
  @Local modifiedLabel: string = '';
  @Local attachmentsOnBottom: boolean = false;
  @Local prettifiedDates: boolean = true;
  @Local playingAttachmentId: number = 0;
  @Local attachmentActionLabels: string[] = [];
  /** 正文区可用宽度与按内容量出来的高度（任务 13.4 的 E-2：正文按内容高度，提醒行紧随）。 */
  @Local textWidth: number = 0;
  @Local contentHeight: number = 40;
  private recorder: AudioRecorder = new AudioRecorder();
  private player: MediaPlayer = new MediaPlayer();
  private pendingRecordingName: string = '';
  private passwordChecked: boolean = false;
  /** 编辑中的笔记。普通对象没有属性级响应，附件网格依赖整体重新赋值来刷新。 */
  @Local editor: Note = new Note();
  private baselines: SaveBaselines = new SaveBaselines(new Note());
  /** 打开编辑页时笔记的标识；新笔记为 null。 */
  private originalCreation: number | null = null;
  private context: common.UIAbilityContext | null = null;
  private saving: boolean = false;

  aboutToAppear(): void {
    this.load();
  }

  onPageShow(): void {
    // 从解锁页回来时把正文解密出来，并记下本次已验证
    if (isUnlocked()) {
      this.passwordChecked = true;
    }
    if (this.lockedContentHidden && isUnlocked()) {
      this.revealLockedContent();
    }
    // 先同步子页面写进数据库的附件，再消费从类别页带回的新建分类，
    // 避免同步附件时用数据库副本覆盖刚设置的分类（任务 3.4）
    this.syncExternalAttachments()
      .catch(() => {
        logInfo('EditPage', '同步外部附件失败');
      })
      .then(() => this.consumeCreatedCategory())
      .catch(() => {
        logInfo('EditPage', '关联新建分类失败');
      });
  }

  private async revealLockedContent(): Promise<void> {
    const stored = await noteById(this.originalCreation ?? 0);
    if (stored === null) {
      return;
    }
    const plain = await decryptContent(stored.content);
    if (plain !== null) {
      this.passwordChecked = true;
      this.content = plain;
      this.lockedContentHidden = false;
      this.editor.content = plain;
      this.baselines = new SaveBaselines(stored);
      this.baselines.advanceTo(stored.copy());
      this.refreshInfo();
      this.recomputeContentSoon();
    }
  }

  onPageHide(): void {
    // 切到后台时保存（任务 6.1）
    this.save(false);
  }

  /**
   * 从涂鸦页等子页面回来时，把别的页面写进数据库的附件同步进编辑器（任务 7.6）。
   * 编辑器里的附件与数据库一致时（比如单纯前后台切换）什么都不做，避免覆盖正在进行的修改。
   */
  private async syncExternalAttachments(): Promise<void> {
    if (!this.ready || this.saving || this.originalCreation === null) {
      return;
    }
    const stored = await noteById(this.originalCreation);
    if (stored === null || this.saving) {
      return;
    }
    const same = this.editor.attachments.length === stored.attachments.length
      && this.editor.attachments.every((one: Attachment) =>
        stored.attachments.some((other: Attachment) => other.sameAs(one)
          && other.uriPath === one.uriPath && other.size === one.size));
    if (same) {
      return;
    }
    this.editor = stored.copy(true);
    this.baselines = new SaveBaselines(stored);
    this.refreshTimestamps();
  }

  aboutToDisappear(): void {
    this.save(true);
  }

  private async load(): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.context = context;
    await initializePreferences(context);
    await initializeDatabase(context);
    const params = this.getUIContext().getRouter().getParams() as EditParams;
    const noteId = params === undefined || params === null ? undefined : params.noteId;
    const captureRequested = params !== undefined && params !== null && params.capture === 'photo';
    const checklistRequested = params !== undefined && params !== null && params.checklist === true;
    const categoryId = params === undefined || params === null ? undefined : params.categoryId;
    let original = new Note();
    if (noteId !== undefined) {
      const stored = await noteById(noteId);
      if (stored === null) {
        // 笔记已被删除，直接回到列表（任务 6.2）
        promptAction.showToast({ message: $r('app.string.shortcut_note_deleted') });
        this.getUIContext().getRouter().back();
        return;
      }
      original = stored;
    } else {
      // 新建笔记：标识在保存时才生成
      original = new Note();
      if (categoryId !== undefined) {
        original.category = null;
        original.creation = null;
      }
      if (checklistRequested) {
        // 清单模式是这个新笔记的初始状态，不算用户改动；
        // 否则切到后台或返回时，自动保存会把空清单写成一条空白笔记。
        original.checklist = true;
      }
    }
    this.editor = original.copy(true);
    this.originalCreation = original.creation;
    this.baselines = new SaveBaselines(original);
    this.title = original.title;
    this.content = original.content;
    // 锁定笔记：本应用加密的正文在解锁后显示明文，未解锁时只显示解锁入口（任务 8.3）
    if (original.locked && original.content.startsWith('ENC1:')) {
      const plain = isUnlocked() ? await decryptContent(original.content) : null;
      if (plain === null) {
        this.lockedContentHidden = true;
        this.content = '';
      } else {
        this.content = plain;
        this.passwordChecked = true;
      }
    }
    this.checklist = original.checklist;
    // 从悬浮按钮的“清单”进来：新笔记直接以清单模式打开
    if (checklistRequested && noteId === undefined) {
      this.checklist = true;
      this.items = [];
    }
    this.attachmentsOnBottom = await getBooleanSetting(SETTING_ATTACHMENTS_ON_BOTTOM);
    this.prettifiedDates = await getBooleanSetting(SETTING_PRETTIFIED_DATES);
    this.archived = original.archived;
    this.trashed = original.trashed;
    this.locked = original.locked;
    // 标题栏上的分类颜色只以色条呈现，不铺底色（任务 13.4）；配色设置决定是否显示
    const colorSetting = await getSetting(SETTING_COLORS_APP);
    this.stripEnabled = usesCategoryStrip(colorModeOf(colorSetting));
    this.items = parseChecklist(original.content);
    this.behavior = behaviorOf('0');
    this.refreshInfo();
    this.updateCategoryStrip();
    this.refreshTimestamps();
    this.ready = true;
    if (this.consumeOnReady) {
      this.consumeOnReady = false;
      this.consumeCreatedCategory().catch(() => {
        logInfo('EditPage', '关联新建分类失败');
      });
    }
    if (captureRequested) {
      // 从“拍照笔记”快捷方式进来：直接调起相机（任务 10.4）
      await this.capture(CaptureMode.Photo);
    }
  }

  private refreshInfo(): void {
    this.editor.title = this.title;
    this.editor.content = this.content;
    this.editor.checklist = this.checklist;
    this.info = getNoteInfo(this.editor, new DefaultWordCounter());
    this.links = findLinks(this.content);
  }

  /** 底部的时间戳行（fragment_detail.xml 的 detail_timestamps）：创建与最后修改时间。 */
  private refreshTimestamps(): void {
    const creation = this.editor.creation === null ? Date.now() : this.editor.creation;
    const modified = this.editor.lastModification === null ? creation : this.editor.lastModification;
    this.creationLabel = this.timestampLabel($r('app.string.creation').id, creation);
    this.modifiedLabel = this.timestampLabel($r('app.string.last_update').id, modified);
  }

  /** 按正文内容量出输入框高度（安卓版 EditText 的 wrap_content：卡片随内容增高，提醒行紧随其后）。 */
  private recomputeContentHeight(): void {
    if (this.textWidth <= 0) {
      return;
    }
    const size = this.getUIContext().getMeasureUtils().measureTextSize({
      textContent: this.content === '' ? ' ' : this.content,
      constraintWidth: Math.max(40, this.textWidth - 14),
      fontSize: 16,
    });
    const height = Math.max(40, Number(size.height) + 18);
    if (Math.abs(height - this.contentHeight) > 1) {
      this.contentHeight = height;
    }
  }

  /** 程序性改了正文后，等布局刷新一帧再按新内容重算高度。 */
  private recomputeContentSoon(): void {
    setTimeout(() => {
      this.recomputeContentHeight();
    }, 0);
  }

  /** 安卓版 initViewFooter：前缀加空格再加日期；“美化日期”开启时用相对时间。 */
  private timestampLabel(prefixId: number, timestamp: number): string {    const context = this.getUIContext().getHostContext();
    const prefix = context?.resourceManager.getStringSync(prefixId) ?? '';
    const date = this.prettifiedDates
      ? relativeTime(timestamp, Date.now(), i18n.System.getAppPreferredLanguage())
      : formatDate(timestamp, 'yyyy-MM-dd HH:mm');
    return date === '' ? '' : `${prefix} ${date}`;
  }

  build() {
    Stack() {
      Column() {
        this.detailTitleBar()

        if (this.ready && this.lockedContentHidden) {
          Column() {
            Text($r('app.string.note_locked'))
              .fontSize($r('app.float.text_big'))
              .fontColor($r('app.color.text_color_lighter'))
              .margin({ bottom: 16 })
            Button($r('app.string.unlock'))
              .onClick(() => {
                this.getUIContext().getRouter().pushUrl({ url: 'pages/PasswordPage', params: { unlock: true } });
              })
          }
          .layoutWeight(1)
          .width('100%')
          .justifyContent(FlexAlign.Center)
          .backgroundColor($r('app.color.gray_bg'))
        } else if (this.ready) {
          // detail_wrapper：灰底、白卡片（fragment_detail.xml）
          Column() {
            this.titleCard()

            Scroll() {
              Column() {
                if (!this.attachmentsOnBottom && this.editor.attachments.length > 0) {
                  this.attachmentGrid()
                }
                if (this.editor.latitude !== null && this.editor.longitude !== null) {
                  this.locationRow()
                }
                if (this.checklist) {
                  ChecklistEditor({
                    items: this.items,
                    behavior: this.behavior,
                    onChanged: (items: ChecklistItem[]) => {
                      this.items = items;
                      this.content = serializeChecklist(items, SAVED_CHECKLIST_OPTIONS);
                    },
                  })
                } else {
                  TextArea({ text: this.content, placeholder: $r('app.string.note_content') })
                    .width('100%')
                    .height(this.contentHeight)
                    .fontSize($r('app.float.detail_content_size'))
                    .fontColor($r('app.color.text_color'))
                    .placeholderColor($r('app.color.text_color_lighter'))
                    .backgroundColor(Color.Transparent)
                    .padding({ left: 6, right: 8, top: 8 })
                    .onChange((value: string) => {
                      this.content = value;
                      this.recomputeContentHeight();
                    })
                }
                this.reminderRow()
                if (this.links.length > 0) {
                  this.linkBar()
                }
                if (this.attachmentsOnBottom && this.editor.attachments.length > 0) {
                  this.attachmentGrid()
                }
              }
              .width('100%')
              .onAreaChange((oldArea: Area, newArea: Area) => {
                const width = Number(newArea.width);
                if (Math.abs(width - this.textWidth) > 1) {
                  this.textWidth = width;
                  this.recomputeContentHeight();
                }
              })
            }
            .layoutWeight(1)
            .width('100%')
            .scrollBar(BarState.Off)
            .align(Alignment.Top)
            .backgroundColor($r('app.color.list_bg'))
            .borderRadius(2)

            Row() {
              Text(this.creationLabel)
                .fontSize($r('app.float.text_small'))
                .fontColor($r('app.color.text_color_lighter'))
                .layoutWeight(1)
              Text(this.modifiedLabel)
                .fontSize($r('app.float.text_small'))
                .fontColor($r('app.color.text_color_lighter'))
            }
            .width('100%')
            .padding({
              left: $r('app.float.horizontal_margin'),
              right: $r('app.float.horizontal_margin'),
              top: 3,
              bottom: 3,
            })
          }
          .layoutWeight(1)
          .width('100%')
          .backgroundColor($r('app.color.gray_bg'))
          .padding({
            left: $r('app.float.padding_half'),
            right: $r('app.float.padding_half'),
            top: $r('app.float.padding_half'),
          })
        }
      }
      .width('100%')
      .height('100%')
      .gesture(PanGesture({ direction: PanDirection.Horizontal })
        .onActionEnd((event: GestureEvent) => {
          // 从左侧往右划：保存当前笔记并新建一条（任务 6.7）
          if (event.offsetX > 150) {
            this.saveAndNew();
          }
        }))

      if (this.anySheetOpen()) {
        CenteredDialog({
          cardWidth: this.sheetWidth(),
          maxCardHeight: '80%',
          onDismiss: () => {
            this.closeSheets();
          },
        }) {
          this.editSheetBody()
        }
      }
    }
    .width('100%')
    .height('100%')
    .direction(currentLayoutDirection())
  }

  /**
   * 详情页所有半模态共用一个 bindSheet（同组件多次 bindSheet 只有最后一个生效），
   * 通过各自的 visible 状态切换内容。
   */
  private anySheetOpen(): boolean {
    return this.infoVisible || this.conversionVisible || this.categoriesVisible || this.tagsVisible
      || this.linkVisible || this.attachmentSheetVisible || this.attachmentActionsVisible
      || this.reminderVisible || this.locationSheetVisible;
  }

  /** 各弹层的卡片宽度：附件对话框与长按操作对话框按安卓实测略宽。 */
  private sheetWidth(): string {
    return this.attachmentSheetVisible || this.attachmentActionsVisible ? '84%' : '80%';
  }

  private closeSheets(): void {
    this.infoVisible = false;
    this.conversionVisible = false;
    this.categoriesVisible = false;
    this.tagsVisible = false;
    this.linkVisible = false;
    this.attachmentSheetVisible = false;
    this.attachmentActionsVisible = false;
    this.reminderVisible = false;
    this.locationSheetVisible = false;
  }

  @Builder
  editSheetBody() {
    if (this.infoVisible) {
      this.infoSheet()
    } else if (this.conversionVisible) {
      this.conversionSheet()
    } else if (this.categoriesVisible) {
      this.categorySheet()
    } else if (this.tagsVisible) {
      this.tagsSheet()
    } else if (this.linkVisible) {
      this.linkSheet()
    } else if (this.attachmentSheetVisible) {
      this.attachmentSheet()
    } else if (this.attachmentActionsVisible) {
      this.attachmentActionSheet()
    } else if (this.reminderVisible) {
      this.reminderSheet()
    } else if (this.locationSheetVisible) {
      this.locationSheet()
    }
  }

  /** 详情页标题栏（menu_detail.xml）：返回、附件、分类、标签、分享、溢出菜单。 */
  @Builder
  detailTitleBar() {
    Row() {
      Image($r('app.media.ic_arrow_back'))
        .width($r('app.float.menu_icon_size'))
        .height($r('app.float.menu_icon_size'))
        .fillColor(Color.White)
        .rotate({ angle: currentAppLanguageIsRtl() ? 180 : 0 })
        .margin({ start: LengthMetrics.vp(16) })
        .onClick(() => {
          this.getUIContext().getRouter().back();
        })
      Blank()
      Image($r('app.media.ic_attachment_white_24dp'))
        .width($r('app.float.menu_icon_size'))
        .height($r('app.float.menu_icon_size'))
        .margin({ left: 12 })
        .onClick(() => {
          this.attachmentSheetVisible = true;
        })
      Image($r('app.media.ic_folder_special_white_24dp'))
        .width($r('app.float.menu_icon_size'))
        .height($r('app.float.menu_icon_size'))
        .margin({ left: 12 })
        .onClick(() => {
          this.openCategories();
        })
      Image($r('app.media.ic_loyalty_white_24dp'))
        .width($r('app.float.menu_icon_size'))
        .height($r('app.float.menu_icon_size'))
        .margin({ left: 12 })
        .onClick(() => {
          this.openTags();
        })
      Image($r('app.media.ic_share_white_24dp'))
        .width($r('app.float.menu_icon_size'))
        .height($r('app.float.menu_icon_size'))
        .margin({ left: 12 })
        .onClick(() => {
          this.shareNote();
        })
      Image($r('app.media.ic_more_vert'))
        .width($r('app.float.menu_icon_size'))
        .height($r('app.float.menu_icon_size'))
        .fillColor(Color.White)
        .margin({ left: 12, right: 16 })
        .bindMenu(this.overflowMenu)
    }
    .width('100%')
    .height($r('app.float.toolbar_height'))
    .backgroundColor($r('app.color.colorPrimary'))
  }

  /** 溢出菜单（menu_detail.xml 的 500–1100 项，顺序一致）。 */
  @Builder
  overflowMenu() {
    Column() {
      Text(this.checklist ? $r('app.string.checklist_off') : $r('app.string.checklist_on'))
        .fontSize($r('app.float.text_big'))
        .fontColor($r('app.color.text_color'))
        .width('100%')
        .padding({ left: 16, right: 16, top: 12, bottom: 12 })
        .textAlign(TextAlign.Start)
        .onClick(() => {
          this.toggleChecklist();
        })
      Text(this.locked ? $r('app.string.unlock') : $r('app.string.lock'))
        .fontSize($r('app.float.text_big'))
        .fontColor($r('app.color.text_color'))
        .width('100%')
        .padding({ left: 16, right: 16, top: 12, bottom: 12 })
        .textAlign(TextAlign.Start)
        .onClick(() => {
          this.toggleLock();
        })
      Text($r('app.string.pin_note'))
        .fontSize($r('app.float.text_big'))
        .fontColor($r('app.color.text_color'))
        .width('100%')
        .padding({ left: 16, right: 16, top: 12, bottom: 12 })
        .textAlign(TextAlign.Start)
        .onClick(() => {
          this.togglePinned();
        })
      Text(this.archived ? $r('app.string.unarchive') : $r('app.string.archive'))
        .fontSize($r('app.float.text_big'))
        .fontColor($r('app.color.text_color'))
        .width('100%')
        .padding({ left: 16, right: 16, top: 12, bottom: 12 })
        .textAlign(TextAlign.Start)
        .onClick(() => {
          this.toggleArchived();
        })
      Text(this.trashed ? $r('app.string.untrash') : $r('app.string.trash'))
        .fontSize($r('app.float.text_big'))
        .fontColor($r('app.color.text_color'))
        .width('100%')
        .padding({ left: 16, right: 16, top: 12, bottom: 12 })
        .textAlign(TextAlign.Start)
        .onClick(() => {
          this.toggleTrashed();
        })
      Text($r('app.string.discard_changes'))
        .fontSize($r('app.float.text_big'))
        .fontColor($r('app.color.text_color'))
        .width('100%')
        .padding({ left: 16, right: 16, top: 12, bottom: 12 })
        .textAlign(TextAlign.Start)
        .onClick(() => {
          this.discard();
        })
      Text($r('app.string.info'))
        .fontSize($r('app.float.text_big'))
        .fontColor($r('app.color.text_color'))
        .width('100%')
        .padding({ left: 16, right: 16, top: 12, bottom: 12 })
        .textAlign(TextAlign.Start)
        .onClick(() => {
          this.refreshInfo();
          this.infoVisible = true;
        })
    }
    .width(177)
    .borderRadius(8)
    .backgroundColor($r('app.color.dialog_background'))
  }

  /** 标题卡片（fragment_detail.xml 的 detail_tile_card）：白色卡、分类色条、16sp 粗体标题。 */
  @Builder
  titleCard() {
    TextInput({ text: this.title, placeholder: $r('app.string.note_title') })
      .fontSize($r('app.float.detail_title_size'))
      .fontWeight(FontWeight.Bold)
      .fontColor($r('app.color.text_color'))
      .placeholderColor($r('app.color.text_color_lighter'))
      .padding({ left: 6, right: 16, top: 6, bottom: 6 })
      .onChange((value: string) => {
        this.title = value;
      })
      .width('100%')
      .backgroundColor($r('app.color.list_bg'))
      .borderRadius(2)
      .border({
        width: { left: $r('app.float.category_marker_width') },
        color: { left: this.categoryStrip === '' ? Color.Transparent : this.categoryStrip },
      })
      .margin({ bottom: 6 })
  }

  /** 位置行（fragment_detail_content.xml 的 location）：点开位置操作。 */
  @Builder
  locationRow() {
    Row() {
      Image($r('app.media.ic_pin_drop_black_24dp'))
        .width($r('app.float.note_icon_size'))
        .height($r('app.float.note_icon_size'))
        .opacity(0.6)
        .margin({ right: 8 })
      Text(this.editor.address === null ? '' : this.editor.address)
        .fontSize($r('app.float.text_small'))
        .fontColor($r('app.color.location_text'))
        .layoutWeight(1)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
    .padding({ left: $r('app.float.padding_half'), right: $r('app.float.padding_half'),
      top: 10, bottom: 10 })
    .onClick(() => {
      this.locationSheetVisible = true;
    })
  }

  /** 提醒行（fragment_detail_content.xml 的 reminder_layout）：闹钟图标加时间，点开设置提醒。 */
  @Builder
  reminderRow() {
    Row() {
      Image($r('app.media.ic_alarm_black_18dp'))
        .width(20)
        .height(20)
        .opacity(0.6)
        .margin({ right: 5 })
      if (this.editor.alarm === null) {
        Text($r('app.string.add_reminder'))
          .fontSize($r('app.float.text_small'))
          .fontColor($r('app.color.text_color_lighter'))
          .layoutWeight(1)
      } else {
        Text(new Date(Number(this.editor.alarm)).toLocaleString())
          .fontSize($r('app.float.text_small'))
          .fontColor($r('app.color.text_color_lighter'))
          .layoutWeight(1)
      }
    }
    .width('100%')
    .padding({
      left: $r('app.float.padding_half'),
      right: $r('app.float.padding_half'),
      top: 10,
      bottom: 10,
    })
    .onClick(() => {
      this.openReminder();
    })
  }

  /** 打开提醒设置弹层：预填当前提醒或一小时后。 */
  private openReminder(): void {
    this.reminderAt = this.editor.alarm === null ? Date.now() + 60 * 60 * 1000 : Number(this.editor.alarm);
    this.reminderRepeat = this.editor.recurrenceRule === null ? 'NONE' : 'DAILY';
    this.reminderVisible = true;
  }

  @Builder
  reminderSheet() {
    Column() {
      Text($r('app.string.set_reminder'))
        .fontSize(20)
        .fontWeight(FontWeight.Medium)
        .width('100%')
        .margin({ bottom: 12 })
      Text(new Date(this.reminderAt).toLocaleString())
        .fontSize(16)
        .width('100%')
      Row() {
        Button($r('app.string.date'))
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .onClick(() => {
            this.pickDate();
          })
        Button($r('app.string.time'))
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .onClick(() => {
            this.pickTime();
          })
      }
      .width('100%')
      .margin({ top: 8 })
      Row() {
        ForEach(['NONE', 'DAILY', 'WEEKLY', 'MONTHLY', 'YEARLY'], (option: string) => {
          Button(option)
            .buttonStyle(this.reminderRepeat === option ? ButtonStyleMode.EMPHASIZED : ButtonStyleMode.TEXTUAL)
            .fontSize(12)
            .onClick(() => {
              this.reminderRepeat = option;
            })
        }, (option: string) => option)
      }
      .width('100%')
      .margin({ top: 12 })
      Row() {
        Button($r('app.string.remove_reminder'))
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .fontColor($r('app.color.warning'))
          .onClick(() => {
            this.clearReminder();
          })
        Blank()
        Button($r('app.string.ok'))
          .onClick(() => {
            this.applyReminder();
          })
      }
      .width('100%')
      .margin({ top: 16 })
    }
    .width('100%')
    .padding(24)
    .alignItems(HorizontalAlign.Start)
  }

  private pickDate(): void {
    const selected = new Date(this.reminderAt);
    DatePickerDialog.show({
      selected: selected,
      onDateAccept: (value: Date) => {
        const next = new Date(this.reminderAt);
        next.setFullYear(value.getFullYear(), value.getMonth(), value.getDate());
        this.reminderAt = next.getTime();
      },
    });
  }

  private pickTime(): void {
    const selected = new Date(this.reminderAt);
    TimePickerDialog.show({
      selected: selected,
      onAccept: (value: TimePickerResult) => {
        const next = new Date(this.reminderAt);
        next.setHours(value.hour, value.minute, 0, 0);
        this.reminderAt = next.getTime();
      },
    });
  }

  /** 应用提醒：拒绝过去的时间，保存重复规则并登记系统提醒（任务 9.2、9.3）。 */
  private async applyReminder(): Promise<void> {
    if (!isAcceptableReminder(this.reminderAt, Date.now())) {
      promptAction.showToast({ message: $r('app.string.reminder_past_time') });
      return;
    }
    this.editor.alarm = String(this.reminderAt);
    this.editor.recurrenceRule = this.reminderRepeat === 'NONE'
      ? null
      : presetRecurrenceRule(this.reminderRepeat);
    this.reminderVisible = false;
    await this.save(false);
    await this.scheduleReminder();
  }

  private async clearReminder(): Promise<void> {
    this.editor.alarm = null;
    this.editor.recurrenceRule = null;
    this.reminderVisible = false;
    await this.save(false);
    await this.cancelScheduledReminder();
  }

  /** 登记系统代理提醒，并记下系统标识。 */
  private async scheduleReminder(): Promise<void> {
    if (this.context === null || this.originalCreation === null) {
      return;
    }
    const granted = await requestNotificationPermission(this.context);
    if (!granted) {
      promptAction.showToast({ message: $r('app.string.denied_notifications_permission') });
      return;
    }
    const reminder = reminderOf(this.editor);
    if (reminder === null) {
      return;
    }
    const spec = new ReminderSpec();
    // 锁定笔记的提醒通知只显示标题，避免私密正文出现在锁屏/通知中心
    const text = notificationText(this.editor, true, localizedAppName(this.context));
    spec.at = reminder.at;
    spec.noteId = reminder.noteId;
    spec.title = text.title;
    spec.content = reminderBodyOf(text);
    spec.expiredContent = spec.content;
    const reminderId = await publishReminder(this.context, spec);
    if (reminderId < 0) {
      return;
    }
    const registry = ReminderRegistry.decode(await getSetting(SETTING_REMINDER_REGISTRY));
    registry.put(this.originalCreation, reminderId);
    await setSetting(SETTING_REMINDER_REGISTRY, registry.encode());
  }

  /** 取消这条笔记已登记的提醒。 */
  private async cancelScheduledReminder(): Promise<void> {
    if (this.originalCreation === null) {
      return;
    }
    const registry = ReminderRegistry.decode(await getSetting(SETTING_REMINDER_REGISTRY));
    const reminderId = registry.get(this.originalCreation);
    if (reminderId !== 0) {
      await cancelReminder(reminderId);
      registry.remove(this.originalCreation);
      await setSetting(SETTING_REMINDER_REGISTRY, registry.encode());
    }
  }

  @Builder
  locationSheet() {
    Column() {
      Text(this.editor.address === null ? '' : this.editor.address)
        .fontSize(16)
        .width('100%')
        .margin({ bottom: 16 })
      Button($r('app.string.open_map'))
        .width('100%')
        .margin({ bottom: 8 })
        .onClick(() => {
          this.openMap();
        })
      Button($r('app.string.remove_location'))
        .width('100%')
        .fontColor($r('app.color.warning'))
        .onClick(() => {
          this.editor.latitude = null;
          this.editor.longitude = null;
          this.editor.address = null;
          this.locationSheetVisible = false;
          this.save(false);
        })
    }
    .width('100%')
    .padding(24)
    .alignItems(HorizontalAlign.Start)
  }

  /** 位置按钮：已有位置时打开菜单，没有时申请权限并取当前位置（任务 7.9）。 */
  private async onLocationClicked(): Promise<void> {
    this.attachmentSheetVisible = false;
    if (this.editor.latitude !== null && this.editor.longitude !== null) {
      this.locationSheetVisible = true;
      return;
    }
    if (this.context === null) {
      return;
    }
    const granted = await requestLocationPermission(this.context);
    if (!granted) {
      promptAction.showToast({ message: $r('app.string.permission_coarse_location') });
      return;
    }
    const position = await getCurrentLocation();
    if (position === null) {
      promptAction.showToast({ message: $r('app.string.location_not_found') });
      return;
    }
    this.editor.latitude = position.latitude;
    this.editor.longitude = position.longitude;
    // 逆地理编码取不到地址时用坐标兜底
    this.editor.address = position.address === ''
      ? coordinatesText(position.latitude, position.longitude)
      : position.address;
    await this.save(false);
  }

  private async openMap(): Promise<void> {
    if (this.context === null || this.editor.latitude === null || this.editor.longitude === null) {
      return;
    }
    const want = mapWant(this.editor.latitude, this.editor.longitude);
    try {
      await this.context.startAbility({
        action: want['action'],
        uri: want['uri'],
      });
      this.locationSheetVisible = false;
    } catch (error) {
      promptAction.showToast({ message: $r('app.string.no_application_can_perform_this_action') });
    }
  }

  /**
   * 附件网格（fragment_detail_attachments.xml）：GridView 的 autoresize() 在只有一个附件时用一列、
   * 其余用两列；格子是正方形（SquareImageView），网格本身没有内边距与间距。
   */
  @Builder
  attachmentGrid() {
    Flex({ wrap: FlexWrap.Wrap }) {
      ForEach(this.editor.attachments, (attachment: Attachment) => {
        Stack({ alignContent: Alignment.Bottom }) {
          if (kindOf(attachment) === AttachmentKind.Image || kindOf(attachment) === AttachmentKind.Sketch) {
            Image(this.context === null ? ''
              : `file://${attachmentPath(this.context, attachment.uriPath)}`)
              .width('100%')
              .height('100%')
              .objectFit(ImageFit.Cover)
              .draggable(false)
          } else if (kindOf(attachment) === AttachmentKind.Video) {
            VideoThumbnail({
              path: this.context === null ? '' : attachmentPath(this.context, attachment.uriPath),
            })
          } else {
            // 录音与文件用安卓版 raw 里的整格图片（BitmapHelper.getThumbnailUri）
            Image(this.attachmentThumbnail(attachment))
              .width('100%')
              .height('100%')
              .objectFit(ImageFit.Contain)
              .backgroundColor(Color.White)
          }
          if (this.attachmentCaption(attachment) !== '') {
            Text(this.attachmentCaption(attachment))
              .width('100%')
              .textAlign(TextAlign.Center)
              .fontSize(12)
              .fontColor(Color.White)
              .backgroundColor('#44000000')
              .margin({ left: 2, right: 2 })
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
        }
        .width(this.editor.attachments.length === 1 ? '100%' : '50%')
        .aspectRatio(1)
        .onClick(() => {
          this.openViewer(attachment);
        })
        .gesture(LongPressGesture().onAction(() => {
          this.openAttachmentActions(attachment);
        }))
      }, (attachment: Attachment) => String(attachment.id))
    }
    .width('100%')
  }

  /** 附件对话框（attachment_dialog.xml）：相机、视频、文件、录音、涂鸦、位置、时间戳。 */
  @Builder
  attachmentSheet() {
    Column() {
      this.attachmentDialogRow($r('app.media.ic_photo_camera_black_24dp'), $r('app.string.camera'), () => {
        this.capture(CaptureMode.Photo);
      })
      this.attachmentDialogRow($r('app.media.ic_videocam_black_24dp'), $r('app.string.video'), () => {
        this.capture(CaptureMode.Video);
      })
      this.attachmentDialogRow($r('app.media.ic_insert_drive_file_black_24dp'), $r('app.string.files'), () => {
        this.pickAttachments();
      })
      this.attachmentDialogRow($r('app.media.ic_mic_black_24dp'),
        this.recording ? $r('app.string.stop') : $r('app.string.record'), () => {
          this.toggleRecording();
        })
      this.attachmentDialogRow($r('app.media.ic_action_draw'), $r('app.string.sketch'), () => {
        this.openSketch();
      })
      this.attachmentDialogRow($r('app.media.ic_pin_drop_black_24dp'), $r('app.string.location'), () => {
        this.onLocationClicked();
      })
      this.attachmentDialogRow($r('app.media.ic_clock_outline_black_24dp'), $r('app.string.timestamp'), () => {
        this.insertTimestamp();
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** 长按附件的操作对话框（安卓版 attachments_actions）：分享、删除、全部删除，涂鸦多一项编辑。 */
  @Builder
  attachmentActionSheet() {
    Column() {
      Text(this.attachmentActionTitle())
        .fontSize($r('app.float.text_big'))
        .fontColor($r('app.color.text_color'))
        .width('100%')
        .padding({
          left: $r('app.float.horizontal_margin'),
          right: $r('app.float.horizontal_margin'),
          top: $r('app.float.attachment_dialog_items_padding'),
          bottom: $r('app.float.attachment_dialog_items_padding'),
        })
      this.attachmentActionRow(0, () => {
        this.shareAttachment(this.actionAttachment);
      })
      this.attachmentActionRow(1, () => {
        this.removeAttachment(this.actionAttachment);
      })
      this.attachmentActionRow(2, () => {
        this.confirmRemoveAllAttachments();
      })
      if (this.actionAttachment.mimeType === MIME_TYPE_SKETCH) {
        this.attachmentActionRow(3, () => {
          this.editSketch(this.actionAttachment);
        })
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** 对话框的一行：16sp 文字（attachments_actions 数组里的第 index 项）。 */
  @Builder
  attachmentActionRow(index: number, onTap: () => void) {
    Text(this.attachmentActionLabels[index] ?? '')
      .fontSize($r('app.float.attachment_dialog_text_size'))
      .fontColor($r('app.color.text_gray'))
      .width('100%')
      .padding({
        left: $r('app.float.horizontal_margin'),
        right: $r('app.float.horizontal_margin'),
        top: $r('app.float.attachment_dialog_items_padding'),
        bottom: $r('app.float.attachment_dialog_items_padding'),
      })
      .onClick(() => {
        onTap();
      })
  }

  /** 对话框的一行：图标加 16sp 文字（attachment_dialog.xml 的条目样式）。 */
  @Builder
  attachmentDialogRow(icon: Resource, label: Resource, onTap: () => void) {
    Row() {
      Image(icon)
        .width(24)
        .height(24)
      Text(label)
        .fontSize($r('app.float.attachment_dialog_text_size'))
        .fontColor($r('app.color.text_gray'))
        .margin({ left: $r('app.float.attachment_dialog_drawable_padding') })
    }
    .width('100%')
    .padding({
      left: $r('app.float.horizontal_margin'),
      right: $r('app.float.horizontal_margin'),
      top: $r('app.float.attachment_dialog_items_padding'),
      bottom: $r('app.float.attachment_dialog_items_padding'),
    })
    .onClick(() => {
      onTap();
    })
  }

  /** 选择附件并复制进沙箱（任务 7.3）。按扩展名判断图片、视频与录音，其余归为文件。 */
  private async pickAttachments(): Promise<void> {
    this.attachmentSheetVisible = false;
    if (this.context === null) {
      return;
    }
    const uris = await pickFiles(4);
    for (const uri of uris) {
      const sourceName = fileNameOfUri(uri);
      const mimeType = mimeTypeOfName(sourceName);
      const fileName = newAttachmentName(this.context, mimeType, sourceName, Date.now());
      try {
        copyIntoAttachments(this.context, uri, fileName);
      } catch (error) {
        promptAction.showToast({ message: $r('app.string.error_attachment_copy') });
        continue;
      }
      let id = Date.now();
      while (this.editor.attachments.some((candidate: Attachment) => candidate.id === id)) {
        id++;
      }
      const attachment = new Attachment(id, fileName, mimeType);
      attachment.name = sourceName;
      this.editor.attachments.push(attachment);
    }
    this.save(false);
  }

  /** 录音开关（任务 7.4）：开始录到附件目录，停止时记录时长并挂到笔记上。 */
  private async toggleRecording(): Promise<void> {
    if (this.context === null) {
      return;
    }
    if (this.recorder.isRecording()) {
      const duration = await this.recorder.stop();
      this.recording = false;
      if (this.pendingRecordingName !== '') {
        let id = Date.now();
        while (this.editor.attachments.some((candidate: Attachment) => candidate.id === id)) {
          id++;
        }
        const attachment = new Attachment(id, this.pendingRecordingName, MIME_TYPE_AUDIO);
        attachment.length = duration;
        this.editor.attachments.push(attachment);
        this.pendingRecordingName = '';
        this.save(false);
      }
      this.attachmentSheetVisible = false;
      return;
    }
    const granted = await this.requestPermission('ohos.permission.MICROPHONE');
    if (!granted) {
      promptAction.showToast({ message: $r('app.string.permission_microphone') });
      return;
    }
    const fileName = newAttachmentName(this.context, MIME_TYPE_AUDIO, null, Date.now());
    const started = await this.recorder.start(attachmentPath(this.context, fileName));
    if (!started) {
      promptAction.showToast({ message: $r('app.string.error_saving_attachments') });
      return;
    }
    this.pendingRecordingName = fileName;
    this.recording = true;
  }

  private async requestPermission(permission: string): Promise<boolean> {
    if (this.context === null) {
      return false;
    }
    const permissions: Permissions[] = [permission as Permissions];
    const result = await abilityAccessCtrl.createAtManager().requestPermissionsFromUser(this.context, permissions);
    return result.authResults.length > 0 && result.authResults[0] === 0;
  }

  /** 播放或停止一段音视频（任务 7.5）。 */
  private async togglePlayback(attachment: Attachment): Promise<void> {
    if (this.context === null) {
      return;
    }
    if (this.playingAttachmentId === (attachment.id ?? 0)) {
      await this.player.stop();
      this.playingAttachmentId = 0;
      return;
    }
    const started = await this.player.play(attachmentPath(this.context, attachment.uriPath));
    this.playingAttachmentId = started ? (attachment.id ?? 0) : 0;
  }

  /** 拍照或录像后复制进沙箱（任务 7.2）。 */
  private async capture(mode: CaptureMode): Promise<void> {
    this.attachmentSheetVisible = false;
    if (this.context === null) {
      return;
    }
    const uri = await captureMedia(this.context, mode);
    if (uri === '') {
      return;
    }
    const mimeType = mode === CaptureMode.Photo ? MIME_TYPE_IMAGE : MIME_TYPE_VIDEO;
    const sourceName = fileNameOfUri(uri);
    const fileName = newAttachmentName(this.context, mimeType, sourceName, Date.now());
    try {
      copyIntoAttachments(this.context, uri, fileName);
    } catch (error) {
      promptAction.showToast({ message: $r('app.string.error_attachment_copy') });
      return;
    }
    let id = Date.now();
    while (this.editor.attachments.some((candidate: Attachment) => candidate.id === id)) {
      id++;
    }
    this.editor.attachments.push(new Attachment(id, fileName, mimeType));
    this.save(false);
  }

  /** 打开附件全屏浏览（任务 7.7）。图片、涂鸦与视频能浏览；录音就地播放。 */
  private openViewer(attachment: Attachment): void {
    const kind = kindOf(attachment);
    if (kind === AttachmentKind.Audio) {
      this.togglePlayback(attachment);
      return;
    }
    if (kind !== AttachmentKind.Image && kind !== AttachmentKind.Sketch && kind !== AttachmentKind.Video) {
      return;
    }
    const viewable = this.editor.attachments.filter((candidate: Attachment) => {
      const candidateKind = kindOf(candidate);
      return candidateKind === AttachmentKind.Image || candidateKind === AttachmentKind.Sketch
        || candidateKind === AttachmentKind.Video;
    });
    const index = viewable.findIndex((candidate: Attachment) => candidate.sameAs(attachment));
    this.getUIContext().getRouter().pushUrl({
      url: 'pages/ViewerPage',
      params: { noteId: this.originalCreation ?? 0, index: index < 0 ? 0 : index },
    });
  }

  /** 打开涂鸦页（任务 7.6）；新笔记先保存一次以得到标识。 */
  private async openSketch(): Promise<void> {
    this.attachmentSheetVisible = false;
    await this.save(false);
    if (this.originalCreation === null) {
      return;
    }
    this.getUIContext().getRouter().pushUrl({
      url: 'pages/SketchPage',
      params: { noteId: this.originalCreation },
    });
  }

  /** 录音与文件的整格图片（安卓版 BitmapHelper.getThumbnailUri：通讯录文件用 vcard）。 */
  private attachmentThumbnail(attachment: Attachment): Resource {
    if (kindOf(attachment) === AttachmentKind.Audio) {
      return $r('app.media.attachment_play');
    }
    const name = attachment.name ?? attachment.fileName();
    return name.toLowerCase().endsWith(MIME_TYPE_CONTACT_EXT)
      ? $r('app.media.attachment_vcard') : $r('app.media.attachment_files');
  }

  /**
   * 附件格子底部的文字（安卓版 AttachmentAdapter.getView）：
   * 录音有时长显示“分:秒”，没有时长就显示录音日期；文件显示文件名；其余不显示。
   */
  private attachmentCaption(attachment: Attachment): string {
    if (attachment.mimeType === MIME_TYPE_FILES) {
      return attachment.name ?? attachment.fileName();
    }
    if (attachment.mimeType !== MIME_TYPE_AUDIO) {
      return '';
    }
    if (attachment.length > 0) {
      return formatShortTime(attachment.length);
    }
    const recorded = parseDate(attachment.fileName().split('.')[0], ATTACHMENT_NAME_FORMAT);
    if (recorded === null) {
      return this.getUIContext().getHostContext()?.resourceManager
        .getStringSync($r('app.string.attachment').id) ?? '';
    }
    return new Date(recorded).toLocaleString();
  }

  /** 长按附件：弹出标题为“名称 (大小)”的操作对话框（安卓版 DetailFragment 的 MaterialDialog）。 */
  private openAttachmentActions(attachment: Attachment): void {
    if (this.playingAttachmentId !== 0) {
      return;
    }
    if (this.attachmentActionLabels.length === 0) {
      const context = this.getUIContext().getHostContext();
      if (context !== undefined) {
        this.attachmentActionLabels =
          context.resourceManager.getStringArrayValueSync($r('app.strarray.attachments_actions').id);
      }
    }
    this.actionAttachment = attachment;
    this.attachmentActionsVisible = true;
  }

  /** 对话框标题里的名称与大小（安卓版 AttachmentsHelper.getSize：没记大小就现取文件长度）。 */
  private attachmentActionTitle(): string {
    const attachment = this.actionAttachment;
    const name = attachment.name ?? attachment.fileName();
    const size = attachment.size !== 0 || this.context === null
      ? attachment.size : attachmentSize(this.context, attachment.uriPath);
    return `${name} (${formatFileSize(size)})`;
  }

  private async shareAttachment(attachment: Attachment): Promise<void> {
    this.attachmentActionsVisible = false;
    if (this.context === null) {
      return;
    }
    const shared = await shareFile(this.context, attachmentPath(this.context, attachment.uriPath), attachment.mimeType);
    if (!shared) {
      promptAction.showToast({ message: $r('app.string.feature_not_available_on_this_device') });
    }
  }

  private removeAttachment(attachment: Attachment): void {
    this.attachmentActionsVisible = false;
    this.editor.attachments = this.editor.attachments.filter((candidate: Attachment) => !candidate.sameAs(attachment));
    this.save(false);
  }

  /** 全部删除：安卓版先弹确认框（只有标题与“确定”），确认后清空附件列表。 */
  private confirmRemoveAllAttachments(): void {
    this.attachmentActionsVisible = false;
    this.getUIContext().showAlertDialog({
      title: $r('app.string.delete_all_attachments'),
      message: '',
      confirm: {
        value: $r('app.string.confirm'),
        action: () => {
          this.editor.attachments = [];
          this.save(false);
        },
      },
    });
  }

  /** 编辑涂鸦：只有涂鸦附件有这一项（安卓版 attachments_actions 去掉最后一项）。 */
  private editSketch(attachment: Attachment): void {
    this.attachmentActionsVisible = false;
    this.getUIContext().getRouter().pushUrl({
      url: 'pages/SketchPage',
      params: { noteId: this.originalCreation ?? 0, attachmentId: attachment.id ?? 0 },
    });
  }

  /** 正文里识别出的链接（任务 6.6）：点一下弹出“打开”与“复制”。 */
  @Builder
  linkBar() {
    Scroll() {
      Row() {
        ForEach(this.links, (span: LinkSpan, index: number) => {
          Button(span.text)
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .fontSize(12)
            .onClick(() => {
              this.selectedLink = span;
              this.linkVisible = true;
            })
        }, (span: LinkSpan, index: number) => `${index}`)
      }
    }
    .scrollable(ScrollDirection.Horizontal)
    .width('100%')
    .height(44)
    .padding({ left: 8, right: 8 })
  }

  @Builder
  linkSheet() {
    Column() {
      Text(this.selectedLink.text)
        .fontSize(16)
        .width('100%')
        .margin({ bottom: 16 })
      Row() {
        Blank()
        if (this.selectedLink.kind !== LinkKind.Hashtag) {
          Button($r('app.string.open'))
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .onClick(() => {
              this.openLink();
            })
        }
        Button($r('app.string.copy'))
          .onClick(() => {
            this.copyLink();
          })
      }
      .width('100%')
    }
    .width('100%')
    .padding(24)
  }

  private async openLink(): Promise<void> {
    if (this.context === null) {
      return;
    }
    try {
      await this.context.startAbility({
        action: 'ohos.want.action.viewData',
        uri: linkTarget(this.selectedLink),
      });
      this.linkVisible = false;
    } catch (error) {
      promptAction.showToast({ message: $r('app.string.no_application_can_perform_this_action') });
    }
  }

  private async copyLink(): Promise<void> {
    const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, this.selectedLink.text);
    await pasteboard.getSystemPasteboard().setData(data);
    this.linkVisible = false;
  }

  @Builder
  infoSheet() {
    Column() {
      Text($r('app.string.info'))
        .fontSize(20)
        .fontWeight(FontWeight.Medium)
        .width('100%')
        .margin({ bottom: 12 })
      if (this.info.categoryName !== null) {
        this.infoRow($r('app.string.note_info_category'), this.info.categoryName)
      }
      this.infoRow($r('app.string.note_info_tags'), String(this.info.tags))
      this.infoRow($r('app.string.note_info_chars'), String(this.info.chars))
      this.infoRow($r('app.string.note_info_words'), String(this.info.words))
      if (this.checklist) {
        this.infoRow($r('app.string.note_info_checklist_items'), String(this.info.checklistItems))
        this.infoRow($r('app.string.note_info_checklist_completed'),
          checklistCompletionLabel(this.info))
      }
      this.infoRow($r('app.string.note_info_images'), String(this.info.images))
      this.infoRow($r('app.string.note_info_videos'), String(this.info.videos))
      this.infoRow($r('app.string.note_info_audiorecordings'), String(this.info.audioRecordings))
      this.infoRow($r('app.string.note_info_sketches'), String(this.info.sketches))
      this.infoRow($r('app.string.note_info_files'), String(this.info.files))
    }
    .width('100%')
    .padding(24)
    .alignItems(HorizontalAlign.Start)
  }

  /** 选择分类（任务 6.8）：点一下立即保存。 */
  private async openCategories(): Promise<void> {
    this.categoryOptions = await categories();
    this.categoriesVisible = true;
  }

  /** 新增类别：先关「分类为」对话框，再打开类别页的仅创建模式（任务 3.3）。 */
  private openCategoryCreation(): void {
    this.categoriesVisible = false;
    this.getUIContext().getRouter().pushUrl({ url: 'pages/CategoryPage', params: { createOnly: true } });
  }

  /** 消费类别页回传的新建分类；键取走后立即删除，避免返回列表时被误消费（任务 3.4）。 */
  private async consumeCreatedCategory(): Promise<void> {
    if (!this.ready) {
      this.consumeOnReady = true;
      return;
    }
    const createdId = takeCreatedCategoryId();
    if (createdId === null) {
      return;
    }
    const list = await categories();
    const created = list.find((category: Category) => category.id === createdId);
    if (created === undefined) {
      return;
    }
    // 编辑页离开时可能还有一次自动保存在飞行；等它结束再写分类，
    // 否则它随后会用旧分类覆盖编辑器，造成“提示已保存但实际没保存”
    await this.waitForPendingSave();
    this.applyCategory(created);
    const saved = await this.save(false);
    if (saved) {
      promptAction.showToast({ message: $r('app.string.category_saved') });
    }
  }

  /** 等待正在进行的保存结束（最多约 5 秒），避免并发保存互相覆盖。 */
  private async waitForPendingSave(): Promise<void> {
    for (let i = 0; i < 250 && this.saving; i++) {
      await new Promise<void>((resolve) => {
        setTimeout(() => {
          resolve();
        }, 20);
      });
    }
  }

  /** 选择、移除或新建分类后统一更新编辑状态、色条与信息面板（任务 3.2）。 */
  private applyCategory(category: Category | null): void {
    this.editor.category = category;
    this.updateCategoryStrip();
    this.refreshInfo();
  }

  /** 按「分类配色」设置与当前分类重算标题卡左侧色条。 */
  private updateCategoryStrip(): void {
    this.categoryStrip = '';
    const category = this.editor.category;
    if (!this.stripEnabled || category === null) {
      return;
    }
    const argb = parseArgb(category.color);
    if (argb !== null) {
      this.categoryStrip = argbCss(argb);
    }
  }

  @Builder
  categorySheet() {
    Column() {
      Text($r('app.string.categorize_as'))
        .fontSize(20)
        .fontWeight(FontWeight.Medium)
        .width('100%')
        .margin({ bottom: 12 })
      List() {
        ForEach(this.categoryOptions, (category: Category) => {
          ListItem() {
            Row() {
              Text(category.name)
                .fontSize(16)
                .layoutWeight(1)
              if (this.editor.category !== null && this.editor.category.id === category.id) {
                Text('✓')
                  .fontSize(18)
              }
            }
            .width('100%')
            .padding({ top: 12, bottom: 12 })
            .onClick(() => {
              this.applyCategory(category);
              this.categoriesVisible = false;
              this.save(false);
            })
          }
        }, (category: Category) => String(category.id))
      }
      .layoutWeight(1)
      .width('100%')
      // 底部操作区与安卓 MaterialDialog 一致：negative「移除类别」在左，positive「新增类别」在右
      Row() {
        Button($r('app.string.remove_category'))
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .fontColor($r('app.color.colorAccent'))
          .onClick(() => {
            this.applyCategory(null);
            this.categoriesVisible = false;
            this.save(false);
          })
        Blank()
        Button($r('app.string.add_category'))
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .fontColor($r('app.color.colorPrimary'))
          .onClick(() => {
            this.openCategoryCreation();
          })
      }
      .width('100%')
      .margin({ top: 8 })
    }
    .width('100%')
    .height(360)
    .padding(24)
    .alignItems(HorizontalAlign.Start)
  }

  /** 选择标签（任务 6.9；本变更任务 2.2）：注册表 ∪ 当前笔记派生目录，确认后按 planTagging 增删。 */
  private async openTags(): Promise<void> {
    const notes = await allNotes();
    const registry = await listTags();
    this.tagList = mergeTagCatalog(registry, notes);
    // 打开时把新派生标签写回注册表（惰性回填；移除标签不删注册表条目）
    try {
      await registerTags(this.tagList.map((tag: Tag) => tag.text));
    } catch (error) {
      logInfo('EditPage', '标签注册表回填失败');
    }
    this.tagSelected = preselectedTagIndexes([this.editor], this.tagList.map((tag: Tag) => tag.text));
    this.tagsVisible = true;
  }

  @Builder
  tagsSheet() {
    Column() {
      Text($r('app.string.tags'))
        .fontSize(20)
        .fontWeight(FontWeight.Medium)
        .width('100%')
        .margin({ bottom: 12 })
      List() {
        ForEach(this.tagList, (tag: Tag, index: number) => {
          ListItem() {
            Row() {
              Checkbox()
                .select(this.tagSelected.includes(index))
                .onChange((checked: boolean) => {
                  this.toggleTag(index, checked);
                })
              Text(`${tag.text} (${tag.count})`)
                .fontSize(16)
                .layoutWeight(1)
                .margin({ left: 8 })
            }
            .width('100%')
            .padding({ top: 8, bottom: 8 })
          }
        }, (tag: Tag, index: number) => `${index}`)
      }
      .layoutWeight(1)
      .width('100%')
      Row() {
        Blank()
        Button($r('app.string.cancel'))
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .onClick(() => {
            this.tagsVisible = false;
          })
        Button($r('app.string.ok'))
          .onClick(() => {
            this.applyTags();
          })
      }
      .width('100%')
      .margin({ top: 8 })
    }
    .width('100%')
    .height(420)
    .padding(24)
    .alignItems(HorizontalAlign.Start)
  }

  private toggleTag(index: number, checked: boolean): void {
    if (checked) {
      this.tagSelected = this.tagSelected.concat([index]);
    } else {
      this.tagSelected = this.tagSelected.filter((candidate) => candidate !== index);
    }
  }

  private async applyTags(): Promise<void> {
    const texts = this.tagList.map((tag: Tag) => tag.text);
    const result = planTagging(texts, this.tagSelected, this.editor);
    let content = removeTags(this.content, result.tagsToRemove) ?? this.content;
    if (result.tagsToAdd !== '') {
      content = `${content} ${result.tagsToAdd}`;
      // 新增标签写回注册表；被移除的标签仍保留在注册表里（任务 2.3）
      try {
        await registerTags(result.tagsToAdd.split(' '));
      } catch (error) {
        logInfo('EditPage', '标签注册失败');
      }
    }
    this.content = content;
    this.tagsVisible = false;
    this.refreshInfo();
    this.recomputeContentSoon();
    this.save(false);
  }

  /** 清单转纯文本的选项（dialog_remove_checklist_layout.xml）：两个复选框，只有“确定”。 */
  @Builder
  conversionSheet() {
    Column() {
      Row() {
        Checkbox()
          .shape(CheckBoxShape.ROUNDED_SQUARE)
          .select(this.convertKeepChecked)
          .onChange((value: boolean) => {
            this.convertKeepChecked = value;
          })
        Text($r('app.string.checklist_keep_checked'))
          .fontSize($r('app.float.text_big'))
          .fontColor($r('app.color.text_color'))
          .margin({ left: 8 })
      }
      .width('100%')
      .margin({ top: 16 })

      Row() {
        Checkbox()
          .shape(CheckBoxShape.ROUNDED_SQUARE)
          .select(this.convertKeepMarks)
          .onChange((value: boolean) => {
            this.convertKeepMarks = value;
          })
        Text($r('app.string.checklist_keep_symbols'))
          .fontSize($r('app.float.text_big'))
          .fontColor($r('app.color.text_color'))
          .margin({ left: 8 })
      }
      .width('100%')
      .margin({ top: 16, bottom: 16 })

      Row() {
        Blank()
        Button($r('app.string.ok'))
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .fontColor($r('app.color.colorPrimary'))
          .onClick(() => {
            this.convertToText(this.convertKeepChecked, this.convertKeepMarks);
          })
      }
      .width('100%')
    }
    .width('100%')
    .padding($r('app.float.horizontal_margin'))
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  infoRow(label: Resource, value: string) {
    Row() {
      Text(label)
        .fontSize(14)
        .fontColor($r('app.color.text_color_lighter'))
        .layoutWeight(1)
      Text(value)
        .fontSize(14)
    }
    .width('100%')
    .padding({ top: 6, bottom: 6 })
  }

  /**
   * 清单与纯文本互转（任务 6.3、6.5）：清单里没有已勾选项时直接转；
   * 有已勾选项时弹出选项，问是否保留已勾选项、是否保留勾选标记，并把选择记下来。
   */
  private toggleChecklist(): void {
    if (this.checklist) {
      const anyChecked = this.items.some((item: ChecklistItem) => item.checked);
      if (!anyChecked) {
        this.convertToText(true, false);
        return;
      }
      this.conversionVisible = true;
      return;
    }
    const items = parseChecklist(this.content);
    this.items = items;
    this.behavior = behaviorOf('0');
    this.content = items.length > 0 ? serializeChecklist(items, SAVED_CHECKLIST_OPTIONS) : this.content;
    this.checklist = true;
    this.refreshInfo();
  }

  /** 按给定选项把清单转回纯文本。 */
  private async convertToText(keepChecked: boolean, keepMarks: boolean): Promise<void> {
    const options = new ChecklistTextOptions();
    options.keepChecked = keepChecked;
    options.showChecks = keepMarks;
    this.content = serializeChecklist(this.items, options);
    this.checklist = false;
    await setBooleanSetting(SETTING_KEEP_CHECKED, keepChecked);
    await setBooleanSetting(SETTING_KEEP_CHECKMARKS, keepMarks);
    this.conversionVisible = false;
    this.refreshInfo();
    this.recomputeContentSoon();
  }

  private insertTimestamp(): void {
    this.attachmentSheetVisible = false;
    const stamp = formatDate(Date.now(), 'yyyy-MM-dd HH:mm:ss');
    this.content = this.content.length === 0 ? stamp : `${this.content}\n${stamp}`;
    this.refreshInfo();
    this.recomputeContentSoon();
  }

  /** 保存当前笔记后换成一条新的空白笔记（任务 6.7 的边缘横滑）。 */
  private async saveAndNew(): Promise<void> {
    await this.save(false);
    this.getUIContext().getRouter().replaceUrl({ url: 'pages/EditPage' });
  }

  /** 锁定或解锁这条笔记（任务 8.2）：锁定时要求已设置密码并已解锁。 */
  private async toggleLock(): Promise<void> {
    if (this.context === null) {
      return;
    }
    if (!this.locked) {
      if (!(await hasPassword(this.context))) {
        this.getUIContext().getRouter().pushUrl({ url: 'pages/PasswordPage' });
        return;
      }
      if (!isUnlocked()) {
        this.getUIContext().getRouter().pushUrl({ url: 'pages/PasswordPage', params: { unlock: true } });
        return;
      }
      // 已解开数据密钥：本次允许保存锁定内容
      this.passwordChecked = true;
      this.locked = true;
    } else {
      this.locked = false;
      this.lockedContentHidden = false;
    }
    this.editor.locked = this.locked;
    await this.save(false);
  }

  /** 分享笔记（任务 10.1；本变更任务 4.3）：系统分享面板一次携带明文文本与全部附件。 */
  private async shareNote(): Promise<void> {
    if (this.context === null) {
      return;
    }
    // 锁定笔记分享前先验证密码（任务 10.1）
    if (this.editor.locked && !this.passwordChecked) {
      if (isUnlocked()) {
        this.passwordChecked = true;
      } else {
        this.getUIContext().getRouter().pushUrl({ url: 'pages/PasswordPage', params: { unlock: true } });
        return;
      }
    }
    const specs = shareRecords(this.editor, this.passwordChecked,
      (path: string) => fileUriOf(attachmentPath(this.context as common.UIAbilityContext, path)));
    if (specs.length === 0) {
      promptAction.showToast({ message: $r('app.string.empty_note_not_shared') });
      return;
    }
    const records: ShareRecord[] = [];
    for (const spec of specs) {
      const record = new ShareRecord();
      record.utd = spec.utd;
      record.title = spec.title;
      record.content = spec.content;
      record.uri = spec.uri;
      records.push(record);
    }
    const shared = await share(this.context, records);
    if (!shared) {
      promptAction.showToast({ message: $r('app.string.no_application_can_perform_this_action') });
    }
  }

  /** 置顶通知（任务 9.8）：发布当前编辑内容，取消时撤回通知。 */
  private async togglePinned(): Promise<void> {
    if (this.context === null) {
      return;
    }
    this.pinned = !this.pinned;
    this.editor.pinned = this.pinned;
    await this.save(false);
    if (this.originalCreation === null) {
      return;
    }
    if (this.pinned) {
      const granted = await requestNotificationPermission(this.context);
      if (!granted) {
        this.pinned = false;
        this.editor.pinned = false;
        await this.save(false);
        promptAction.showToast({ message: $r('app.string.denied_notifications_permission') });
        return;
      }
      const text = notificationText(this.editor, this.editor.locked, localizedAppName(this.context));
      await publishPinnedNote(this.context, this.originalCreation, text.title, text.body);
    } else {
      await cancelPinnedNote(this.originalCreation);
    }
  }

  private async toggleArchived(): Promise<void> {
    this.archived = !this.archived;
    await this.save(false);
  }

  private async toggleTrashed(): Promise<void> {
    this.trashed = !this.trashed;
    await this.save(false);
    // 移入回收站时取消已登记的提醒，移出时重新登记（任务 9.6）
    if (this.trashed) {
      await this.cancelScheduledReminder();
    } else {
      await this.scheduleReminder();
    }
  }

  /** 放弃更改：恢复进入编辑页时的状态，并删除这次新增的附件（任务 6.2）。 */
  private async discard(): Promise<void> {
    const plan = planDiscard(this.baselines.original, this.baselines.persisted, this.editor);
    if (this.context !== null && plan.attachmentsToDelete.length > 0) {
      deleteAttachmentFiles(this.context, plan.attachmentsToDelete.map((attachment) => attachment.uriPath));
    }
    if (plan.noteToRestore !== null && this.context !== null) {
      await saveNote(this.context, plan.noteToRestore, true);
    }
    this.getUIContext().getRouter().back();
  }

  /**
   * 保存一次。与安卓版编辑页的 saveNote 一致：锁定未验证不保存、空笔记不保存、
   * 无变化不写库；已删除的笔记不重新创建。
   * 返回是否已经处于“已保存”状态（无变化也算），调用方据此决定要不要提示保存成功。
   */
  private async save(goingBack: boolean): Promise<boolean> {
    if (!this.ready || this.saving) {
      return false;
    }
    this.saving = true;
    try {
      this.editor.title = this.title;
      this.editor.content = this.content;
      this.editor.checklist = this.checklist;
      this.editor.archived = this.archived;
      this.editor.trashed = this.trashed;
      this.editor.locked = this.locked;
      this.editor.passwordChecked = this.passwordChecked;
      const plan = planSave(this.editor, this.baselines.persisted, goingBack, false);
      if (plan.decision === SaveDecision.LockedUnverified) {
        return false;
      }
      if (plan.decision === SaveDecision.Unchanged) {
        return true;
      }
      if (plan.decision === SaveDecision.Empty) {
        promptAction.showToast({ message: $r('app.string.empty_note_not_saved') });
        return false;
      }
      const current = this.originalCreation === null ? null : await noteById(this.originalCreation);
      if (this.originalCreation !== null && current === null) {
        // 编辑期间被删除：不重新创建（任务 6.2）
        promptAction.showToast({ message: $r('app.string.shortcut_note_deleted') });
        return false;
      }
      const now = Date.now();
      const toPersist = noteToPersist(this.editor, this.baselines, current, plan.updateLastModification, now);
      if (toPersist === null || this.context === null) {
        return false;
      }
      if (this.originalCreation === null) {
        // 新笔记：标识用毫秒时间戳，撞上已有笔记时加一毫秒重试
        let candidate = toPersist.creation ?? Date.now();
        while (await noteById(candidate) !== null) {
          candidate++;
        }
        toPersist.creation = candidate;
      }
      // 锁定的正文在写库前加密（任务 8.3）：未解锁时拒绝保存，避免覆盖原密文
      if (toPersist.locked) {
        if (!canSaveLockedContent(true, isUnlocked())) {
          promptAction.showToast({ message: $r('app.string.note_locked') });
          return false;
        }
        const cipher = await encryptContent(toPersist.content);
        if (cipher === null) {
          promptAction.showToast({ message: $r('app.string.note_locked') });
          return false;
        }
        toPersist.content = cipher;
      }
      await saveNote(this.context, toPersist, true);
      this.baselines.advanceTo(toPersist);
      this.editor = toPersist.copy(true);
      this.originalCreation = toPersist.creation;
      this.refreshTimestamps();
      return true;
    } finally {
      this.saving = false;
    }
  }

  /** 系统返回：弹层打开时只关闭弹层，不保存退出。 */
  onBackPress(): boolean {
    if (this.anySheetOpen()) {
      this.closeSheets();
      return true;
    }
    return false;
  }
}

/** 编辑页的进来参数。 */
class EditParams {
  noteId?: number = undefined;
  categoryId?: number = undefined;
  capture?: string = undefined;
  checklist?: boolean = undefined;
}
