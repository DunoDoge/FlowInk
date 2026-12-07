import { CardNote } from '../model/CardRules';

/**
 * 简单卡片（任务 11.1）：显示最近修改的一条笔记；点击打开编辑页。
 * 小尺寸时只显示标题，正文按两行截断。
 */
let storage: LocalStorage = new LocalStorage();

@Entry(storage)
@Component
struct SimpleCard {
  @LocalStorageProp('title') title: string = '';
  @LocalStorageProp('content') content: string = '';
  @LocalStorageProp('noteId') noteId: string = '';

  build() {
    Column() {
      Text(this.title === '' ? 'FlowInk' : this.title)
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
      Text(this.content)
        .fontSize(12)
        .fontColor($r('sys.color.ohos_id_color_secondary'))
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
        .margin({ top: 4 })
    }
    .width('100%')
    .height('100%')
    .padding(12)
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Start)
  }
}
