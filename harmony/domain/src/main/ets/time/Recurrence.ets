import { parseAlarm } from './DateRules';
import { Note } from '../note/Note';

/**
 * 重复提醒的规则（RFC 5545 的 RRULE），与安卓版使用的 ical4j 3.0.11 行为一致。
 * 支持的任务范围：FREQ、INTERVAL、COUNT、UNTIL、WKST、BYDAY（含“第几个星期几”）。
 * 其他 BY* 部分（BYMONTH、BYMONTHDAY 等）安卓版支持而这里不支持，遇到时按解析失败处理，
 * 计算结果为“没有下一次”，与安卓版遇到解析失败时的返回值相同。
 */

/** 一个星期几与可选的第几个（如 1MO 表示第一个星期一，-1FR 表示最后一个星期五）。 */
export class WeekDay {
  /** 0 是星期日，与 Date 的 getDay 一致。 */
  day: number = 0;
  /** 第几个，0 表示每个星期几都算。只在按月和按年的规则里使用。 */
  offset: number = 0;

  constructor(day: number = 0, offset: number = 0) {
    this.day = day;
    this.offset = offset;
  }
}

/** 解析后的重复规则。 */
export class RecurrenceRule {
  frequency: string = '';
  interval: number = 1;
  /** 最多重复几次；0 表示不限制。 */
  count: number = 0;
  /** 最晚的重复时刻；null 表示不限制。 */
  until: number | null = null;
  /** 一周的开始，0 是星期日，默认星期一。 */
  weekStart: number = 1;
  byDay: WeekDay[] = [];
}

const DAY_CODES: string[] = ['SU', 'MO', 'TU', 'WE', 'TH', 'FR', 'SA'];
const FREQUENCIES: string[] = ['SECONDLY', 'MINUTELY', 'HOURLY', 'DAILY', 'WEEKLY', 'MONTHLY', 'YEARLY'];
/** 找不到下一次时最多再往后数多少个周期，与 ical4j 的默认上限一致。 */
const MAX_INCREMENT_COUNT: number = 1000;

function dayIndex(code: string): number {
  const index = DAY_CODES.indexOf(code);
  return index >= 0 ? index : -1;
}

/** 解析 UNTIL 的写法：基本格式与带分隔符的格式都认，末尾的 Z 表示 UTC。 */
function parseUntil(text: string): number | null {
  const match = /^(\d{4})-?(\d{2})-?(\d{2})(?:T(\d{2}):?(\d{2}):?(\d{2})(Z)?)?$/.exec(text);
  if (match === null) {
    return null;
  }
  const year = Number(match[1]);
  const month = Number(match[2]);
  const day = Number(match[3]);
  const hour = match[4] === undefined ? 0 : Number(match[4]);
  const minute = match[5] === undefined ? 0 : Number(match[5]);
  const second = match[6] === undefined ? 0 : Number(match[6]);
  const timestamp = match[7] === 'Z'
    ? Date.UTC(year, month - 1, day, hour, minute, second, 0)
    : new Date(year, month - 1, day, hour, minute, second, 0).getTime();
  const check = new Date(timestamp);
  const valid = match[7] === 'Z'
    ? check.getUTCFullYear() === year && check.getUTCMonth() === month - 1 && check.getUTCDate() === day
    : check.getFullYear() === year && check.getMonth() === month - 1 && check.getDate() === day;
  return valid ? timestamp : null;
}

function parseByDay(text: string): WeekDay[] | null {
  const result: WeekDay[] = [];
  for (const item of text.split(',')) {
    const match = /^([+-]?\d{1,2})?([A-Z]{2})$/.exec(item);
    if (match === null) {
      return null;
    }
    const day = dayIndex(match[2]);
    if (day < 0) {
      return null;
    }
    const offset = match[1] === undefined ? 0 : Number(match[1]);
    if (offset < -53 || offset > 53) {
      return null;
    }
    result.push(new WeekDay(day, offset));
  }
  return result.length > 0 ? result : null;
}

/**
 * 解析重复规则。规则里不能带 “RRULE:” 前缀（安卓版也一样，带上就解析失败）。
 * 解析失败返回 null。
 */
export function parseRecurrenceRule(rule: string | null): RecurrenceRule | null {
  if (rule === null || rule.trim() === '') {
    return null;
  }
  const parsed = new RecurrenceRule();
  let hasFrequency = false;
  for (const part of rule.trim().split(';')) {
    if (part === '') {
      continue;
    }
    const separator = part.indexOf('=');
    if (separator <= 0) {
      return null;
    }
    const key = part.substring(0, separator);
    const value = part.substring(separator + 1);
    switch (key) {
      case 'FREQ':
        if (!FREQUENCIES.includes(value)) {
          return null;
        }
        parsed.frequency = value;
        hasFrequency = true;
        break;
      case 'INTERVAL': {
        if (!/^\d+$/.test(value)) {
          return null;
        }
        const interval = Number(value);
        parsed.interval = interval >= 1 ? interval : 1;
        break;
      }
      case 'COUNT':
        if (!/^\d+$/.test(value)) {
          return null;
        }
        parsed.count = Number(value);
        break;
      case 'UNTIL': {
        const until = parseUntil(value);
        if (until === null) {
          return null;
        }
        parsed.until = until;
        break;
      }
      case 'WKST': {
        const weekStart = dayIndex(value);
        if (weekStart < 0) {
          return null;
        }
        parsed.weekStart = weekStart;
        break;
      }
      case 'BYDAY': {
        const byDay = parseByDay(value);
        if (byDay === null) {
          return null;
        }
        parsed.byDay = byDay;
        break;
      }
      default:
        // 不支持的规则部分
        return null;
    }
  }
  return hasFrequency ? parsed : null;
}

/**
 * 把日期往后推几个月。日号在目标月不存在时取该月最后一天（与 java.util.Calendar 相同）；
 * JavaScript 的 Date 会顺延到下个月，所以这里显式截断。
 */
function addMonths(date: Date, months: number): void {
  const day = date.getDate();
  const firstOfTargetMonth = new Date(date.getFullYear(), date.getMonth() + months, 1,
    date.getHours(), date.getMinutes(), date.getSeconds(), 0);
  const lastDay = new Date(firstOfTargetMonth.getFullYear(), firstOfTargetMonth.getMonth() + 1, 0).getDate();
  firstOfTargetMonth.setDate(Math.min(day, lastDay));
  date.setTime(firstOfTargetMonth.getTime());
}

/** 按周期往后数：按天、周、月、年时保持本地时间的钟点，跨夏令时后绝对时间会差一小时。 */
function increment(date: Date, rule: RecurrenceRule): void {
  switch (rule.frequency) {
    case 'SECONDLY':
      date.setSeconds(date.getSeconds() + rule.interval);
      break;
    case 'MINUTELY':
      date.setMinutes(date.getMinutes() + rule.interval);
      break;
    case 'HOURLY':
      date.setHours(date.getHours() + rule.interval);
      break;
    case 'DAILY':
      date.setDate(date.getDate() + rule.interval);
      break;
    case 'WEEKLY':
      date.setDate(date.getDate() + rule.interval * 7);
      break;
    case 'MONTHLY':
      addMonths(date, rule.interval);
      break;
    default:
      addMonths(date, rule.interval * 12);
      break;
  }
}

function withTimeOf(date: Date, reference: Date): Date {
  return new Date(date.getFullYear(), date.getMonth(), date.getDate(), reference.getHours(),
    reference.getMinutes(), reference.getSeconds(), 0);
}

/** 一个月的全部日子里符合这些星期几的日期。 */
function daysInMonth(year: number, month: number, reference: Date, weekDays: WeekDay[]): Date[] {
  const result: Date[] = [];
  const lastDay = new Date(year, month + 1, 0).getDate();
  for (let day = 1; day <= lastDay; day++) {
    const date = new Date(year, month, day);
    const matches = weekDays.some((weekDay) => weekDay.day === date.getDay());
    if (matches) {
      result.push(withTimeOf(date, reference));
    }
  }
  return result;
}

function daysInYear(year: number, reference: Date, weekDays: WeekDay[]): Date[] {
  const result: Date[] = [];
  const date = new Date(year, 0, 1);
  while (date.getFullYear() === year) {
    const matches = weekDays.some((weekDay) => weekDay.day === date.getDay());
    if (matches) {
      result.push(withTimeOf(date, reference));
    }
    date.setDate(date.getDate() + 1);
  }
  return result;
}

/** 一个星期里的这些星期几；一周从 weekStart 开始。 */
function daysInWeek(reference: Date, weekStart: number, weekDays: WeekDay[]): Date[] {
  const offset = (reference.getDay() - weekStart + 7) % 7;
  const first = new Date(reference.getFullYear(), reference.getMonth(), reference.getDate() - offset);
  const result: Date[] = [];
  for (let i = 0; i < 7; i++) {
    const date = new Date(first.getFullYear(), first.getMonth(), first.getDate() + i);
    const matches = weekDays.some((weekDay) => weekDay.day === date.getDay());
    if (matches) {
      result.push(withTimeOf(date, reference));
    }
  }
  return result;
}

/** 只取第 offset 个；超出范围时一个也不取。 */
function pickByOffset(dates: Date[], offset: number): Date[] {
  if (offset === 0) {
    return dates;
  }
  if (offset > 0 && offset <= dates.length) {
    return [dates[offset - 1]];
  }
  if (offset < 0 && -offset <= dates.length) {
    return [dates[dates.length + offset]];
  }
  return [];
}

/**
 * 一个周期里的候选时刻，与 ical4j 的 getCandidates 对应。
 * 按月与按年的规则先用“和第一天同一个日号”把候选日期放到当月：当月没有这一天时，
 * 这个月就一个候选也没有（即使写了 BYDAY 也一样，ical4j 的顺序是先定点再按星期几展开）。
 */
function candidates(rootSeed: Date, current: Date, rule: RecurrenceRule): Date[] {
  const sameDayOfMonth = (): Date | null => {
    const dayOfMonth = rootSeed.getDate();
    const lastDay = new Date(current.getFullYear(), current.getMonth() + 1, 0).getDate();
    if (dayOfMonth > lastDay) {
      return null;
    }
    return new Date(current.getFullYear(), current.getMonth(), dayOfMonth, current.getHours(),
      current.getMinutes(), current.getSeconds(), 0);
  };
  if (rule.frequency === 'MONTHLY') {
    const anchored = sameDayOfMonth();
    if (anchored === null) {
      return [];
    }
    if (rule.byDay.length === 0) {
      return [anchored];
    }
    return orderedByWeekDay(daysInMonth(current.getFullYear(), current.getMonth(), current, rule.byDay), rule.byDay);
  }
  if (rule.frequency === 'YEARLY') {
    if (rule.byDay.length === 0) {
      const anchored = sameDayOfMonth();
      return anchored === null ? [] : [anchored];
    }
    return orderedByWeekDay(daysInYear(current.getFullYear(), current, rule.byDay), rule.byDay);
  }
  if (rule.byDay.length === 0) {
    return [new Date(current.getTime())];
  }
  switch (rule.frequency) {
    case 'WEEKLY':
      return orderedByWeekDay(daysInWeek(current, rule.weekStart, rule.byDay), rule.byDay);
    default: {
      // 按天及更短的周期里，BYDAY 只起筛选作用，带序号的写法不参与
      const matches = rule.byDay.some((weekDay) => weekDay.offset === 0 && weekDay.day === current.getDay());
      return matches ? [new Date(current.getTime())] : [];
    }
  }
}

/** 按 BYDAY 的每一项分别取第几个，再把结果合在一起。 */
function orderedByWeekDay(days: Date[], byDay: WeekDay[]): Date[] {
  const result: Date[] = [];
  for (const weekDay of byDay) {
    const matching = days.filter((date) => date.getDay() === weekDay.day);
    matching.sort((left, right) => left.getTime() - right.getTime());
    for (const picked of pickByOffset(matching, weekDay.offset)) {
      result.push(picked);
    }
  }
  return result;
}

/**
 * 下一次提醒的时刻（安卓版 RecurrenceHelper.nextReminderFromRecurrenceRule）。
 * 从 reminder 开始按规则往后找，取第一个晚于 reminder + 1 分钟（且不早于 currentTime）的时刻。
 * 找不到或规则解析失败时返回 0。
 *
 * 与安卓版一致：计算用的是精确到秒的时间，reminder 的毫秒会被丢掉。
 */
export function nextOccurrence(reminder: number, currentTime: number, rule: string | null): number {
  const parsed = parseRecurrenceRule(rule);
  if (parsed === null) {
    return 0;
  }
  const seed = new Date(Math.floor(reminder / 1000) * 1000);
  let start = Math.floor((reminder + 60 * 1000) / 1000) * 1000;
  if (start < currentTime) {
    start = Math.floor(currentTime / 1000) * 1000;
  }
  const rootSeed = new Date(seed.getTime());
  const current = new Date(seed.getTime());
  if (parsed.count === 0) {
    // 没有次数限制时可以先把时间跳到 start 附近，省去逐周期扫描
    const probe = new Date(current.getTime());
    while (probe.getTime() < start) {
      current.setTime(probe.getTime());
      increment(probe, parsed);
    }
  }
  let invalidCandidateCount = 0;
  let noCandidateIncrementCount = 0;
  let candidate: number | null = null;
  while (true) {
    if (parsed.until !== null && candidate !== null && candidate > parsed.until) {
      break;
    }
    if (parsed.count > 0 && invalidCandidateCount >= parsed.count) {
      break;
    }
    const options = candidates(rootSeed, current, parsed);
    if (options.length > 0) {
      noCandidateIncrementCount = 0;
      options.sort((left, right) => left.getTime() - right.getTime());
      let stop = false;
      for (const option of options) {
        const time = option.getTime();
        candidate = time;
        if (time < seed.getTime()) {
          continue;
        }
        if (time <= start) {
          invalidCandidateCount++;
        } else if (parsed.count > 0 && invalidCandidateCount >= parsed.count) {
          stop = true;
          break;
        } else if (!(parsed.until !== null && time > parsed.until)) {
          return time;
        }
      }
      if (stop) {
        break;
      }
    } else {
      noCandidateIncrementCount++;
      if (noCandidateIncrementCount > MAX_INCREMENT_COUNT) {
        break;
      }
    }
    increment(current, parsed);
  }
  return 0;
}

/** 一条笔记的下一次提醒时刻；没有提醒时间或重复规则时返回 0。 */
export function nextReminderOf(note: Note, now: number): number {
  const alarm = parseAlarm(note.alarm);
  if (alarm === 0 || note.recurrenceRule === null || note.recurrenceRule === '') {
    return 0;
  }
  return nextOccurrence(alarm, now, note.recurrenceRule);
}

/** 预设的重复规则：只按频率重复，直到很远的将来。与安卓版生成的字符串一致。 */
export function presetRecurrenceRule(frequency: string): string {
  const until = new Date(32519731800000);
  const pad = (value: number, width: number): string => {
    let text = String(value);
    while (text.length < width) {
      text = `0${text}`;
    }
    return text;
  };
  const stamp = `${pad(until.getFullYear(), 4)}${pad(until.getMonth() + 1, 2)}${pad(until.getDate(), 2)}` +
    `T${pad(until.getHours(), 2)}${pad(until.getMinutes(), 2)}${pad(until.getSeconds(), 2)}`;
  return `FREQ=${frequency};UNTIL=${stamp}`;
}
