/**
 * 界面语言目录与启用门槛的代码侧结果。
 *
 * 资源目录里可以保留很多语言的迁移译文，但只有通过完整度与走查的语言才会 enabled：
 * 选择列表只列已启用语言，系统语言命中未启用语言时回退英文。新增或启用语言时同步更新
 * 本表，`tools/check-localization.mjs` 会核对它与资源目录、启用状态。
 */
export class AppLocale {
  /** 写入 settings_language 与传给系统 setLanguage 的 BCP 47 标签。 */
  languageTag: string = '';
  /** AppScope/resources 下的资源限定词目录名。 */
  resourceQualifier: string = '';
  /** 有完整流墨手册时对应的站点语言路径；空字符串表示尚未提供。 */
  manualLocale: string = '';
  /** ltr 或 rtl。 */
  direction: string = 'ltr';
  /** 是否已通过启用门槛。 */
  enabled: boolean = false;

  constructor(languageTag: string, resourceQualifier: string, manualLocale: string,
    direction: string, enabled: boolean) {
    this.languageTag = languageTag;
    this.resourceQualifier = resourceQualifier;
    this.manualLocale = manualLocale;
    this.direction = direction;
    this.enabled = enabled;
  }
}

export const APP_LOCALES: AppLocale[] = [
  new AppLocale('ar-SA', 'ar_SA', '', 'rtl', false),
  new AppLocale('ca-ES', 'ca_ES', '', 'ltr', false),
  new AppLocale('cs-CZ', 'cs_CZ', '', 'ltr', false),
  new AppLocale('de-DE', 'de_DE', '', 'ltr', false),
  new AppLocale('el-GR', 'el_GR', '', 'ltr', false),
  new AppLocale('en', 'en_US', 'en', 'ltr', true),
  new AppLocale('es-ES', 'es_ES', '', 'ltr', false),
  new AppLocale('es-XA', 'es_XA', '', 'ltr', false),
  new AppLocale('eu-ES', 'eu_ES', '', 'ltr', false),
  new AppLocale('fa-IR', 'fa_IR', '', 'rtl', false),
  new AppLocale('fi-FI', 'fi_FI', '', 'ltr', false),
  new AppLocale('fr-FR', 'fr_FR', '', 'ltr', false),
  new AppLocale('gl-ES', 'gl_ES', '', 'ltr', false),
  new AppLocale('he-IL', 'he_IL', '', 'rtl', false),
  new AppLocale('hi-IN', 'hi_IN', '', 'ltr', false),
  new AppLocale('hr-HR', 'hr_HR', '', 'ltr', false),
  new AppLocale('hu-HU', 'hu_HU', '', 'ltr', false),
  new AppLocale('id-ID', 'id_ID', '', 'ltr', false),
  new AppLocale('it-IT', 'it_IT', '', 'ltr', false),
  new AppLocale('ja-JP', 'ja_JP', '', 'ltr', false),
  new AppLocale('km-KH', 'km_KH', '', 'ltr', false),
  new AppLocale('lo-LA', 'lo_LA', '', 'ltr', false),
  new AppLocale('lv-LV', 'lv_LV', '', 'ltr', false),
  new AppLocale('my-MM', 'my_MM', '', 'ltr', false),
  new AppLocale('nb-NO', 'nb_NO', '', 'ltr', false),
  new AppLocale('nl-NL', 'nl_NL', '', 'ltr', false),
  new AppLocale('or-IN', 'or_IN', '', 'ltr', false),
  new AppLocale('pl-PL', 'pl_PL', '', 'ltr', false),
  new AppLocale('pt-BR', 'pt_BR', '', 'ltr', false),
  new AppLocale('pt-PT', 'pt_PT', '', 'ltr', false),
  new AppLocale('ro-RO', 'ro_RO', '', 'ltr', false),
  new AppLocale('ru-RU', 'ru_RU', '', 'ltr', false),
  new AppLocale('si-LK', 'si_LK', '', 'ltr', false),
  new AppLocale('sk-SK', 'sk_SK', '', 'ltr', false),
  new AppLocale('sl-SI', 'sl_SI', '', 'ltr', false),
  new AppLocale('sr-RS', 'sr_RS', '', 'ltr', false),
  new AppLocale('sv-SE', 'sv_SE', '', 'ltr', false),
  new AppLocale('tr-TR', 'tr_TR', '', 'ltr', false),
  new AppLocale('uk-UA', 'uk_UA', '', 'ltr', false),
  new AppLocale('ur-PK', 'ur_PK', '', 'rtl', false),
  new AppLocale('zh-Hans', 'zh_CN', 'zh-CN', 'ltr', true),
  new AppLocale('zh-TW', 'zh_TW', '', 'ltr', false),
];

export const ENABLED_APP_LOCALES: AppLocale[] = APP_LOCALES.filter((locale: AppLocale) => locale.enabled);

/** 按设置标签查找语言；未找到返回 null。 */
export function findAppLocale(languageTag: string): AppLocale | null {
  for (const locale of APP_LOCALES) {
    if (locale.languageTag === languageTag) {
      return locale;
    }
  }
  return null;
}

/** 把系统 locale 规范为小写、连字符形式，便于只做前缀匹配。 */
export function normalizeLocaleTag(tag: string): string {
  return tag.replace(/_/g, '-').toLowerCase();
}

/**
 * 得到最终生效的界面语言标签。
 *
 * 具体选择只有在仍是已启用语言时生效；空的“跟随系统”或非启用系统语言回退英文。
 * 已经停用的具体选择也回退英文，避免旧设置把半成品译文重新带回界面。
 */
export function resolveEffectiveLanguageTag(selectedTag: string, systemLocale: string): string {
  if (selectedTag !== '') {
    const selected = findAppLocale(selectedTag);
    return selected !== null && selected.enabled ? selected.languageTag : 'en';
  }
  return resolveSystemLocaleTag(systemLocale);
}

/**
 * 按“跟随系统”解析。纯函数接受语言目录参数，便于测试新增语言在启用前后的匹配；
 * 只有 enabled 的语言才可被系统命中，且同一语言有多个启用区域时只有精确标签才匹配。
 */
export function resolveSystemLocaleTag(systemLocale: string, locales: AppLocale[] = APP_LOCALES): string {
  const system = normalizeLocaleTag(systemLocale);
  const simplifiedChinese = locales.find((locale) => locale.languageTag === 'zh-Hans');
  const isTraditional = system.includes('hant') || system.includes('-tw') || system.includes('-hk')
    || system.includes('-mo');
  if ((system === 'zh' || system.startsWith('zh-')) && !isTraditional && simplifiedChinese !== undefined
    && simplifiedChinese.enabled) {
    return simplifiedChinese.languageTag;
  }
  if (system === 'zh' || system.startsWith('zh-')) {
    // 已有译文但尚未启用的繁体中文不能落入简体；只有已启用的精确标签才能匹配。
    const enabledTraditional = locales.find((locale) => locale.enabled
      && normalizeLocaleTag(locale.languageTag) === system);
    return enabledTraditional !== undefined ? enabledTraditional.languageTag : 'en';
  }
  const enabled = locales.filter((locale) => locale.enabled);
  const exact = enabled.find((locale) => normalizeLocaleTag(locale.languageTag) === system);
  if (exact !== undefined) {
    return exact.languageTag;
  }
  const language = system.split('-')[0];
  const sameLanguage = enabled.filter((locale) => normalizeLocaleTag(locale.languageTag).split('-')[0] === language);
  if (sameLanguage.length === 1) {
    return sameLanguage[0].languageTag;
  }
  return 'en';
}

/** 某界面语言应使用的手册语言路径；没有完整译本时回退英文。 */
export function manualLocaleForLanguage(languageTag: string): string {
  const locale = findAppLocale(languageTag);
  if (locale !== null && locale.enabled && locale.manualLocale !== '') {
    return locale.manualLocale;
  }
  return 'en';
}

/** 依据有效语言标签返回是否从右到左。 */
export function isRtlLanguageTag(languageTag: string): boolean {
  const locale = findAppLocale(languageTag);
  return locale !== null && locale.direction === 'rtl';
}
