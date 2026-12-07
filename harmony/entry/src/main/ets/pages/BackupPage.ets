import { common } from '@kit.AbilityKit';
import { promptAction } from '@kit.ArkUI';
import { AppTitleBar } from '../components/CommonComponents';
import { initializeDatabase } from 'data';
import { ExportReport, ImportReport, existingBackups, exportBackup, importBackup } from '../common/BackupRunner';

/**
 * 备份与恢复页（任务 12.2–12.5）：输入备份名导出，或从已有备份导入。结果显示为一行摘要。
 */
@Entry
@ComponentV2
struct BackupPage {
  @Local name: string = '';
  @Local backups: string[] = [];
  @Local report: string = '';
  private appContext: common.UIAbilityContext | null = null;

  aboutToAppear(): void {
    this.load();
  }

  private async load(): Promise<void> {
    this.appContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
    await initializeDatabase(this.appContext);
    this.backups = existingBackups(this.appContext);
    this.name = this.defaultName();
  }

  private defaultName(): string {
    const now = new Date();
    const pad = (value: number): string => value < 10 ? `0${value}` : String(value);
    return `${now.getFullYear()}.${pad(now.getMonth() + 1)}.${pad(now.getDate())}-`
      + `${pad(now.getHours())}.${pad(now.getMinutes())}`;
  }

  build() {
    Column() {
      AppTitleBar({
        title: $r('app.string.settings_sync_import_export'),
        showBack: true,
        onBack: () => {
          this.getUIContext().getRouter().back();
        },
      })

      Column() {
        TextInput({ text: this.name, placeholder: $r('app.string.data_export_message') })
          .height(40)
          .onChange((value: string) => {
            this.name = value;
          })
        Row() {
          Button($r('app.string.settings_export'))
            .onClick(() => {
              this.runExport();
            })
          Button($r('app.string.settings_import'))
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .onClick(() => {
              this.runImport();
            })
        }
        .width('100%')
        .margin({ top: 12 })

        Text(this.report)
          .fontSize(14)
          .width('100%')
          .margin({ top: 16 })

        Text($r('app.string.no_backups_available'))
          .fontSize(14)
          .fontColor($r('sys.color.ohos_id_color_secondary'))
          .width('100%')
          .margin({ top: 24, bottom: 8 })
        List() {
          ForEach(this.backups, (backup: string) => {
            ListItem() {
              Text(backup)
                .fontSize(15)
                .width('100%')
                .padding({ top: 10, bottom: 10 })
                .onClick(() => {
                  this.name = backup;
                })
            }
          }, (backup: string) => backup)
        }
        .layoutWeight(1)
        .width('100%')
      }
      .layoutWeight(1)
      .padding(16)
    }
    .width('100%')
    .height('100%')
  }

  private async runExport(): Promise<void> {
    if (this.appContext === null || this.name.trim() === '') {
      return;
    }
    const report: ExportReport = await exportBackup(this.appContext, this.name.trim());
    this.report = `已导出 ${report.notes} 条笔记、${report.attachments} 个附件`
      + (report.skippedLocked > 0 ? `，跳过 ${report.skippedLocked} 条锁定笔记` : '')
      + (report.failures.length > 0 ? `，失败 ${report.failures.length} 项` : '');
    this.backups = existingBackups(this.appContext);
    promptAction.showToast({ message: $r('app.string.data_export_completed') });
  }

  private async runImport(): Promise<void> {
    if (this.appContext === null || this.name.trim() === '') {
      return;
    }
    const report: ImportReport = await importBackup(this.appContext, this.name.trim());
    this.report = `已导入 ${report.notes} 条笔记、${report.attachments} 个附件`
      + (report.missingAttachments.length > 0 ? `，缺失附件 ${report.missingAttachments.length} 个` : '')
      + (report.failedFiles.length > 0 ? `，失败文件 ${report.failedFiles.length} 个` : '')
      + (report.lockedWithoutPassword > 0 ? `，${report.lockedWithoutPassword} 条锁定笔记未解密` : '');
    promptAction.showToast({ message: $r('app.string.data_import_completed') });
  }
}
