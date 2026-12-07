import { bundleManager } from '@kit.AbilityKit';
import { AppTitleBar } from '../components/CommonComponents';

/**
 * 关于页（任务 4.8）：版本号、上游署名与许可说明。
 * 版本号取自应用包信息，与 `AppScope/app.json5` 里的 versionName 一致。
 */
@Entry
@ComponentV2
struct AboutPage {
  @Local versionName: string = '';
  @Local versionCode: number = 0;

  aboutToAppear(): void {
    const info = bundleManager.getBundleInfoForSelfSync(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT);
    this.versionName = info.versionName;
    this.versionCode = info.versionCode;
    this.versionName = `${info.versionName} (${info.versionCode})`;
  }

  build() {
    Column() {
      AppTitleBar({
        title: $r('app.string.settings_category_about'),
        showBack: true,
        onBack: () => {
          this.getUIContext().getRouter().back();
        },
      })

      List() {
        ListItem() {
          Row() {
            Text($r('app.string.app_name'))
              .fontSize(18)
              .layoutWeight(1)
            Text(this.versionName)
              .fontSize(16)
              .fontColor($r('sys.color.ohos_id_color_secondary'))
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 16, bottom: 16 })
        }

        ListItem() {
          Column() {
            Text($r('app.string.about_upstream'))
              .fontSize(14)
              .width('100%')
            Text('GNU General Public License v3.0 or later')
              .fontSize(14)
              .fontColor($r('sys.color.ohos_id_color_secondary'))
              .width('100%')
              .margin({ top: 6 })
            Text('https://github.com/federicoiosue/Omni-Notes')
              .fontSize(14)
              .fontColor($r('sys.color.ohos_id_color_emphasize'))
              .width('100%')
              .margin({ top: 6 })
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 8, bottom: 16 })
        }
      }
      .layoutWeight(1)
      .width('100%')

      Text('Copyleft Feio 2015-2022 · FlowInk 2026')
        .fontSize(12)
        .fontColor($r('sys.color.ohos_id_color_secondary'))
        .padding({ bottom: 24 })
    }
    .width('100%')
    .height('100%')
  }
}
