import { FormExtensionAbility, formBindingData } from '@kit.FormKit';
import { Want } from '@kit.AbilityKit';
import { getSetting, initializePreferences, setSetting } from 'data';
import { SETTING_CARD_REGISTRY, SETTING_LAST_LIST_FORM_ID } from 'data';
import { fillCard } from '../common/CardRefresh';
import { CardRegistry } from '../model/CardRegistry';

/**
 * 卡片的表单能力（任务 11.1、11.2、13.4；本变更任务 5.2）：创建或刷新卡片时按卡片名读取数据并填入表单。
 * 简单卡片与列表卡片都显示工具条与笔记行（标题、正文、日期、分类色条、缩略图）。
 * 另外记录“最近添加的列表卡片”实例标识，供桌面长按“编辑”未带实例参数时兜底定位。
 */
export default class EntryFormAbility extends FormExtensionAbility {
  onAddForm(want: Want): formBindingData.FormBindingData {
    const name = want.parameters === undefined || want.parameters === null
      ? 'simple'
      : String(want.parameters['ohos.extra.param.key.form_name']);
    const formId = want.parameters === undefined || want.parameters === null
      ? ''
      : String(want.parameters['ohos.extra.param.key.form_identity']);
    if (name === 'list' && formId !== '') {
      this.rememberLastListForm(formId);
    }
    this.fill(name, formId).then((signature: string) => {
      if (formId !== '' && signature !== '') {
        this.register(formId, name, signature);
      }
    });
    return formBindingData.createFormBindingData({});
  }

  onRemoveForm(formId: string): void {
    this.unregister(formId);
  }

  /** 记下最近添加的列表卡片实例标识（长按“编辑”不带实例参数时用它兜底）。 */
  private async rememberLastListForm(formId: string): Promise<void> {
    try {
      await initializePreferences(this.context);
      await setSetting(SETTING_LAST_LIST_FORM_ID, formId);
    } catch (error) {
      // 记不下来只影响兜底路径，不阻断卡片创建
    }
  }

  /** 记下卡片实例与它当前的签名，供数据变化后按需刷新。 */
  private async register(formId: string, name: string, signature: string): Promise<void> {
    const registry = CardRegistry.decode(await getSetting(SETTING_CARD_REGISTRY));
    registry.upsert(formId, name, signature);
    await setSetting(SETTING_CARD_REGISTRY, registry.encode());
  }

  private async unregister(formId: string): Promise<void> {
    const registry = CardRegistry.decode(await getSetting(SETTING_CARD_REGISTRY));
    registry.remove(formId);
    await setSetting(SETTING_CARD_REGISTRY, registry.encode());
    // 兜底标识指向被移除的卡片时，长按“编辑”会静默保存到不存在的实例
    const lastFormId = await getSetting(SETTING_LAST_LIST_FORM_ID);
    if (lastFormId === formId) {
      await setSetting(SETTING_LAST_LIST_FORM_ID, '');
    }
  }

  onFormEvent(formId: string, message: string): void {
    this.refreshByName(formId);
  }

  private async refreshByName(formId: string): Promise<void> {
    const registry = CardRegistry.decode(await getSetting(SETTING_CARD_REGISTRY));
    const entry = registry.find(formId);
    await this.fill(entry === null ? 'simple' : entry.name, formId);
  }

  /** 读数据并更新对应表单。 */
  private async fill(name: string, formId: string): Promise<string> {
    try {
      return await fillCard(this.context, formId, name);
    } catch (error) {
      // 取数失败时保留上一次的内容
      return '';
    }
  }
}
