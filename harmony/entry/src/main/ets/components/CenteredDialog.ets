/**
 * 居中弹层（任务 13.4 的 A-9）：安卓 MaterialDialog 的形态——全屏遮罩加居中白卡，
 * 没有标题栏与关闭按钮，点遮罩关闭。内容由调用方通过尾随 Builder 给出。
 *
 * 卡片宽度默认 80%；`cardHeight` 为空时按内容高度（超过 `maxCardHeight` 时内容自行滚动），
 * 给定高度时用于整块固定尺寸的弹层（密码页、统计页这类）。
 */
@ComponentV2
export struct CenteredDialog {
  @Param cardWidth: string = '80%';
  @Param cardHeight: string = '';
  @Param maxCardHeight: string = '80%';
  @Event onDismiss: () => void = () => {};
  @BuilderParam content: () => void;

  build() {
    Stack() {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor($r('app.color.dialog_scrim'))
        .onClick(() => {
          this.onDismiss();
        })
      if (this.cardHeight === '') {
        Column() {
          Scroll() {
            Column() {
              this.content()
            }
            .width('100%')
          }
          .scrollBar(BarState.Off)
          .align(Alignment.Top)
          .width('100%')
        }
        .width(this.cardWidth)
        .constraintSize({ maxHeight: this.maxCardHeight })
        .borderRadius(2)
        .backgroundColor($r('app.color.dialog_background'))
        .clip(true)
        .onClick(() => {
        })
      } else {
        Column() {
          this.content()
        }
        .width(this.cardWidth)
        .height(this.cardHeight)
        .borderRadius(2)
        .backgroundColor($r('app.color.dialog_background'))
        .clip(true)
        .onClick(() => {
        })
      }
    }
    .width('100%')
    .height('100%')
  }
}
