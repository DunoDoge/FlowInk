import { common } from '@kit.AbilityKit';
import { i18n } from '@kit.LocalizationKit';
import { LengthMetrics } from '@kit.ArkUI';
import { AppSettings, changeLanguage, initializeSettings, loadSettings } from '../common/AppSettings';
import {
  currentTextDirection,
  displayLanguageName,
  layoutDirectionForLanguageTag,
} from '../common/LanguageRuntime';
import { AppTitleBar } from '../components/CommonComponents';
import {
  AppLocale,
  ENABLED_APP_LOCALES,
  resolveEffectiveLanguageTag,
} from '../model/LocaleCatalog';

/**
 * 语言选择页。列表来自已通过启用门槛的语言目录，不把只有部分译文、尚有旧品牌的
 * 候选语言当作可选项展示。选择写回原 settings_language 并立即调用系统语言切换。
 */
@Entry
@ComponentV2
struct LanguagePage {
  @Local selectedTag: string = '';
  @Local loaded: boolean = false;
  private settings: AppSettings = new AppSettings();

  aboutToAppear(): void {
    this.load();
  }

  private async load(): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    initializeSettings(context);
    this.settings = await loadSettings();
    this.selectedTag = this.settings.language;
    this.loaded = true;
  }

  private layoutDirection(): Direction {
    return layoutDirectionForLanguageTag(resolveEffectiveLanguageTag(this.selectedTag, i18n.System.getSystemLocale()));
  }

  private async chooseLanguage(languageTag: string): Promise<void> {
    const previous = this.selectedTag;
    this.selectedTag = languageTag;
    try {
      await changeLanguage(this.settings, languageTag);
    } catch (error) {
      this.selectedTag = previous;
      this.settings.language = previous;
    }
  }

  build() {
    Column() {
      AppTitleBar({
        title: $r('app.string.flowink_language'),
        showBack: true,
        onBack: () => {
          this.getUIContext().getRouter().back();
        },
      })

      if (this.loaded) {
        List() {
          ListItem() {
            this.languageRow($r('app.string.flowink_language_follow_system'),
              $r('app.string.flowink_language_follow_system_summary'), '')
          }

          ForEach(ENABLED_APP_LOCALES, (locale: AppLocale) => {
            ListItem() {
              this.languageRow(displayLanguageName(locale.languageTag), '', locale.languageTag)
            }
          }, (locale: AppLocale) => locale.languageTag)
        }
        .layoutWeight(1)
        .width('100%')
        .backgroundColor($r('app.color.materialGrey100'))
      }
    }
    .width('100%')
    .height('100%')
    .direction(this.layoutDirection())
  }

  @Builder
  languageRow(title: ResourceStr, summary: ResourceStr, languageTag: string) {
    Row() {
      Column() {
        Text(title)
          .fontSize(16)
          .fontColor($r('app.color.text_color'))
          .width('100%')
          .textAlign(TextAlign.Start)
          .textDirection(currentTextDirection())
        if (summary !== '') {
          Text(summary)
            .fontSize(13)
            .fontColor($r('app.color.text_color_lighter'))
            .width('100%')
            .textAlign(TextAlign.Start)
            .textDirection(currentTextDirection())
            .margin({ top: 2 })
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      if (this.selectedTag === languageTag) {
        Text('✓')
          .fontSize(20)
          .fontColor($r('app.color.colorPrimary'))
          .margin({ start: LengthMetrics.vp(12) })
      }
    }
    .width('100%')
    .padding({
      start: LengthMetrics.vp(16),
      end: LengthMetrics.vp(16),
      top: LengthMetrics.vp(14),
      bottom: LengthMetrics.vp(14),
    })
    .onClick(() => {
      this.chooseLanguage(languageTag);
    })
  }
}
