import { common } from '@kit.AbilityKit';
import { promptAction } from '@kit.ArkUI';
import { AppListItem, AppTitleBar } from '../components/CommonComponents';
import {
  categories,
  deleteCategory,
  initializeDatabase,
  saveCategory,
} from 'data';
import { Category, parseCategoryColor } from 'domain';

/**
 * 分类管理页（任务 6.8）：列出全部分类与各自的笔记数量，新增、改名、改颜色、删除。
 * 删除分类后，原来归在它名下的笔记变为未分类（数据层的 deleteCategory 负责）。
 */
@Entry
@ComponentV2
struct CategoryPage {
  @Local categoryList: Category[] = [];
  @Local editing: boolean = false;
  @Local editingId: number = 0;
  @Local nameText: string = '';
  @Local colorText: string = '';
  private context: common.UIAbilityContext | null = null;

  aboutToAppear(): void {
    this.load();
  }

  private async load(): Promise<void> {
    this.context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    await initializeDatabase(this.context);
    this.categoryList = await categories();
  }

  build() {
    Column() {
      AppTitleBar({
        title: $r('app.string.categories'),
        showBack: true,
        actionLabel: $r('app.string.add_category'),
        onBack: () => {
          this.getUIContext().getRouter().back();
        },
        onAction: () => {
          this.startAdd();
        },
      })

      if (this.editing) {
        this.editPanel()
      }

      List() {
        ForEach(this.categoryList, (category: Category) => {
          ListItem() {
            AppListItem({
              title: $r('app.string.category'),
              detail: `${category.name} (${category.count})`,
              showChevron: true,
              onTap: () => {
                this.startEdit(category);
              },
            })
          }
        }, (category: Category) => String(category.id))
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  editPanel() {
    Column() {
      TextInput({ text: this.nameText, placeholder: $r('app.string.category') })
        .height(40)
        .onChange((value: string) => {
          this.nameText = value;
        })
      TextInput({ text: this.colorText, placeholder: '#RRGGBB 或带符号整数' })
        .height(40)
        .margin({ top: 8 })
        .onChange((value: string) => {
          this.colorText = value;
        })
      Row() {
        if (this.editingId !== 0) {
          Button($r('app.string.delete_this_category'))
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .fontColor($r('sys.color.ohos_id_color_warning'))
            .onClick(() => {
              this.remove();
            })
        }
        Blank()
        Button($r('app.string.cancel'))
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .onClick(() => {
            this.editing = false;
          })
        Button($r('app.string.ok'))
          .onClick(() => {
            this.save();
          })
      }
      .width('100%')
      .margin({ top: 8 })
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('sys.color.ohos_id_color_sub_background'))
  }

  private startAdd(): void {
    this.editing = true;
    this.editingId = 0;
    this.nameText = '';
    this.colorText = '#000000';
  }

  private startEdit(category: Category): void {
    this.editing = true;
    this.editingId = category.id ?? 0;
    this.nameText = category.name;
    this.colorText = category.color;
  }

  private async save(): Promise<void> {
    const name = this.nameText.trim();
    if (name === '') {
      promptAction.showToast({ message: $r('app.string.category_missing_title') });
      return;
    }
    const argb = parseCategoryColor(this.colorText);
    const category = new Category();
    if (this.editingId === 0) {
      let id = Date.now();
      while (this.categoryList.some((candidate: Category) => candidate.id === id)) {
        id++;
      }
      category.id = id;
    } else {
      category.id = this.editingId;
    }
    category.name = name;
    category.color = argb === null ? '-16777216' : String(argb);
    category.description = '';
    await saveCategory(category);
    this.editing = false;
    await this.load();
  }

  private async remove(): Promise<void> {
    if (this.editingId !== 0) {
      await deleteCategory(this.editingId);
    }
    this.editing = false;
    await this.load();
  }
}
