import { common } from '@kit.AbilityKit';
import {
  NoteSection,
  SortColumn,
  getBooleanSetting,
  getSetting,
  initializeDatabase,
  initializePreferences,
  listNotes,
  setSetting,
  widgetConfig,
} from 'data';
import { SETTING_CARD_REGISTRY, SETTING_PRETTIFIED_DATES } from 'data';
import { CardData, cardRows, pushCard } from './CardData';
import { CardNote, ListCardConfig, listCardNotes, simpleCardNote } from '../model/CardRules';
import { CardRegistry } from '../model/CardRegistry';
import { Note } from 'domain';

/**
 * 刷新已添加的卡片（任务 11.3）：数据变化后按实例比较内容签名，只更新变化了的卡片；
 * 没有任何实质变化时不调用系统接口。卡片实例由表单能力登记在首选项里。
 * 数据组装与表单能力共用 `CardData`（行格式、日期、缩略图、图片描述符）。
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
  const prettified = await getBooleanSetting(SETTING_PRETTIFIED_DATES);
  const prefix = context.resourceManager.getStringSync($r('app.string.last_update').id);
  let updated = 0;
  for (const entry of registry.entries) {
    const data = await dataOf(context, entry.formId, entry.name, notes, prefix, prettified);
    if (entry.signature === data.signature) {
      continue;
    }
    const pushed = await pushCard(context, entry.formId, data);
    if (pushed) {
      registry.upsert(entry.formId, entry.name, data.signature);
      updated++;
    }
  }
  if (updated > 0) {
    await setSetting(SETTING_CARD_REGISTRY, registry.encode());
  }
  return updated;
}

/** 读取数据并直接写入一个卡片实例（表单能力与配置页共用）。返回本次内容的签名。 */
export async function fillCard(context: common.Context, formId: string, name: string): Promise<string> {
  await initializePreferences(context);
  await initializeDatabase(context);
  const notes = await listNotes(NoteSection.Notes, SortColumn.LastModification, 0, false, Date.now());
  const prettified = await getBooleanSetting(SETTING_PRETTIFIED_DATES);
  const prefix = context.resourceManager.getStringSync($r('app.string.last_update').id);
  const data = await dataOf(context, formId, name, notes, prefix, prettified);
  await pushCard(context, formId, data);
  return data.signature;
}

async function dataOf(context: common.Context, formId: string, name: string, notes: Note[],
  prefix: string, prettified: boolean): Promise<CardData> {
  if (name !== 'list') {
    const card = simpleCardNote(notes);
    const cards: CardNote[] = card === null ? [] : [card];
    return cardRows(notes, cards, true, true, prefix, prettified);
  }
  const config = await widgetConfig(formId);
  const listConfig = new ListCardConfig();
  if (config !== null) {
    listConfig.categoryId = config.categoryId;
    listConfig.searchPattern = config.searchPattern;
  }
  const cards: CardNote[] = listCardNotes(notes, listConfig);
  const showThumbnails = config === null ? true : config.showThumbnails;
  const showTimestamps = config === null ? true : config.showTimestamps;
  return cardRows(notes, cards, showTimestamps, showThumbnails, prefix, prettified);
}
