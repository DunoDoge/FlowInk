/**
 * 工程骨架的起始页：只显示应用名，用来验证工程能在设备上启动。
 * 笔记列表在任务组 4、5 中实现，届时替换本页。
 */
@Entry
@ComponentV2
struct Index {
  build() {
    Column() {
      Text($r('app.string.app_name'))
        .fontSize($r('sys.float.Title_L'))
        .fontWeight(FontWeight.Medium)
    }
    .justifyContent(FlexAlign.Center)
    .width('100%')
    .height('100%')
  }
}
