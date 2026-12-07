/** 与安卓备份互通所要求的笔记标识位数：13 位毫秒时间戳。 */
export const NOTE_ID_LENGTH: number = 13;

const LEGACY_NOTE_ID_PATTERN: RegExp = new RegExp(`^\\d{${NOTE_ID_LENGTH}}$`);

/** 判断一个字符串是否是安卓版能识别的笔记标识（恰好 13 位数字）。 */
export function isLegacyNoteId(value: string): boolean {
  return LEGACY_NOTE_ID_PATTERN.test(value);
}
