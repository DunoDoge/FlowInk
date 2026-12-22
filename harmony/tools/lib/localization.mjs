/**
 * 流墨自有文案（flowink_*）与语言启用状态的纯规则，供本地化检查和主机测试复用。
 * 不读取文件，测试可以直接传入字符串构造边界样例。
 */

export const FLOWINK_COPY_PREFIX = 'flowink_';

const PLACEHOLDER = /%(?:\d+\$)?[sd]/g;
const BRAND_LEAK = /omni[\s-]?notes?|omni\s*bilje|omni\s*tools|federico|iosue|feio/i;

/** 资源文件里的 name 字段；JSON.parse 会把重名悄悄合并，检查需要先读原始文本。 */
export function findDuplicateResourceNames(raw) {
  const counts = new Map();
  const pattern = /"name"\s*:\s*"((?:[^"\\]|\\.)*)"/g;
  let match;
  while ((match = pattern.exec(raw)) !== null) {
    counts.set(match[1], (counts.get(match[1]) ?? 0) + 1);
  }
  return [...counts].filter(([, count]) => count > 1).map(([name]) => name);
}

/** 返回已经排序的格式占位符列表，用于比较不同译文是否保持同样的参数集合。 */
export function placeholdersOf(value) {
  return [...String(value).matchAll(PLACEHOLDER)].map((match) => match[0]).sort();
}

export function placeholdersEqual(left, right) {
  return JSON.stringify(placeholdersOf(left)) === JSON.stringify(placeholdersOf(right));
}

/** 关于上游署名、许可和来源的键允许合法地写上游名称，其余自有文案不允许。 */
export function isBrandException(key) {
  return key.startsWith('flowink_about_upstream_') || key.startsWith('flowink_license_');
}

export function hasBrandLeak(key, value) {
  return isOwnedKey(key) && !isBrandException(key) && BRAND_LEAK.test(String(value));
}

export function isOwnedKey(name) {
  return name.startsWith(FLOWINK_COPY_PREFIX);
}

/** 资源中的自有键集合。 */
export function ownedEntries(entries) {
  return entries.filter((entry) => isOwnedKey(entry.name));
}

/** 把资源 JSON 的 string 数组转成 name -> value；重复名称由单独的检查处理。 */
export function entriesByName(entries) {
  const result = new Map();
  for (const entry of entries) {
    result.set(entry.name, entry.value);
  }
  return result;
}

/**
 * 核对某个语言实际提供的自有译文。缺失不算错（可用于候选语言），但已有的非空译文
 * 必须占位符一致且不能带旧品牌名。
 */
export function checkTranslatedEntries(entries, baseByName, qualifier, errors) {
  const values = entriesByName(entries);
  for (const [name, baseValue] of baseByName) {
    if (!isOwnedKey(name)) {
      continue;
    }
    if (!values.has(name)) {
      continue;
    }
    const value = values.get(name);
    if (value === '') {
      errors.push(`[${qualifier}] ${name}: 译文为空`);
      continue;
    }
    if (!placeholdersEqual(baseValue, value)) {
      errors.push(`[${qualifier}] ${name}: 格式占位符与英文不一致`);
    }
    if (hasBrandLeak(name, value)) {
      errors.push(`[${qualifier}] ${name}: 含旧上游品牌名`);
    }
  }
}

/** 解析 LocaleCatalog.ets 中的 new AppLocale(...) 列表，检查无需引入 TypeScript 编译器。 */
export function parseLocaleCatalog(source) {
  const pattern = /new AppLocale\('([^']*)',\s*'([^']*)',\s*'([^']*)',\s*'([^']*)',\s*(true|false)\)/g;
  const locales = [];
  let match;
  while ((match = pattern.exec(source)) !== null) {
    locales.push({
      languageTag: match[1],
      resourceQualifier: match[2],
      manualLocale: match[3],
      direction: match[4],
      enabled: match[5] === 'true',
    });
  }
  return locales;
}
