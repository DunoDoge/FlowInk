import { common } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { formBindingData, formProvider } from '@kit.FormKit';
import { i18n } from '@kit.LocalizationKit';
import { attachmentPath } from 'data';
import { Note } from 'domain';
import { CardNote, cardSignature } from '../model/CardRules';
import {
  CardRow,
  FIELD_SEPARATOR,
  ROW_SEPARATOR,
  cardDateText,
  encodeRows,
  sanitizeField,
} from '../model/CardEncoding';
import { localizedAppName } from './AppName';

/**
 * 卡片的数据组装（任务 11.1、11.2、13.4）：简单卡片与列表卡片共用一套行格式与图片传递方式。
 *
 * 行格式用不可见字符分隔（`\u001F` 字段、`\u001E` 行），避免正文里的换行破坏解析；
 * 缩略图通过 `formImages` 以文件描述符传给卡片，卡片侧用 `memory://键名` 渲染。
 * 编码规则在 `model/CardEncoding.ets`（有主机单测）。
 */
export { FIELD_SEPARATOR, ROW_SEPARATOR };

export class CardData {
  rows: CardRow[] = [];
  signature: string = '';
}

/** 按卡片条目组装行；缩略图与日期由配置控制。 */
export function cardRows(notes: Note[], cards: CardNote[], showDate: boolean, showThumbnail: boolean,
  prefix: string, prettified: boolean): CardData {
  const data = new CardData();
  const shown: Note[] = [];
  const locale = i18n.System.getAppPreferredLanguage();
  for (let i = 0; i < cards.length; i++) {
    const card = cards[i];
    const row = new CardRow();
    row.noteId = String(card.noteId);
    row.title = sanitizeField(card.title);
    row.content = sanitizeField(card.content);
    row.date = showDate ? cardDateText(prefix, card.lastModification, prettified, locale) : '';
    row.color = card.categoryColor;
    row.thumbnailPath = card.masked ? '' : card.thumbnail;
    row.image = showThumbnail && !card.masked && row.thumbnailPath !== '' ? `thumb${i}` : '';
    data.rows.push(row);
    const note = notes.find((candidate: Note) => candidate.creation === card.noteId);
    if (note !== undefined) {
      shown.push(note);
    }
  }
  data.signature = cardSignature(shown);
  return data;
}

class CardPayload {
  title: string = '';
  items: string = '';
  content: string = '';
  noteId: string = '';
  date: string = '';
  color: string = '';
  image: string = '';
  hasNote: string = '0';
  formImages: Record<string, number> = {};
}

/**
 * 把数据推给卡片实例。缩略图先打开成文件描述符放进 `formImages`，更新完成后关闭。
 * 失败时（卡片已被移除）静默忽略，由调用方决定是否继续。
 */
export async function pushCard(context: common.Context, formId: string, data: CardData): Promise<boolean> {
  const payload = new CardPayload();
  payload.title = localizedAppName(context);
  const files: fileIo.File[] = [];
  try {
    // 先开文件描述符：开不成的行清掉 image，再编码，避免 formImages 里留下空键
    for (const row of data.rows) {
      if (row.image === '' || row.thumbnailPath === '') {
        continue;
      }
      try {
        const file = fileIo.openSync(attachmentPath(context, row.thumbnailPath), fileIo.OpenMode.READ_ONLY);
        files.push(file);
        payload.formImages[row.image] = file.fd;
      } catch (error) {
        row.image = '';
      }
    }
    payload.items = encodeRows(data.rows);
    const first = data.rows.length > 0 ? data.rows[0] : null;
    payload.hasNote = first === null ? '0' : '1';
    if (first !== null) {
      payload.title = first.title;
      payload.content = first.content;
      payload.noteId = first.noteId;
      payload.date = first.date;
      payload.color = first.color;
      payload.image = first.image;
    }
    if (formId !== '') {
      await formProvider.updateForm(formId, formBindingData.createFormBindingData(payload));
    }
    return true;
  } catch (error) {
    return false;
  } finally {
    for (const file of files) {
      try {
        fileIo.closeSync(file);
      } catch (error) {
      }
    }
  }
}
