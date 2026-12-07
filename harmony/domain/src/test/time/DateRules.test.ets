import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import {
  ATTACHMENT_NAME_FORMAT,
  BACKUP_NAME_FORMAT,
  MINUTE_MILLIS,
  combineDateTime,
  formatDate,
  formatShortTime,
  isFuture,
  isFutureAlarm,
  isSameDay,
  nextMinute,
  parseAlarm,
  parseDate,
  presetReminder,
  presetReminderFromAlarm,
} from '../../main/ets/time/DateRules';

/** 本地时间 2024-01-02 03:04:05.006 */
const NOW = new Date(2024, 0, 2, 3, 4, 5, 6).getTime();

/**
 * 日期时间的格式化、解析与判断。等价于安卓版 DateUtilsTest 里除相对时间以外的用例
 * （相对时间见 RelativeTimeTest）。
 */
export default function dateRulesTest() {
  describe('DateRulesTest', () => {
    it('formatsAttachmentAndBackupNames', 0, () => {
      eq(formatDate(NOW, ATTACHMENT_NAME_FORMAT), '20240102_030405_006', '附件文件名：年月日_时分秒_毫秒，不足位补零');
      eq(formatDate(NOW, BACKUP_NAME_FORMAT), '2024.01.02-03.04', '备份文件名：年.月.日-时.分');
    });

    it('getStringFromParsedDateKeepsTheDay', 0, () => {
      // 安卓版 getString_dateSignature
      const date = parseDate('15/05/2012', 'dd/MM/yyyy');
      ok(date !== null, '解析成功');
      eq(formatDate(date ?? 0, 'dd/MM/yyyy'), '15/05/2012', '格式化后再写回同一种格式');
    });

    it('getStringFromTimestamp', 0, () => {
      // 安卓版 getString_longSignature：1584371565000 是 2020-03-16 15:12:45（UTC）。
      // 期望值按东八区计算，与本机一致；时区在 UTC+9 以东的机器上会落到 17 日
      eq(formatDate(1584371565000, 'dd/MM/yyyy'), '16/03/2020', '时间戳按本地时区格式化');
    });

    it('parsesDateTimeWithLocalTimeZone', 0, () => {
      // 安卓版 getDateFromStringTest
      const timestamp = parseDate('2020/03/12 15:15:15', 'yyyy/MM/dd HH:mm:ss');
      eq(timestamp, new Date(2020, 2, 12, 15, 15, 15, 0).getTime(), '年月日时分秒逐项正确');
    });

    it('parsesMilliseconds', 0, () => {
      eq(parseDate('20240102_030405_006', ATTACHMENT_NAME_FORMAT), NOW, '附件文件名可以解析回时间戳');
    });

    it('combinesDateAndTimeDroppingSeconds', 0, () => {
      // 安卓版 getLongFromDateTimeTest：秒置零
      const combined = combineDateTime('2020-03-12', 'yyyy-MM-dd', '15:15:15', 'HH:mm:ss', NOW);
      eq(combined, new Date(2020, 2, 12, 15, 15, 0, 6).getTime(), '取日期的年月日与时间的时分，秒为 0');
    });

    it('combineRejectsUnparseableParts', 0, () => {
      eq(combineDateTime('2020-03-12', 'yyyy-MM-dd', '25:15', 'HH:mm', NOW), null, '时间不合法');
      eq(combineDateTime('12/03/2020', 'yyyy-MM-dd', '15:15', 'HH:mm', NOW), null, '日期与格式不符');
    });

    it('parseRejectsInvalidValues', 0, () => {
      // 与安卓版的差别：解析失败返回 null，而不是悄悄返回“现在”
      eq(parseDate('2020/02/30', 'yyyy/MM/dd'), null, '2 月 30 日不存在');
      eq(parseDate('2020/13/01', 'yyyy/MM/dd'), null, '13 月不存在');
      eq(parseDate('25:00', 'HH:mm'), null, '25 点不存在');
      eq(parseDate('2020/03/12 extra', 'yyyy/MM/dd'), null, '多出来的文字不算');
      eq(parseDate('abc', 'yyyy/MM/dd'), null, '不是数字');
    });

    it('parseFillsMissingParts', 0, () => {
      eq(parseDate('15:15', 'HH:mm'), new Date(1970, 0, 1, 15, 15, 0, 0).getTime(), '格式里没有的部分取零值');
      eq(parseDate('12', 'dd'), new Date(1970, 0, 12, 0, 0, 0, 0).getTime(), '只有日');
    });

    it('parseAcceptsLiteralSeparators', 0, () => {
      eq(parseDate('2024.01.02-03.04', BACKUP_NAME_FORMAT), new Date(2024, 0, 2, 3, 4, 0, 0).getTime(), '点与横线按字面匹配');
    });

    it('getNextMinute', 0, () => {
      // 安卓版 getNextMinute
      eq(nextMinute(NOW), NOW + MINUTE_MILLIS, '比现在晚一分钟');
    });

    it('getPresetReminder', 0, () => {
      // 安卓版 getPresetReminder
      const nextHour = NOW + 60 * 60 * 1000;
      eq(presetReminder(nextHour, NOW), nextHour, '已有的提醒还在将来就用它');
      eq(presetReminder(NOW - MINUTE_MILLIS, NOW), NOW + MINUTE_MILLIS, '已有的提醒已经过了就用下一分钟');
      eq(presetReminder(null, NOW), NOW + MINUTE_MILLIS, '没有提醒时用下一分钟');
    });

    it('getPresetReminderManagesInvalidAlarms', 0, () => {
      // 安卓版 getPresetReminderManagesInvalidAlarms
      const invalidAlarms: (string | null)[] = [null, '', 'invalid', '99999999999999999999'];
      for (const alarm of invalidAlarms) {
        eq(parseAlarm(alarm), 0, '格式不对或超出范围的提醒时间当作 0');
        eq(presetReminderFromAlarm(alarm, NOW), NOW + MINUTE_MILLIS, '改用下一分钟');
      }
      eq(parseAlarm(String(NOW + 5000)), NOW + 5000, '正常的提醒时间原样转成数字');
    });

    it('isFuture', 0, () => {
      // 安卓版 isFuture 与 isFutureManagesNullValues
      const nextMinuteText = String(NOW + MINUTE_MILLIS);
      const previousMinuteText = String(NOW - MINUTE_MILLIS);
      ok(isFutureAlarm(nextMinuteText, NOW), '下一分钟在将来');
      ok(!isFutureAlarm(previousMinuteText, NOW), '上一分钟不在将来');
      ok(!isFutureAlarm(null, NOW), '没有提醒时间不在将来');
      ok(!isFutureAlarm('', NOW), '空字符串不在将来');
      ok(!isFutureAlarm('invalid', NOW), '格式不对不在将来');
      ok(!isFuture(null, NOW), '空值不在将来');
      ok(!isFuture(NOW, NOW), '现在不算将来');
    });

    it('isSameDay', 0, () => {
      // 安卓版 isSameDay
      const tomorrow = NOW + 24 * 60 * MINUTE_MILLIS;
      ok(isSameDay(NOW, NOW), '同一时刻是同一天');
      ok(!isSameDay(NOW, tomorrow), '明天不是今天');
      const endOfDay = new Date(2024, 0, 2, 23, 59, 59, 999).getTime();
      const startOfNextDay = new Date(2024, 0, 3, 0, 0, 0, 0).getTime();
      ok(isSameDay(NOW, endOfDay), '同一年的不同时刻仍是同一天');
      ok(!isSameDay(NOW, startOfNextDay), '过了零点就不是同一天');
    });

    it('formatShortTime', 0, () => {
      // spec `note-attachments` 里录音与视频的时长
      eq(formatShortTime(5000), '0:05', '秒补足两位');
      eq(formatShortTime(65000), '1:05', '分与秒');
      eq(formatShortTime(3605000), '60:05', '超过一小时也不进位到小时');
    });
  });
}
