import { common } from '@kit.AbilityKit';
import { LengthMetrics, window } from '@kit.ArkUI';
import { initializePreferences, setBooleanSetting } from 'data';
import { SETTING_TOUR_COMPLETE } from 'data';
import { TOUR_CONTENT, TourPage } from '../model/Onboarding';

/**
 * 首次启动的引导（任务 4.6）：六页，最后一页点对勾后记住已经看过。
 * 视觉按安卓 IntroActivity 实现（任务 13.4）：每页一种背景色、顶部 28sp 细体白字标题、
 * 居中插图、底部说明文字与圆点指示器，右下角是圆形箭头（末页为对勾）。
 * 从设置页“重新查看”进入时是同一页，看完不会重复标记。
 */
@Entry
@ComponentV2
struct TourView {
  @Local index: number = 0;
  private backgrounds: ResourceColor[] = [
    '#FF222222', '#FFF44336', '#FF8BC34A', '#FF2196F3', '#FF9C27B0', '#FF222222',
  ];
  private images: Resource[] = [
    $r('app.media.tour_logo'), $r('app.media.tour_slide2'), $r('app.media.tour_slide3'),
    $r('app.media.tour_slide4'), $r('app.media.tour_slide5'), $r('app.media.tour_community'),
  ];

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {      Swiper() {
        ForEach(TOUR_CONTENT, (page: TourPage, position: number) => {
          Column() {
            Text($r('app.string.' + page.titleResource))
              .fontSize(28)
              .fontWeight(FontWeight.Lighter)
              .fontColor(Color.White)
              .textAlign(TextAlign.Center)
              .width('100%')
              .padding({ left: 32, right: 32 })
              .margin({ top: 36 })
            Column() {
              Image(this.images[position])
                .width(240)
                .height(240)
                .objectFit(ImageFit.Contain)
            }
            .layoutWeight(1)
            .width('100%')
            .justifyContent(FlexAlign.Center)
            Text($r('app.string.' + page.detailResource))
              .fontSize(16)
              .fontColor(Color.White)
              .textAlign(TextAlign.Center)
              .width('100%')
              .padding({ left: 64, right: 64 })
              .margin({ bottom: 56 })
          }
          .width('100%')
          .height('100%')
          .backgroundColor(this.backgrounds[position % this.backgrounds.length])
        }, (page: TourPage) => page.titleResource)
      }
      .index(this.index)
      .onChange((index: number) => {
        this.index = index;
      })
      .indicator(new DotIndicator()
        .bottom(26)
        .color('#66FFFFFF')
        .selectedColor(Color.White)
        .itemWidth(8)
        .itemHeight(8)
        .selectedItemWidth(8)
        .selectedItemHeight(8)
        .space(LengthMetrics.vp(6)))
      .layoutWeight(1)
      .width('100%')
      .height('100%')

      Stack() {
        Text(this.index < TOUR_CONTENT.length - 1 ? '→' : '✓')
          .fontSize(24)
          .fontColor(Color.White)
      }
      .width(48)
      .height(48)
      .borderRadius(24)
      .backgroundColor('#FF1A1A1A')
      .margin({ right: 24, bottom: 20 })
      .onClick(() => {
        if (this.index < TOUR_CONTENT.length - 1) {
          this.index = this.index + 1;
        } else {
          this.finish();
        }
      })
    }
    .width('100%')
    .height('100%')
  }

  aboutToAppear(): void {
    this.setTourWindow(true);
  }

  aboutToDisappear(): void {
    this.setTourWindow(false);
  }

  /** 安卓引导是全屏且隐藏状态栏；进入时开启，离开时恢复成普通页面。 */
  private async setTourWindow(fullscreen: boolean): Promise<void> {
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const win = await window.getLastWindow(context);
      await win.setWindowLayoutFullScreen(fullscreen);
      await win.setSpecificSystemBarEnabled('status', !fullscreen);
      if (fullscreen) {
        win.setWindowSystemBarProperties({
          navigationBarColor: '#00000000',
          navigationBarContentColor: '#FFFFFFFF',
        });
      } else {
        const argb = context.resourceManager.getColorSync($r('app.color.colorPrimaryDark').id);
        const color = `#${argb.toString(16).padStart(8, '0').toUpperCase()}`;
        win.setWindowSystemBarProperties({
          statusBarColor: color,
          statusBarContentColor: '#FFFFFFFF',
          navigationBarColor: color,
          navigationBarContentColor: '#FFFFFFFF',
        });
      }
    } catch (error) {
      // 窗口属性不可用时保持默认外观，不影响导览本身
    }
  }

  private async finish(): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    await initializePreferences(context);
    await setBooleanSetting(SETTING_TOUR_COMPLETE, true);
    this.getUIContext().getRouter().back();
  }
}
