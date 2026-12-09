import { FormExtensionAbility, formBindingData } from '@kit.FormKit';
import { Want } from '@kit.AbilityKit';
import { getSetting, setSetting } from 'data';
import { SETTING_CARD_REGISTRY } from 'data';
import { fillCard } from '../common/CardRefresh';
import { CardRegistry } from '../model/CardRegistry';

/**
 * 卡片的表单能力（任务 11.1、11.2、13.4）：创建或刷新卡片时按卡片名读取数据并填入表单。
 * 简单卡片与列表卡片都显示工具条与笔记行（标题、正文、日期、分类色条、缩略图）。
 */
export default class EntryFormAbility extends FormExtensionAbility {
  onAddForm(want: Want): formBindingData.FormBindingData {
    const name = want.parameters === undefined || want.parameters === null
      ? 'simple'
      : String(want.parameters['ohos.extra.param.key.form_name']);
    const formId = want.parameters === undefined || want.parameters === null
      ? ''
      : String(want.parameters['ohos.extra.param.key.form_identity']);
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
