/**
 * 标识生成。笔记、分类、附件的主键都是 13 位毫秒时间戳，与安卓版一致：
 * 导出的备份只有文件名为 13 位数字时才会被安卓版导入，所以不能改成随机标识。
 *
 * 同一毫秒内连续创建，或者与已有标识撞上时，把毫秒加一后重试。
 */
export class IdGenerator {
  private clock: () => number;
  private exists: (id: number) => boolean;
  private lastIssued: number = 0;

  /**
   * @param clock  取当前时间
   * @param exists 判断标识是否已被占用
   */
  constructor(clock: () => number, exists: (id: number) => boolean) {
    this.clock = clock;
    this.exists = exists;
  }

  /** 下一个可用标识。 */
  next(): number {
    let candidate = Math.max(this.clock(), this.lastIssued + 1);
    while (this.exists(candidate)) {
      candidate++;
    }
    this.lastIssued = candidate;
    return candidate;
  }

  /** 已知的标识被占用时记下来，保证之后生成的都比它大。 */
  observe(existing: number): void {
    if (existing > this.lastIssued) {
      this.lastIssued = existing;
    }
  }
}
