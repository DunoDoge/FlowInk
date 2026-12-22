import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import {
  APP_LOCALES,
  AppLocale,
  ENABLED_APP_LOCALES,
  isRtlLanguageTag,
  manualLocaleForLanguage,
  resolveEffectiveLanguageTag,
  resolveSystemLocaleTag,
} from '../../main/ets/model/LocaleCatalog';
import { manualUrlForLanguage, officialProjectLinks } from '../../main/ets/model/OfficialLinks';

/**
 * 语言启用门槛、系统语言回退与正式链接的纯规则。安卓没有对应用例：
 * 对应设计中的“语言启用门槛”“缺译回退”与“设置入口按界面语言打开手册”。
 */
export default function localizationTest() {
  describe('LocalizationTest', () => {
    it('hasUniqueLanguageCatalogEntries', 0, () => {
      // 安卓无对应用例；来源：app-localization 的语言启用门槛与 LocaleCatalog 设计
      eq(APP_LOCALES.length, 42, '目录覆盖 AppScope/resources 的 42 个语言目录');
      const tags = new Set<string>();
      const qualifiers = new Set<string>();
      for (const locale of APP_LOCALES) {
        ok(!tags.has(locale.languageTag), `语言标签不重复：${locale.languageTag}`);
        ok(!qualifiers.has(locale.resourceQualifier), `资源限定词不重复：${locale.resourceQualifier}`);
        tags.add(locale.languageTag);
        qualifiers.add(locale.resourceQualifier);
        ok(locale.direction === 'ltr' || locale.direction === 'rtl', '每个目录项都有明确方向');
      }
    });

    it('enablesOnlyReviewedLanguages', 0, () => {
      // 安卓无对应用例；来源：app-localization 的“首版至少启用简体中文与英文”规范
      eq(ENABLED_APP_LOCALES.length, 2, '首版只启用已审核的基线语言');
      eq(ENABLED_APP_LOCALES[0].languageTag, 'en', '英文保持为设置值 en');
      eq(ENABLED_APP_LOCALES[1].languageTag, 'zh-Hans', '中文保持为设置值 zh-Hans');
      eq(ENABLED_APP_LOCALES[0].resourceQualifier, 'en_US', '英文资源限定词');
      eq(ENABLED_APP_LOCALES[1].resourceQualifier, 'zh_CN', '中文资源限定词');
    });

    it('resolvesEnabledSettingsAndSystemFallback', 0, () => {
      // 安卓无对应用例；来源：app-localization 的语言选择与跟随系统场景
      eq(resolveEffectiveLanguageTag('zh-Hans', 'de-DE'), 'zh-Hans', '已启用的具体语言优先于系统语言');
      eq(resolveEffectiveLanguageTag('en', 'zh-CN'), 'en', '英文设置生效');
      eq(resolveEffectiveLanguageTag('', 'zh_CN'), 'zh-Hans', '跟随系统时简体中文启用');
      eq(resolveEffectiveLanguageTag('', 'zh-Hans-CN'), 'zh-Hans', '脚本加地区的简体中文也匹配');
      eq(resolveEffectiveLanguageTag('', 'zh-TW'), 'en', '尚未启用的繁体中文回退英文');
      eq(resolveEffectiveLanguageTag('', 'zh-Hant-HK'), 'en', '繁体脚本回退英文');
      eq(resolveEffectiveLanguageTag('', 'de-DE'), 'en', '未启用系统语言回退英文');
      eq(resolveEffectiveLanguageTag('de-DE', 'zh-CN'), 'en', '具体设置为未启用语言时也回退英文');
      eq(resolveEffectiveLanguageTag('', 'en-US'), 'en', '英文系统地区变体匹配');
      eq(resolveEffectiveLanguageTag('unknown', 'en-US'), 'en', '未知设置标签回退英文');
    });

    it('mapsManualLocaleWithEnglishFallback', 0, () => {
      // 安卓无对应用例；来源：online-user-manual 的按界面语言打开与英文回退规范
      eq(manualLocaleForLanguage('zh-Hans'), 'zh-CN', '中文界面打开简体中文手册');
      eq(manualLocaleForLanguage('en'), 'en', '英文界面打开英文手册');
      eq(manualLocaleForLanguage('de-DE'), 'en', '未启用的德语使用英文手册');
      eq(manualLocaleForLanguage('zh-TW'), 'en', '尚未提供手册的繁体中文使用英文');
    });

    it('matchesEnabledLanguagesThroughTheCatalog', 0, () => {
      // 安卓无对应用例；来源：app-localization 的启用门槛与 RTL 内部测试语言要求
      const enabled = [
        new AppLocale('ar-SA', 'ar_SA', '', 'rtl', true),
        new AppLocale('en', 'en_US', 'en', 'ltr', true),
      ];
      const disabled = [
        new AppLocale('ar-SA', 'ar_SA', '', 'rtl', false),
        new AppLocale('en', 'en_US', 'en', 'ltr', true),
      ];
      eq(resolveSystemLocaleTag('ar', enabled), 'ar-SA', '启用后的阿拉伯语可由系统语言区域匹配');
      eq(resolveSystemLocaleTag('ar-SA', enabled), 'ar-SA', '启用后的阿拉伯语精确标签匹配');
      eq(resolveSystemLocaleTag('de-DE', enabled), 'en', '未启用语言仍回退英文');
      eq(resolveSystemLocaleTag('ar', disabled), 'en', '未启用的阿拉伯语不会进入界面');
    });

    it('reportsTextDirectionFromTheCatalog', 0, () => {
      // 安卓无对应用例；来源：app-settings 与 app-localization 的 RTL 门槛
      ok(isRtlLanguageTag('ar-SA'), '阿拉伯语目录标记为从右到左');
      ok(isRtlLanguageTag('he-IL'), '希伯来语目录标记为从右到左');
      ok(!isRtlLanguageTag('en'), '英文为从左到右');
      ok(!isRtlLanguageTag('zh-Hans'), '中文为从左到右');
    });

    it('buildsManualUrlsOnlyFromHttpsBase', 0, () => {
      // 安卓无对应用例；来源：online-user-manual 的正式 HTTPS 地址与英文回退规范
      const base = 'https://example.test/FlowInk/manual/';
      eq(manualUrlForLanguage('zh-Hans', base), 'https://example.test/FlowInk/manual/zh-CN/', '中文手册地址');
      eq(manualUrlForLanguage('en', base), 'https://example.test/FlowInk/manual/en/', '英文手册地址');
      eq(manualUrlForLanguage('de-DE', base), 'https://example.test/FlowInk/manual/en/', '未启用语言使用英文手册');
      eq(manualUrlForLanguage('zh-Hans', 'http://example.test/manual'), '', '拒绝非 HTTPS 地址');
      eq(manualUrlForLanguage('zh-Hans', ''), '', '未配置地址返回不可用');
      eq(manualUrlForLanguage('zh-Hans'), 'https://dunodoge.github.io/FlowInk/manual/zh-CN/',
        '正式地址解析到中文手册');
      eq(manualUrlForLanguage('en'), 'https://dunodoge.github.io/FlowInk/manual/en/',
        '正式地址解析到英文手册');
      eq(manualUrlForLanguage('de-DE'), 'https://dunodoge.github.io/FlowInk/manual/en/',
        '正式地址下未启用语言也回退英文');
    });

    it('publishesOnlyConfiguredProjectLinks', 0, () => {
      // 安卓无对应用例；来源：app-settings 关于页“只展示真实可用链接”的场景
      const links = officialProjectLinks();
      ok(links.length >= 1, '源码仓库是已确认可用的项目链接');
      for (const link of links) {
        ok(link.url.startsWith('https://'), `项目链接使用 HTTPS：${link.url}`);
        ok(link.labelResource.startsWith('flowink_'), `项目链接使用流墨自有文案：${link.labelResource}`);
      }
      ok(!links.some((link) => link.url === ''), '空地址不进入可点列表');
    });
  });
}
