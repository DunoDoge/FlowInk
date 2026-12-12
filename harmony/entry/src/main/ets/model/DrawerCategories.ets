import { NoteSection } from 'data';
import { Category, parseCategoryColor } from 'domain';

/**
 * 抽屉分类行的纯规则（对齐安卓 `CategoryMenuTask` + `CategoryBaseAdapter`）：
 * - 分类按数据层 `categories()` 的名称顺序原样列出，动态菜单与计数为 0 都不隐藏；
 * - 每行附带“是否显示计数徽标”，对应设置 `settings_show_category_count`；
 * - 删除分类后是否把导航复位回「笔记」也在这里判断。
 *
 * 这些判断不依赖系统 API，放在这里做主机单测；页面只负责渲染与调用数据层。
 */

/** 抽屉里的一个分类行：分类数据直接引用数据层，只附加徽标开关。 */
export class DrawerCategoryRow {
  /** 分类本身（标识、名称、颜色字符串、笔记数量）。 */
  category: Category = new Category();
  /** 是否渲染右侧计数徽标；关闭「显示分类计数」时为 false。 */
  showBadge: boolean = false;
}

/**
 * 按 `categories()` 的顺序生成抽屉分类行，不排序、不按计数过滤。
 *
 * 安卓 `CategoryMenuTask` 取全部分类后按名称排好序交给适配器，动态菜单只作用于分区入口；
 * 计数为 0 的分类仍然显示，是否显示计数只取决于「显示分类计数」开关。
 */
export function drawerCategoryRows(categories: Category[], showCount: boolean): DrawerCategoryRow[] {
  const rows: DrawerCategoryRow[] = [];
  for (const category of categories) {
    const row = new DrawerCategoryRow();
    row.category = category;
    row.showBadge = showCount;
    rows.push(row);
  }
  return rows;
}

/**
 * 分类行的 ARGB 颜色。颜色字段认不出来时用不透明黑，
 * 避免半透明/无效值让抽屉里的图标与选中文字变得不可见。
 */
export function drawerCategoryColor(category: Category): number {
  const argb = parseCategoryColor(category.color);
  return argb === null ? 0xFF000000 : argb;
}

/**
 * 抽屉分类行的 ForEach 键：必须带上会随数据变化的名称、颜色、计数、徽标开关与选中态。
 * ArkUI 的 ForEach 在键不变时复用旧行，只换数量而键不变会留下旧计数（与列表 noteRowKey 同理）。
 */
export function drawerCategoryRowKey(row: DrawerCategoryRow, selected: boolean): string {
  const category = row.category;
  return `category:${category.id ?? 0}:${category.name}:${category.color}:${category.count}:`
    + `${row.showBadge ? 1 : 0}:${selected ? 1 : 0}`;
}

/**
 * 删除分类后是否把导航复位回「笔记」分区。
 *
 * 与安卓 `CategoryActivity.deleteCategory` 一致：只有“当前正在浏览的分类被删掉”时才复位，
 * 删除别的分类、在其它分区删除、或删除标识无效时都保持当前导航。
 */
export function shouldResetNavigation(section: NoteSection, currentCategoryId: number,
  deletedId: number): boolean {
  if (section !== NoteSection.Category) {
    return false;
  }
  if (deletedId === 0) {
    return false;
  }
  return currentCategoryId === deletedId;
}
