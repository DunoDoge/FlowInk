/**
 * 分类。字段名与安卓版备份 JSON 中的名字一致（id、name、description、color、count）。
 * 颜色统一存带符号的十进制 ARGB 整数字符串；导入旧版备份时的 `#RRGGBB` 由备份读取模块转换。
 */
export class Category {
  id: number | null = null;
  name: string = '';
  description: string = '';
  color: string = '';
  /** 属于该分类的笔记数量，只在界面上使用，不参与相等比较。 */
  count: number = 0;

  constructor(id: number | null = null, name: string = '', description: string = '', color: string = '') {
    this.id = id;
    this.name = name;
    this.description = description;
    this.color = color;
  }

  copy(): Category {
    const category = new Category(this.id, this.name, this.description, this.color);
    category.count = this.count;
    return category;
  }

  /** 与安卓版一致：标识、名称、描述、颜色都相同才算同一个分类。 */
  sameAs(other: Category | null): boolean {
    return other !== null
      && this.color === other.color
      && this.description === other.description
      && this.name === other.name
      && this.id === other.id;
  }
}

/** 两个分类是否相同，允许任一方为空。 */
export function sameCategory(a: Category | null, b: Category | null): boolean {
  if (a !== null) {
    return a.sameAs(b);
  }
  return b === null;
}

/** 分类名称的校验结果。 */
export enum CategoryNameProblem {
  /** 名称可以使用。 */
  None = 0,
  /** 去掉首尾空白后为空。 */
  Empty = 1,
  /** 与已有分类同名（正在编辑的分类自身不算）。 */
  Duplicate = 2,
}

/**
 * 校验分类名称。与安卓版按名称原样保存的行为一致：去掉首尾空白后比较，区分大小写，
 * 只阻止完全同名的重复分类。
 *
 * @param name      输入框里的名称
 * @param existing  当前已有的分类
 * @param editingId 正在编辑的分类标识；新建时为 null
 */
export function categoryNameProblem(name: string, existing: Category[], editingId: number | null): CategoryNameProblem {
  const trimmed = name.trim();
  if (trimmed === '') {
    return CategoryNameProblem.Empty;
  }
  const duplicate = existing.some((category: Category) => {
    return category.id !== editingId && category.name.trim() === trimmed;
  });
  return duplicate ? CategoryNameProblem.Duplicate : CategoryNameProblem.None;
}
