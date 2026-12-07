#!/usr/bin/env node
/**
 * 从 prettytime 源码的 i18n 资源生成相对时间文案表。
 *
 * 用法：node tools/generate-relative-time.mjs <prettytime-src-dir> [输出文件]
 *   <prettytime-src-dir> 是解压后的 prettytime 源码目录（含 org/ocpsoft/prettytime/i18n）。
 *   默认输出 domain/src/main/ets/time/RelativeTimeMessages.ets。
 *
 * 安卓版用 prettytime 3.2.7.Final 显示相对时间（DateUtils.prettyTime）。这里把它的
 * ListResourceBundle 与自定义 TimeFormatProvider 转成数据表，运行时由 RelativeTime.ets 解释。
 * 生成的结果已提交；重新生成时需提供源码目录，平时不需要运行本脚本。
 */
import { readFileSync, readdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const UNITS = ['JustNow', 'Millisecond', 'Second', 'Minute', 'Hour', 'Day', 'Week', 'Month', 'Year',
  'Decade', 'Century', 'Millennium'];

/** 每个时间单位在基础资源里的 7 个键；缺失时用这里的默认值，与 ResourceBundle 回退到基础包一致。 */
function baseMessages(unit) {
  return {
    pattern: unit === 'JustNow' ? '%u' : '%n %u',
    futurePrefix: '',
    futureSuffix: unit === 'JustNow' ? 'moments from now' : ' from now',
    pastPrefix: unit === 'JustNow' ? 'moments ago' : '',
    pastSuffix: unit === 'JustNow' ? '' : ' ago',
    singularName: '',
    pluralName: '',
  };
}

function parseEntries(source) {
  const entries = new Map();
  const pattern = /\{\s*"([A-Za-z]+)"\s*,\s*"((?:[^"\\]|\\.)*)"\s*\}/g;
  let match = pattern.exec(source);
  while (match !== null) {
    entries.set(match[1], unescapeJava(match[2]));
    match = pattern.exec(source);
  }
  return entries;
}

function unescapeJava(text) {
  return text.replace(/\\(u[0-9a-fA-F]{4}|.)/g, (all, escape) => {
    if (escape.length === 5 && escape.startsWith('u')) {
      return String.fromCharCode(parseInt(escape.substring(1), 16));
    }
    switch (escape) {
      case 'n':
        return '\n';
      case 't':
        return '\t';
      case 'r':
        return '\r';
      default:
        return escape;
    }
  });
}

function quotedStrings(text) {
  const result = [];
  const pattern = /"((?:[^"\\]|\\.)*)"/g;
  let match = pattern.exec(text);
  while (match !== null) {
    result.push(unescapeJava(match[1]));
    match = pattern.exec(text);
  }
  return result;
}

/** 俄语与乌克兰语的复数序号：1 → 第一式，2~4 → 第二式，其余 → 第三式。 */
function slavicPlurals(source) {
  const result = new Map();
  const unitPattern = /t instanceof (\w+)\s*\)\s*\{\s*return new TimeFormatAided\(([^)]*)\);/g;
  let match = unitPattern.exec(source);
  while (match !== null) {
    result.set(match[1], quotedStrings(match[2]));
    match = unitPattern.exec(source);
  }
  const justNowStart = source.indexOf('t instanceof JustNow');
  if (justNowStart >= 0) {
    const block = source.substring(justNowStart, source.indexOf('} else if', justNowStart));
    const strings = quotedStrings(block).filter((text) => text.length > 0 && !text.includes('%'));
    // 块里前两个字符串是“将来的说法”与“过去的说法”
    result.set('JustNow', strings.slice(0, 2));
  }
  return result;
}

/** 捷克语按数量上限挑选名称：addFutureName("minuty", 4) 表示 2~4 用这个名称。 */
function czechNames(source) {
  const result = new Map();
  const builderPattern = /new CsTimeFormatBuilder\("(\w+)"\)([\s\S]*?)\.build\(this\)/g;
  let match = builderPattern.exec(source);
  while (match !== null) {
    const names = [];
    const namePattern = /\.add(Future|Past)Name\("((?:[^"\\]|\\.)*)",\s*(Long\.MAX_VALUE|\d+)\)/g;
    let nameMatch = namePattern.exec(match[2]);
    while (nameMatch !== null) {
      names.push({
        future: nameMatch[1] === 'Future',
        name: unescapeJava(nameMatch[2]),
        limit: nameMatch[3] === 'Long.MAX_VALUE' ? Number.MAX_SAFE_INTEGER : Number(nameMatch[3]),
      });
      nameMatch = namePattern.exec(match[2]);
    }
    result.set(match[1], names);
    match = builderPattern.exec(source);
  }
  return result;
}

function modeOf(locale, source) {
  if (locale === 'fi' || locale === 'et' || /extends Resources_fi\b/.test(source)) {
    return 'finnish';
  }
  if (!source.includes('implements TimeFormatProvider')) {
    return 'simple';
  }
  if (locale === 'ja') {
    return 'japanese';
  }
  if (locale === 'ru' || locale === 'ua') {
    return 'slavic';
  }
  if (locale === 'cs') {
    return 'czech';
  }
  throw new Error(`未识别的自定义格式提供者：${locale}`);
}

function buildLocale(locale, source) {
  const mode = modeOf(locale, source);
  const entries = parseEntries(source);
  const plurals = mode === 'slavic' ? slavicPlurals(source) : new Map();
  const names = mode === 'czech' ? czechNames(source) : new Map();
  const units = UNITS.map((unit) => {
    const messages = baseMessages(unit);
    messages.pattern = entries.get(`${unit}Pattern`) ?? messages.pattern;
    messages.futurePrefix = entries.get(`${unit}FuturePrefix`) ?? messages.futurePrefix;
    messages.futureSuffix = entries.get(`${unit}FutureSuffix`) ?? messages.futureSuffix;
    messages.pastPrefix = entries.get(`${unit}PastPrefix`) ?? messages.pastPrefix;
    messages.pastSuffix = entries.get(`${unit}PastSuffix`) ?? messages.pastSuffix;
    messages.singularName = entries.get(`${unit}SingularName`) ?? messages.singularName;
    messages.pluralName = entries.get(`${unit}PluralName`) ?? messages.pluralName;
    const optional = (suffix) => entries.get(`${unit}${suffix}`) ?? '';
    messages.futureSingularName = optional('FutureSingularName');
    messages.futurePluralName = optional('FuturePluralName');
    messages.pastSingularName = optional('PastSingularName');
    messages.pastPluralName = optional('PastPluralName');
    messages.pluralPattern = optional('PluralPattern');
    if (mode === 'slavic' && unit !== 'JustNow') {
      const forms = plurals.get(unit);
      if (forms === undefined || forms.length !== 3) {
        throw new Error(`${locale} 的 ${unit} 缺少三式复数`);
      }
      messages.plurals = forms;
    }
    if (mode === 'czech' && names.has(unit)) {
      const unitNames = names.get(unit);
      const future = unitNames.filter((item) => item.future).sort((a, b) => a.limit - b.limit);
      const past = unitNames.filter((item) => !item.future).sort((a, b) => a.limit - b.limit);
      messages.futureNames = future.map((item) => item.name);
      messages.futureLimits = future.map((item) => item.limit);
      messages.pastNames = past.map((item) => item.name);
      messages.pastLimits = past.map((item) => item.limit);
    }
    return messages;
  });
  const localeMessages = { name: locale, mode };
  if (mode === 'slavic') {
    const justNow = plurals.get('JustNow');
    localeMessages.justNowFuture = justNow[0];
    localeMessages.justNowPast = justNow[1];
    const futurePrefix = /result\.append\("([^"]*)"\);/.exec(source.substring(source.indexOf('TimeFormatAided')));
    localeMessages.slavicFuturePrefix = futurePrefix === null ? '' : unescapeJava(futurePrefix[1]);
    const appendPast = /if \(past\)\s*\{\s*result\.append\("((?:[^"\\]|\\.)*)"\);/.exec(source);
    localeMessages.slavicPastSuffix = appendPast === null ? '' : unescapeJava(appendPast[1]);
  }
  localeMessages.units = units;
  return localeMessages;
}

function emitString(text) {
  return `'${text.replace(/\\/g, '\\\\').replace(/'/g, "\\'").replace(/\n/g, '\\n')}'`;
}

function emitUnit(messages, mode) {
  const fields = [];
  const base = baseMessages(currentUnit);
  if (messages.pattern !== base.pattern) {
    fields.push(`pattern: ${emitString(messages.pattern)}`);
  }
  for (const key of ['futurePrefix', 'futureSuffix', 'pastPrefix', 'pastSuffix', 'singularName', 'pluralName']) {
    if (messages[key] !== base[key]) {
      fields.push(`${key}: ${emitString(messages[key])}`);
    }
  }
  for (const key of ['futureSingularName', 'futurePluralName', 'pastSingularName', 'pastPluralName', 'pluralPattern']) {
    if (messages[key] !== '') {
      fields.push(`${key}: ${emitString(messages[key])}`);
    }
  }
  if (messages.plurals !== undefined) {
    fields.push(`plurals: [${messages.plurals.map(emitString).join(', ')}]`);
  }
  if (messages.futureNames !== undefined) {
    fields.push(`futureNames: [${messages.futureNames.map(emitString).join(', ')}]`);
    fields.push(`futureLimits: [${messages.futureLimits.join(', ')}]`);
    fields.push(`pastNames: [${messages.pastNames.map(emitString).join(', ')}]`);
    fields.push(`pastLimits: [${messages.pastLimits.join(', ')}]`);
  }
  return `    { ${fields.join(', ')} },`;
}

let currentUnit = '';

function main() {
  const sourceDir = process.argv[2];
  if (sourceDir === undefined) {
    console.error('用法：node tools/generate-relative-time.mjs <prettytime-src-dir> [输出文件]');
    process.exit(1);
  }
  const output = process.argv[3] ?? 'domain/src/main/ets/time/RelativeTimeMessages.ets';
  const i18nDir = join(sourceDir, 'org', 'ocpsoft', 'prettytime', 'i18n');
  const locales = readdirSync(i18nDir)
    .map((file) => /^Resources_(.+)\.java$/.exec(file))
    .filter((match) => match !== null)
    .map((match) => match[1])
    .sort();

  const blocks = [];
  for (const locale of locales) {
    const source = readFileSync(join(i18nDir, `Resources_${locale}.java`), 'utf8');
    const built = buildLocale(locale, source);
    const header = `  { name: ${emitString(locale)}, mode: ${emitString(built.mode)},`;
    const extra = [];
    if (built.mode === 'slavic') {
      extra.push(`    justNowFuture: ${emitString(built.justNowFuture)},`);
      extra.push(`    justNowPast: ${emitString(built.justNowPast)},`);
      extra.push(`    slavicFuturePrefix: ${emitString(built.slavicFuturePrefix)},`);
      extra.push(`    slavicPastSuffix: ${emitString(built.slavicPastSuffix)},`);
    }
    const unitLines = built.units.map((messages, index) => {
      currentUnit = UNITS[index];
      return emitUnit(messages, built.mode);
    });
    blocks.push([header, ...extra, '    units: [', ...unitLines, '    ],', '  },'].join('\n'));
  }

  const contents = `/**
 * 相对时间的多语言文案。由 tools/generate-relative-time.mjs 从 prettytime 3.2.7.Final 的
 * i18n 资源（org.ocpsoft.prettytime.i18n）生成，请勿手改。
 * 文案来自 prettytime，按 Apache License 2.0 使用，见 NOTICE.md。
 */

/** 一个时间单位的文案与格式。空字符串表示资源里没有这一项。 */
export interface UnitMessages {
  /** 数量的写法，%n 是数量，%u 是单位名称。 */
  pattern?: string;
  futurePrefix?: string;
  futureSuffix?: string;
  pastPrefix?: string;
  pastSuffix?: string;
  singularName?: string;
  pluralName?: string;
  futureSingularName?: string;
  futurePluralName?: string;
  pastSingularName?: string;
  pastPluralName?: string;
  /** 复数数量时替换 pattern 的写法（芬兰语、爱沙尼亚语）。 */
  pluralPattern?: string;
  /** 三式复数：1 / 2~4 / 其余（俄语、乌克兰语）。 */
  plurals?: string[];
  /** 按数量上限挑选的名称（捷克语）。 */
  futureNames?: string[];
  futureLimits?: number[];
  pastNames?: string[];
  pastLimits?: number[];
}

/** 一种语言的相对时间文案。 */
export interface LocaleMessages {
  /** 语言代码；地区写法为“语言_地区”。 */
  name: string;
  /** 格式化的方式：simple、japanese、finnish、slavic、czech。 */
  mode: string;
  justNowFuture?: string;
  justNowPast?: string;
  slavicFuturePrefix?: string;
  slavicPastSuffix?: string;
  /** 12 个时间单位，按时间长度升序。 */
  units: UnitMessages[];
}

export const RELATIVE_TIME_LOCALES: LocaleMessages[] = [
${blocks.join('\n')}
];
`;
  writeFileSync(output, contents);
  console.log(`已生成 ${output}：${locales.length} 种语言`);
}

main();
