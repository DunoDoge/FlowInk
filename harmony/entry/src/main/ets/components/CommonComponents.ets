/**
 * 公共界面组件（任务 4.11、13.2）。标题栏、设置行、提示都只从这里出。
 *
 * 本阶段不呈现沉浸光感（任务 13.3、spec `immersive-visuals` 的推迟基线）：
 * 组件全部是普通样式；颜色、字号与尺寸取自安卓版映射（docs/ui-baseline.md）。
 */
import { LengthMetrics } from '@kit.ArkUI';
import { currentAppLanguageIsRtl, currentLayoutDirection, currentTextDirection } from '../common/LanguageRuntime';

/** 标题栏图标区的可用宽度：48vp 触达目标内放 24vp 图标。 */
const TITLE_BAR_ICON_SIZE: number = 24;

@ComponentV2
export struct AppTitleBar {
  @Param title: Resource = $r('app.string.app_name');
  /** 是否显示返回按钮；根页面不显示。 */
  @Param showBack: boolean = false;
  /** 右侧操作按钮的文字；为空表示没有操作。 */
  @Param actionLabel: Resource | null = null;
  @Event onBack: () => void = () => {};
  @Event onAction: () => void = () => {};

  build() {
    Row() {
      if (this.showBack) {
        Column() {
          Image($r('app.media.ic_arrow_back'))
            .width(TITLE_BAR_ICON_SIZE)
            .height(TITLE_BAR_ICON_SIZE)
            .rotate({ angle: currentAppLanguageIsRtl() ? 180 : 0 })
        }
        .width(48)
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          this.onBack();
        })
      }
      Text(this.title)
        .fontSize($r('app.float.toolbar_title_size'))
        .fontWeight(FontWeight.Medium)
        .fontColor(Color.White)
        .layoutWeight(1)
        .textAlign(TextAlign.Start)
        .textDirection(currentTextDirection())
        .margin({ start: LengthMetrics.vp(this.showBack ? 0 : 16) })
      if (this.actionLabel !== null) {
        Text(this.actionLabel)
          .fontSize($r('app.float.text_big'))
          .fontColor(Color.White)
          .padding({ start: LengthMetrics.vp(16), end: LengthMetrics.vp(16) })
          .onClick(() => {
            this.onAction();
          })
      }
    }
    .width('100%')
    .height($r('app.float.toolbar_height'))
    .backgroundColor($r('app.color.colorPrimary'))
    .direction(currentLayoutDirection())
  }
}

/** 设置页与列表页的一行：标题、可选的右侧文字、可选的箭头、可选的点击与长按。 */
@ComponentV2
export struct AppListItem {
  @Param title: Resource = $r('app.string.app_name');
  @Param detail: string = '';
  @Param showChevron: boolean = false;
  @Event onTap: () => void = () => {};
  @Event onLongPress: () => void = () => {};

  build() {
    Row() {
      Text(this.title)
        .fontSize($r('app.float.text_big'))
        .fontColor($r('app.color.text_color'))
        .layoutWeight(1)
        .textAlign(TextAlign.Start)
        .textDirection(currentTextDirection())
      if (this.detail !== '') {
        Text(this.detail)
          .fontSize($r('app.float.text_big_widget'))
          .fontColor($r('app.color.text_color_lighter'))
      }
      if (this.showChevron) {
        Text(currentAppLanguageIsRtl() ? '‹' : '›')
          .fontSize($r('app.float.text_big_widget'))
          .fontColor($r('app.color.text_color_lighter'))
          .margin({ start: LengthMetrics.vp(6) })
      }
    }
    .width('100%')
    .padding({
      start: LengthMetrics.vp(16),
      end: LengthMetrics.vp(16),
      top: LengthMetrics.vp(14),
      bottom: LengthMetrics.vp(14),
    })
    .onClick(() => {
      this.onTap();
    })
    .gesture(LongPressGesture().onAction(() => {
      this.onLongPress();
    }))
  }
}

/** 一行提示文字，用于空状态与说明。 */
@ComponentV2
export struct AppHint {
  @Param text: Resource = $r('app.string.no_items_in_list');

  build() {
    Text(this.text)
      .fontSize($r('app.float.empty_list_text_size'))
      .fontColor($r('app.color.list_note_dates'))
      .width('100%')
      .textAlign(TextAlign.Center)
  }
}
