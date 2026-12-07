import { LocaleMessages, RELATIVE_TIME_LOCALES, UnitMessages } from './RelativeTimeMessages';

/**
 * 相对时间（“3 分钟前”“10 分钟之后”），与安卓版使用的 prettytime 3.2.7.Final 对等。
 *
 * 算法照搬 PrettyTime：按 12 个时间单位从短到长找第一个装得下的单位，
 * 取整时看余数是否超过单位的 50%；文案来自各语言的资源，见 RelativeTimeMessages。
 * 与安卓版的差别只有一处：调用方显式传入“现在”。安卓版用的是 PrettyTime 构造时刻，
 * 比调用方手里的“现在”晚几毫秒，所以在整点边界上（比如正好 24 小时）会得到不同的单位。
 */

/** 12 个时间单位的长度，毫秒。 */
const UNIT_MILLIS: number[] = [
  1, 1, 1000, 60000, 3600000, 86400000, 604800000, 2629743830, 31556925960, 315569259747,
  3155692597470, 31556926000000,
];

/** 每个单位装得下的最大数量；0 表示由下一个单位决定（两个单位相除）。 */
const UNIT_MAX_QUANTITY: number[] = [300000, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];

/** 单位名称，与文案表里的顺序一致。 */
const UNIT_NAMES: string[] = ['JustNow', 'Millisecond', 'Second', 'Minute', 'Hour', 'Day', 'Week', 'Month',
  'Year', 'Decade', 'Century', 'Millennium'];

/** 余数超过单位长度的这个百分比时，数量加一。 */
const ROUNDING_TOLERANCE: number = 50;

class ApproximateDuration {
  unitIndex: number = 0;
  /** 数量，负数表示在过去。向下取整（向零）。 */
  quantity: number = 0;
  /** 去掉数量之后余下的毫秒数，保留符号。 */
  delta: number = 0;

  isInPast(): boolean {
    return this.quantity < 0;
  }
}

/** 按时间差选单位并算出数量（prettytime 的 calculateDuration）。 */
function calculateDuration(difference: number): ApproximateDuration {
  const result = new ApproximateDuration();
  const absoluteDifference = Math.abs(difference);
  for (let i = 0; i < UNIT_MILLIS.length; i++) {
    const millisPerUnit = UNIT_MILLIS[i];
    let quantity = UNIT_MAX_QUANTITY[i];
    const isLastUnit = i === UNIT_MILLIS.length - 1;
    if (quantity === 0 && !isLastUnit) {
      quantity = Math.floor(UNIT_MILLIS[i + 1] / millisPerUnit);
    }
    if (millisPerUnit * quantity > absoluteDifference || isLastUnit) {
      result.unitIndex = i;
      if (millisPerUnit > absoluteDifference) {
        // 差得还不够一个单位：数量取正负一，表示“一瞬间”
        result.quantity = difference < 0 ? -1 : 1;
        result.delta = 0;
      } else {
        result.quantity = Math.trunc(difference / millisPerUnit);
        result.delta = difference - result.quantity * millisPerUnit;
      }
      break;
    }
  }
  return result;
}

/** 四舍五入后的数量（取绝对值）。 */
function roundedQuantity(duration: ApproximateDuration): number {
  let quantity = Math.abs(duration.quantity);
  if (duration.delta !== 0) {
    const threshold = Math.abs(duration.delta / UNIT_MILLIS[duration.unitIndex] * 100);
    if (threshold > ROUNDING_TOLERANCE) {
      quantity++;
    }
  }
  return quantity;
}

/**
 * 找到一种语言的文案。先找完全一致的写法（如 zh_HK），再按语言找（如 zh_CN → zh），
 * 都没有时用英语。prettytime 的资源名用的是旧语言代码（in、ua），这里按新代码也能找到。
 */
export function localeMessages(locale: string | null): LocaleMessages {
  const english = RELATIVE_TIME_LOCALES.find((candidate) => candidate.name === 'en');
  if (english === undefined) {
    throw new Error('缺少英语的相对时间文案');
  }
  if (locale === null || locale === '') {
    return english;
  }
  const normalized = locale.replace(/-/g, '_');
  const language = normalized.indexOf('_') > 0 ? normalized.substring(0, normalized.indexOf('_')) : normalized;
  const aliases = new Map<string, string>();
  aliases.set('id', 'in');
  aliases.set('uk', 'ua');
  const candidates: string[] = [normalized, language];
  const alias = aliases.get(language);
  if (alias !== undefined) {
    candidates.push(alias);
    if (normalized.indexOf('_') > 0) {
      candidates.push(`${alias}${normalized.substring(language.length)}`);
    }
  }
  for (const candidate of candidates) {
    const found = RELATIVE_TIME_LOCALES.find((item) => item.name === candidate);
    if (found !== undefined) {
      return found;
    }
  }
  return english;
}

function text(value: string | undefined): string {
  return value ?? '';
}

/** 基础资源里的默认写法；文案表只记录与默认不同的部分。 */
function resolveUnit(messages: LocaleMessages, index: number): UnitMessages {
  const unit = messages.units[index];
  const justNow = index === 0;
  // 芬兰语的格式不读基础资源里的前后缀，一律没有前缀
  const plainPrefixes = messages.mode === 'finnish';
  const resolved: UnitMessages = {
    pattern: unit.pattern ?? (justNow ? '%u' : '%n %u'),
    futurePrefix: text(unit.futurePrefix),
    futureSuffix: unit.futureSuffix ?? (justNow ? 'moments from now' : ' from now'),
    pastPrefix: plainPrefixes ? text(unit.pastPrefix) : (unit.pastPrefix ?? (justNow ? 'moments ago' : '')),
    pastSuffix: unit.pastSuffix ?? (justNow ? '' : ' ago'),
    singularName: text(unit.singularName),
    pluralName: text(unit.pluralName),
    futureSingularName: text(unit.futureSingularName),
    futurePluralName: text(unit.futurePluralName),
    pastSingularName: text(unit.pastSingularName),
    pastPluralName: text(unit.pastPluralName),
    pluralPattern: text(unit.pluralPattern),
    plurals: unit.plurals,
    futureNames: unit.futureNames,
    futureLimits: unit.futureLimits,
    pastNames: unit.pastNames,
    pastLimits: unit.pastLimits,
  };
  return resolved;
}

/** 单数与复数名称（prettytime SimpleTimeFormat 的取法，包含它按未来单数名判断复数的写法）。 */
function simpleUnitName(unit: UnitMessages, past: boolean, quantity: number): string {
  const futureSingular = text(unit.futureSingularName);
  const pastSingular = text(unit.pastSingularName);
  if (quantity === 1) {
    if (!past && futureSingular !== '') {
      return futureSingular;
    }
    if (past && pastSingular !== '') {
      return pastSingular;
    }
    return text(unit.singularName);
  }
  if (!past && futureSingular !== '') {
    return text(unit.futurePluralName);
  }
  if (past && pastSingular !== '') {
    return text(unit.pastPluralName);
  }
  return text(unit.pluralName);
}

/** 按数量上限挑名称（捷克语）。 */
function rangedUnitName(names: string[] | undefined, limits: number[] | undefined, quantity: number): string {
  if (names === undefined || limits === undefined) {
    return '';
  }
  for (let i = 0; i < names.length; i++) {
    if (limits[i] >= quantity) {
      return names[i];
    }
  }
  return names[names.length - 1];
}

/** 芬兰语的名称：过去与未来各有一套单数与复数（复数缺省时用单数）。 */
function finnishUnitName(unit: UnitMessages, past: boolean, quantity: number): string {
  const singular = past ? text(unit.pastSingularName) : text(unit.futureSingularName);
  const plural = past ? text(unit.pastPluralName) : text(unit.futurePluralName);
  return quantity === 1 ? singular : (plural === '' ? singular : plural);
}

function applyPattern(pattern: string, quantity: number, name: string, negative: boolean): string {
  return pattern.replace('%s', negative ? '-' : '').replace('%n', String(quantity)).replace('%u', name);
}

/** 前后缀拼到数量写法上。日文不加空格；其他语言前后各留一个空格再合并连续空白。 */
function decorate(messages: LocaleMessages, unit: UnitMessages, past: boolean, time: string, spaced: boolean): string {
  const prefix = past ? text(unit.pastPrefix) : text(unit.futurePrefix);
  const suffix = past ? text(unit.pastSuffix) : text(unit.futureSuffix);
  const decorated = spaced ? `${prefix} ${time} ${suffix}` : `${prefix}${time}${suffix}`;
  return decorated.replace(/[ \t\n\x0B\f\r]+/g, ' ').trim();
}

/** 俄语与乌克兰语的复数：1 → 第一式，2~4 → 第二式，其余 → 第三式。 */
function slavicPluralIndex(quantity: number): number {
  if (quantity % 10 === 1 && quantity % 100 !== 11) {
    return 0;
  }
  if (quantity % 10 >= 2 && quantity % 10 <= 4 && (quantity % 100 < 10 || quantity % 100 >= 20)) {
    return 1;
  }
  return 2;
}

function formatSlavic(messages: LocaleMessages, unitIndex: number, unit: UnitMessages, past: boolean,
  quantity: number): string {
  if (unitIndex === 0) {
    return past ? text(messages.justNowPast) : text(messages.justNowFuture);
  }
  const plurals = unit.plurals ?? ['', '', ''];
  const name = plurals[slavicPluralIndex(quantity)];
  const prefix = past ? '' : text(messages.slavicFuturePrefix);
  const suffix = past ? text(messages.slavicPastSuffix) : '';
  return `${prefix}${quantity} ${name}${suffix}`;
}

/** 把时间差格式化成相对时间的文字（prettytime 的 format(date)）。 */
export function relativeTime(then: number | null, now: number, locale: string | null): string {
  if (then === null) {
    return '';
  }
  const duration = calculateDuration(then - now);
  const messages = localeMessages(locale);
  const unit = resolveUnit(messages, duration.unitIndex);
  const past = duration.isInPast();
  const quantity = roundedQuantity(duration);
  switch (messages.mode) {
    case 'slavic':
      return formatSlavic(messages, duration.unitIndex, unit, past, quantity);
    case 'finnish': {
      // 只有一天时芬兰语直接说“昨天”“明天”，不加前后缀
      const name = finnishUnitName(unit, past, quantity);
      const pattern = quantity === 1 ? text(unit.pattern) : text(unit.pluralPattern);
      const time = applyPattern(pattern === '' ? text(unit.pattern) : pattern, quantity, name, false);
      if ((UNIT_NAMES[duration.unitIndex] === 'Day') && quantity === 1) {
        return time;
      }
      return decorate(messages, unit, past, time, true);
    }
    case 'czech': {
      const hasRanges = unit.futureNames !== undefined || unit.pastNames !== undefined;
      const name = hasRanges
        ? rangedUnitName(past ? unit.pastNames : unit.futureNames, past ? unit.pastLimits : unit.futureLimits, quantity)
        : simpleUnitName(unit, past, quantity);
      const time = applyPattern(text(unit.pattern), quantity, name, duration.quantity < 0);
      return decorate(messages, unit, past, time, true);
    }
    case 'japanese': {
      const name = simpleUnitName(unit, past, quantity);
      const time = applyPattern(text(unit.pattern), quantity, name, duration.quantity < 0);
      return decorate(messages, unit, past, time, false);
    }
    default: {
      const name = simpleUnitName(unit, past, quantity);
      const time = applyPattern(text(unit.pattern), quantity, name, duration.quantity < 0);
      return decorate(messages, unit, past, time, true);
    }
  }
}
