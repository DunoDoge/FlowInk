import { ChecklistItem } from 'domain';
import { CheckedItemBehavior, moveItem, toggleItem } from 'domain';

/**
 * 清单编辑组件（任务 6.3–6.5）：展示清单项、勾选、编辑文字、删除、拖拽排序、末尾新增行。
 * 勾选后的位置由“已勾选项行为”设置决定（规则在领域层的 `ChecklistOrder`，有主机单测）。
 *
 * 行结构照搬安卓版 `checklistview` 库的 `checklistview_item.xml`：拖拽手柄、复选框、
 * 多行输入框、删除图标。删除图标默认 `invisible`（占位不显示），只有这一行获得焦点时才出现
 * （`CheckListViewItem.onFocusChange`）；勾选后文字加删除线并降到 40% 透明度
 * （`CheckListViewItem.onCheckedChanged`）。复选框占 42vp（安卓 42dp），文字左边缘与安卓一致（82dp）。
 */
const CHECKBOX_WIDTH: number = 42;
const ROW_HEIGHT: number = 42;

@ComponentV2
export struct ChecklistEditor {
  @Param items: ChecklistItem[] = [];
  @Param behavior: number = CheckedItemBehavior.Hold;
  @Event onChanged: (items: ChecklistItem[]) => void = () => {};
  @Local newItemText: string = '';
  @Local draggingIndex: number = -1;
  @Local focusedIndex: number = -1;

  build() {
    List() {
      ForEach(this.items, (item: ChecklistItem, index: number) => {
        ListItem() {
          Row() {
            this.dragHandle(index)
            Row() {
              Checkbox()
                .shape(CheckBoxShape.ROUNDED_SQUARE)
                .select(item.checked)
                .onChange((checked: boolean) => {
                  this.onChanged(toggleItem(this.items, index, this.behavior));
                })
            }
            .width(CHECKBOX_WIDTH)
            .height(ROW_HEIGHT)
            .justifyContent(FlexAlign.Center)
            TextInput({ text: item.text })
              .layoutWeight(1)
              .height(40)
              .fontColor($r('app.color.text_color'))
              .placeholderColor($r('app.color.text_color_lighter'))
              .backgroundColor(Color.Transparent)
              .decoration({ type: item.checked ? TextDecorationType.LineThrough : TextDecorationType.None })
              .opacity(item.checked ? 0.4 : 1)
              .onFocus(() => {
                this.focusedIndex = index;
              })
              .onBlur(() => {
                if (this.focusedIndex === index) {
                  this.focusedIndex = -1;
                }
              })
              .onChange((value: string) => {
                const items = this.items.map((candidate, position) =>
                  position === index ? new ChecklistItem(value, candidate.checked) : candidate);
                this.onChanged(items);
              })
            Image($r('app.media.ic_action_cancel'))
              .width(32)
              .height(32)
              .margin({ top: 7 })
              .opacity(0.7)
              .visibility(this.focusedIndex === index ? Visibility.Visible : Visibility.Hidden)
              .onClick(() => {
                const items = this.items.filter((candidate, position) => position !== index);
                this.onChanged(items);
              })
          }
          .width('100%')
          .height(ROW_HEIGHT)
          .padding({ left: 8, right: 8 })
        }
      }, (item: ChecklistItem, index: number) => `${index}:${item.checked}`)

      ListItem() {
        Row() {
          this.dragHandle(-1)
          Row() {
            Checkbox()
              .shape(CheckBoxShape.ROUNDED_SQUARE)
              .enabled(false)
          }
          .width(CHECKBOX_WIDTH)
          .height(ROW_HEIGHT)
          .justifyContent(FlexAlign.Center)
          TextInput({ text: this.newItemText, placeholder: $r('app.string.checklist_item_hint') })
            .layoutWeight(1)
            .height(40)
            .fontColor($r('app.color.text_color'))
            .placeholderColor($r('app.color.text_color_lighter'))
            .backgroundColor(Color.Transparent)
            .onChange((value: string) => {
              this.newItemText = value;
            })
            .onSubmit(() => {
              this.addNewItem();
            })
        }
        .width('100%')
        .height(ROW_HEIGHT)
        .padding({ left: 8, right: 8 })
      }
    }
    .width('100%')
    // 行高固定、整块由外层 Scroll 滚动（任务 13.4 的 E-2）
    .height(ROW_HEIGHT * (this.items.length + 1))
    .enableScrollInteraction(false)
    .scrollBar(BarState.Off)
    .onItemDrop((event: ItemDragInfo, itemIndex: number, insertIndex: number, isSuccess: boolean) => {
      if (isSuccess && this.draggingIndex >= 0) {
        this.onChanged(moveItem(this.items, this.draggingIndex, insertIndex));
        this.draggingIndex = -1;
      }
    })
  }

  /**
   * 拖拽手柄（checklistview_item.xml 的 `ic_drag_handle`，32vp、顶部留 7vp）。
   * 拖拽手势挂在手柄上：挂在整行上会吞掉复选框与输入框的点击。
   */
  @Builder
  dragHandle(index: number) {
    Image($r('app.media.ic_drag_handle'))
      .width(32)
      .height(32)
      .margin({ top: 7 })
      .draggable(index >= 0)
      .onDragStart(() => {
        this.draggingIndex = index;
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
