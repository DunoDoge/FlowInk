import { common } from '@kit.AbilityKit';
import { bundleManager } from '@kit.AbilityKit';
import { AppTitleBar } from '../components/CommonComponents';
import { getSetting, initializePreferences, setSetting } from 'data';
import { SETTING_LAST_UPDATE_CHECK } from 'data';

/**
 * 更新日志页（任务 4.7）。安卓版用 changeloglib 内置历次版本的说明；
 * 这里先显示当前版本与“暂无更新说明”，版本条目在内容补齐时写入资源。
 * 打开页面时记住当前版本，下次升级后主界面据此判断是否要显示更新日志。
 */
@Entry
@ComponentV2
struct ChangelogPage {
  @Local versionName: string = '';

  aboutToAppear(): void {
    const info = bundleManager.getBundleInfoForSelfSync(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT);
    this.versionName = info.versionName;
    this.rememberVersion();
  }

  private async rememberVersion(): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    await initializePreferences(context);
    await setSetting(SETTING_LAST_UPDATE_CHECK, this.versionName);
  }

  build() {
    Column() {
      AppTitleBar({
        title: $r('app.string.settings_changelog'),
        showBack: true,
        onBack: () => {
          this.getUIContext().getRouter().back();
        },
      })

      Column() {
        Text(this.versionName)
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_color'))
          .width('100%')
        Text($r('app.string.changelog_empty'))
          .fontSize(14)
          .fontColor($r('app.color.text_color_lighter'))
          .width('100%')
          .margin({ top: 8 })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8 })
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.materialGrey100'))
  }
}
