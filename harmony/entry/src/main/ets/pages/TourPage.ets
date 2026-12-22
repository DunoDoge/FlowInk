import { common } from '@kit.AbilityKit';
import { LengthMetrics, window } from '@kit.ArkUI';
import { currentLayoutDirection } from '../common/LanguageRuntime';
import { initializePreferences, setBooleanSetting } from 'data';
import { SETTING_TOUR_COMPLETE } from 'data';
import { TOUR_CONTENT, TourPage } from '../model/Onboarding';

const PAPER = '#FFF9EE';
const PAPER_DEEP = '#F7F2E7';
const INK = '#16294A';
const MUTED_INK = '#53627A';

/**
 * 首次启动与帮助中重看的流墨导览：五页原生介绍页，不做遮罩式界面教学。
 * 目标是帮助新用户建立功能地图；末页可以开始一条空白文本笔记，也可以直接回到主界面。
 */
@Entry
@ComponentV2
struct TourView {
  @Local index: number = 0;

  build() {
    Column() {
      Row() {
        if (this.index < TOUR_CONTENT.length - 1) {
          Button($r('app.string.flowink_tour_skip'))
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .fontColor(INK)
            .onClick(() => {
              this.leaveWithoutNote();
            })
        } else {
          Blank()
        }
        Blank()
        Text(`${this.index + 1} / ${TOUR_CONTENT.length}`)
          .fontSize(14)
          .fontColor(MUTED_INK)
          .textDirection(TextDirection.LTR)
      }
      .width('100%')
      .height(56)
      .padding({ start: LengthMetrics.vp(20), end: LengthMetrics.vp(24) })

      Swiper() {
        ForEach(TOUR_CONTENT, (page: TourPage) => {
          Column() {
            Image($r('app.media.' + page.imageResource))
              .width(248)
              .height(248)
              .objectFit(ImageFit.Contain)
              .accessibilityText($r('app.string.' + page.titleResource))
              .margin({ top: 24 })
            Text($r('app.string.' + page.titleResource))
              .fontSize(28)
              .fontWeight(FontWeight.Bold)
              .fontColor(INK)
              .textAlign(TextAlign.Center)
              .width('100%')
              .padding({ start: LengthMetrics.vp(30), end: LengthMetrics.vp(30) })
              .margin({ top: 26 })
            Text($r('app.string.' + page.detailResource))
              .fontSize(16)
              .lineHeight(25)
              .fontColor(MUTED_INK)
              .textAlign(TextAlign.Center)
              .width('100%')
              .padding({ start: LengthMetrics.vp(42), end: LengthMetrics.vp(42) })
              .margin({ top: 14 })
          }
          .width('100%')
          .height('100%')
          .justifyContent(FlexAlign.Start)
        }, (page: TourPage) => page.titleResource)
      }
      .index(this.index)
      .indicator(false)
      .loop(false)
      .onChange((index: number) => {
        this.index = index;
      })
      .layoutWeight(1)
      .width('100%')

      Column() {
        if (this.index < TOUR_CONTENT.length - 1) {
          Row() {
            if (this.index > 0) {
              Button($r('app.string.flowink_tour_back'))
                .buttonStyle(ButtonStyleMode.TEXTUAL)
                .fontColor(INK)
                .onClick(() => {
                  this.index = this.index - 1;
                })
            }
            Blank()
            Button($r('app.string.flowink_tour_next'))
              .height(48)
              .backgroundColor(INK)
              .fontColor(PAPER)
              .borderRadius(24)
              .padding({ start: LengthMetrics.vp(28), end: LengthMetrics.vp(28) })
              .onClick(() => {
                this.index = this.index + 1;
              })
          }
          .width('100%')
        } else {
          Column() {
            Button($r('app.string.flowink_tour_start_note'))
              .width('100%')
              .height(50)
              .backgroundColor(INK)
              .fontColor(PAPER)
              .borderRadius(25)
              .onClick(() => {
                this.startFirstNote();
              })
            Button($r('app.string.flowink_tour_later'))
              .buttonStyle(ButtonStyleMode.TEXTUAL)
              .fontColor(MUTED_INK)
              .margin({ top: 4 })
              .onClick(() => {
                this.leaveWithoutNote();
              })
          }
          .width('100%')
        }
      }
      .width('100%')
      .padding({
        start: LengthMetrics.vp(24),
        end: LengthMetrics.vp(24),
        bottom: LengthMetrics.vp(24),
        top: LengthMetrics.vp(8),
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(PAPER_DEEP)
    .direction(currentLayoutDirection())
  }

  aboutToAppear(): void {
    this.index = 0;
    this.setTourWindow(true);
  }

  aboutToDisappear(): void {
    this.setTourWindow(false);
  }

  /** 与系统全屏设置配合：引导期间隐藏状态栏，离开时恢复普通窗口。 */
  private async setTourWindow(fullscreen: boolean): Promise<void> {
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const win = await window.getLastWindow(context);
      await win.setWindowLayoutFullScreen(fullscreen);
      await win.setSpecificSystemBarEnabled('status', !fullscreen);
      if (fullscreen) {
        win.setWindowSystemBarProperties({
          navigationBarColor: '#00000000',
          navigationBarContentColor: '#FF16294A',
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

  private async markTourComplete(): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    await initializePreferences(context);
    await setBooleanSetting(SETTING_TOUR_COMPLETE, true);
  }

  private async leaveWithoutNote(): Promise<void> {
    await this.markTourComplete();
    this.getUIContext().getRouter().back();
  }

  private async startFirstNote(): Promise<void> {
    await this.markTourComplete();
    this.getUIContext().getRouter().replaceUrl({ url: 'pages/EditPage' });
  }
}
