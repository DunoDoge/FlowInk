/** 标签。文本包含开头的 #，例如 #travel。 */
export class Tag {
  text: string;
  /** 含有该标签的笔记数量。 */
  count: number;

  constructor(text: string, count: number = 0) {
    this.text = text;
    this.count = count;
  }
}
