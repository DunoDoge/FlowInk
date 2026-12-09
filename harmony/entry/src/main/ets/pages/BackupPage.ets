import { common } from '@kit.AbilityKit';
import { promptAction } from '@kit.ArkUI';
import { AppTitleBar } from '../components/CommonComponents';
import { CenteredDialog } from '../components/CenteredDialog';
import { getSetting, initializeDatabase } from 'data';
import { SETTING_PASSWORD } from 'data';
import {
  ExportReport,
  ImportReport,
  deleteBackup,
  existingBackups,
  exportBackup,
  importBackup,
} from '../common/BackupRunner';

/**
 * 同步和备份页（任务 12.2–12.5、13.4）：结构照搬安卓版 settings_sync_import_export.xml——
 * 「备份」（导出）显示备份文件夹摘要、「还原或删除备份」（导入）在没设密码时显示安全提示、
 * 「更改备份文件夹」「从 Springpad 中导入笔记」。导出与还原各自是居中弹层。
 */
@Entry
@ComponentV2
struct BackupPage {
  @Local name: string = '';
  @Local backups: string[] = [];
  @Local report: string = '';
  @Local exportVisible: boolean = false;
  @Local importVisible: boolean = false;
  @Local restoreConfirmVisible: boolean = false;
  @Local deleteConfirmVisible: boolean = false;
  @Local selectedIndex: number = -1;
  @Local selectedBackup: string = '';
  @Local importSummary: string = '';
  private appContext: common.UIAbilityContext | null = null;

  aboutToAppear(): void {
    this.load();
  }

  private async load(): Promise<void> {
    this.appContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
    await initializeDatabase(this.appContext);
    this.backups = existingBackups(this.appContext);
    this.name = this.defaultName();
    const password = await getSetting(SETTING_PASSWORD);
    // 安卓版只在没设密码时给“还原或删除备份”补安全提示
    this.importSummary = password === '' ? this.stringOf('settings_import_summary') : '';
  }

  private stringOf(resourceName: string): string {
    const context = this.getUIContext().getHostContext();
    return context?.resourceManager.getStringByNameSync(resourceName) ?? '';
  }

  /** 带参数的字符串资源（数量摘要）。 */
  private formatted(resource: Resource, ...args: (string | number)[]): string {
    const context = this.getUIContext().getHostContext();
    return context?.resourceManager.getStringSync(resource.id, ...args) ?? '';
  }

  private defaultName(): string {
    const now = new Date();
    const pad = (value: number): string => value < 10 ? `0${value}` : String(value);
    return `${now.getFullYear()}.${pad(now.getMonth() + 1)}.${pad(now.getDate())}-`
      + `${pad(now.getHours())}.${pad(now.getMinutes())}`;
  }

  /** 已有的备份，倒序（安卓版 Collections.reverse）。 */
  private reversedBackups(): string[] {
    const list: string[] = [];
    for (let i = this.backups.length - 1; i >= 0; i--) {
      list.push(this.backups[i]);
    }
    return list;
  }

  build() {
    Stack() {
      Column() {
        AppTitleBar({
          title: $r('app.string.settings_sync_import_export'),
          showBack: true,
          onBack: () => {
            this.getUIContext().getRouter().back();
          },
        })

        List() {
          ListItem() {
            this.preferenceRow($r('app.string.settings_backup'), this.stringOf('backup_folder_sandbox'), () => {
              this.openExport();
            })
          }
          ListItem() {
            this.preferenceRow($r('app.string.settings_import'), this.importSummary, () => {
              this.openImport();
            })
          }
          ListItem() {
            this.preferenceRow($r('app.string.settings_change_backup_folder'), '', () => {
              promptAction.showToast({ message: $r('app.string.backup_folder_hint') });
            })
          }
          ListItem() {
            this.preferenceRow($r('app.string.settings_import_from_springpad'),
              this.stringOf('settings_import_from_springpad_summary'), () => {
                promptAction.showToast({ message: $r('app.string.feature_not_available_on_this_device') });
              })
          }
        }
        .layoutWeight(1)
        .width('100%')
        .backgroundColor($r('app.color.materialGrey100'))

        if (this.report !== '') {
          Text(this.report)
            .fontSize(13)
            .fontColor($r('app.color.text_color_lighter'))
            .width('100%')
            .padding(16)
        }
      }
      .width('100%')
      .height('100%')

      if (this.exportVisible) {
        CenteredDialog({
          cardWidth: '84%',
          maxCardHeight: '80%',
          onDismiss: () => {
            this.exportVisible = false;
          },
        }) {
          this.exportDialog()
        }
      }

      if (this.importVisible) {
        CenteredDialog({
          cardWidth: '84%',
          maxCardHeight: '80%',
          onDismiss: () => {
            this.importVisible = false;
          },
        }) {
          this.importDialog()
        }
      }

      if (this.restoreConfirmVisible) {
        CenteredDialog({
          cardWidth: '86%',
          maxCardHeight: '80%',
          onDismiss: () => {
            // 取消确认后回到备份列表，而不是整层退出
            this.restoreConfirmVisible = false;
            this.importVisible = true;
          },
        }) {
          this.confirmDialog($r('app.string.confirm_restoring_backup'),
            `${this.selectedBackup}\n\n${this.stringOf('confirm_restoring_backup_warning')}`,
            $r('app.string.confirm'), () => {
              this.restoreConfirmVisible = false;
              this.runImport(this.selectedBackup);
            })
        }
      }

      if (this.deleteConfirmVisible) {
        CenteredDialog({
          cardWidth: '86%',
          maxCardHeight: '80%',
          onDismiss: () => {
            this.deleteConfirmVisible = false;
            this.importVisible = true;
          },
        }) {
          this.confirmDialog($r('app.string.confirm_removing_backup'), this.selectedBackup,
            $r('app.string.confirm'), () => {
              this.deleteConfirmVisible = false;
              this.runDelete(this.selectedBackup);
            })
        }
      }
    }
    .width('100%')
    .height('100%')
  }

  /** 一行设置：标题加可选说明（安卓 Preference 的样式）。 */
  @Builder
  preferenceRow(title: Resource, summary: string, onTap: () => void) {
    Column() {
      Text(title)
        .fontSize(16)
        .fontColor($r('app.color.text_color'))
        .width('100%')
      if (summary !== '') {
        Text(summary)
          .fontSize(13)
          .fontColor($r('app.color.text_color_lighter'))
          .width('100%')
          .margin({ top: 2 })
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 14, bottom: 14 })
    .onClick(() => {
      onTap();
    })
  }

  /** 导出弹层（dialog_backup_layout）：标题、居中下划线输入、重名提示、确定。 */
  @Builder
  exportDialog() {
    Column() {
      Text($r('app.string.data_export_message'))
        .fontSize(20)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_color'))
        .width('100%')
        .margin({ bottom: 8 })

      TextInput({ text: this.name, placeholder: this.defaultName() })
        .textAlign(TextAlign.Center)
        .fontColor($r('app.color.text_color'))
        .placeholderColor($r('app.color.text_color_lighter'))
        .backgroundColor(Color.Transparent)
        .padding({ left: 0, right: 0 })
        .height(48)
        .onChange((value: string) => {
          this.name = value;
        })
      Divider()
        .strokeWidth(2)
        .color($r('app.color.colorAccent'))

      if (this.backups.includes(this.name.trim())) {
        Text($r('app.string.backup_existing'))
          .fontSize(13)
          .fontColor($r('app.color.text_gray'))
          .width('100%')
          .margin({ top: 12 })
      }

      Row() {
        Blank()
        Button($r('app.string.confirm'))
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .fontColor($r('app.color.colorPrimary'))
          .onClick(() => {
            this.startExport();
          })
      }
      .width('100%')
      .margin({ top: 20 })
    }
    .width('100%')
    .padding({ left: 24, right: 24, top: 20, bottom: 4 })
    .alignItems(HorizontalAlign.Start)
  }

  /** 还原或删除弹层：居中单选列表（备份名倒序），底部「还原」与「删除」。 */
  @Builder
  importDialog() {
    Column() {
      Text($r('app.string.settings_import'))
        .fontSize(20)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_color'))
        .width('100%')

      List() {
        ForEach(this.reversedBackups(), (backup: string) => {
          ListItem() {
            Row() {
              Radio({ value: backup, group: 'backups' })
                .checked(this.selectedIndex === this.reversedBackups().indexOf(backup))
                .onChange((checked: boolean) => {
                  if (checked) {
                    this.selectedIndex = this.reversedBackups().indexOf(backup);
                    this.selectedBackup = backup;
                  }
                })
              Text(backup)
                .fontSize(16)
                .fontColor($r('app.color.text_color'))
                .layoutWeight(1)
                .margin({ left: 8 })
            }
            .width('100%')
            .padding({ top: 10, bottom: 10 })
          }
        }, (backup: string) => backup)
      }
      .width('100%')
      .height(Math.min(this.reversedBackups().length, 7) * 48)
      .margin({ top: 8 })
      .scrollBar(BarState.Off)
      .enableScrollInteraction(this.reversedBackups().length > 7)

      Row() {
        Button($r('app.string.delete'))
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .fontColor($r('app.color.colorPrimary'))
          .onClick(() => {
            this.askDelete();
          })
        Blank()
        Text($r('app.string.data_import_message'))
          .fontSize(14)
          .fontColor($r('app.color.colorPrimary'))
          .maxLines(2)
          .textAlign(TextAlign.End)
          .padding({ left: 12, right: 12, top: 8, bottom: 8 })
          .onClick(() => {
            this.askRestore();
          })
      }
      .width('100%')
      .margin({ top: 8 })
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 20, bottom: 4 })
    .alignItems(HorizontalAlign.Start)
  }

  /** 确认弹层（还原 / 删除）：标题、正文、只有「确定」。 */
  @Builder
  confirmDialog(title: Resource, message: string, action: Resource, onConfirm: () => void) {
    Column() {
      Text(title)
        .fontSize(20)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_color'))
        .width('100%')
      Text(message)
        .fontSize(16)
        .fontColor($r('app.color.text_color'))
        .width('100%')
        .margin({ top: 16 })
      Row() {
        Blank()
        Button(action)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .fontColor($r('app.color.colorPrimary'))
          .onClick(() => {
            onConfirm();
          })
      }
      .width('100%')
      .margin({ top: 16 })
    }
    .width('100%')
    .padding({ left: 24, right: 24, top: 20, bottom: 4 })
    .alignItems(HorizontalAlign.Start)
  }

  private openExport(): void {
    this.name = this.defaultName();
    this.exportVisible = true;
  }

  private openImport(): void {
    if (this.backups.length === 0) {
      promptAction.showToast({ message: $r('app.string.no_backups_available') });
      return;
    }
    this.selectedIndex = -1;
    this.selectedBackup = '';
    this.importVisible = true;
  }

  private askRestore(): void {
    if (this.selectedIndex < 0 || this.selectedBackup === '') {
      promptAction.showToast({ message: $r('app.string.nothing_selected') });
      return;
    }
    this.importVisible = false;
    this.restoreConfirmVisible = true;
  }

  private askDelete(): void {
    if (this.selectedIndex < 0 || this.selectedBackup === '') {
      promptAction.showToast({ message: $r('app.string.nothing_selected') });
      return;
    }
    this.importVisible = false;
    this.deleteConfirmVisible = true;
  }

  private startExport(): void {
    const name = this.name.trim();
    if (name === '') {
      return;
    }
    this.exportVisible = false;
    this.runExport(name);
  }

  private async runExport(name: string): Promise<void> {
    if (this.appContext === null) {
      return;
    }
    const report: ExportReport = await exportBackup(this.appContext, name);
    this.report = this.formatted($r('app.string.backup_export_report'), report.notes, report.attachments)
      + (report.skippedLocked > 0
        ? this.formatted($r('app.string.backup_export_skipped'), report.skippedLocked) : '')
      + (report.failures.length > 0
        ? this.formatted($r('app.string.backup_export_failed'), report.failures.length) : '');
    this.backups = existingBackups(this.appContext);
    promptAction.showToast({ message: $r('app.string.data_export_completed') });
  }

  private async runImport(name: string): Promise<void> {
    if (this.appContext === null) {
      return;
    }
    const report: ImportReport = await importBackup(this.appContext, name);
    this.report = this.formatted($r('app.string.backup_import_report'), report.notes, report.attachments)
      + (report.missingAttachments.length > 0
        ? this.formatted($r('app.string.backup_import_missing'), report.missingAttachments.length) : '')
      + (report.failedFiles.length > 0
        ? this.formatted($r('app.string.backup_import_failed_files'), report.failedFiles.length) : '')
      + (report.lockedWithoutPassword > 0
        ? this.formatted($r('app.string.backup_import_locked'), report.lockedWithoutPassword) : '');
    promptAction.showToast({ message: $r('app.string.data_import_completed') });
  }

  private runDelete(name: string): void {
    if (this.appContext === null) {
      return;
    }
    if (!deleteBackup(this.appContext, name)) {
      promptAction.showToast({ message: $r('app.string.backup_delete_failed') });
      return;
    }
    this.backups = existingBackups(this.appContext);
    this.report = '';
  }

  /** 系统返回：先关最上层弹层。 */
  onBackPress(): boolean {
    if (this.deleteConfirmVisible) {
      this.deleteConfirmVisible = false;
      this.importVisible = true;
      return true;
    }
    if (this.restoreConfirmVisible) {
      this.restoreConfirmVisible = false;
      this.importVisible = true;
      return true;
    }
    if (this.importVisible) {
      this.importVisible = false;
      return true;
    }
    if (this.exportVisible) {
      this.exportVisible = false;
      return true;
    }
    return false;
  }
}
