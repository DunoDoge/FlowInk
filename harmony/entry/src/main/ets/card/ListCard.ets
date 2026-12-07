/**
 * 列表卡片（任务 11.2）：按实例配置显示若干条笔记；条目文字由表单数据传入。
 * 配置由 FormExtensionAbility 按卡片实例读取（widget_config 表），这里只负责渲染。
 */
let storage: LocalStorage = new LocalStorage();

@Entry(storage)
@Component
struct ListCard {
  @LocalStorageProp('title') title: string = 'FlowInk';
  @LocalStorageProp('items') items: string = '';

  build() {
    Column() {
      Text(this.title)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .width('100%')
        .margin({ bottom: 4 })
      ForEach(this.items.split('\n'), (line: string, index: number) => {
        Text(line)
          .fontSize(12)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
          .margin({ top: 2 })
      }, (line: string, index: number) => `${index}`)
    }
    .width('100%')
    .height('100%')
    .padding(12)
    .alignItems(HorizontalAlign.Start)
  }
}
