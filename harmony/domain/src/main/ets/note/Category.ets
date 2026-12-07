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
