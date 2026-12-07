/** 日期时间的纯函数。所有“现在”都由调用方传入，便于测试。 */
export const MINUTE_MILLIS: number = 60 * 1000;
export const DAY_MILLIS: number = 24 * 60 * MINUTE_MILLIS;

function pad(value: number, width: number): string {
  let text = String(value);
  while (text.length < width) {
    text = `0${text}`;
  }
  return text;
}

/** 把时间戳格式化成 Java SimpleDateFormat 的常用写法（yyyy、MM、dd、HH、mm、ss、SSS），使用本地时区。 */
export function formatDate(timestamp: number, pattern: string): string {
  const date = new Date(timestamp);
  return pattern
    .replace(/yyyy/g, String(date.getFullYear()))
    .replace(/MM/g, pad(date.getMonth() + 1, 2))
    .replace(/dd/g, pad(date.getDate(), 2))
    .replace(/HH/g, pad(date.getHours(), 2))
    .replace(/mm/g, pad(date.getMinutes(), 2))
    .replace(/ss/g, pad(date.getSeconds(), 2))
    .replace(/SSS/g, pad(date.getMilliseconds(), 3));
}

/** 附件文件名用的格式：年月日_时分秒_毫秒。 */
export const ATTACHMENT_NAME_FORMAT: string = 'yyyyMMdd_HHmmss_SSS';
/** 备份名预填的格式：年.月.日-时.分。 */
export const BACKUP_NAME_FORMAT: string = 'yyyy.MM.dd-HH.mm';

const DATE_TOKENS: string[] = ['yyyy', 'MM', 'dd', 'HH', 'mm', 'ss', 'SSS'];

/**
 * 按 Java SimpleDateFormat 的常用写法解析日期时间，使用本地时区。格式里没出现的部分取零值
 * （年 1970、1 月 1 日、0 时 0 分 0 秒 0 毫秒）。
 * 与安卓版的差别：解析失败时返回 null，而不是悄悄返回“现在”。
 */
export function parseDate(text: string, pattern: string): number | null {
  let regexSource = '^';
  const order: string[] = [];
  let i = 0;
  while (i < pattern.length) {
    const token = DATE_TOKENS.find((candidate) => pattern.startsWith(candidate, i));
    if (token !== undefined) {
      const width = token === 'yyyy' ? 4 : token === 'SSS' ? 3 : 2;
      regexSource += `(\\d{${width}})`;
      order.push(token);
      i += token.length;
    } else {
      regexSource += `\\${pattern.charAt(i)}`;
      i++;
    }
  }
  const match = new RegExp(`${regexSource}$`).exec(text);
  if (match === null) {
    return null;
  }
  let year = 1970;
  let month = 1;
  let day = 1;
  let hour = 0;
  let minute = 0;
  let second = 0;
  let millis = 0;
  for (let g = 0; g < order.length; g++) {
    const value = Number(match[g + 1]);
    switch (order[g]) {
      case 'yyyy':
        year = value;
        break;
      case 'MM':
        month = value;
        break;
      case 'dd':
        day = value;
        break;
      case 'HH':
        hour = value;
        break;
      case 'mm':
        minute = value;
        break;
      case 'ss':
        second = value;
        break;
      default:
        millis = value;
        break;
    }
  }
  const timestamp = new Date(year, month - 1, day, hour, minute, second, millis).getTime();
  const check = new Date(timestamp);
  // 超出范围的值（比如 2 月 30 日、25 点）不算有效日期
  const valid = order.every((token) => {
    switch (token) {
      case 'yyyy':
        return check.getFullYear() === year;
      case 'MM':
        return check.getMonth() === month - 1;
      case 'dd':
        return check.getDate() === day;
      case 'HH':
        return check.getHours() === hour;
      case 'mm':
        return check.getMinutes() === minute;
      case 'ss':
        return check.getSeconds() === second;
      default:
        return check.getMilliseconds() === millis;
    }
  });
  return valid ? timestamp : null;
}

/**
 * 把日期和时间两个字符串拼成一个时间点：取日期的年月日与时间的时分，秒置零。
 * 与安卓版一致：毫秒沿用传入的“现在”的毫秒，没有清零。
 */
export function combineDateTime(dateText: string, dateFormat: string, timeText: string, timeFormat: string, now: number): number | null {
  const date = parseDate(dateText, dateFormat);
  const time = parseDate(timeText, timeFormat);
  if (date === null || time === null) {
    return null;
  }
  const dateParts = new Date(date);
  const timeParts = new Date(time);
  return new Date(
    dateParts.getFullYear(),
    dateParts.getMonth(),
    dateParts.getDate(),
    timeParts.getHours(),
    timeParts.getMinutes(),
    0,
    new Date(now).getMilliseconds(),
  ).getTime();
}

/** 两个时间戳是否在同一天（本地时区）。 */
export function isSameDay(first: number, second: number): boolean {
  const a = new Date(first);
  const b = new Date(second);
  return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
}

/** 比现在晚一分钟的时间点。 */
export function nextMinute(now: number): number {
  return now + MINUTE_MILLIS;
}

/**
 * 打开提醒选择器时预填的时间：已有的提醒时间还在将来就用它，否则用下一分钟。
 */
export function presetReminder(currentReminder: number | null, now: number): number {
  return currentReminder !== null && currentReminder > now ? currentReminder : nextMinute(now);
}

/**
 * 把提醒时间的字符串形式转成数字。空值、格式不对或超出整数范围的都当作没有提醒（0）。
 */
export function parseAlarm(alarm: string | null): number {
  if (alarm === null || !/^-?\d+$/.test(alarm)) {
    return 0;
  }
  const value = Number(alarm);
  return Number.isSafeInteger(value) ? value : 0;
}

export function presetReminderFromAlarm(alarm: string | null, now: number): number {
  return presetReminder(parseAlarm(alarm), now);
}

/** 时间戳是否在将来。 */
export function isFuture(timestamp: number | null, now: number): boolean {
  return timestamp !== null && timestamp > now;
}

/** 提醒时间（字符串形式）是否在将来。格式不对时当作不在将来。 */
export function isFutureAlarm(alarm: string | null, now: number): boolean {
  return alarm !== null && alarm !== '' && isFuture(parseAlarm(alarm), now);
}

/** 录音与视频的时长，格式为“分:秒”，秒补足两位。 */
export function formatShortTime(length: number): string {
  const minutes = Math.trunc(length / 1000 / 60);
  const seconds = pad(Math.trunc(length / 1000) % 60, 2);
  return `${minutes}:${seconds}`;
}
