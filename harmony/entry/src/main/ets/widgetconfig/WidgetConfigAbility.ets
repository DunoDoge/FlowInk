import { UIAbility, Want } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';

/** 卡片配置页读取的卡片实例标识。 */
export const WIDGET_FORM_ID: string = 'flowink.widgetFormId';

/**
 * 卡片配置页（任务 13.4 的 WD-6）：对应安卓 WidgetConfigurationActivity。
 * 添加列表卡片或长按卡片选择编辑时，桌面按 form_config 的 formConfigAbility 拉起本 Ability，
 * 参数里带着卡片实例标识，配置页保存到 widget_config 后回到桌面。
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
    const formId = parameters === undefined || parameters === null
      || parameters['ohos.extra.param.key.form_identity'] === undefined
      ? '' : String(parameters['ohos.extra.param.key.form_identity']);
    AppStorage.setOrCreate<string>(WIDGET_FORM_ID, formId);
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/WidgetConfigPage');
  }
}
