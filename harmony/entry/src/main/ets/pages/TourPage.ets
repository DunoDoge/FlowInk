import { common } from '@kit.AbilityKit';
import { initializePreferences, setBooleanSetting } from 'data';
import { SETTING_TOUR_COMPLETE } from 'data';
import { TOUR_CONTENT, TourPage } from '../model/Onboarding';

/**
 * 首次启动的引导（任务 4.6）：六页，最后一页点“开始使用”后记住已经看过。
 * 从设置页“重新查看”进入时是同一页，看完不会重复标记。
 */
@Entry
@ComponentV2
struct TourView {
  @Local index: number = 0;

  build() {
    Column() {
      Swiper() {
        ForEach(TOUR_CONTENT, (page: TourPage) => {
          Column() {
            Text($r('app.string.' + page.titleResource))
              .fontSize(24)
              .fontWeight(FontWeight.Medium)
              .width('100%')
              .margin({ bottom: 16 })
            Text($r('app.string.' + page.detailResource))
              .fontSize(16)
              .fontColor($r('sys.color.ohos_id_color_secondary'))
              .width('100%')
          }
          .width('100%')
          .padding({ left: 32, right: 32 })
          .justifyContent(FlexAlign.Center)
        }, (page: TourPage) => page.titleResource)
      }
      .index(this.index)
      .onChange((index: number) => {
        this.index = index;
      })
      .layoutWeight(1)
      .indicator(true)

      Row() {
        Blank()
        if (this.index < TOUR_CONTENT.length - 1) {
          Button($r('app.string.proceed'))
            .onClick(() => {
              this.index = this.index + 1;
            })
        } else {
          Button($r('app.string.done'))
            .onClick(() => {
              this.finish();
            })
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16, bottom: 32 })
    }
    .width('100%')
    .height('100%')
  }

  private async finish(): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    await initializePreferences(context);
    await setBooleanSetting(SETTING_TOUR_COMPLETE, true);
    this.getUIContext().getRouter().back();
  }
}
