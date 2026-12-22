/**
 * 安卓字符串资源到鸿蒙资源的转换规则。只含纯函数，可在主机上单测。
 *
 * 目标是让鸿蒙端读到的文案与安卓运行时读到的完全一致，所以解码规则照搬 AAPT2
 * （ResourceParser.cpp 的 FlattenXmlSubTree 与 ResourceUtils.cpp 的 StringBuilder::AppendText）：
 * 解 XML 实体、去掉首尾普通空白、折叠引号外的连续 ASCII 空白、还原反斜杠转义。
 */
import { FLOWINK_COPY_PREFIX } from './localization.mjs';

export { FLOWINK_COPY_PREFIX };

/** 语言选择器中的 39 种语言，与安卓 arrays.xml 的 languages_codes 一致且顺序相同。 */
export const PICKER_LANGUAGE_CODES = [
  'ar_SA', 'es_XA', 'eu_ES', 'my_MM', 'ca_ES', 'zh_CN', 'zh_TW', 'hr_HR', 'cs_CZ', 'nl_NL',
  'en_US', 'fi_FI', 'fr_FR', 'km_KH', 'de_DE', 'gl_ES', 'el_GR', 'iw_IL', 'hi_IN', 'hu_HU',
  'in_ID', 'it_IT', 'ja_JP', 'lo_LA', 'lv_LV', 'fa_IR', 'pl_PL', 'pt_BR', 'pt_PT', 'ro_RO',
  'ru_RU', 'sr_SP', 'sk_SK', 'sl_SI', 'es_ES', 'sv_SE', 'tr_TR', 'uk_UA', 'ur_PK',
];

/** 安卓资源限定词沿用的旧语言代码，对应的现行代码。 */
const LEGACY_LANGUAGES = { in: 'id', iw: 'he' };
/** 安卓资源限定词里非标准的地区代码，对应的标准代码。 */
const LEGACY_REGIONS = { SP: 'RS' };

/** 外文版的英文应用名。 */
export const ENGLISH_BRAND_NAME = 'FlowInk';
/** 简体与繁体中文版的中文应用名。 */
export const CHINESE_BRAND_NAME = '流墨';

/**
 * 界面文案里的上游品牌名替换为本应用的名称。上游署名属于关于页的专门文案，另行手写，不经过这里。
 * 每个条目为 [原文, 外文版替换为]；中文版统一替换为“流墨”。
 * 上游部分文案把品牌写成了单数“Omni Note”，一并替换。
 */
export const BRAND_REPLACEMENTS = [['Omni Notes', ENGLISH_BRAND_NAME], ['Omni Note', ENGLISH_BRAND_NAME]];

/** 返回安卓源里与流墨自有前缀冲突的名称，供迁移前直接失败。 */
export function findFlowInkCopyCollisions(names) {
  return [...new Set(names)].filter((name) => name.startsWith(FLOWINK_COPY_PREFIX));
}

/** 由鸿蒙资源限定词取应用显示名：中文（zh_CN、zh_TW）为“流墨”，其余语言为 FlowInk。 */
export function brandNameForQualifier(qualifier = '') {
  return /^zh(?:_|$)/.test(qualifier) ? CHINESE_BRAND_NAME : ENGLISH_BRAND_NAME;
}

/**
 * 只供程序取值的字符串数组，不进资源，在代码里用常量表达。
 * 其余的 string-array 都是给人看的文案数组，迁移为鸿蒙的 strarray 资源。
 */
export const PROGRAM_ARRAYS = [
  'navigation_list_codes',
  'sortable_columns',
  'checked_items_behavior_values',
  'colors_app_values',
  'colors_widget_values',
  'attachments_actions_values',
];

const NAMED_ENTITIES = { amp: '&', lt: '<', gt: '>', quot: '"', apos: "'" };
const ASCII_WHITESPACE = ' \t\n\r\v\f';
const UNICODE_ESCAPE_HEXDIGITS = /^[0-9a-fA-F]{4}$/;

function isAsciiWhitespace(ch) {
  return ch !== undefined && ASCII_WHITESPACE.includes(ch);
}

export function stripXmlComments(xml) {
  return xml.replace(/<!--[\s\S]*?-->/g, '');
}

/** 解 XML 实体：五个预定义实体与数字实体。无法识别的实体原样保留。 */
export function decodeEntities(text) {
  return text.replace(/&(#[xX][0-9a-fA-F]+|#[0-9]+|[a-zA-Z]+);/g, (whole, body) => {
    if (body[0] === '#') {
      const code = body[1] === 'x' || body[1] === 'X' ? parseInt(body.slice(2), 16) : parseInt(body.slice(1), 10);
      return Number.isFinite(code) ? String.fromCodePoint(code) : whole;
    }
    return body in NAMED_ENTITIES ? NAMED_ENTITIES[body] : whole;
  });
}

/** 读取 \uXXXX 转义，start 指向第一个十六进制位。代理对按 AAPT2 的规则合并成一个码点。 */
function readUnicodeEscape(text, start) {
  const high = text.slice(start, start + 4);
  if (!UNICODE_ESCAPE_HEXDIGITS.test(high)) {
    throw new Error(`非法的 Unicode 转义序列：${text.slice(start - 2, start + 6)}`);
  }
  let code = parseInt(high, 16);
  let consumed = 4;
  const isHighSurrogate = code >= 0xd800 && code <= 0xdbff;
  if (isHighSurrogate && text[start + 4] === '\\' && text[start + 5] === 'u') {
    const low = text.slice(start + 6, start + 10);
    if (UNICODE_ESCAPE_HEXDIGITS.test(low)) {
      const lowCode = parseInt(low, 16);
      if (lowCode >= 0xdc00 && lowCode <= 0xdfff) {
        code = 0x10000 + ((code - 0xd800) << 10) + (lowCode - 0xdc00);
        consumed = 10;
      }
    }
  }
  return { text: String.fromCodePoint(code), consumed };
}

/**
 * 解码一个 <string> 或 <item> 的内部文本，得到安卓运行时实际返回的字符串。
 * 引号外的连续 ASCII 空白折叠成一个空格，引号内的空白保留；反斜杠转义还原为对应字符，
 * 未知的转义序列取被转义的字符本身。引号外未转义的撇号与非法的 Unicode 转义是资源错误，直接抛出。
 */
export function decodeAndroidString(raw) {
  const leading = /^[ \t\n\r\v\f]+/;
  const trailing = /[ \t\n\r\v\f]+$/;
  const text = decodeEntities(raw).replace(leading, '').replace(trailing, '');
  let out = '';
  let quoted = false;
  let lastWasSpace = false;
  for (let i = 0; i < text.length; i++) {
    const ch = text[i];
    if (!quoted && isAsciiWhitespace(ch)) {
      if (!lastWasSpace) {
        out += ' ';
        lastWasSpace = true;
      }
      continue;
    }
    lastWasSpace = false;
    if (ch === '\\') {
      const next = text[i + 1];
      if (next === undefined) {
        break;
      }
      if (next === 't') {
        out += '\t';
      } else if (next === 'n') {
        out += '\n';
      } else if (next === 'u') {
        const escape = readUnicodeEscape(text, i + 2);
        out += escape.text;
        i += escape.consumed;
      } else {
        out += next;
      }
      i++;
    } else if (ch === '"') {
      quoted = !quoted;
    } else if (ch === "'" && !quoted) {
      throw new Error(`引号外有未转义的撇号：${raw}`);
    } else {
      out += ch;
    }
  }
  return out;
}

const CJK_CHARACTER = /[\u2e80-\u9fff\uf900-\ufaff\ufe30-\ufe4f\uff00-\uffef]/;

/**
 * 中文版的品牌名前后不保留英文版用来分隔单词的 ASCII 空格，
 * 但英文说明里紧挨着品牌名的空格（如“by 流墨”）保持原样。
 */
function tidyChineseBrand(text) {
  return text.replace(/([ \t]*)流墨([ \t]*)/g, (match, left, right, offset, whole) => {
    const before = whole.charAt(offset - 1);
    const after = whole.charAt(offset + match.length);
    const keepLeft = left !== '' && !CJK_CHARACTER.test(before) ? left : '';
    const keepRight = right !== '' && !CJK_CHARACTER.test(after) ? right : '';
    return `${keepLeft}${CHINESE_BRAND_NAME}${keepRight}`;
  });
}

/**
 * 应用品牌名替换，返回替换后的文案与是否发生替换。
 * qualifier 是鸿蒙资源限定词（如 zh_CN、zh_TW、en_US），省略时按外文版处理。
 */
export function applyBrand(text, qualifier = '') {
  const brand = brandNameForQualifier(qualifier);
  let replaced = false;
  let result = text;
  for (const [from] of BRAND_REPLACEMENTS) {
    if (result.includes(from)) {
      result = result.split(from).join(brand);
      replaced = true;
    }
  }
  if (replaced && brand === CHINESE_BRAND_NAME) {
    result = tidyChineseBrand(result);
  }
  return { text: result, replaced };
}

/** 解析时用到的元素名属性。 */
function readName(attributes, tag) {
  const name = /\bname="([^"]+)"/.exec(attributes)?.[1];
  if (!name) {
    throw new Error(`<${tag}> 缺少 name 属性：${attributes.trim().slice(0, 80)}`);
  }
  return name;
}

/**
 * 解析 strings.xml，按出现顺序返回每一项。name 重复视为资源错误。
 * 每项包含 name 与 value（安卓运行时的字符串）。
 */
export function parseStringElements(xml) {
  const items = [];
  const seen = new Set();
  const pattern = /<string\b([^>]*?)(?:\/>|>([\s\S]*?)<\/string>)/g;
  for (const match of stripXmlComments(xml).matchAll(pattern)) {
    const name = readName(match[1], 'string');
    if (seen.has(name)) {
      throw new Error(`<string> 的 name 重复：${name}`);
    }
    seen.add(name);
    items.push({ name, value: decodeAndroidString(match[2] ?? '') });
  }
  return items;
}

/** 解析 arrays.xml 中的 <string-array>，按出现顺序返回 { name, values }，values 为解码后的文案数组。 */
export function parseStringArrays(xml) {
  const arrays = [];
  const pattern = /<string-array\b([^>]*)>([\s\S]*?)<\/string-array>/g;
  for (const array of stripXmlComments(xml).matchAll(pattern)) {
    const values = [...array[2].matchAll(/<item\b[^>]*>([\s\S]*?)<\/item>/g)].map((item) => decodeAndroidString(item[1]));
    arrays.push({ name: readName(array[1], 'string-array'), values });
  }
  return arrays;
}

/**
 * 把安卓的资源目录名换算为鸿蒙的资源限定词目录名，例如 values-zh-rCN → zh_CN、values-iw-rIL → he_IL。
 * 只接受“语言_地区”形式的目录。
 */
export function androidDirToQualifier(dir) {
  const match = /^values-([a-z]{2,3})-r([A-Z]{2})$/.exec(dir);
  if (!match) {
    throw new Error(`不是语言_地区形式的资源目录：${dir}`);
  }
  const language = LEGACY_LANGUAGES[match[1]] ?? match[1];
  const region = LEGACY_REGIONS[match[2]] ?? match[2];
  return `${language}_${region}`;
}

/** 把语言选择器里的安卓代码换算为鸿蒙限定词，例如 iw_IL → he_IL、sr_SP → sr_RS。 */
export function pickerCodeToQualifier(code) {
  const [language, region] = code.split('_');
  return `${LEGACY_LANGUAGES[language] ?? language}_${LEGACY_REGIONS[region] ?? region}`;
}

/**
 * 把鸿蒙资源文件里已有的条目与本次生成的条目合并。
 *
 * 归属规则：ownedNames 是对应的安卓源文件里出现过的全部名称，这些名称归转换器所有，
 * 仓库里同名的旧条目一律以本次生成的为准（本次未生成则删除，避免规则变化后留下陈旧条目）。
 * 安卓侧从未有过的名称视为手写的鸿蒙专有文案，原样保留并排在后面。
 */
export function mergeEntries(generated, existing, ownedNames = new Set(generated.map((entry) => entry.name))) {
  const names = new Set([...ownedNames, ...generated.map((entry) => entry.name)]);
  const preserved = (existing ?? []).filter((entry) => !names.has(entry.name));
  return [...generated, ...preserved];
}
