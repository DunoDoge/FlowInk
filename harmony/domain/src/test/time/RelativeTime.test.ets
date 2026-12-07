import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import { localeMessages, relativeTime } from '../../main/ets/time/RelativeTime';
import { ORACLE_DELTAS, ORACLE_LOCALES, ORACLE_RESULTS } from './RelativeTimeOracle';

const NOW = 1700000000000;

/**
 * 相对时间。等价于安卓版 DateUtilsTest 里 prettyTime 的用例，并与 prettytime 3.2.7.Final
 * 的实际输出逐条对照（见 RelativeTimeOracle）。
 */
export default function relativeTimeTest() {
  describe('RelativeTimeTest', () => {
    it('prettyTimeInEnglish', 0, () => {
      // 安卓版 DateUtilsTest.prettyTime 的前两条。安卓版里“现在”取的是 PrettyTime 构造时刻，
      // 比测试手里的 now 晚几毫秒，所以“现在”显示为过去；这里用 now - 1 表示同样的时刻差
      eq(relativeTime(NOW - 1, NOW, 'en'), 'moments ago', '刚刚过去');
      eq(relativeTime(NOW + 10 * 60 * 1000, NOW, 'en'), '10 minutes from now', '10 分钟之后');
    });

    it('prettyTimeInItalian', 0, () => {
      // 安卓版 DateUtilsTest.prettyTime 的后两条。“24 小时之后”同样是毫秒差带来的：
      // 差正好 24 小时时时间单位会变成天（“fra 1 giorno”），少 1 毫秒才是 24 小时
      eq(relativeTime(NOW + 24 * 60 * 60 * 1000, NOW, 'it'), 'fra 1 giorno', '正好 24 小时按天显示');
      eq(relativeTime(NOW + 24 * 60 * 60 * 1000 - 1, NOW, 'it'), 'fra 24 ore', '略少于 24 小时按小时显示');
      eq(relativeTime(NOW + 25 * 60 * 60 * 1000, NOW, 'it'), 'fra 1 giorno', '25 小时之后');
    });

    it('prettyTimeOfNullIsEmpty', 0, () => {
      // 安卓版 DateUtilsTest.prettyTime 的最后一条：没有时间时返回空字符串
      eq(relativeTime(null, NOW, 'ja'), '', '没有时间时返回空字符串');
    });

    it('unitBoundariesFollowJavaRounding', 0, () => {
      eq(relativeTime(NOW + 5 * 60 * 1000, NOW, 'en'), '5 minutes from now', '正好 5 分钟还是分钟');
      eq(relativeTime(NOW + 5 * 60 * 1000 + 1, NOW, 'en'), '5 minutes from now', '余数不足一半向下取整');
      eq(relativeTime(NOW + 5 * 60 * 1000 - 1, NOW, 'en'), 'moments from now', '不到 5 分钟只说“刚才”');
      eq(relativeTime(NOW + 10 * 60 * 1000 - 1, NOW, 'en'), '10 minutes from now', '余数超过一半时进一');
    });

    it('matchesPrettyTimeForEveryLocale', 0, () => {
      // 逐条对照 prettytime 的输出：34 种语言 × 33 个时间差
      const failures: string[] = [];
      for (let row = 0; row < ORACLE_LOCALES.length; row++) {
        const locale = ORACLE_LOCALES[row];
        const expected = ORACLE_RESULTS[row];
        for (let column = 0; column < ORACLE_DELTAS.length; column++) {
          const actual = relativeTime(NOW + ORACLE_DELTAS[column], NOW, locale);
          if (actual !== expected[column]) {
            failures.push(`${locale} ${ORACLE_DELTAS[column]}: 期望 ${expected[column]}，实际 ${actual}`);
          }
        }
      }
      ok(failures.length === 0, `与安卓版不一致：${failures.slice(0, 5).join('；')}`);
    });

    it('fallsBackToLanguageThenToEnglish', 0, () => {
      eq(localeMessages('zh_CN').name, 'zh', '带地区的语言先按地区找，找不到再用同语言');
      eq(localeMessages('zh_HK').name, 'zh_HK', '有地区文案时用地区的');
      eq(localeMessages('zh-Hans-CN').name, 'zh', '横线写法也认');
      eq(localeMessages('de_AT').name, 'de', '德语只有一种文案');
      eq(localeMessages('th_TH').name, 'en', '没有这条语言的文案时用英语');
      eq(localeMessages(null).name, 'en', '没有语言时用英语');
    });

    it('mapsLegacyLanguageCodes', 0, () => {
      // prettytime 的资源名用的是印尼语与乌克兰语的旧代码 in、ua
      eq(localeMessages('id_ID').name, 'in', '印度尼西亚语');
      eq(localeMessages('uk_UA').name, 'ua', '乌克兰语');
      eq(relativeTime(NOW + 5 * 60 * 1000, NOW, 'id'), '5 menit dari sekarang', '印尼语按旧代码找到文案');
      eq(relativeTime(NOW + 5 * 60 * 1000, NOW, 'uk'), 'через 5 хвилин', '乌克兰语按旧代码找到文案');
    });
  });
}
