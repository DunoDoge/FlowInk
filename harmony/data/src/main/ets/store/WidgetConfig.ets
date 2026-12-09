import { JsonKind, jsonString, parseJson } from 'domain';

/**
 * 桌面卡片的配置。每个卡片实例一行，按实例标识读写，互不影响。
 * 安卓版把原始 SQL 片段存在首选项里、开关不持久化；这里改成结构化的配置。
 */
export class WidgetConfig {
  /** 卡片实例标识，由系统在创建卡片时给出。 */
  widgetId: string = '';
  /** 只显示某个分类的笔记；null 表示全部。 */
  categoryId: number | null = null;
  /** 标题或正文里要包含的文字；空字符串表示不过滤。 */
  searchPattern: string = '';
  /** 排序方式，与列表页的取值一致。 */
  sortColumn: number = 0;
  /** 是否显示附件缩略图（安卓版 widget 配置的 show_thumbnails）。 */
  showThumbnails: boolean = true;
  /** 是否显示时间戳（安卓版 widget 配置的 show_timestamps）。 */
  showTimestamps: boolean = true;
  /** 卡片是否启用。 */
  enabled: boolean = true;

  copy(): WidgetConfig {
    const config = new WidgetConfig();
    config.widgetId = this.widgetId;
    config.categoryId = this.categoryId;
    config.searchPattern = this.searchPattern;
    config.sortColumn = this.sortColumn;
    config.showThumbnails = this.showThumbnails;
    config.showTimestamps = this.showTimestamps;
    config.enabled = this.enabled;
    return config;
  }

  /** 编码成存进数据库的 JSON。 */
  encode(): string {
    const fields: string[] = [];
    fields.push(`"widgetId":${jsonString(this.widgetId)}`);
    if (this.categoryId !== null) {
      fields.push(`"categoryId":${this.categoryId}`);
    }
    if (this.searchPattern !== '') {
      fields.push(`"searchPattern":${jsonString(this.searchPattern)}`);
    }
    fields.push(`"sortColumn":${this.sortColumn}`);
    fields.push(`"showThumbnails":${this.showThumbnails}`);
    fields.push(`"showTimestamps":${this.showTimestamps}`);
    fields.push(`"enabled":${this.enabled}`);
    return `{${fields.join(',')}}`;
  }

  /** 从数据库里的 JSON 还原；内容不对时返回 null。 */
  static decode(text: string): WidgetConfig | null {
    const root = parseJson(text);
    if (root === null || root.kind !== JsonKind.Object) {
      return null;
    }
    const config = new WidgetConfig();
    const widgetId = root.get('widgetId');
    if (widgetId !== null && widgetId.kind === JsonKind.String) {
      config.widgetId = widgetId.stringValue;
    }
    const categoryId = root.get('categoryId');
    if (categoryId !== null && categoryId.kind === JsonKind.Number) {
      config.categoryId = categoryId.numberValue;
    }
    const searchPattern = root.get('searchPattern');
    if (searchPattern !== null && searchPattern.kind === JsonKind.String) {
      config.searchPattern = searchPattern.stringValue;
    }
    const sortColumn = root.get('sortColumn');
    if (sortColumn !== null && sortColumn.kind === JsonKind.Number) {
      config.sortColumn = sortColumn.numberValue;
    }
    const showThumbnails = root.get('showThumbnails');
    if (showThumbnails !== null && showThumbnails.kind === JsonKind.Boolean) {
      config.showThumbnails = showThumbnails.booleanValue;
    }
    const showTimestamps = root.get('showTimestamps');
    if (showTimestamps !== null && showTimestamps.kind === JsonKind.Boolean) {
      config.showTimestamps = showTimestamps.booleanValue;
    }
    const enabled = root.get('enabled');
    if (enabled !== null && enabled.kind === JsonKind.Boolean) {
      config.enabled = enabled.booleanValue;
    }
    return config;
  }
}
