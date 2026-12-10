import { common } from '@kit.AbilityKit';
import { promptAction } from '@kit.ArkUI';
import { AppTitleBar } from '../components/CommonComponents';
import {
  categories,
  getSetting,
  initializeDatabase,
  initializePreferences,
  saveWidgetConfig,
  widgetConfig,
} from 'data';
import { WidgetConfig } from 'data';
import { SETTING_CARD_REGISTRY, SETTING_LAST_LIST_FORM_ID } from 'data';
import { Category } from 'domain';
import { fillCard, refreshCards as refreshWidgetCards } from '../common/CardRefresh';
import { CardRegistry } from '../model/CardRegistry';
import { resolveWidgetTargets } from '../model/WidgetTargets';
import { WIDGET_FORM_ID } from '../widgetconfig/WidgetConfigAbility';

/**
 * 卡片配置页（任务 13.4 的 WD-6，本变更任务 5.2）：安卓 WidgetConfigurationActivity 的内容——
 * 「笔记 / 类别」单选、类别下拉、显示缩略图与时间戳两个复选、确定。
 *
 * 目标实例按“启动入参 → 最近添加的列表卡片 → 已登记的唯一 list 卡片”解析；
 * 保存后立即按新配置刷新卡片，再次打开时显示已保存的取值。
 */
@Entry
@ComponentV2
struct WidgetConfigPage {
  @Local formId: string = '';
  @Local useCategory: boolean = false;
  @Local categoryNames: string[] = [];
  @Local categoryIds: number[] = [];
  @Local selectedCategoryIndex: number = 0;
  @Local showThumbnails: boolean = true;
  @Local showTimestamps: boolean = true;
  @Local ready: boolean = false;
  /** 解析出的目标卡片实例；正常只有一项，缺失时为空。 */
  private formIds: string[] = [];
  private appContext: common.UIAbilityContext | null = null;

  aboutToAppear(): void {
    this.load();
  }

  private async load(): Promise<void> {
    this.appContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
    await initializePreferences(this.appContext);
    await initializeDatabase(this.appContext);
    const entries = CardRegistry.decode(await getSetting(SETTING_CARD_REGISTRY)).entries;
    const paramFormId = AppStorage.get<string>(WIDGET_FORM_ID) ?? '';
    const lastAddedListFormId = await getSetting(SETTING_LAST_LIST_FORM_ID);
    this.formIds = resolveWidgetTargets(paramFormId, lastAddedListFormId, entries);
    this.formId = this.formIds.length > 0 ? this.formIds[0] : '';
    const list: Category[] = await categories();
    this.categoryNames = list.map((category: Category): string => category.name);
    this.categoryIds = list.map((category: Category): number => category.id ?? 0);
    const existing = this.formId === '' ? null : await widgetConfig(this.formId);
    if (existing !== null) {
      this.showThumbnails = existing.showThumbnails;
      this.showTimestamps = existing.showTimestamps;
      if (existing.categoryId !== null) {
        this.useCategory = true;
        const index = this.categoryIds.indexOf(existing.categoryId);
        this.selectedCategoryIndex = index < 0 ? 0 : index;
      }
    }
    this.ready = true;
    if (this.formIds.length === 0) {
      promptAction.showToast({ message: $r('app.string.feature_not_available_on_this_device') });
    }
  }

  build() {
    Column() {
      AppTitleBar({
        title: $r('app.string.app_name'),
        showBack: true,
        onBack: () => {
          this.finish();
        },
      })

      if (this.ready) {
        Column() {
          Row() {
            Row() {
              Radio({ value: 'notes', group: 'widgetScope' })
                .checked(!this.useCategory)
                .onChange((checked: boolean) => {
                  if (checked) {
                    this.useCategory = false;
                  }
                })
              Text($r('app.string.title_item_list'))
                .fontSize(16)
                .fontColor($r('app.color.text_color'))
                .margin({ left: 6 })
            }
            .layoutWeight(1)
            Row() {
              Radio({ value: 'categories', group: 'widgetScope' })
                .checked(this.useCategory)
                .onChange((checked: boolean) => {
                  if (checked) {
                    this.useCategory = true;
                  }
                })
              Text($r('app.string.categories'))
                .fontSize(16)
                .fontColor($r('app.color.text_color'))
                .margin({ left: 6 })
            }
            .layoutWeight(1)
          }
          .width('100%')

          if (this.useCategory && this.categoryNames.length > 0) {
            Select(this.categoryNames.map((name: string) => {
              const option: SelectOption = { value: name };
              return option;
            }))
              .selected(this.selectedCategoryIndex)
              .value(this.categoryNames[this.selectedCategoryIndex] ?? '')
              .width('100%')
              .margin({ top: 12 })
              .onSelect((index: number) => {
                this.selectedCategoryIndex = index;
              })
          }

          Row() {
            Checkbox()
              .shape(CheckBoxShape.ROUNDED_SQUARE)
              .select(this.showThumbnails)
              .onChange((checked: boolean) => {
                this.showThumbnails = checked;
              })
            Text($r('app.string.show_thumbnails'))
              .fontSize(16)
              .fontColor($r('app.color.text_color'))
              .margin({ left: 8 })
          }
          .width('100%')
          .margin({ top: 20 })

          Row() {
            Checkbox()
              .shape(CheckBoxShape.ROUNDED_SQUARE)
              .select(this.showTimestamps)
              .onChange((checked: boolean) => {
                this.showTimestamps = checked;
              })
            Text($r('app.string.show_timestamps'))
              .fontSize(16)
              .fontColor($r('app.color.text_color'))
              .margin({ left: 8 })
          }
          .width('100%')
          .margin({ top: 16 })

          Button($r('app.string.confirm'))
            .width('100%')
            .margin({ top: 28 })
            .onClick(() => {
              this.save();
            })
        }
        .width('100%')
        .layoutWeight(1)
        .padding(16)
        .alignItems(HorizontalAlign.Start)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.materialGrey100'))
  }

  private async save(): Promise<void> {
    if (this.appContext === null) {
      return;
    }
    if (this.formIds.length === 0) {
      // 目标缺失时明确提示不可配置，不能静默写到一个空标识上
      promptAction.showToast({ message: $r('app.string.feature_not_available_on_this_device') });
      this.finish();
      return;
    }
    for (const formId of this.formIds) {
      const config = new WidgetConfig();
      config.widgetId = formId;
      config.categoryId = this.useCategory && this.categoryIds.length > 0
        ? this.categoryIds[this.selectedCategoryIndex] : null;
      config.showThumbnails = this.showThumbnails;
      config.showTimestamps = this.showTimestamps;
      await saveWidgetConfig(config);
      try {
        await fillCard(this.appContext, formId, 'list');
      } catch (error) {
        // 卡片还不在时（第一次添加）由表单能力的 onAddForm 填数据
      }
    }
    // 同时更新登记签名，避免下一次数据刷新因签名陈旧而跳过这个实例
    await refreshWidgetCards(this.appContext);
    this.finish();
  }

  private finish(): void {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    context.terminateSelf().catch(() => {
      promptAction.showToast({ message: $r('app.string.feature_not_available_on_this_device') });
    });
  }
}
