/**
 * 公共界面组件（任务 4.11）。标题栏、设置行、提示都只从这里出，
 * 日后启用沉浸光感时只改这一处（设计 D11 的单一入口）。
 */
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
        Button($r('app.string.common_back'))
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .onClick(() => {
            this.onBack();
          })
      }
      Text(this.title)
        .fontSize(22)
        .fontWeight(FontWeight.Medium)
        .layoutWeight(1)
        .margin({ left: 8 })
      if (this.actionLabel !== null) {
        Button(this.actionLabel)
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .onClick(() => {
            this.onAction();
          })
      }
    }
    .width('100%')
    .height(56)
    .padding({ left: 8, right: 8 })
  }
}

/** 设置页与列表页的一行：标题、可选的右侧文字、可选的箭头、可选的点击。 */
@ComponentV2
export struct AppListItem {
  @Param title: Resource = $r('app.string.app_name');
  @Param detail: string = '';
  @Param showChevron: boolean = false;
  @Event onTap: () => void = () => {};

  build() {
    Row() {
      Text(this.title)
        .fontSize(16)
        .layoutWeight(1)
      if (this.detail !== '') {
        Text(this.detail)
          .fontSize(14)
          .fontColor($r('sys.color.ohos_id_color_secondary'))
      }
      if (this.showChevron) {
        Text('›')
          .fontSize(18)
          .fontColor($r('sys.color.ohos_id_color_secondary'))
          .margin({ left: 6 })
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 14, bottom: 14 })
    .onClick(() => {
      this.onTap();
    })
  }
}

/** 一行提示文字，用于空状态与说明。 */
@ComponentV2
export struct AppHint {
  @Param text: Resource = $r('app.string.no_items_in_list');

  build() {
    Text(this.text)
      .fontSize(16)
      .fontColor($r('sys.color.ohos_id_color_secondary'))
      .width('100%')
      .textAlign(TextAlign.Center)
  }
}
