import { common } from '@kit.AbilityKit';
import { bundleManager } from '@kit.AbilityKit';
import { LengthMetrics } from '@kit.ArkUI';
import { currentLayoutDirection } from '../common/LanguageRuntime';
import { AppTitleBar } from '../components/CommonComponents';
import { initializePreferences, setSetting } from 'data';
import { SETTING_LAST_UPDATE_CHECK } from 'data';
import { RELEASE_NOTES, ReleaseNote } from '../model/ReleaseNotes';

/**
 * 更新日志页：展示流墨自己维护的全部版本条目。首次看到某版本后会记下已展示版本，
 * 后续升级由 Index 的启动逻辑决定是否自动弹出。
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
        title: $r('app.string.flowink_changelog_title'),
        showBack: true,
        onBack: () => {
          this.getUIContext().getRouter().back();
        },
      })

      Scroll() {
        Column() {
          ForEach(RELEASE_NOTES, (note: ReleaseNote) => {
            Column() {
              Text(note.version)
                .fontSize(21)
                .fontWeight(FontWeight.Bold)
                .fontColor($r('app.color.text_color'))
                .width('100%')
              Text($r('app.string.' + note.titleResource))
                .fontSize(16)
                .fontWeight(FontWeight.Medium)
                .fontColor($r('app.color.colorAccent'))
                .width('100%')
                .margin({ top: 4 })
              ForEach(note.bulletResources, (resourceName: string) => {
                Row() {
                  Text('•')
                    .fontSize(16)
                    .fontColor($r('app.color.text_color_lighter'))
                    .margin({ end: LengthMetrics.vp(8) })
                  Text($r('app.string.' + resourceName))
                    .fontSize(14)
                    .lineHeight(22)
                    .fontColor($r('app.color.text_color'))
                    .layoutWeight(1)
                }
                .width('100%')
                .alignItems(VerticalAlign.Top)
                .margin({ top: 10 })
              }, (resourceName: string) => resourceName)
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .padding({
              start: LengthMetrics.vp(16),
              end: LengthMetrics.vp(16),
              top: LengthMetrics.vp(18),
              bottom: LengthMetrics.vp(18),
            })
            .backgroundColor($r('app.color.materialGrey100'))
          }, (note: ReleaseNote) => note.version)
        }
        .width('100%')
        .padding({ bottom: 24 })
      }
      .layoutWeight(1)
      .width('100%')
      .scrollBar(BarState.Auto)
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.materialGrey100'))
    .direction(currentLayoutDirection())
  }
}
