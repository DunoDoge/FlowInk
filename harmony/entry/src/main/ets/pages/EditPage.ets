import { common } from '@kit.AbilityKit';
import { promptAction } from '@kit.ArkUI';
import { AppTitleBar } from '../components/CommonComponents';
import {
  initializeDatabase,
  initializePreferences,
  noteById,
  saveNote,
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
  ChecklistTextOptions,
  SAVED_CHECKLIST_OPTIONS,
  DefaultWordCounter,
} from 'domain';
import { deleteAttachmentFiles } from 'data';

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
  private editor: Note = new Note();
  private baselines: SaveBaselines = new SaveBaselines(new Note());
  /** 打开编辑页时笔记的标识；新笔记为 null。 */
  private originalCreation: number | null = null;
  private context: common.UIAbilityContext | null = null;
  private saving: boolean = false;

  aboutToAppear(): void {
    this.load();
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
    this.checklist = original.checklist;
    this.archived = original.archived;
    this.trashed = original.trashed;
    this.locked = original.locked;
    this.refreshInfo();
    this.ready = true;
  }

  private refreshInfo(): void {
    this.editor.title = this.title;
    this.editor.content = this.content;
    this.editor.checklist = this.checklist;
    this.info = getNoteInfo(this.editor, new DefaultWordCounter());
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

      if (this.ready) {
        Column() {
          TextInput({ text: this.title, placeholder: $r('app.string.note_title') })
            .fontSize(20)
            .fontWeight(FontWeight.Medium)
            .width('100%')
            .onChange((value: string) => {
              this.title = value;
            })
          TextArea({ text: this.content, placeholder: $r('app.string.note_content') })
            .layoutWeight(1)
            .width('100%')
            .margin({ top: 8 })
            .onChange((value: string) => {
              this.content = value;
            })
        }
        .layoutWeight(1)
        .width('100%')
        .padding({ left: 16, right: 16 })

        this.editorToolbar()
      }
    }
    .width('100%')
    .height('100%')
    .bindSheet(this.infoVisible, this.infoSheet(), {
      height: SheetSize.MEDIUM,
      onDisappear: () => {
        this.infoVisible = false;
      },
    })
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

  /** 清单与纯文本互转（任务 6.3、6.5 的一部分）。 */
  private toggleChecklist(): void {
    if (this.checklist) {
      const items = parseChecklist(this.content);
      const plainOptions = new ChecklistTextOptions();
      plainOptions.showChecks = false;
      this.content = serializeChecklist(items, plainOptions);
      this.checklist = false;
    } else {
      const items = parseChecklist(this.content);
      this.content = items.length > 0 ? serializeChecklist(items, SAVED_CHECKLIST_OPTIONS) : this.content;
      this.checklist = true;
    }
    this.refreshInfo();
  }

  /** 在正文末尾插入当前日期时间（任务 6.7）。 */
  private insertTimestamp(): void {
    const stamp = formatDate(Date.now(), 'yyyy-MM-dd HH:mm:ss');
    this.content = this.content.length === 0 ? stamp : `${this.content}\n${stamp}`;
    this.refreshInfo();
  }

  private async toggleArchived(): Promise<void> {
    this.archived = !this.archived;
    await this.save(false);
  }

  private async toggleTrashed(): Promise<void> {
    this.trashed = !this.trashed;
    await this.save(false);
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
}
