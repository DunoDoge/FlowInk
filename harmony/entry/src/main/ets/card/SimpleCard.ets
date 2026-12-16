import { WidgetNoteRow, WidgetToolbar } from './CardViews';

/**
 * 简单卡片（任务 11.1、13.4）：顶部工具条（列表、新建、拍照），下面显示最近修改的一条笔记。
 * 笔记行的信息与安卓 note_layout_widget.xml 一致。
 */
let storage: LocalStorage = new LocalStorage();

@Entry(storage)
@Component
struct SimpleCard {
  @LocalStorageProp('title') title: string = '';
  @LocalStorageProp('content') content: string = '';
  @LocalStorageProp('date') date: string = '';
  @LocalStorageProp('color') color: string = '';
  @LocalStorageProp('image') image: string = '';
  @LocalStorageProp('noteId') noteId: string = '';
  @LocalStorageProp('hasNote') hasNote: string = '0';

  build() {
    Column() {
      WidgetToolbar()
      if (this.hasNote === '1') {
        WidgetNoteRow({
          title: this.title,
          content: this.content,
          date: this.date,
          color: this.color,
          image: this.image,
          noteId: this.noteId,
        })
      } else {
        Text($r('app.string.app_name'))
          .fontSize(14)
          .fontColor('#AA000000')
          .width('100%')
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
      }
    }
    .width('100%')
    .height('100%')
    .alignItems(HorizontalAlign.Start)
    .backgroundColor('#FFFFFFFF')
  }
}
