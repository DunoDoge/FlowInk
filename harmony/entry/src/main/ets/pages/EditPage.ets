import { common } from '@kit.AbilityKit';
import { pasteboard } from '@kit.BasicServicesKit';
import { abilityAccessCtrl, Permissions } from '@kit.AbilityKit';
import { promptAction } from '@kit.ArkUI';
import { AppTitleBar } from '../components/CommonComponents';
import { ChecklistEditor } from '../components/ChecklistEditor';
import {
  allNotes,
  attachmentPath,
  copyIntoAttachments,
  categories,
  newAttachmentName,
  initializeDatabase,
  initializePreferences,
  decryptContent,
  encryptContent,
  getSetting,
  hasPassword,
  isUnlocked,
  noteById,
  saveNote,
  setBooleanSetting,
  setSetting,
  unlockWithPassword,
} from 'data';
import { SETTING_COLORS_APP, SETTING_KEEP_CHECKED, SETTING_KEEP_CHECKMARKS, SETTING_REMINDER_REGISTRY } from 'data';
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
  planTagging,
  preselectedTagIndexes,
  retrieveAllTags,
  removeTags,
  Category,
  LinkKind,
  LinkSpan,
  findLinks,
  linkTarget,
  Attachment,
  AttachmentKind,
  MIME_TYPE_FILES,
  MIME_TYPE_AUDIO,
  MIME_TYPE_IMAGE,
  MIME_TYPE_VIDEO,
  formatFileSize,
  kindOf,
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
  pickImages,
  cancelPinnedNote,
  publishPinnedNote,
  publishReminder,
  requestLocationPermission,
  requestNotificationPermission,
  shareFile,
  shareText,
} from 'platform';
import { deleteAttachmentFiles } from 'data';
import { canSaveLockedContent } from '../model/LockRules';
import { colorModeOf, parseArgb, usesCategoryStrip } from '../model/ListModel';
import { ReminderRegistry } from '../model/ReminderRegistry';
import { notificationText } from '../model/NotificationRules';
import { sharePayload } from '../model/ShareRules';
import { isAcceptableReminder, reminderOf, snoozeUntil } from '../model/ReminderRules';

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
  @Local locationSheetVisible: boolean = false;
  @Local recording: boolean = false;
  @Local lockedContentHidden: boolean = false;
  @Local reminderVisible: boolean = false;
  @Local reminderAt: number = 0;
  @Local reminderRepeat: string = 'NONE';
  @Local pinned: boolean = false;
  @Local categoryStrip: string = '';
  @Local playingAttachmentId: number = 0;
  private recorder: AudioRecorder = new AudioRecorder();
  private player: MediaPlayer = new MediaPlayer();
  private pendingRecordingName: string = '';
  private passwordChecked: boolean = false;
  private editor: Note = new Note();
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
  }

  private async revealLockedContent(): Promise<void> {
    const stored = await noteById(this.originalCreation ?? 0);
    if (stored === null) {
      return;
    }
    const plain = await decryptContent(stored.content);
    if (plain !== null) {
      this.content = plain;
      this.lockedContentHidden = false;
      this.editor.content = plain;
      this.baselines = new SaveBaselines(stored);
      this.baselines.advanceTo(stored.copy());
      this.refreshInfo();
    }
  }

  onPageHide(): void {
    // 切到后台时保存（任务 6.1）
    this.save(false);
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
      }
    }
    this.checklist = original.checklist;
    this.archived = original.archived;
    this.trashed = original.trashed;
    this.locked = original.locked;
    // 标题栏上的分类颜色只以色条呈现，不铺底色（任务 13.4）
    const colorSetting = await getSetting(SETTING_COLORS_APP);
    if (original.category !== null && usesCategoryStrip(colorModeOf(colorSetting))) {
      const argb = parseArgb(original.category.color);
      if (argb !== null) {
        let hex = (argb & 0xffffff).toString(16);
        while (hex.length < 6) {
          hex = `0${hex}`;
        }
        this.categoryStrip = `#${hex}`;
      }
    }
    this.items = parseChecklist(original.content);
    this.behavior = behaviorOf('0');
    this.refreshInfo();
    this.ready = true;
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

  build() {
    Column() {
      AppTitleBar({
        title: $r('app.string.title_activity_detail'),
        showBack: true,
        actionLabel: $r('app.string.info'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        },
        onAction: () => {
          this.refreshInfo();
          this.infoVisible = true;
        },
      })
      if (this.categoryStrip !== '') {
        Row()
          .width('100%')
          .height(4)
          .backgroundColor(this.categoryStrip)
      }

      if (this.ready && this.lockedContentHidden) {
        Column() {
          Text($r('app.string.note_locked'))
            .fontSize(16)
            .fontColor($r('sys.color.ohos_id_color_secondary'))
            .margin({ bottom: 16 })
          Button($r('app.string.unlock'))
            .onClick(() => {
              this.getUIContext().getRouter().pushUrl({ url: 'pages/PasswordPage', params: { unlock: true } });
            })
        }
        .layoutWeight(1)
        .width('100%')
        .justifyContent(FlexAlign.Center)
      } else if (this.ready) {
        Column() {
          TextInput({ text: this.title, placeholder: $r('app.string.note_title') })
            .fontSize(20)
            .fontWeight(FontWeight.Medium)
            .width('100%')
            .onChange((value: string) => {
              this.title = value;
            })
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
              .layoutWeight(1)
              .width('100%')
              .margin({ top: 8 })
              .onChange((value: string) => {
                this.content = value;
              })
          }
        }
        .layoutWeight(1)
        .width('100%')
        .padding({ left: 16, right: 16 })

        this.attachmentGrid()

        if (this.links.length > 0) {
          this.linkBar()
        }

        this.editorToolbar()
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
    .bindSheet(this.infoVisible, this.infoSheet(), {
      height: SheetSize.MEDIUM,
      onDisappear: () => {
        this.infoVisible = false;
      },
    })
    .bindSheet(this.conversionVisible, this.conversionSheet(), {
      height: SheetSize.FIT_CONTENT,
      onDisappear: () => {
        this.conversionVisible = false;
      },
    })
    .bindSheet(this.categoriesVisible, this.categorySheet(), {
      height: SheetSize.FIT_CONTENT,
      onDisappear: () => {
        this.categoriesVisible = false;
      },
    })
    .bindSheet(this.tagsVisible, this.tagsSheet(), {
      height: SheetSize.MEDIUM,
      onDisappear: () => {
        this.tagsVisible = false;
      },
    })
    .bindSheet(this.linkVisible, this.linkSheet(), {
      height: SheetSize.FIT_CONTENT,
      onDisappear: () => {
        this.linkVisible = false;
      },
    })
    .bindSheet(this.attachmentSheetVisible, this.attachmentSheet(), {
      height: SheetSize.FIT_CONTENT,
      onDisappear: () => {
        this.attachmentSheetVisible = false;
      },
    })
    .bindSheet(this.reminderVisible, this.reminderSheet(), {
      height: SheetSize.FIT_CONTENT,
      onDisappear: () => {
        this.reminderVisible = false;
      },
    })
    .bindSheet(this.locationSheetVisible, this.locationSheet(), {
      height: SheetSize.FIT_CONTENT,
      onDisappear: () => {
        this.locationSheetVisible = false;
      },
    })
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
          .fontColor($r('sys.color.ohos_id_color_warning'))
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
    spec.at = reminder.at;
    spec.noteId = reminder.noteId;
    spec.title = this.editor.title === '' ? $r('app.string.app_name').toString() : this.editor.title;
    spec.content = this.editor.content;
    spec.expiredContent = this.editor.content;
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
        .fontColor($r('sys.color.ohos_id_color_warning'))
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

  /** 附件网格（任务 7.1）：缩略图或类别图标，长按删除；末尾加一个“+”选择附件。 */
  @Builder
  attachmentGrid() {
    Grid() {
      ForEach(this.editor.attachments, (attachment: Attachment) => {
        GridItem() {
          Stack({ alignContent: Alignment.BottomEnd }) {
            if (kindOf(attachment) === AttachmentKind.Image || kindOf(attachment) === AttachmentKind.Sketch) {
              Image(this.context === null ? ''
                : `file://${attachmentPath(this.context, attachment.uriPath)}`)
                .width(72)
                .height(72)
                .objectFit(ImageFit.Cover)
                .borderRadius(8)
            } else {
              Column() {
                Text(kindOf(attachment) === AttachmentKind.Video ? '▶'
                  : (kindOf(attachment) === AttachmentKind.Audio ? '🎤' : '📄'))
                  .fontSize(24)
                Text(formatFileSize(attachment.size))
                  .fontSize(10)
                  .fontColor($r('sys.color.ohos_id_color_secondary'))
              }
              .width(72)
              .height(72)
              .justifyContent(FlexAlign.Center)
              .backgroundColor($r('sys.color.ohos_id_color_sub_background'))
              .borderRadius(8)
            }
          }
          .onClick(() => {
            this.openViewer(attachment);
          })
          .gesture(LongPressGesture().onAction(() => {
            this.removeAttachment(attachment);
          }))
        }
      }, (attachment: Attachment) => String(attachment.id))

      GridItem() {
        Column() {
          Text('+')
            .fontSize(28)
            .fontColor($r('sys.color.ohos_id_color_secondary'))
        }
        .width(72)
        .height(72)
        .justifyContent(FlexAlign.Center)
        .backgroundColor($r('sys.color.ohos_id_color_sub_background'))
        .borderRadius(8)
        .onClick(() => {
          this.attachmentSheetVisible = true;
        })
      }
    }
    .columnsTemplate('1fr 1fr 1fr 1fr')
    .rowsGap(8)
    .columnsGap(8)
    .height(this.editor.attachments.length === 0 ? 80 : 160)
    .width('100%')
    .padding({ left: 16, right: 16, top: 8, bottom: 8 })
  }

  @Builder
  attachmentSheet() {
    Column() {
      Text($r('app.string.add_attachment'))
        .fontSize(20)
        .fontWeight(FontWeight.Medium)
        .width('100%')
        .margin({ bottom: 12 })
      Button($r('app.string.attachment_picture'))
        .width('100%')
        .margin({ bottom: 8 })
        .onClick(() => {
          this.pickAttachments(true);
        })
      Button($r('app.string.attachment_file'))
        .width('100%')
        .margin({ bottom: 8 })
        .onClick(() => {
          this.pickAttachments(false);
        })
      Button($r('app.string.capture_photo'))
        .width('100%')
        .margin({ bottom: 8 })
        .onClick(() => {
          this.capture(CaptureMode.Photo);
        })
      Button($r('app.string.capture_video'))
        .width('100%')
        .margin({ bottom: 8 })
        .onClick(() => {
          this.capture(CaptureMode.Video);
        })
      Button(this.recording ? $r('app.string.stop_recording') : $r('app.string.record_audio'))
        .width('100%')
        .margin({ bottom: 8 })
        .onClick(() => {
          this.toggleRecording();
        })
      Button($r('app.string.sketch'))
        .width('100%')
        .onClick(() => {
          this.openSketch();
        })
    }
    .width('100%')
    .padding(24)
    .alignItems(HorizontalAlign.Start)
  }

  /** 选择附件并复制进沙箱（任务 7.3）。 */
  private async pickAttachments(images: boolean): Promise<void> {
    this.attachmentSheetVisible = false;
    if (this.context === null) {
      return;
    }
    const uris = images ? await pickImages(4) : await pickFiles(4);
    for (const uri of uris) {
      const mimeType = images ? MIME_TYPE_IMAGE : MIME_TYPE_FILES;
      const sourceName = fileNameOfUri(uri);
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

  /** 打开附件全屏浏览（任务 7.7）。只有图片与涂鸦能浏览。 */
  private openViewer(attachment: Attachment): void {
    const kind = kindOf(attachment);
    if (kind === AttachmentKind.Audio || kind === AttachmentKind.Video) {
      this.togglePlayback(attachment);
      return;
    }
    if (kind !== AttachmentKind.Image && kind !== AttachmentKind.Sketch) {
      return;
    }
    const index = this.editor.attachments.findIndex((candidate: Attachment) => candidate.sameAs(attachment));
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

  private removeAttachment(attachment: Attachment): void {
    this.editor.attachments = this.editor.attachments.filter((candidate: Attachment) => !candidate.sameAs(attachment));
    this.save(false);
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
  editorToolbar() {
    Row() {
      Button(this.checklist ? $r('app.string.checklist_off') : $r('app.string.checklist_on'))
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .onClick(() => {
          this.toggleChecklist();
        })
      Button($r('app.string.timestamp'))
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .onClick(() => {
          this.insertTimestamp();
        })
      Button($r('app.string.share'))
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .onClick(() => {
          this.shareNote();
        })
      Button($r('app.string.pined_note'))
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .onClick(() => {
          this.togglePinned();
        })
      Button($r('app.string.reminder'))
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .onClick(() => {
          this.reminderAt = this.editor.alarm === null ? Date.now() + 60 * 60 * 1000 : Number(this.editor.alarm);
          this.reminderRepeat = this.editor.recurrenceRule === null ? 'NONE' : 'DAILY';
          this.reminderVisible = true;
        })
      Button(this.locked ? $r('app.string.unlock') : $r('app.string.lock'))
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .onClick(() => {
          this.toggleLock();
        })
      Button($r('app.string.location'))
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .onClick(() => {
          this.onLocationClicked();
        })
      Button($r('app.string.category'))
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .onClick(() => {
          this.openCategories();
        })
      Button($r('app.string.tags'))
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .onClick(() => {
          this.openTags();
        })
      Button(this.archived ? $r('app.string.menu_unarchive') : $r('app.string.menu_archive'))
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .onClick(() => {
          this.toggleArchived();
        })
      Button(this.trashed ? $r('app.string.menu_untrash') : $r('app.string.menu_trash'))
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .onClick(() => {
          this.toggleTrashed();
        })
      Blank()
      Button($r('app.string.menu_discard'))
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .fontColor($r('sys.color.ohos_id_color_warning'))
        .onClick(() => {
          this.discard();
        })
    }
    .width('100%')
    .height(56)
    .padding({ left: 8, right: 8 })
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

  @Builder
  categorySheet() {
    Column() {
      Text($r('app.string.categorize_as'))
        .fontSize(20)
        .fontWeight(FontWeight.Medium)
        .width('100%')
        .margin({ bottom: 12 })
      List() {
        ListItem() {
          Row() {
            Text($r('app.string.remove_category')) 
              .fontSize(16)
              .layoutWeight(1)
            if (this.editor.category === null) {
              Text('✓')
                .fontSize(18)
            }
          }
          .width('100%')
          .padding({ top: 12, bottom: 12 })
          .onClick(() => {
            this.editor.category = null;
            this.categoriesVisible = false;
            this.save(false);
          })
        }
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
              this.editor.category = category;
              this.categoriesVisible = false;
              this.save(false);
            })
          }
        }, (category: Category) => String(category.id))
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height(360)
    .padding(24)
    .alignItems(HorizontalAlign.Start)
  }

  /** 选择标签（任务 6.9）：预选中笔记里已有的标签，确认后按 planTagging 增删。 */
  private async openTags(): Promise<void> {
    const notes = await allNotes();
    this.tagList = retrieveAllTags(notes);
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

  private applyTags(): void {
    const texts = this.tagList.map((tag: Tag) => tag.text);
    const result = planTagging(texts, this.tagSelected, this.editor);
    let content = removeTags(this.content, result.tagsToRemove) ?? this.content;
    if (result.tagsToAdd !== '') {
      content = `${content} ${result.tagsToAdd}`;
    }
    this.content = content;
    this.tagsVisible = false;
    this.refreshInfo();
    this.save(false);
  }

  @Builder
  conversionSheet() {
    Column() {
      Text($r('app.string.remove_checklist'))
        .fontSize(20)
        .fontWeight(FontWeight.Medium)
        .width('100%')
        .margin({ bottom: 12 })
      Row() {
        Text($r('app.string.checklist_keep_checked'))
          .fontSize(16)
          .layoutWeight(1)
        Toggle({ type: ToggleType.Switch, isOn: this.convertKeepChecked })
          .onChange((value: boolean) => {
            this.convertKeepChecked = value;
          })
      }
      .width('100%')
      .padding({ top: 8, bottom: 8 })
      Row() {
        Text($r('app.string.checklist_keep_symbols'))
          .fontSize(16)
          .layoutWeight(1)
        Toggle({ type: ToggleType.Switch, isOn: this.convertKeepMarks })
          .onChange((value: boolean) => {
            this.convertKeepMarks = value;
          })
      }
      .width('100%')
      .padding({ top: 8, bottom: 8 })
      Row() {
        Blank()
        Button($r('app.string.cancel'))
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .onClick(() => {
            this.conversionVisible = false;
          })
        Button($r('app.string.ok'))
          .onClick(() => {
            this.convertToText(this.convertKeepChecked, this.convertKeepMarks);
          })
      }
      .width('100%')
      .margin({ top: 12 })
    }
    .width('100%')
    .padding(24)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  infoRow(label: Resource, value: string) {
    Row() {
      Text(label)
        .fontSize(14)
        .fontColor($r('sys.color.ohos_id_color_secondary'))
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
  }

  /** 在正文末尾插入当前日期时间（任务 6.7）。 */
  /** 保存当前笔记后换成一条新的空白笔记（任务 6.7 的边缘横滑）。 */
  private async saveAndNew(): Promise<void> {
    await this.save(false);
    this.getUIContext().getRouter().replaceUrl({ url: 'pages/EditPage' });
  }

  private insertTimestamp(): void {
    const stamp = formatDate(Date.now(), 'yyyy-MM-dd HH:mm:ss');
    this.content = this.content.length === 0 ? stamp : `${this.content}\n${stamp}`;
    this.refreshInfo();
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
      this.locked = true;
    } else {
      this.locked = false;
      this.lockedContentHidden = false;
    }
    this.editor.locked = this.locked;
    await this.save(false);
  }

  /** 分享笔记（任务 10.1）：有附件时先分享第一个附件，否则分享文字。 */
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
    const payload = sharePayload(this.editor, this.passwordChecked);
    if (!payload.shareable) {
      promptAction.showToast({ message: $r('app.string.empty_note_not_shared') });
      return;
    }
    if (payload.attachments.length > 0) {
      // 多个附件逐个交给系统分享（系统的多文件分享需要分享组件，先按单文件处理）
      let sharedAll = true;
      for (const attachment of this.editor.attachments) {
        const shared = await shareFile(this.context, attachmentPath(this.context, attachment.uriPath),
          attachment.mimeType);
        sharedAll = sharedAll && shared;
      }
      if (!sharedAll) {
        promptAction.showToast({ message: $r('app.string.no_application_can_perform_this_action') });
      }
      return;
    }
    const shared = await shareText(this.context, payload.text);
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
      const text = notificationText(this.editor, this.editor.locked);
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
   */
  private async save(goingBack: boolean): Promise<void> {
    if (!this.ready || this.saving) {
      return;
    }
    this.saving = true;
    try {
      this.editor.title = this.title;
      this.editor.content = this.content;
      this.editor.checklist = this.checklist;
      this.editor.archived = this.archived;
      this.editor.trashed = this.trashed;
      this.editor.locked = this.locked;
      const plan = planSave(this.editor, this.baselines.persisted, goingBack, false);
      if (plan.decision === SaveDecision.LockedUnverified || plan.decision === SaveDecision.Unchanged) {
        return;
      }
      if (plan.decision === SaveDecision.Empty) {
        promptAction.showToast({ message: $r('app.string.empty_note_not_saved') });
        return;
      }
      const current = this.originalCreation === null ? null : await noteById(this.originalCreation);
      if (this.originalCreation !== null && current === null) {
        // 编辑期间被删除：不重新创建（任务 6.2）
        promptAction.showToast({ message: $r('app.string.shortcut_note_deleted') });
        return;
      }
      if (this.originalCreation === null) {
        // 新笔记：标识用毫秒时间戳，撞上已有笔记时加一毫秒重试
        let candidate = Date.now();
        while (await noteById(candidate) !== null) {
          candidate++;
        }
        this.editor.creation = candidate;
      }
      const now = Date.now();
      const toPersist = noteToPersist(this.editor, this.baselines, current, plan.updateLastModification, now);
      if (toPersist === null || this.context === null) {
        return;
      }
      // 锁定的正文在写库前加密（任务 8.3）：未解锁时拒绝保存，避免覆盖原密文
      if (toPersist.locked) {
        if (!canSaveLockedContent(true, isUnlocked())) {
          promptAction.showToast({ message: $r('app.string.note_locked') });
          return;
        }
        const cipher = await encryptContent(toPersist.content);
        if (cipher === null) {
          promptAction.showToast({ message: $r('app.string.note_locked') });
          return;
        }
        toPersist.content = cipher;
      }
      await saveNote(this.context, toPersist, true);
      this.baselines.advanceTo(toPersist);
      this.editor = toPersist.copy(true);
      this.originalCreation = toPersist.creation;
    } finally {
      this.saving = false;
    }
  }
}

/** 编辑页的进来参数。 */
class EditParams {
  noteId?: number = undefined;
  categoryId?: number = undefined;
  capture?: string = undefined;
}
