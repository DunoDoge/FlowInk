import { JsonKind, parseJson } from 'domain';

/**
 * 已添加卡片的登记表（任务 11.3）：记住每个卡片实例的名字与上次显示内容的签名，
 * 数据变化时只刷新签名变了的实例。以 JSON 存在首选项里。
 */

export class CardEntry {
  formId: string = '';
  /** simple 或 list。 */
  name: string = 'simple';
  /** 上次写入表单时的内容签名。 */
  signature: string = '';
}

export class CardRegistry {
  entries: CardEntry[] = [];

  encode(): string {
    const parts: string[] = [];
    for (const entry of this.entries) {
      parts.push(`{"formId":${JSON.stringify(entry.formId)},"name":${JSON.stringify(entry.name)},`
        + `"signature":${JSON.stringify(entry.signature)}}`);
    }
    return `[${parts.join(',')}]`;
  }

  static decode(text: string): CardRegistry {
    const registry = new CardRegistry();
    const root = parseJson(text);
    if (root === null || root.kind !== JsonKind.Array) {
      return registry;
    }
    for (const item of root.items) {
      if (item.kind !== JsonKind.Object) {
        continue;
      }
      const formId = item.get('formId');
      const name = item.get('name');
      const signature = item.get('signature');
      if (formId === null || formId.kind !== JsonKind.String || formId.stringValue === '') {
        continue;
      }
      const entry = new CardEntry();
      entry.formId = formId.stringValue;
      entry.name = name !== null && name.kind === JsonKind.String ? name.stringValue : 'simple';
      entry.signature = signature !== null && signature.kind === JsonKind.String ? signature.stringValue : '';
      registry.entries.push(entry);
    }
    return registry;
  }

  /** 记下一个卡片实例；已存在时更新名字与签名。 */
  upsert(formId: string, name: string, signature: string): void {
    const existing = this.entries.find((entry) => entry.formId === formId);
    if (existing !== undefined) {
      existing.name = name;
      existing.signature = signature;
      return;
    }
    const entry = new CardEntry();
    entry.formId = formId;
    entry.name = name;
    entry.signature = signature;
    this.entries.push(entry);
  }

  /** 去掉一个卡片实例。 */
  remove(formId: string): void {
    this.entries = this.entries.filter((entry) => entry.formId !== formId);
  }

  /** 某个实例上次的签名；没登记过时返回 null。 */
  signatureOf(formId: string): string | null {
    const entry = this.entries.find((candidate) => candidate.formId === formId);
    return entry === undefined ? null : entry.signature;
  }

  /** 按实例标识找登记项；没登记过时返回 null。 */
  find(formId: string): CardEntry | null {
    const entry = this.entries.find((candidate) => candidate.formId === formId);
    return entry === undefined ? null : entry;
  }
}
