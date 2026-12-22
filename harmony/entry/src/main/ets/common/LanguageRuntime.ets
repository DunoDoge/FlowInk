import { i18n } from '@kit.LocalizationKit';
import { isRtlLanguageTag } from '../model/LocaleCatalog';

/** 当前生效的应用界面语言标签。 */
export function currentAppLanguageTag(): string {
  return i18n.System.getAppPreferredLanguage();
}

/** 将语言标签转换成 ArkUI 的文字方向；未启用或未知语言按 LTR 处理。 */
export function layoutDirectionForLanguageTag(languageTag: string): Direction {
  return isRtlLanguageTag(languageTag) ? Direction.Rtl : Direction.Ltr;
}

/** 当前页面的根文字方向。 */
export function currentLayoutDirection(): Direction {
  return layoutDirectionForLanguageTag(currentAppLanguageTag());
}

export function currentAppLanguageIsRtl(): boolean {
  return isRtlLanguageTag(currentAppLanguageTag());
}

/** 用户可见文本的基础段落方向，跟随当前界面语言而不是文本自身的内容语言。 */
export function currentTextDirection(): TextDirection {
  return currentAppLanguageIsRtl() ? TextDirection.RTL : TextDirection.LTR;
}

/** 语言列表里用该语言自己的名称显示它，不在代码里硬编码用户可见名称。 */
export function displayLanguageName(languageTag: string): string {
  try {
    const name = i18n.System.getDisplayLanguage(languageTag, languageTag, true);
    return name !== '' ? name : languageTag;
  } catch (error) {
    return languageTag;
  }
}
