import { UIAbility, Want } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { formIdOf, parameterKeys } from '../model/WidgetTargets';

/** 卡片配置页读取的卡片实例标识。 */
export const WIDGET_FORM_ID: string = 'flowink.widgetFormId';

const DOMAIN: number = 0x0000;
const TAG: string = 'FlowInkWidgetConfig';

/**
 * 卡片配置页（任务 13.4 的 WD-6，本变更任务 5.1）：对应安卓 WidgetConfigurationActivity。
 * 添加列表卡片或长按卡片选择编辑时，桌面按 form_config 的 formConfigAbility 拉起本 Ability，
 * 参数里带着卡片实例标识（不同桌面版本键名不同，见 `model/WidgetTargets`）。
 * 这里把命中的实例标识放进 AppStorage，配置页再按“入参 → 最近添加 → 唯一已登记 list 卡片”解析。
 */
export default class WidgetConfigAbility extends UIAbility {
  onCreate(want: Want): void {
    this.remember(want);
  }

  onNewWant(want: Want): void {
    this.remember(want);
  }

  private remember(want: Want): void {
    const parameters = want.parameters;
    // 实机用 hdc shell hilog 抓这两行，确认长按“编辑”实际传了哪些键
    hilog.info(DOMAIN, TAG, 'want parameter keys: %{public}s', parameterKeys(parameters).join(','));
    const formId = formIdOf(parameters);
    hilog.info(DOMAIN, TAG, 'resolved form id: %{public}s', formId);
    AppStorage.setOrCreate<string>(WIDGET_FORM_ID, formId);
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/WidgetConfigPage');
  }
}
