import { common, bundleManager } from '@kit.AbilityKit';
import { LengthMetrics, promptAction } from '@kit.ArkUI';
import { currentAppLanguageIsRtl, currentLayoutDirection } from '../common/LanguageRuntime';
import { AppTitleBar } from '../components/CommonComponents';
import {
  FLOWINK_UPSTREAM_URL,
  OfficialLink,
  officialProjectLinks,
} from '../model/OfficialLinks';

/**
 * 关于流墨：自有品牌、版本、更新日志、上游署名与 GPL 说明、实际第三方内容、项目链接。
 * 不再展示 Android 的依赖库、上游社区、译者名单或旧应用图标。
 */
@Entry
@ComponentV2
struct AboutPage {
  @Local versionName: string = '';

  aboutToAppear(): void {
    const info = bundleManager.getBundleInfoForSelfSync(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT);
    this.versionName = `${info.versionName} (${info.versionCode})`;
  }

  /** 关于页的自有文案当前只有中英文；在 RTL 界面回退英文时保持英文段落 LTR 并右对齐。 */
  private contentAlign(): TextAlign {
    return currentAppLanguageIsRtl() ? TextAlign.End : TextAlign.Start;
  }

  build() {
    Column() {
      AppTitleBar({
        title: $r('app.string.flowink_about_title'),
        showBack: true,
        onBack: () => {
          this.getUIContext().getRouter().back();
        },
      })

      Scroll() {
        Column() {
          Image($r('app.media.flowink_mark'))
            .width(168)
            .height(168)
            .objectFit(ImageFit.Contain)
            .margin({ top: 22 })
            .accessibilityText($r('app.string.app_name'))

          Row() {
            Column() {
              Text($r('app.string.app_name'))
                .fontSize(22)
                .fontWeight(FontWeight.Bold)
                .fontColor($r('app.color.text_color'))
                .width('100%')
                .textAlign(this.contentAlign())
                .textDirection(TextDirection.LTR)
              Text($r('app.string.flowink_about_description'))
                .fontSize(14)
                .lineHeight(21)
                .fontColor($r('app.color.text_color_lighter'))
                .width('100%')
                .textAlign(this.contentAlign())
                .textDirection(TextDirection.LTR)
                .margin({ top: 6 })
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)

            Column() {
              Text($r('app.string.flowink_about_version_label'))
                .fontSize(12)
                .fontColor($r('app.color.text_color_lighter'))
                .textDirection(TextDirection.LTR)
              Text(this.versionName)
                .fontSize(14)
                .fontColor($r('app.color.text_color'))
                .textDirection(TextDirection.LTR)
                .margin({ top: 2 })
            }
            .alignItems(HorizontalAlign.End)
            .margin({ start: LengthMetrics.vp(16) })
          }
          .width('100%')
          .padding({
            start: LengthMetrics.vp(16),
            end: LengthMetrics.vp(16),
            top: LengthMetrics.vp(14),
            bottom: LengthMetrics.vp(6),
          })

          Text($r('app.string.flowink_about_copyright'))
            .fontSize(12)
            .fontColor($r('app.color.text_color_lighter'))
            .width('100%')
            .textAlign(this.contentAlign())
            .textDirection(TextDirection.LTR)
            .padding({ start: LengthMetrics.vp(16), end: LengthMetrics.vp(16) })

          this.linkRow($r('app.string.flowink_about_changelog_link'), () => {
            this.getUIContext().getRouter().pushUrl({ url: 'pages/ChangelogPage' });
          })

          this.section($r('app.string.flowink_about_section_upstream'))
          this.paragraph($r('app.string.flowink_about_upstream_text'))
          this.paragraph($r('app.string.flowink_about_upstream_license'))
          this.linkRow($r('app.string.flowink_about_upstream_link'), () => {
            this.openUrl(FLOWINK_UPSTREAM_URL);
          })

          this.section($r('app.string.flowink_about_section_third_party'))
          this.paragraph($r('app.string.flowink_about_prettytime'))
          this.paragraph($r('app.string.flowink_about_des'))
          this.linkRow($r('app.string.flowink_about_licenses_link'), () => {
            this.getUIContext().getRouter().pushUrl({ url: 'pages/LicensePage' });
          })

          if (officialProjectLinks().length > 0) {
            this.section($r('app.string.flowink_about_section_project'))
            ForEach(officialProjectLinks(), (link: OfficialLink) => {
              this.linkRow($r('app.string.' + link.labelResource), () => {
                this.openUrl(link.url);
              })
            }, (link: OfficialLink) => link.url)
          }
        }
        .width('100%')
        .padding({ start: LengthMetrics.vp(16), end: LengthMetrics.vp(16), bottom: LengthMetrics.vp(32) })
        .alignItems(HorizontalAlign.Start)
      }
      .layoutWeight(1)
      .width('100%')
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.materialGrey100'))
    .direction(currentLayoutDirection())
  }

  @Builder
  section(title: Resource) {
    Text(title)
      .fontSize(15)
      .fontWeight(FontWeight.Bold)
      .fontColor($r('app.color.text_color'))
      .width('100%')
      .textAlign(this.contentAlign())
      .textDirection(TextDirection.LTR)
      .margin({ top: 22, bottom: 6 })
  }

  @Builder
  paragraph(text: Resource) {
    Text(text)
      .fontSize(14)
      .lineHeight(21)
      .fontColor($r('app.color.text_color'))
      .width('100%')
      .textAlign(this.contentAlign())
      .textDirection(TextDirection.LTR)
      .margin({ top: 4 })
  }

  @Builder
  linkRow(label: Resource, onTap: () => void) {
    Text(label)
      .fontSize(14)
      .fontColor($r('app.color.about_link'))
      .width('100%')
      .textAlign(this.contentAlign())
      .textDirection(TextDirection.LTR)
      .padding({ top: 6, bottom: 6 })
      .onClick(() => {
        onTap();
      })
  }

  private async openUrl(url: string): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    try {
      await context.startAbility({ action: 'ohos.want.action.viewData', uri: url });
    } catch (error) {
      promptAction.showToast({ message: $r('app.string.no_application_can_perform_this_action') });
    }
  }
}
