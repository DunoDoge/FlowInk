import { common } from '@kit.AbilityKit';
import { AppListItem, AppTitleBar } from '../components/CommonComponents';
import {
  categories,
  deleteCategory,
  initializeDatabase,
  saveCategory,
} from 'data';
import { Category, CategoryNameProblem, categoryNameProblem, parseCategoryColor } from 'domain';
import { publishCreatedCategory } from '../model/CategoryPicker';

/** 安卓 arrays.xml 的 material_colors（19 色），弹层与颜色选择器共用。 */
const PALETTE: number[] = [
  0xFFF44336, 0xFFE91E63, 0xFF9C27B0, 0xFF673AB7, 0xFF3F51B5,
  0xFF2196F3, 0xFF03A9F4, 0xFF00BCD4, 0xFF009688, 0xFF4CAF50,
  0xFF8BC34A, 0xFFCDDC39, 0xFFFFEB3B, 0xFFFFC107, 0xFFFF9800,
  0xFFFF5722, 0xFF795548, 0xFF9E9E9E, 0xFF607D8B,
];

/**
 * 分类管理页（任务 6.8）：列出全部分类与各自的笔记数量，新增、改名、改颜色、删除。
 * 编辑界面按安卓 CategoryActivity（Dialog 主题）实现：宽 60% 的居中白卡，名称居中输入、
 * 60vp 色圆打开 19 色选择器，删除前有确认弹层（任务 13.4）。
 */
@Entry
@ComponentV2
struct CategoryPage {
  @Local categoryList: Category[] = [];
  @Local editing: boolean = false;
  @Local editingId: number = 0;
  @Local nameText: string = '';
  @Local colorValue: number = PALETTE[0];
  @Local nameProblem: CategoryNameProblem = CategoryNameProblem.None;
  @Local paletteVisible: boolean = false;
  @Local customMode: boolean = false;
  @Local red: number = 244;
  @Local green: number = 67;
  @Local blue: number = 54;
  @Local confirmingDelete: boolean = false;
  /** 从笔记页的「新增类别」进来：只显示新建卡片，保存后返回上一页。 */
  @Local createOnly: boolean = false;
  /** 打开颜色面板前的颜色，取消时回滚。 */
  private paletteOriginal: number = 0;
  private context: common.UIAbilityContext | null = null;
  /** 保存进行中：避免确定按钮被连点时重复写库与重复返回。 */
  private saving: boolean = false;

  aboutToAppear(): void {
    const params = this.getUIContext().getRouter().getParams() as CategoryParams;
    this.createOnly = params !== undefined && params !== null && params.createOnly === true;
    this.load();
  }

  private async load(): Promise<void> {
    this.context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    await initializeDatabase(this.context);
    this.categoryList = await categories();
    if (this.createOnly) {
      this.startAdd();
    }
  }

  build() {
    Stack() {
      if (!this.createOnly) {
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

          List() {
            ForEach(this.categoryList, (category: Category) => {
              ListItem() {
                AppListItem({
                  title: $r('app.string.category'),
                  detail: `${category.name} (${category.count})`,
                  showChevron: true,
                  onTap: () => {
                    // 与安卓一致：点分类看该分类的笔记，长按编辑（任务 13.4 的 L-11 入口）
                    AppStorage.setOrCreate<number>('flowink.pendingCategory', category.id ?? 0);
                    this.getUIContext().getRouter().back();
                  },
                  onLongPress: () => {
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

      if (this.editing) {
        this.scrim(() => {
          this.dismissEditor();
        })
        this.editDialog()
      }

      if (this.paletteVisible) {
        this.scrim(() => {
          this.closePalette(true);
        })
        this.paletteDialog()
      }

      if (this.confirmingDelete) {
        this.scrim(() => {
          this.confirmingDelete = false;
        })
        this.deleteDialog()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.materialGrey100'))
  }

  @Builder
  scrim(onDismiss: () => void) {
    Column()
      .width('100%')
      .height('100%')
      .backgroundColor($r('app.color.dialog_scrim'))
      .onClick(() => {
        onDismiss();
      })
  }

  @Builder
  editDialog() {
    Column() {
      Text($r('app.string.title_activity_category'))
        .fontSize(20)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_color'))
        .width('100%')
        .textAlign(TextAlign.Start)

      TextInput({ text: this.nameText, placeholder: $r('app.string.category_title') })
        .type(InputType.Normal)
        .textAlign(TextAlign.Center)
        .fontSize(16)
        .fontColor($r('app.color.text_color'))
        .placeholderColor($r('app.color.text_color_lighter'))
        .backgroundColor(Color.Transparent)
        .padding({ left: 0, right: 0 })
        .height(40)
        .width('100%')
        .margin({ top: 16 })
        .onChange((value: string) => {
          this.nameText = value;
          this.nameProblem = CategoryNameProblem.None;
        })

      Divider()
        .strokeWidth(1)
        .color($r('app.color.text_color_lighter'))
        .opacity(0.5)

      if (this.nameProblem !== CategoryNameProblem.None) {
        Text(this.nameProblem === CategoryNameProblem.Duplicate
          ? $r('app.string.category_name_exists')
          : $r('app.string.category_missing_title'))
          .fontSize(12)
          .fontColor($r('app.color.warning'))
          .width('100%')
          .textAlign(TextAlign.Center)
          .margin({ top: 4 })
      }

      Column()
        .width(60)
        .height(60)
        .borderRadius(30)
        .backgroundColor(this.colorValue)
        .margin({ top: 20 })
        .onClick(() => {
          this.syncRgb();
          this.customMode = false;
          this.openPalette();
        })

      Row() {
        Blank()
        if (this.editingId !== 0) {
          Button($r('app.string.delete'))
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .fontColor($r('app.color.colorAccent'))
            .onClick(() => {
              this.confirmingDelete = true;
            })
        }
        Button($r('app.string.ok'))
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .fontColor($r('app.color.colorPrimary'))
          .onClick(() => {
            this.save();
          })
      }
      .width('100%')
      .margin({ top: 8 })
    }
    .width('60%')
    .padding({ left: 24, right: 24, top: 20, bottom: 8 })
    .borderRadius(2)
    .backgroundColor($r('app.color.dialog_background'))
    .border({ width: { bottom: 2 }, color: { bottom: $r('app.color.note_divider') } })
    .onClick(() => {
    })
  }

  @Builder
  paletteDialog() {
    Column() {
      Text($r('app.string.category_color'))
        .fontSize(20)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_color'))
        .width('100%')

      Grid() {
        ForEach(PALETTE, (color: number) => {
          GridItem() {
            Stack() {
              Column()
                .width(40)
                .height(40)
                .borderRadius(20)
                .backgroundColor(color)
              if ((color >>> 0) === (this.colorValue >>> 0)) {
                Column()
                  .width(22)
                  .height(22)
                  .borderRadius(11)
                  .border({ width: 2, color: Color.White })
              }
            }
            .width(40)
            .height(40)
            .onClick(() => {
              this.colorValue = color;
              if (this.customMode) {
                this.syncRgb();
              }
            })
          }
        }, (color: number) => String(color))
      }
      .columnsTemplate('1fr 1fr 1fr 1fr 1fr')
      .columnsGap(12)
      .rowsGap(12)
      .height(196)
      .margin({ top: 16 })
      .width('100%')

      if (this.customMode) {
        Column() {
          this.colorSlider('R', this.red, (value: number) => {
            this.red = value;
            this.applyRgb();
          })
          this.colorSlider('G', this.green, (value: number) => {
            this.green = value;
            this.applyRgb();
          })
          this.colorSlider('B', this.blue, (value: number) => {
            this.blue = value;
            this.applyRgb();
          })
        }
        .width('100%')
        .margin({ top: 8 })
      }

      Row() {
        Button($r('app.string.custom'))
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .fontColor($r('app.color.colorPickerAccent'))
          .onClick(() => {
            this.customMode = !this.customMode;
            if (this.customMode) {
              this.syncRgb();
            }
          })
        Blank()
        Button($r('app.string.cancel'))
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .fontColor($r('app.color.colorPickerAccent'))
          .onClick(() => {
            this.closePalette(true);
          })
        Button($r('app.string.ok'))
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .fontColor($r('app.color.colorPickerAccent'))
          .onClick(() => {
            this.closePalette(false);
          })
      }
      .width('100%')
      .margin({ top: 12 })
    }
    .width('82%')
    .padding(24)
    .borderRadius(2)
    .backgroundColor($r('app.color.dialog_background'))
    .onClick(() => {
    })
  }

  @Builder
  deleteDialog() {
    Column() {
      Text($r('app.string.delete_unused_category_confirmation'))
        .fontSize(20)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_color'))
        .width('100%')

      if (this.editingCount() > 0) {
        Text($r('app.string.delete_category_confirmation'))
          .fontSize(16)
          .fontColor($r('app.color.text_color'))
          .width('100%')
          .margin({ top: 16 })
      }

      Row() {
        Blank()
        Button($r('app.string.confirm'))
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .fontColor($r('app.color.colorAccent'))
          .onClick(() => {
            this.remove();
          })
      }
      .width('100%')
      .margin({ top: 8 })
    }
    .width('86%')
    .padding({ left: 24, right: 24, top: 20, bottom: 8 })
    .borderRadius(2)
    .backgroundColor($r('app.color.dialog_background'))
    .onClick(() => {
    })
  }

  /** 自定义颜色的一行：通道名、滑杆与当前值。 */
  @Builder
  colorSlider(label: string, value: number, onChange: (value: number) => void) {
    Row() {
      Text(label)
        .fontSize(12)
        .fontColor($r('app.color.text_color_lighter'))
        .width(16)
      Slider({ value: value, min: 0, max: 255, step: 1 })
        .layoutWeight(1)
        .trackColor($r('app.color.gray_bg'))
        .selectedColor(this.colorValue)
        .onChange((changed: number) => {
          onChange(Math.round(changed));
        })
      Text(String(Math.round(value)))
        .fontSize(12)
        .fontColor($r('app.color.text_color_lighter'))
        .width(32)
        .textAlign(TextAlign.End)
    }
    .width('100%')
    .height(36)
  }

  private openPalette(): void {
    this.paletteOriginal = this.colorValue;
    this.paletteVisible = true;
  }

  /** 关闭颜色面板；取消时回到打开前的颜色。 */
  private closePalette(rollback: boolean): void {
    if (rollback) {
      this.colorValue = this.paletteOriginal;
    }
    this.paletteVisible = false;
  }

  /** 系统返回：先关最上层弹层；仅创建模式下取消并回到笔记页。 */
  onBackPress(): boolean {
    if (this.paletteVisible) {
      this.closePalette(true);
      return true;
    }
    if (this.confirmingDelete) {
      this.confirmingDelete = false;
      return true;
    }
    if (this.editing) {
      this.dismissEditor();
      return true;
    }
    return false;
  }

  /** 关闭编辑卡片：普通模式回到分类列表；仅创建模式直接返回上一页，不写库。 */
  private dismissEditor(): void {
    this.paletteVisible = false;
    this.editing = false;
    if (this.createOnly) {
      this.getUIContext().getRouter().back();
    }
  }

  /** 把当前颜色拆成 RGB，供滑杆显示。 */
  private syncRgb(): void {
    const color = this.colorValue >>> 0;
    this.red = (color >>> 16) & 0xff;
    this.green = (color >>> 8) & 0xff;
    this.blue = color & 0xff;
  }

  /** 滑杆变化后合成颜色（不透明度保持 FF）。 */
  private applyRgb(): void {
    this.colorValue = (0xff000000 | (this.red << 16) | (this.green << 8) | this.blue) >>> 0;
  }

  private editingCount(): number {
    const current = this.categoryList.find((candidate: Category) => candidate.id === this.editingId);
    return current === undefined ? 0 : current.count;
  }

  private startAdd(): void {
    this.editing = true;
    this.editingId = 0;
    this.nameText = '';
    this.nameProblem = CategoryNameProblem.None;
    this.colorValue = PALETTE[Math.floor(Math.random() * PALETTE.length)];
  }

  private startEdit(category: Category): void {
    this.editing = true;
    this.editingId = category.id ?? 0;
    this.nameText = category.name;
    this.nameProblem = CategoryNameProblem.None;
    const argb = parseCategoryColor(category.color);
    this.colorValue = (argb === null ? PALETTE[0] : argb) >>> 0;
  }

  private async save(): Promise<void> {
    // 确定按钮可能被连点：第一次保存返回前不再进入，避免重复写库与重复 router.back()
    if (this.saving || this.context === null) {
      return;
    }
    this.saving = true;
    try {
      const name = this.nameText.trim();
      // 用当场读取的分类列表校验，避免页面打开后列表过期（任务 2.3）
      const existing = await categories();
      const problem = categoryNameProblem(name, existing, this.editingId === 0 ? null : this.editingId);
      if (problem !== CategoryNameProblem.None) {
        this.nameProblem = problem;
        return;
      }
      this.nameProblem = CategoryNameProblem.None;
      const category = new Category();
      if (this.editingId === 0) {
        let id = Date.now();
        while (existing.some((candidate: Category) => candidate.id === id)) {
          id++;
        }
        category.id = id;
      } else {
        category.id = this.editingId;
      }
      category.name = name;
      category.color = String(this.colorValue | 0);
      category.description = '';
      await saveCategory(category);
      if (this.createOnly) {
        // 从笔记页新建：把结果交给 EditPage，随后返回（任务 2.4）
        publishCreatedCategory(category.id);
        this.editing = false;
        this.getUIContext().getRouter().back();
        return;
      }
      this.editing = false;
      await this.load();
    } finally {
      this.saving = false;
    }
  }

  private async remove(): Promise<void> {
    if (this.editingId !== 0) {
      await deleteCategory(this.editingId);
    }
    this.confirmingDelete = false;
    this.editing = false;
    await this.load();
  }
}

/** 类别页的进来参数。 */
class CategoryParams {
  createOnly?: boolean = undefined;
}
