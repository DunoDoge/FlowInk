import { common } from '@kit.AbilityKit';
import {
  AppSettings,
  applyLanguageSetting,
  changeSwitch,
  initializeSettings,
  loadSettings,
} from '../common/AppSettings';
import { bundleManager } from '@kit.AbilityKit';
import { AppHint, AppTitleBar } from '../components/CommonComponents';
import { logInfo, initializeLogging, setFileLogging } from 'platform';
import { NoteSection, getBooleanSetting, getSetting, initializeDatabase, initializePreferences, setSetting } from 'data';
import { SETTING_LAST_UPDATE_CHECK, SETTING_TOUR_COMPLETE } from 'data';
import { isDebugVersion, shouldShowChangelog, shouldShowTour } from '../model/Onboarding';

/**
 * 主界面（任务 4.1、4.2、4.3）：侧边栏加笔记列表。
 *
 * 侧边栏的入口与返回键的规则在 `model/Navigation.ets`、`model/BackNavigation.ets` 里（有主机单测）。
 * 列表内容在任务组 5 中补齐，这里先显示空状态。
 */
@Entry
@ComponentV2
struct Index {
  @Local settings: AppSettings = new AppSettings();
  @Local section: number = NoteSection.Notes;
  @Local categoryId: number = 0;
  @Local drawerOpen: boolean = false;
  @Local fabExpanded: boolean = false;

  aboutToAppear(): void {
    this.load();
  }

  private async load(): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    initializeLogging(context);
    initializeSettings(context);
    await initializePreferences(context);
    this.settings = await loadSettings();
    applyLanguageSetting(this.settings);
    setFileLogging(this.settings.fileLogging);
    await initializeDatabase(context);
    logInfo('Index', '主界面已就绪');
    await this.routeOnboarding();
  }

  /** 首次启动显示引导，升级后显示更新日志（任务 4.6、4.7）。 */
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

  build() {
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
  }

  @Builder
  sidebar() {
    Column() {
      Text($r('app.string.app_name'))
        .fontSize(22)
        .fontWeight(FontWeight.Medium)
        .width('100%')
        .padding({ left: 20, top: 16, bottom: 8 })
      List() {
        ListItem() {
          Column() {
            this.menuRow($r('app.string.notes'), this.section === NoteSection.Notes)
          }
          .onClick(() => {
            this.section = NoteSection.Notes;
            this.categoryId = 0;
            this.drawerOpen = false;
          })
        }

        ListItem() {
          Column() {
            this.menuRow($r('app.string.reminders'), this.section === NoteSection.Reminders)
          }
          .onClick(() => {
            this.section = NoteSection.Reminders;
            this.categoryId = 0;
            this.drawerOpen = false;
          })
        }

        ListItem() {
          Column() {
            this.menuRow($r('app.string.archive'), this.section === NoteSection.Archive)
          }
          .onClick(() => {
            this.section = NoteSection.Archive;
            this.categoryId = 0;
            this.drawerOpen = false;
          })
        }

        ListItem() {
          Column() {
            this.menuRow($r('app.string.trash'), this.section === NoteSection.Trash)
          }
          .onClick(() => {
            this.section = NoteSection.Trash;
            this.categoryId = 0;
            this.drawerOpen = false;
          })
        }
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
      AppTitleBar({
        title: this.title(),
        actionLabel: $r('app.string.settings'),
        onAction: () => {
          this.getUIContext().getRouter().pushUrl({ url: 'pages/SettingsPage' });
        },
      })

      Column() {
        AppHint({ text: $r('app.string.no_items_in_list') })
      }
      .layoutWeight(1)
      .width('100%')
      .justifyContent(FlexAlign.Center)
    }
    .width('100%')
    .height('100%')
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

  onBackPress(): boolean {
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
