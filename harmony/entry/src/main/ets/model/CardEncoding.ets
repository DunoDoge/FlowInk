import { formatDate, relativeTime } from 'domain';

/**
 * 卡片载荷的纯编码规则（任务 11.1、11.2）：行格式、字段清洗与日期文字。
 * 不依赖系统能力，便于主机单测；打开文件描述符与推送卡片留在 `common/CardData.ets`。
 */

/** 行内字段分隔符；正文里的换行会被替换，避免破坏解析。 */
export const FIELD_SEPARATOR: string = '\u001F';
export const ROW_SEPARATOR: string = '\u001E';

export class CardRow {
  noteId: string = '';
  title: string = '';
  content: string = '';
  date: string = '';
  color: string = '';
  image: string = '';
  /** 缩略图在附件目录里的文件名；不传给卡片。 */
  thumbnailPath: string = '';
}

/** 去掉会破坏行解析的控制字符。 */
export function sanitizeField(text: string): string {
  return text.replace(/[\u001E\u001F]/g, ' ');
}

/** 把行编码成卡片载荷：字段用 `\u001F` 分隔，行用 `\u001E` 分隔。 */
export function encodeRows(rows: CardRow[]): string {
  const encoded: string[] = [];
  for (const row of rows) {
    encoded.push([row.noteId, row.title, row.content, row.date, row.color, row.image]
      .map((field: string) => sanitizeField(field)).join(FIELD_SEPARATOR));
  }
  return encoded.join(ROW_SEPARATOR);
}

/** 卡片上的日期：与列表页一致，前缀加相对时间或绝对时间。 */
export function cardDateText(prefix: string, timestamp: number, prettified: boolean, locale: string): string {
  if (timestamp === 0) {
    return '';
  }
  const date = prettified
    ? relativeTime(timestamp, Date.now(), locale)
    : formatDate(timestamp, 'yyyy-MM-dd HH:mm');
  return date === '' ? '' : `${prefix} ${date}`;
}
