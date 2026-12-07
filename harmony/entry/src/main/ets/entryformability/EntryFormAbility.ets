import { FormExtensionAbility, formBindingData, formProvider } from '@kit.FormKit';
import { Want } from '@kit.AbilityKit';
import {
  NoteSection,
  SortColumn,
  initializeDatabase,
  listNotes,
  widgetConfig,
} from 'data';
import { CardNote, ListCardConfig, listCardNotes, simpleCardNote } from '../model/CardRules';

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
    this.fill(name, formId);
    return formBindingData.createFormBindingData({});
  }

  onFormEvent(formId: string, message: string): void {
    this.fill('simple', formId);
  }

  /** 读数据并更新对应表单。 */
  private async fill(name: string, formId: string): Promise<void> {
    try {
      await initializeDatabase(this.context);
      if (name === 'list') {
        await this.fillList(formId);
      } else {
        await this.fillSimple(formId);
      }
    } catch (error) {
      // 取数失败时保留上一次的内容
    }
  }

  private async fillSimple(formId: string): Promise<void> {
    const notes = await listNotes(NoteSection.Notes, SortColumn.LastModification, 0, false, Date.now());
    const card = simpleCardNote(notes);
    const data: Record<string, string> = {};
    data['title'] = card === null ? 'FlowInk' : card.title;
    data['content'] = card === null ? '' : (card.masked ? '' : card.content);
    data['noteId'] = card === null ? '' : String(card.noteId);
    if (formId !== '') {
      await formProvider.updateForm(formId, formBindingData.createFormBindingData(data));
    }
  }

  private async fillList(formId: string): Promise<void> {
    const notes = await listNotes(NoteSection.Notes, SortColumn.LastModification, 0, false, Date.now());
    const config = formId === '' ? null : await widgetConfig(formId);
    const listConfig = new ListCardConfig();
    if (config !== null) {
      listConfig.categoryId = config.categoryId;
      listConfig.searchPattern = config.searchPattern;
    }
    const cards: CardNote[] = listCardNotes(notes, listConfig);
    const lines: string[] = [];
    for (const card of cards) {
      lines.push(card.title);
    }
    const data: Record<string, string> = {};
    data['title'] = 'FlowInk';
    data['items'] = lines.join('\n');
    if (formId !== '') {
      await formProvider.updateForm(formId, formBindingData.createFormBindingData(data));
    }
  }
}
