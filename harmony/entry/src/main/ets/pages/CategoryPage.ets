import { common } from '@kit.AbilityKit';
import { AppListItem, AppTitleBar } from '../components/CommonComponents';
import {
  categories,
  deleteCategory,
  initializeDatabase,
  saveCategory,
} from 'data';
import { Category, CategoryNameProblem, categoryNameProblem, parseCategoryColor } from 'domain';
import {
  argbChannels,
  composeArgb,
  formatArgbHex,
  gridColumnsForWidth,
  paletteIndexOf,
  PALETTE_CIRCLE_SIZE,
  PALETTE_SPACING,
  parseArgbHex,
  sanitizeHexInput,
} from '../model/ColorRules';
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
 * 60vp 色圆打开颜色弹层，删除前有确认弹层（任务 13.4）。
 * 颜色弹层按安卓 MaterialDialogs 的 ColorChooserDialog 实现：预设页（19 色）与自定义页
 * （120vp 预览 + 8 位 ARGB 十六进制 + A/R/G/B 滑杆）在同一弹层内切换，alpha 可保存。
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
  /** 颜色弹层的当前页：false 为预设色板页，true 为自定义 ARGB 页。 */
  @Local customPage: boolean = false;
  @Local alphaValue: number = 255;
  @Local red: number = 244;
  @Local green: number = 67;
  @Local blue: number = 54;
  /** 十六进制输入框的文本，8 位 ARGB。 */
  @Local hexText: string = '';
  /** 预设色板按可用宽度算出的列数。 */
  @Local paletteColumns: number = 5;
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
      Text(this.customPage ? $r('app.string.custom') : $r('app.string.category_color'))
        .fontSize(20)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_color'))
        .width('100%')
        .padding({ left: 24, right: 24, top: 20 })

      if (this.customPage) {
        this.customColorPage()
      } else {
        this.presetColorPage()
      }

      Row() {
        Button(this.customPage ? $r('app.string.color_presets') : $r('app.string.custom'))
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .fontColor($r('app.color.colorPickerAccent'))
          .onClick(() => {
            if (this.customPage) {
              this.showPresetPage();
            } else {
              this.showCustomPage();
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
      .padding({ left: 24, right: 24, bottom: 8 })
      .margin({ top: 12 })
    }
    .width('86%')
    .constraintSize({ maxWidth: 356 })
    .borderRadius(2)
    .backgroundColor($r('app.color.dialog_background'))
    .onClick(() => {
    })
  }

  /** 预设页（安卓 md_stub_colorchooser_grid）：56dp 圆、8dp 间距、16dp 内边距、按宽度自动列数。 */
  @Builder
  presetColorPage() {
    Column() {
      Grid() {
        ForEach(PALETTE, (color: number) => {
          GridItem() {
            Stack() {
              Column()
                .width(PALETTE_CIRCLE_SIZE)
                .height(PALETTE_CIRCLE_SIZE)
                .borderRadius(PALETTE_CIRCLE_SIZE / 2)
                .backgroundColor(color)
              if ((color >>> 0) === (this.colorValue >>> 0)) {
                Column()
                  .width(32)
                  .height(32)
                  .borderRadius(16)
                  .border({ width: 3, color: Color.White })
              }
            }
            .width(PALETTE_CIRCLE_SIZE)
            .height(PALETTE_CIRCLE_SIZE)
            .onClick(() => {
              this.colorValue = color;
            })
          }
        }, (color: number) => String(color))
      }
      .columnsTemplate(this.paletteColumnsTemplate())
      .columnsGap(PALETTE_SPACING)
      .rowsGap(PALETTE_SPACING)
      .height(this.paletteGridHeight())
      .width('100%')
      .onAreaChange((_oldArea: Area, newArea: Area) => {
        const width = Number(newArea.width);
        if (width <= 0) {
          return;
        }
        const columns = gridColumnsForWidth(width);
        if (columns !== this.paletteColumns) {
          this.paletteColumns = columns;
        }
      })
    }
    .width('100%')
    .padding(16)
    .margin({ top: 12 })
  }

  /** 自定义页（安卓 md_stub_colorchooser_custom）：120dp 预览、8 位十六进制、A/R/G/B 滑杆。 */
  @Builder
  customColorPage() {
    Column() {
      Column()
        .width('100%')
        .height(120)
        .backgroundColor(this.colorValue)

      Row() {
        // `#` 与技术示例值不是可本地化文案
        Text('#')
          .fontSize(20)
          .fontColor($r('app.color.text_color'))
          .margin({ right: 2 })
        TextInput({ text: this.hexText, placeholder: 'FF2196F3' })
          .type(InputType.Normal)
          .fontSize(20)
          .fontColor($r('app.color.text_color'))
          .placeholderColor($r('app.color.text_color_lighter'))
          .backgroundColor(Color.Transparent)
          .padding(0)
          .height(40)
          .width(140)
          .maxLength(8)
          .inputFilter('[0-9a-fA-F]')
          .onChange((value: string) => {
            this.onHexChanged(value);
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .margin({ top: 12 })

      Column() {
        this.channelSlider(0)
        this.channelSlider(1)
        this.channelSlider(2)
        this.channelSlider(3)
      }
      .width('100%')
      .padding({ left: 24, right: 24 })
    }
    .width('100%')
    .padding({ top: 12, bottom: 12 })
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

  /** ARGB 通道的一行（安卓 SeekBar 行）：通道名、滑杆与当前值。 */
  @Builder
  channelSlider(index: number) {
    Row() {
      Text(this.channelLabel(index))
        .fontSize(16)
        .fontColor($r('app.color.text_color'))
        .width(20)
        .margin({ right: 4 })
      Slider({ value: this.channelValue(index), min: 0, max: 255, step: 1 })
        .layoutWeight(1)
        .trackColor($r('app.color.gray_bg'))
        .selectedColor($r('app.color.colorAccent'))
        .onChange((changed: number) => {
          this.setChannel(index, Math.round(changed));
        })
      Text(String(this.channelValue(index)))
        .fontSize(16)
        .fontColor($r('app.color.text_color'))
        .width(32)
        .textAlign(TextAlign.End)
        .margin({ left: 4 })
    }
    .width('100%')
    .margin({ top: 12 })
  }

  /** 通道名：0–3 依次为 A、R、G、B。 */
  private channelLabel(index: number): Resource {
    if (index === 0) {
      return $r('app.string.color_channel_alpha');
    }
    if (index === 1) {
      return $r('app.string.color_channel_red');
    }
    if (index === 2) {
      return $r('app.string.color_channel_green');
    }
    return $r('app.string.color_channel_blue');
  }

  /** 通道当前值；直接读状态，保证滑杆拖动时数值标签同步刷新。 */
  private channelValue(index: number): number {
    if (index === 0) {
      return this.alphaValue;
    }
    if (index === 1) {
      return this.red;
    }
    if (index === 2) {
      return this.green;
    }
    return this.blue;
  }

  private setChannel(index: number, value: number): void {
    if (index === 0) {
      this.alphaValue = value;
    } else if (index === 1) {
      this.red = value;
    } else if (index === 2) {
      this.green = value;
    } else {
      this.blue = value;
    }
    this.applyChannels();
  }

  /** 预设页的列模板：按当前列数生成等宽列。 */
  private paletteColumnsTemplate(): string {
    let template = '1fr';
    for (let index = 1; index < this.paletteColumns; index++) {
      template += ' 1fr';
    }
    return template;
  }

  /** 预设色板按列数算出的行数与高度（不含 16vp 内边距）。 */
  private paletteGridHeight(): number {
    const rows = Math.ceil(PALETTE.length / this.paletteColumns);
    return rows * PALETTE_CIRCLE_SIZE + (rows - 1) * PALETTE_SPACING;
  }

  private openPalette(): void {
    this.paletteOriginal = this.colorValue;
    // 与安卓一致：当前颜色不在 19 色预设里时直接落在自定义页
    this.customPage = paletteIndexOf(this.colorValue, PALETTE) < 0;
    this.syncChannels();
    this.hexText = formatArgbHex(this.colorValue);
    this.paletteVisible = true;
  }

  private showCustomPage(): void {
    this.customPage = true;
    this.syncChannels();
    this.hexText = formatArgbHex(this.colorValue);
  }

  private showPresetPage(): void {
    this.customPage = false;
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

  /** 把当前颜色拆成 A/R/G/B，供滑杆与十六进制显示。 */
  private syncChannels(): void {
    const channels = argbChannels(this.colorValue);
    this.alphaValue = channels.alpha;
    this.red = channels.red;
    this.green = channels.green;
    this.blue = channels.blue;
  }

  /** 滑杆变化后合成 ARGB，并回填规范化的 8 位十六进制。 */
  private applyChannels(): void {
    this.colorValue = composeArgb(this.alphaValue, this.red, this.green, this.blue);
    this.hexText = formatArgbHex(this.colorValue);
  }

  /**
   * 十六进制输入：先过滤非十六进制字符并截断到 8 位，再按安卓 parseColor 的规则解析。
   * 解析失败（不足 3 位或 5/7 位）时保留上一个有效颜色，不把颜色改成黑色。
   */
  private onHexChanged(value: string): void {
    const sanitized = sanitizeHexInput(value, 8);
    if (sanitized !== value) {
      this.hexText = sanitized;
    }
    const parsed = parseArgbHex(sanitized);
    if (parsed === null) {
      return;
    }
    this.colorValue = parsed;
    this.syncChannels();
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
