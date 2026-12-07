import { common } from '@kit.AbilityKit';
import { formBindingData, formProvider } from '@kit.FormKit';
import {
  NoteSection,
  SortColumn,
  getSetting,
  initializeDatabase,
  initializePreferences,
  listNotes,
  setSetting,
  widgetConfig,
} from 'data';
import { SETTING_CARD_REGISTRY } from 'data';
import { Note } from 'domain';
import {
  CardNote,
  ListCardConfig,
  cardSignature,
  listCardNotes,
  simpleCardNote,
} from '../model/CardRules';
import { CardEntry, CardRegistry } from '../model/CardRegistry';

/**
 * 刷新已添加的卡片（任务 11.3）：数据变化后按实例比较内容签名，只更新变化了的卡片；
 * 没有任何实质变化时不调用系统接口。卡片实例由表单能力登记在首选项里。
 */

/** 刷新全部已登记的卡片。返回实际更新的数量。 */
export async function refreshCards(context: common.Context): Promise<number> {
  await initializePreferences(context);
  const registry = CardRegistry.decode(await getSetting(SETTING_CARD_REGISTRY));
  if (registry.entries.length === 0) {
    return 0;
  }
  await initializeDatabase(context);
  const notes = await listNotes(NoteSection.Notes, SortColumn.LastModification, 0, false, Date.now());
  let updated = 0;
  for (const entry of registry.entries) {
    const data = entry.name === 'list'
      ? await listData(context, entry.formId, notes)
      : simpleData(notes);
    const signature = data.signature;
    if (entry.signature === signature) {
      continue;
    }
    try {
      const payload: Record<string, string> = {};
      payload['title'] = data.title;
      payload['content'] = data.content;
      payload['items'] = data.items;
      payload['noteId'] = data.noteId;
      await formProvider.updateForm(entry.formId, formBindingData.createFormBindingData(payload));
      registry.upsert(entry.formId, entry.name, signature);
      updated++;
    } catch (error) {
      // 卡片已被移除时忽略
    }
  }
  if (updated > 0) {
    await setSetting(SETTING_CARD_REGISTRY, registry.encode());
  }
  return updated;
}

/** 一件卡片要写入的数据与签名。 */
class CardPayload {
  title: string = 'FlowInk';
  content: string = '';
  items: string = '';
  noteId: string = '';
  signature: string = '';
}

function simpleData(notes: Note[]): CardPayload {
  const payload = new CardPayload();
  const card = simpleCardNote(notes);
  payload.title = card === null ? 'FlowInk' : card.title;
  payload.content = card === null ? '' : (card.masked ? '' : card.content);
  payload.noteId = card === null ? '' : String(card.noteId);
  payload.signature = cardSignature(card === null ? [] : [notes.find((note) => note.creation === card.noteId) ?? new Note()]);
  return payload;
}

async function listData(context: common.Context, formId: string, notes: Note[]): Promise<CardPayload> {
  const payload = new CardPayload();
  const config = await widgetConfig(formId);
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
    const note = notes.find((candidate) => candidate.creation === card.noteId);
    if (note !== undefined) {
      shown.push(note);
    }
  }
  payload.items = lines.join('\n');
  payload.signature = cardSignature(shown);
  return payload;
}
