import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
import { LengthMetrics } from '@kit.ArkUI';
import { currentLayoutDirection } from '../common/LanguageRuntime';
import { AppTitleBar } from '../components/CommonComponents';

/**
 * 离线可读的许可与来源页。标题与引导语本地化，GPL 全文和第三方来源说明保持原文。
 */
@Entry
@ComponentV2
struct LicensePage {
  @Local licenseText: string = '';
  @Local noticeText: string = '';
  @Local loadFailed: boolean = false;

  aboutToAppear(): void {
    this.loadTexts();
  }

  private decode(bytes: Uint8Array): string {
    const decoder = util.TextDecoder.create('utf-8', { ignoreBOM: true });
    return decoder.decodeToString(bytes);
  }

  private async loadTexts(): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    try {
      const license = await context.resourceManager.getRawFileContent('LICENSE.txt');
      this.licenseText = this.decode(license);
    } catch (error) {
      this.loadFailed = true;
    }
    try {
      const notice = await context.resourceManager.getRawFileContent('NOTICE.txt');
      this.noticeText = this.decode(notice);
    } catch (error) {
      this.loadFailed = true;
    }
  }

  build() {
    Column() {
      AppTitleBar({
        title: $r('app.string.flowink_license_title'),
        showBack: true,
        onBack: () => {
          this.getUIContext().getRouter().back();
        },
      })

      Scroll() {
        Column() {
          Text($r('app.string.flowink_license_intro'))
            .fontSize(14)
            .lineHeight(22)
            .fontColor($r('app.color.text_color'))
            .width('100%')
            .margin({ top: 16 })

          if (this.loadFailed) {
            Text($r('app.string.flowink_license_load_failed'))
              .fontSize(14)
              .fontColor($r('app.color.colorAccent'))
              .width('100%')
              .margin({ top: 12 })
          }

          this.section($r('app.string.flowink_license_gpl_heading'))
          Text(this.licenseText)
            .fontSize(12)
            .lineHeight(19)
            .fontColor($r('app.color.text_color'))
            .width('100%')
            .copyOption(CopyOptions.LocalDevice)

          this.section($r('app.string.flowink_license_notice_heading'))
          Text(this.noticeText)
            .fontSize(13)
            .lineHeight(21)
            .fontColor($r('app.color.text_color'))
            .width('100%')
            .copyOption(CopyOptions.LocalDevice)
        }
        .width('100%')
        .padding({ start: LengthMetrics.vp(16), end: LengthMetrics.vp(16), bottom: LengthMetrics.vp(32) })
        .alignItems(HorizontalAlign.Start)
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

  @Builder
  section(title: Resource) {
    Text(title)
      .fontSize(15)
      .fontWeight(FontWeight.Bold)
      .fontColor($r('app.color.text_color'))
      .width('100%')
      .margin({ top: 22, bottom: 8 })
  }
}
