import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import { Note } from '../../main/ets/note/Note';
import {
  RecurrenceRule,
  WeekDay,
  nextOccurrence,
  nextReminderOf,
  parseRecurrenceRule,
  presetRecurrenceRule,
} from '../../main/ets/time/Recurrence';
import { RECURRENCE_CASES, RECURRENCE_SEEDS } from './RecurrenceOracle';

const MINUTE = 60 * 1000;
const HOUR = 60 * MINUTE;
const DAY = 24 * HOUR;

/** 把 “yyyyMMddTHHmmss.SSS” 按本地时间还原成时间戳。 */
function localTime(text: string): number {
  const match = /^(\d{4})(\d{2})(\d{2})T(\d{2})(\d{2})(\d{2})\.(\d{3})$/.exec(text);
  if (match === null) {
    throw new Error(`时间格式不对：${text}`);
  }
  return new Date(Number(match[1]), Number(match[2]) - 1, Number(match[3]), Number(match[4]),
    Number(match[5]), Number(match[6]), Number(match[7])).getTime();
}

/** 把时间戳按本地时间写成 “yyyyMMddTHHmmss.SSS”。 */
function localText(timestamp: number): string {
  const date = new Date(timestamp);
  const pad = (value: number, width: number): string => {
    let result = String(value);
    while (result.length < width) {
      result = `0${result}`;
    }
    return result;
  };
  return `${pad(date.getFullYear(), 4)}${pad(date.getMonth() + 1, 2)}${pad(date.getDate(), 2)}` +
    `T${pad(date.getHours(), 2)}${pad(date.getMinutes(), 2)}${pad(date.getSeconds(), 2)}` +
    `.${pad(date.getMilliseconds(), 3)}`;
}

/**
 * 重复提醒。等价于安卓版 RecurrenceHelperTest，并与 ical4j 3.0.11 的实际输出逐条对照
 * （见 RecurrenceOracle，4 个种子 × 2 种“现在”× 35 条规则）。
 */
export default function recurrenceTest() {
  describe('RecurrenceTest', () => {
    it('nextReminderFromRecurrenceRuleDaily', 0, () => {
      // 安卓版 RecurrenceHelperTest.nextReminderFromRecurrenceRule_daily。
      // 结果比整 24 小时少一点，因为计算只精确到秒，reminder 的毫秒被丢掉了
      const currentTime = localTime('20240308T091530.123');
      const reminder = currentTime + 10 * MINUTE;
      const next = nextOccurrence(reminder, currentTime, 'FREQ=DAILY;COUNT=30;WKST=MO');
      ok(next !== 0, '有下一次提醒');
      eq(Math.trunc((next - reminder) / HOUR), 24 - 1, '大约一天之后');
      eq(localText(next), localText(localTime('20240308T092530.000') + DAY), '下一次是第二天的同一时刻（精确到秒）');
    });

    it('nextReminderFromRecurrenceRuleThreeDays', 0, () => {
      // 安卓版 RecurrenceHelperTest.nextReminderFromRecurrenceRule_3days
      const currentTime = localTime('20240308T091530.123');
      const reminder = currentTime + 10 * MINUTE;
      const next = nextOccurrence(reminder, currentTime, 'FREQ=DAILY;COUNT=30;INTERVAL=3');
      ok(next !== 0, '有下一次提醒');
      const delta = Math.trunc((next - reminder) / HOUR);
      ok(delta === 3 * 24 - 2 || delta === 3 * 24 - 1, `间隔约 3 天，实际 ${delta} 小时`);
    });

    it('presetRulesRepeatUntilTheFarFuture', 0, () => {
      for (const frequency of ['DAILY', 'WEEKLY', 'MONTHLY', 'YEARLY']) {
        const rule = presetRecurrenceRule(frequency);
        ok(/^FREQ=[A-Z]+;UNTIL=\d{8}T\d{6}$/.test(rule), `预设规则的写法：${rule}`);
        const parsed = parseRecurrenceRule(rule);
        ok(parsed !== null, '预设规则可以解析');
        eq(parsed === null ? '' : parsed.frequency, frequency, '频率');
        ok(parsed !== null && parsed.until !== null && parsed.until > Date.now(), '截止时间在很远的将来');
      }
    });

    it('parsesSupportedParts', 0, () => {
      const parsed = parseRecurrenceRule('FREQ=WEEKLY;INTERVAL=2;COUNT=5;WKST=SU;BYDAY=MO,-1FR');
      ok(parsed !== null, '规则可以解析');
      const rule = parsed as RecurrenceRule;
      eq(rule.frequency, 'WEEKLY', '频率');
      eq(rule.interval, 2, '间隔');
      eq(rule.count, 5, '次数');
      eq(rule.weekStart, 0, '一周从星期日开始');
      eq(rule.byDay.length, 2, 'BYDAY 项数');
      eq(rule.byDay[0].day, 1, '星期一');
      eq(rule.byDay[0].offset, 0, '每个星期一');
      eq(rule.byDay[1].day, 5, '星期五');
      eq(rule.byDay[1].offset, -1, '最后一个');
    });

    it('rejectsUnsupportedOrMalformedRules', 0, () => {
      const invalid: string[] = ['', ' ', 'RRULE:FREQ=DAILY', 'FREQ=', 'FREQ=FORTNIGHTLY', 'INTERVAL=2',
        'FREQ=DAILY;INTERVAL=x', 'FREQ=DAILY;COUNT=-1', 'FREQ=DAILY;BYDAY=XX',
        'FREQ=DAILY;UNTIL=2024-13-01', 'FREQ=MONTHLY;BYMONTHDAY=15'];
      for (const rule of invalid) {
        eq(parseRecurrenceRule(rule) === null, true, `解析失败：${rule === '' ? '空字符串' : rule}`);
      }
      eq(parseRecurrenceRule(null) === null, true, '没有规则');
    });

    it('noNextOccurrenceWhenUntilIsPast', 0, () => {
      const reminder = localTime('20240308T091530.123');
      eq(nextOccurrence(reminder, reminder - 30 * MINUTE, 'FREQ=DAILY;UNTIL=20240301'), 0, '截止时间早于提醒时间');
      eq(nextOccurrence(reminder, reminder - 30 * MINUTE, 'FREQ=DAILY;COUNT=1'), 0, '只重复一次时没有下一次');
    });

    it('nextReminderOfUsesAlarmAndRule', 0, () => {
      const now = localTime('20240308T091530.123');
      const note = new Note();
      note.alarm = String(now + 10 * MINUTE);
      note.recurrenceRule = 'FREQ=DAILY';
      eq(nextReminderOf(note, now), localTime('20240308T092530.000') + DAY, '有提醒时间与规则时算出下一次');
      note.recurrenceRule = null;
      eq(nextReminderOf(note, now), 0, '没有规则时没有下一次');
      note.recurrenceRule = 'FREQ=DAILY';
      note.alarm = 'invalid';
      eq(nextReminderOf(note, now), 0, '提醒时间无效时没有下一次');
    });

    it('matchesIcal4jForEveryCase', 0, () => {
      // 逐条对照安卓版使用的 ical4j 3.0.11
      const seeds = RECURRENCE_SEEDS.map(localTime);
      const failures: string[] = [];
      for (const item of RECURRENCE_CASES) {
        const seed = seeds[item.seed];
        const reminder = seed;
        const currentTime = item.mode === 0 ? reminder - 30 * MINUTE : reminder + 3 * DAY;
        const actual = nextOccurrence(reminder, currentTime, item.rule);
        const actualText = actual === 0 ? '' : localText(actual);
        if (actualText !== item.expected) {
          failures.push(`${RECURRENCE_SEEDS[item.seed]} ${item.mode} ${item.rule}: 期望 ${item.expected}，实际 ${actualText}`);
        }
      }
      ok(failures.length === 0, `与安卓版不一致（${failures.length} 条）：${failures.slice(0, 3).join('；')}`);
    });

    it('weekDayValuesMatchTheDateApi', 0, () => {
      eq(new WeekDay(0).day, 0, '星期日是 0');
      eq(new WeekDay(6).day, 6, '星期六是 6');
      eq(new WeekDay(1, 2).offset, 2, '第二个');
    });
  });
}
