import { ChecklistItem } from 'domain';
import { CheckedItemBehavior, moveItem, toggleItem } from 'domain';

/**
 * 清单编辑组件（任务 6.3–6.5）：展示清单项、勾选、编辑文字、删除、拖拽排序、末尾新增行。
 * 勾选后的位置由“已勾选项行为”设置决定（规则在领域层的 `ChecklistOrder`，有主机单测）。
 */
@ComponentV2
export struct ChecklistEditor {
  @Param items: ChecklistItem[] = [];
  @Param behavior: number = CheckedItemBehavior.Hold;
  @Event onChanged: (items: ChecklistItem[]) => void = () => {};
  @Local newItemText: string = '';
  @Local draggingIndex: number = -1;

  build() {
    List() {
      ForEach(this.items, (item: ChecklistItem, index: number) => {
        ListItem() {
          Row() {
            Checkbox()
              .select(item.checked)
              .onChange((checked: boolean) => {
                this.onChanged(toggleItem(this.items, index, this.behavior));
              })
            TextInput({ text: item.text })
              .layoutWeight(1)
              .height(40)
              .backgroundColor(Color.Transparent)
              .decoration({ type: item.checked ? TextDecorationType.LineThrough : TextDecorationType.None })
              .onChange((value: string) => {
                const items = this.items.map((candidate, position) =>
                  position === index ? new ChecklistItem(value, candidate.checked) : candidate);
                this.onChanged(items);
              })
            Button('×')
              .buttonStyle(ButtonStyleMode.TEXTUAL)
              .onClick(() => {
                const items = this.items.filter((candidate, position) => position !== index);
                this.onChanged(items);
              })
          }
          .width('100%')
          .padding({ left: 8, right: 8 })
        }
        .draggable(true)
        .onDragStart(() => {
          this.draggingIndex = index;
        })
      }, (item: ChecklistItem, index: number) => `${index}`)

      ListItem() {
        Row() {
          Text('+')
            .fontSize(18)
            .width(32)
            .textAlign(TextAlign.Center)
            .fontColor($r('sys.color.ohos_id_color_secondary'))
          TextInput({ text: this.newItemText, placeholder: $r('app.string.checklist_item_hint') })
            .layoutWeight(1)
            .height(40)
            .backgroundColor(Color.Transparent)
            .onChange((value: string) => {
              this.newItemText = value;
            })
            .onSubmit(() => {
              this.addNewItem();
            })
        }
        .width('100%')
        .padding({ left: 8, right: 8 })
      }
    }
    .layoutWeight(1)
    .width('100%')
    .onItemDrop((event: ItemDragInfo, itemIndex: number, insertIndex: number, isSuccess: boolean) => {
      if (isSuccess && this.draggingIndex >= 0) {
        this.onChanged(moveItem(this.items, this.draggingIndex, insertIndex));
        this.draggingIndex = -1;
      }
    })
  }

  private addNewItem(): void {
    const text = this.newItemText.trim();
    if (text === '') {
      return;
    }
    const items: ChecklistItem[] = [];
    for (const item of this.items) {
      items.push(new ChecklistItem(item.text, item.checked));
    }
    items.push(new ChecklistItem(text, false));
    this.newItemText = '';
    this.onChanged(items);
  }
}
