import { common } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { promptAction } from '@kit.ArkUI';
import { AppSettings, changeLanguage, changeSwitch, initializeSettings, loadSettings } from '../common/AppSettings';
import { AppTitleBar, setImmersiveEnabled } from '../components/CommonComponents';
import { clearAllData, initializeDatabase } from 'data';
import {
  SETTINGS_GROUPS,
  SettingsGroup,
  SettingsItem,
  SettingsItemKind,
} from '../model/SettingsGroups';

/**
 * 设置页（任务 4.4、4.9）。分组与条目来自 `model/SettingsGroups.ets`（有主机单测），
 * 这里只负责渲染与把改动写回。语言切换立即生效。
 */
@Entry
@ComponentV2
struct SettingsPage {
  @Local settings: AppSettings = new AppSettings();
  @Local loaded: boolean = false;

  aboutToAppear(): void {
    this.load();
  }

  private async load(): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    initializeSettings(context);
    this.settings = await loadSettings();
    setImmersiveEnabled(this.settings.immersiveEffects);
    this.loaded = true;
  }

  build() {
    Column() {
      AppTitleBar({
        title: $r('app.string.settings'),
        showBack: true,
        onBack: () => {
          this.getUIContext().getRouter().back();
        },
      })

      if (this.loaded) {
        List() {
          ForEach(SETTINGS_GROUPS, (group: SettingsGroup) => {
            ListItemGroup({ header: this.groupHeader(group) }) {
              ForEach(group.items, (item: SettingsItem) => {
                ListItem() {
                  this.itemRow(item)
                }
              })
            }
          })
        }
        .layoutWeight(1)
        .width('100%')
      }
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  groupHeader(group: SettingsGroup) {
    Text($r('app.string.' + group.titleResource))
      .fontSize(14)
      .fontColor($r('sys.color.ohos_id_color_secondary'))
      .padding({ left: 16, top: 16, bottom: 8 })
  }

  @Builder
  itemRow(item: SettingsItem) {
    Row() {
      Text($r('app.string.' + item.titleResource))
        .fontSize(16)
        .layoutWeight(1)
      if (item.kind === SettingsItemKind.Switch) {
        Toggle({ type: ToggleType.Switch, isOn: this.switchValue(item.key) })
          .onChange((value: boolean) => {
            changeSwitch(this.settings, item.key, value);
          })
      } else {
        Text('›')
          .fontSize(18)
          .fontColor($r('sys.color.ohos_id_color_secondary'))
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 14, bottom: 14 })
    .onClick(() => {
      this.onItemClick(item);
    })
  }

  /** 开关型设置项的当前值。 */
  private switchValue(key: string): boolean {
    switch (key) {
      case 'settings_dynamic_menu':
        return this.settings.dynamicMenu;
      case 'settings_show_category_count':
        return this.settings.showCategoryCount;
      case 'settings_show_uncategorized':
        return this.settings.showUncategorized;
      case 'settings_navdrawer_on_exit':
        return this.settings.openDrawerOnExit;
      case 'settings_prettified_dates':
        return this.settings.prettifiedDates;
      case 'settings_attachments_on_bottom':
        return this.settings.attachmentsOnBottom;
      case 'settings_enable_swipe':
        return this.settings.enableSwipe;
      case 'settings_auto_location':
        return this.settings.autoLocation;
      case 'settings_enable_file_logging':
        return this.settings.fileLogging;
      case 'settings_immersive_effects':
        return this.settings.immersiveEffects;
      default:
        return false;
    }
  }

  /** 重置全部数据（任务 12.5）：确认后清空数据库并删除附件文件。 */
  private confirmReset(): void {
    this.getUIContext().showAlertDialog({
      title: $r('app.string.settings_reset_all_data'),
      message: $r('app.string.reset_all_data_confirmation'),
      primaryButton: {
        value: $r('app.string.cancel'),
        action: () => {
        },
      },
      secondaryButton: {
        value: $r('app.string.ok'),
        action: () => {
          this.resetAllData();
        },
      },
    });
  }

  private async resetAllData(): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    await initializeDatabase(context);
    await clearAllData();
    const dir = `${context.filesDir}/attachments`;
    if (fileIo.accessSync(dir)) {
      for (const name of fileIo.listFileSync(dir)) {
        fileIo.unlinkSync(`${dir}/${name}`);
      }
    }
    promptAction.showToast({ message: $r('app.string.data_deletion_completed') });
  }

  private onItemClick(item: SettingsItem): void {
    if (item.kind === SettingsItemKind.Action) {
      if (item.titleResource === 'settings_tour_show_again') {
        this.getUIContext().getRouter().pushUrl({ url: 'pages/TourPage' });
        return;
      }
      if (item.titleResource === 'settings_changelog') {
        this.getUIContext().getRouter().pushUrl({ url: 'pages/ChangelogPage' });
        return;
      }
      if (item.titleResource === 'settings_about') {
        this.getUIContext().getRouter().pushUrl({ url: 'pages/AboutPage' });
      }
      if (item.titleResource === 'settings_statistics') {
        this.getUIContext().getRouter().pushUrl({ url: 'pages/StatsPage' });
      }
      return;
    }
    if (item.titleResource === 'reset_all_data') {
      this.confirmReset();
      return;
    }
    if (item.titleResource === 'settings_import_legacy') {
      this.getUIContext().getRouter().pushUrl({ url: 'pages/BackupPage' });
      return;
    }
    if (item.key === 'backup_folder') {
      this.getUIContext().getRouter().pushUrl({ url: 'pages/BackupPage' });
      return;
    }
    if (item.key === 'settings_password') {
      this.getUIContext().getRouter().pushUrl({ url: 'pages/PasswordPage' });
      return;
    }
    if (item.key === 'settings_language') {
      // 语言在“界面”分组里，点一下在中文与英文之间切换；完整的 39 种语言选择在后续任务里补齐
      const next = this.settings.language === 'zh-Hans' ? 'en' : 'zh-Hans';
      changeLanguage(this.settings, next);
    }
  }
}
