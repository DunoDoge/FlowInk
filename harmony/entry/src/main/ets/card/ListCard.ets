import { WidgetNoteRow, WidgetToolbar } from './CardViews';

/**
 * 列表卡片（任务 11.2、13.4）：顶部工具条加多条笔记。
 * 条目行格式来自 `common/CardData.ets`：字段用 `\u001F` 分隔，行用 `\u001E` 分隔。
 */
let storage: LocalStorage = new LocalStorage();

const FIELD: string = '\u001F';
const ROW: string = '\u001E';

@Entry(storage)
@Component
struct ListCard {
  @LocalStorageProp('items') items: string = '';

  private rows(): string[][] {
    if (this.items === '') {
      return [];
    }
    return this.items.split(ROW).map((line: string) => line.split(FIELD));
  }

  build() {
    Column() {
      WidgetToolbar()
      List() {
        ForEach(this.rows(), (row: string[], index: number) => {
          ListItem() {
            WidgetNoteRow({
              noteId: row[0],
              title: row[1],
              content: row[2],
              date: row[3],
              color: row[4],
              image: row[5],
            })
          }
        }, (row: string[], index: number) => `${index}:${row[0]}:${row[3]}`)
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .alignItems(HorizontalAlign.Start)
    .backgroundColor('#FFFFFFFF')
  }
}
