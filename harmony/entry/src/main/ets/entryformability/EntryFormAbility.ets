import { FormExtensionAbility, formBindingData, formProvider } from '@kit.FormKit';
import { Want } from '@kit.AbilityKit';
import {
  NoteSection,
  SortColumn,
  getSetting,
  initializeDatabase,
  listNotes,
  setSetting,
  widgetConfig,
} from 'data';
import { SETTING_CARD_REGISTRY } from 'data';
import { CardNote, ListCardConfig, cardSignature, listCardNotes, simpleCardNote } from '../model/CardRules';
import { CardRegistry } from '../model/CardRegistry';
import { Note } from 'domain';

/**
 * 卡片的表单能力（任务 11.1、11.2）：创建或刷新卡片时按卡片名读取数据并填入表单。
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
    this.fill('simple', formId);
  }

  /** 读数据并更新对应表单。 */
  private async fill(name: string, formId: string): Promise<string> {
    try {
      await initializeDatabase(this.context);
      if (name === 'list') {
        return await this.fillList(formId);
      }
      return await this.fillSimple(formId);
    } catch (error) {
      // 取数失败时保留上一次的内容
      return '';
    }
  }

  private async fillSimple(formId: string): Promise<string> {
    const notes = await listNotes(NoteSection.Notes, SortColumn.LastModification, 0, false, Date.now());
    const card = simpleCardNote(notes);
    const shown: Note[] = [];
    if (card !== null) {
      const found = notes.find((note) => note.creation === card.noteId);
      if (found !== undefined) {
        shown.push(found);
      }
    }
    const signature = cardSignature(shown);
    const data: Record<string, string> = {};
    data['title'] = card === null ? 'FlowInk' : card.title;
    data['content'] = card === null ? '' : (card.masked ? '' : card.content);
    data['noteId'] = card === null ? '' : String(card.noteId);
    if (formId !== '') {
      await formProvider.updateForm(formId, formBindingData.createFormBindingData(data));
    }
    return signature;
  }

  private async fillList(formId: string): Promise<string> {
    const notes = await listNotes(NoteSection.Notes, SortColumn.LastModification, 0, false, Date.now());
    const config = formId === '' ? null : await widgetConfig(formId);
    const listConfig = new ListCardConfig();
    if (config !== null) {
      listConfig.categoryId = config.categoryId;
      listConfig.searchPattern = config.searchPattern;
    }
    const cards: CardNote[] = listCardNotes(notes, listConfig);
    const lines: string[] = [];
    const shown: Note[] = [];
    for (const card of cards) {
      lines.push(card.title);
      const found = notes.find((note) => note.creation === card.noteId);
      if (found !== undefined) {
        shown.push(found);
      }
    }
    const signature = cardSignature(shown);
    const data: Record<string, string> = {};
    data['title'] = 'FlowInk';
    data['items'] = lines.join('\n');
    if (formId !== '') {
      await formProvider.updateForm(formId, formBindingData.createFormBindingData(data));
    }
    return signature;
  }
}
