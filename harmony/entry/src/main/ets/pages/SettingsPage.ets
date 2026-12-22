import { common } from '@kit.AbilityKit';
import { bundleManager } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { i18n } from '@kit.LocalizationKit';
import { LengthMetrics, promptAction } from '@kit.ArkUI';
import { AppSettings, changeSwitch, initializeSettings, loadSettings } from '../common/AppSettings';
import {
  currentAppLanguageIsRtl,
  currentLayoutDirection,
  currentTextDirection,
} from '../common/LanguageRuntime';
import { AppTitleBar } from '../components/CommonComponents';
import { CenteredDialog } from '../components/CenteredDialog';
import { clearAllData, getBooleanSetting, hasPassword, initializeDatabase, lock, unlockWithPassword } from 'data';
import { SETTING_PASSWORD_ACCESS } from 'data';
import {
  ABOUT_ITEMS,
  HELP_ITEMS,
  PREFERENCE_GROUPS,
  SettingsGroup,
  SettingsItem,
  SettingsItemKind,
} from '../model/SettingsGroups';
import { resolveEffectiveLanguageTag } from '../model/LocaleCatalog';
import { manualUrlForLanguage } from '../model/OfficialLinks';

/**
 * 设置页：根页是「首选项」下的六个分组行，进分组才是各开关；「帮助」「关于」直接挂在根页。
 * 测试版未接入 AppTest，不显示入口。语言从独立列表选择，切换后立即生效。
 */
@Entry
@ComponentV2
struct SettingsPage {
  @Local settings: AppSettings = new AppSettings();
  @Local loaded: boolean = false;
  /** 当前打开的分组资源名；空字符串表示根页。 */
  @Local groupTitle: string = '';
  /** 是否已设置密码（没有密码时「访问时需输入密码」不可用）。 */
  @Local passwordSet: boolean = false;
  /** 「访问时需输入密码」开关的本地显示值。 */
  @Local passwordAccessOn: boolean = false;
  @Local verifyingAccess: boolean = false;
  @Local verifyPassword: string = '';
  private accessPrevious: boolean = false;
  private verifyingValue: boolean = false;

  aboutToAppear(): void {
    this.load();
  }

  onPageShow(): void {
    if (this.loaded) {
      // 从密码页或语言页回来时重新读取设置，刷新密码状态与界面语言。
      this.load();
    } else {
      this.refreshPasswordState();
    }
  }

  private async refreshPasswordState(): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.passwordSet = await hasPassword(context);
    const access = await getBooleanSetting(SETTING_PASSWORD_ACCESS);
    this.settings.passwordAccess = access;
    this.passwordAccessOn = this.passwordSet && access;
  }

  private async load(): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    initializeSettings(context);
    this.settings = await loadSettings();
    this.passwordSet = await hasPassword(context);
    this.passwordAccessOn = this.passwordSet && this.settings.passwordAccess;
    this.loaded = true;
  }

  build() {
    Stack() {
      Column() {
        AppTitleBar({
          title: this.groupTitle === '' ? $r('app.string.settings') : $r('app.string.' + this.groupTitle),
          showBack: true,
          onBack: () => {
            this.goBack();
          },
        })

        if (this.loaded) {
          if (this.groupTitle === '') {
            this.rootList()
          } else {
            this.groupList()
          }
        }
      }
      .width('100%')
      .height('100%')

      if (this.verifyingAccess) {
        CenteredDialog({
          cardWidth: '84%',
          maxCardHeight: '60%',
          onDismiss: () => {
            this.cancelAccessToggle();
          },
        }) {
          this.verifyAccessDialog()
        }
      }
    }
    .width('100%')
    .height('100%')
    .direction(currentLayoutDirection())
  }

  /** 切换「访问时需输入密码」前先验证密码（安卓 SettingsFragment 327–344）。 */
  @Builder
  verifyAccessDialog() {
    Column() {
      Text($r('app.string.password'))
        .fontSize(16)
        .fontColor($r('app.color.text_color'))
        .width('100%')
      TextInput({ placeholder: $r('app.string.password') })
        .type(InputType.Password)
        .showPasswordIcon(false)
        .fontColor($r('app.color.text_color'))
        .placeholderColor($r('app.color.text_color_lighter'))
        .textAlign(TextAlign.Center)
        .backgroundColor(Color.Transparent)
        .height(48)
        .margin({ top: 12 })
        .onChange((value: string) => {
          this.verifyPassword = value;
        })
      Divider()
        .strokeWidth(1)
        .color($r('app.color.text_color_lighter'))
        .opacity(0.5)
      Row() {
        Blank()
        Button($r('app.string.cancel'))
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .onClick(() => {
            this.cancelAccessToggle();
          })
        Button($r('app.string.ok'))
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .fontColor($r('app.color.colorPrimary'))
          .onClick(() => {
            this.confirmAccessToggle();
          })
      }
      .width('100%')
      .margin({ top: 12 })
    }
    .width('100%')
    .padding({ left: 24, right: 24, top: 20, bottom: 8 })
    .alignItems(HorizontalAlign.Start)
  }

  onBackPress(): boolean {
    if (this.verifyingAccess) {
      this.cancelAccessToggle();
      return true;
    }
    if (this.groupTitle !== '') {
      this.groupTitle = '';
      return true;
    }
    return false;
  }

  private goBack(): void {
    if (this.groupTitle !== '') {
      this.groupTitle = '';
      return;
    }
    this.getUIContext().getRouter().back();
  }

  private currentGroup(): SettingsGroup | null {
    const group = PREFERENCE_GROUPS.find((candidate: SettingsGroup) => candidate.titleResource === this.groupTitle);
    return group === undefined ? null : group;
  }

  /** 根页：首选项六个分组、帮助、关于；未接入 AppTest 时不显示测试版。 */
  @Builder
  rootList() {
    List() {
      ListItemGroup({ header: this.groupHeader($r('app.string.settings_category_preferences')),
        footer: this.groupFooter() }) {
        ForEach(PREFERENCE_GROUPS, (group: SettingsGroup) => {
          ListItem() {
            this.navigationRow(group.titleResource, '', () => {
              this.groupTitle = group.titleResource;
            })
          }
        }, (group: SettingsGroup) => group.titleResource)
      }

      ListItemGroup({ header: this.groupHeader($r('app.string.flowink_help')), footer: this.groupFooter() }) {
        ForEach(HELP_ITEMS, (item: SettingsItem) => {
          ListItem() {
            this.navigationRow(item.titleResource, this.stringOf(item.summaryResource), () => {
              if (item.titleResource === 'flowink_help_manual') {
                this.openManual();
              } else {
                this.openTour();
              }
            })
          }
        }, (item: SettingsItem) => item.titleResource)
      }

      ListItemGroup({ header: this.groupHeader($r('app.string.flowink_about')) }) {
        ForEach(ABOUT_ITEMS, (item: SettingsItem) => {
          ListItem() {
            this.navigationRow(item.titleResource, this.aboutSummary(item), () => {
              this.onItemClick(item);
            })
          }
        }, (item: SettingsItem) => item.titleResource)
      }
    }
    .layoutWeight(1)
    .width('100%')
    .backgroundColor($r('app.color.materialGrey100'))
  }

  /** 分组子页：只有该分组的条目。 */
  @Builder
  groupList() {
    List() {
      ForEach(this.currentItems(), (item: SettingsItem) => {
        ListItem() {
          this.itemRow(item)
        }
      }, (item: SettingsItem) => `${item.key}:${item.titleResource}`)
    }
    .layoutWeight(1)
    .width('100%')
    .backgroundColor($r('app.color.materialGrey100'))
  }

  private currentItems(): SettingsItem[] {
    const group = this.currentGroup();
    return group === null ? [] : group.items;
  }

  /** 资源名转成当前语言的文字；空名返回空字符串。 */
  private stringOf(resourceName: string): string {
    if (resourceName === '') {
      return '';
    }
    const context = this.getUIContext().getHostContext();
    return context?.resourceManager.getStringByNameSync(resourceName) ?? '';
  }

  /** 分组标题：安卓版 preference 分类标题用 colorAccent。 */
  @Builder
  groupHeader(title: Resource) {
    Text(title)
      .fontSize(14)
      .fontColor($r('app.color.colorAccent'))
      .width('100%')
      .textAlign(TextAlign.Start)
      .textDirection(currentTextDirection())
      .padding({ start: LengthMetrics.vp(16), top: LengthMetrics.vp(16), bottom: LengthMetrics.vp(8) })
  }

  /** 分组之间的分隔线。 */
  @Builder
  groupFooter() {
    Row()
      .width('100%')
      .height(1)
      .backgroundColor($r('app.color.drawer_line'))
      .margin({ top: 8 })
  }

  /** 根页的一行：标题、可选说明，没有箭头（与安卓 PreferenceScreen 一致）。 */
  @Builder
  navigationRow(titleResource: string, summary: string, onTap: () => void) {
    Column() {
      Text($r('app.string.' + titleResource))
        .fontSize(16)
        .fontColor($r('app.color.text_color'))
        .width('100%')
        .textAlign(TextAlign.Start)
        .textDirection(currentTextDirection())
      if (summary !== '') {
        Text(summary)
          .fontSize(13)
          .fontColor($r('app.color.text_color_lighter'))
          .width('100%')
          .textAlign(TextAlign.Start)
          .textDirection(currentTextDirection())
          .margin({ top: 2 })
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 14, bottom: 14 })
    .onClick(() => {
      onTap();
    })
  }

  @Builder
  itemRow(item: SettingsItem) {
    Row() {
      Column() {
        Text($r('app.string.' + item.titleResource))
          .fontSize(16)
          .fontColor($r('app.color.text_color'))
          .width('100%')
          .textAlign(TextAlign.Start)
          .textDirection(currentTextDirection())
        if (item.summaryResource !== '') {
          Text($r('app.string.' + item.summaryResource))
            .fontSize(13)
            .fontColor($r('app.color.text_color_lighter'))
            .width('100%')
            .textAlign(TextAlign.Start)
            .textDirection(currentTextDirection())
            .margin({ top: 2 })
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      if (item.kind === SettingsItemKind.Switch) {
        Toggle({
          type: ToggleType.Switch,
          isOn: item.requiresPassword ? this.passwordAccessOn : this.switchValue(item.key),
        })
          .enabled(!item.requiresPassword || this.passwordSet)
          .onChange((value: boolean) => {
            if (item.requiresPassword) {
              this.requestAccessToggle(value);
            } else {
              changeSwitch(this.settings, item.key, value);
            }
          })
      } else {
        Text(currentAppLanguageIsRtl() ? '‹' : '›')
          .fontSize(18)
          .fontColor($r('app.color.text_color_lighter'))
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
      case 'acra.enable':
        return this.settings.errorReporting;
      case 'settings_fab_expansion_behavior':
        return this.settings.fabExpansionBehavior;
      case SETTING_PASSWORD_ACCESS:
        return this.passwordAccessOn;
      default:
        return false;
    }
  }

  /** 打开验证弹层；没有密码时开关保持关闭。 */
  private requestAccessToggle(value: boolean): void {
    if (!this.passwordSet) {
      this.passwordAccessOn = false;
      promptAction.showToast({ message: $r('app.string.password_not_set') });
      return;
    }
    this.accessPrevious = this.settings.passwordAccess;
    this.passwordAccessOn = value;
    this.verifyingValue = value;
    this.verifyPassword = '';
    this.verifyingAccess = true;
  }

  private cancelAccessToggle(): void {
    this.verifyingAccess = false;
    this.passwordAccessOn = this.accessPrevious;
    this.verifyPassword = '';
  }

  private async confirmAccessToggle(): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    if (!(await unlockWithPassword(context, this.verifyPassword))) {
      promptAction.showToast({ message: $r('app.string.wrong_password') });
      this.verifyPassword = '';
      return;
    }
    this.verifyingAccess = false;
    this.verifyPassword = '';
    this.passwordAccessOn = this.verifyingValue;
    await changeSwitch(this.settings, SETTING_PASSWORD_ACCESS, this.verifyingValue);
    // 关闭“访问时需输入密码”后同时丢回内存密钥：列表/卡片恢复遮蔽，
    // 之后打开锁定笔记、批量标签与分享仍需重新验密。
    if (!this.verifyingValue) {
      lock();
    }
  }

  /** 「关于」分组里更新日志那一行的摘要：当前版本号。 */
  private aboutSummary(item: SettingsItem): string {
    if (item.titleResource !== 'flowink_about_changelog') {
      return '';
    }
    const info = bundleManager.getBundleInfoForSelfSync(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT);
    return info.versionName;
  }

  /** 打开一个已经解析好的外部地址。 */
  private async openUrl(url: string): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    try {
      await context.startAbility({ action: 'ohos.want.action.viewData', uri: url });
    } catch (error) {
      promptAction.showToast({ message: $r('app.string.no_application_can_perform_this_action') });
    }
  }

  /** 按当前界面语言打开流墨在线手册；没有验证过的正式地址时不打开任何旧链接。 */
  private openManual(): void {
    const effective = resolveEffectiveLanguageTag(this.settings.language, i18n.System.getSystemLocale());
    const url = manualUrlForLanguage(effective);
    if (url === '') {
      promptAction.showToast({ message: $r('app.string.flowink_manual_unavailable') });
      return;
    }
    this.openUrl(url);
  }

  /** 应用导览：直接进入与首次启动相同的流墨内容。 */
  private openTour(): void {
    this.getUIContext().getRouter().pushUrl({ url: 'pages/TourPage' });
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
    if (item.titleResource === 'settings_reset_all_data') {
      this.confirmReset();
      return;
    }
    if (item.titleResource === 'settings_sync_import_export') {
      this.getUIContext().getRouter().pushUrl({ url: 'pages/BackupPage' });
      return;
    }
    if (item.key === 'settings_password') {
      this.getUIContext().getRouter().pushUrl({ url: 'pages/PasswordPage' });
      return;
    }
    if (item.key === 'settings_language') {
      this.getUIContext().getRouter().pushUrl({ url: 'pages/LanguagePage' });
      return;
    }
    if (item.kind === SettingsItemKind.Action) {
      if (item.titleResource === 'flowink_about_changelog') {
        this.getUIContext().getRouter().pushUrl({ url: 'pages/ChangelogPage' });
        return;
      }
      if (item.titleResource === 'flowink_about_title') {
        this.getUIContext().getRouter().pushUrl({ url: 'pages/AboutPage' });
        return;
      }
      if (item.titleResource === 'flowink_about_statistics') {
        this.getUIContext().getRouter().pushUrl({ url: 'pages/StatsPage' });
      }
    }
  }
}
