import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import { Category, Note, Attachment, MIME_TYPE_IMAGE, MIME_TYPE_VIDEO } from 'domain';
import {
  ListCardConfig,
  MAX_DYNAMIC_SHORTCUTS,
  ShortcutCommand,
  ShortcutState,
  cardNoteOf,
  cardSignature,
  listCardNotes,
  shouldRefreshCard,
  shortcutCommand,
  simpleCardNote,
} from '../../main/ets/model/CardRules';

function note(id: number, title: string, modified: number): Note {
  const created = new Note();
  created.creation = id;
  created.title = title;
  created.content = `${title} 的正文`;
  created.lastModification = modified;
  return created;
}

/** 卡片与快捷方式的规则（任务组 11）。 */
export default function cardRulesTest() {
  describe('CardRulesTest', () => {
    it('showsTheMostRecentlyModifiedNote', 0, () => {
      // 任务 11.1：简单卡片
      const card = simpleCardNote([note(1, '旧的', 100), note(2, '新的', 300), note(3, '中间', 200)]);
      ok(card !== null, '有内容');
      eq(card?.noteId, 2, '最近修改的一条');
    });

    it('skipsArchivedAndTrashedNotes', 0, () => {
      const archived = note(1, '归档', 300);
      archived.archived = true;
      const trashed = note(2, '回收站', 400);
      trashed.trashed = true;
      ok(simpleCardNote([archived, trashed]) === null, '没有可显示的笔记');
    });

    it('masksLockedNotes', 0, () => {
      // 任务 11.4：卡片上锁定笔记只显示标题
      const locked = note(1, '机密', 100);
      locked.locked = true;
      const card = cardNoteOf(locked);
      ok(card.masked, '标记为遮蔽');
      eq(card.content, '', '不显示正文');
      eq(card.title, '机密', '标题照常显示');
    });

    it('neverFallsBackToCiphertextForLockedNotes', 0, () => {
      // 锁定笔记没填标题时不能拿 ENC1 正文兜底
      const locked = note(1, '', 100);
      locked.locked = true;
      locked.content = 'ENC1:abcdef';
      const card = cardNoteOf(locked);
      eq(card.title, '', '标题为空');
      ok(!card.title.includes('ENC1'), '不出现密文');
    });

    it('hidesThumbnailsForLockedNotes', 0, () => {
      const locked = note(1, '机密', 100);
      locked.locked = true;
      locked.addAttachment(new Attachment(1, 'photo.jpg', MIME_TYPE_IMAGE));
      const card = cardNoteOf(locked);
      eq(card.thumbnail, '', '锁定笔记不显示缩略图');
    });

    it('skipsVideoThumbnails', 0, () => {
      // 视频首帧不能直接当图片渲染
      const videoOnly = note(1, '视频', 100);
      videoOnly.addAttachment(new Attachment(1, 'clip.mp4', MIME_TYPE_VIDEO));
      eq(cardNoteOf(videoOnly).thumbnail, '', '只有视频时不取缩略图');

      const withImage = note(2, '图片', 200);
      withImage.addAttachment(new Attachment(2, 'clip.mp4', MIME_TYPE_VIDEO));
      withImage.addAttachment(new Attachment(3, 'photo.jpg', MIME_TYPE_IMAGE));
      eq(cardNoteOf(withImage).thumbnail, 'photo.jpg', '跳过视频取图片');
    });

    it('keepsTheCategoryColor', 0, () => {
      const work = new Category(1, '工作', '', '-16777216');
      const colored = note(1, '带分类', 100);
      colored.category = work;
      eq(cardNoteOf(colored).categoryColor, '#FF000000', '分类色转 ARGB');
    });

    it('filtersTheListCard', 0, () => {
      // 任务 11.2：列表卡片按配置筛选
      const work = new Category(1, '工作', '', '-16777216');
      const first = note(1, '买牛奶', 100);
      first.content = '买牛奶';
      const second = note(2, '写报告', 200);
      second.category = work;
      const config = new ListCardConfig();
      config.categoryId = 1;
      const filtered = listCardNotes([first, second], config);
      eq(filtered.length, 1, '只显示该分类');
      eq(filtered[0].noteId, 2, '分类匹配的一条');

      const search = new ListCardConfig();
      search.searchPattern = '牛奶';
      eq(listCardNotes([first, second], search).length, 1, '按文字筛选');

      const limited = new ListCardConfig();
      limited.limit = 1;
      eq(listCardNotes([first, second], limited).length, 1, '限制条数');
    });

    it('refreshesOnlyWhenTheSignatureChanges', 0, () => {
      // 任务 11.3：无实质变化不刷新
      const notes = [note(1, 'a', 100), note(2, 'b', 200)];
      const signature = cardSignature(notes);
      ok(!shouldRefreshCard(signature, [note(1, 'a', 100), note(2, 'b', 200)]), '内容没变不刷新');
      ok(shouldRefreshCard(signature, [note(1, 'a', 300), note(2, 'b', 200)]), '修改后刷新');
      ok(shouldRefreshCard(signature, [note(1, 'a', 100)]), '删除后刷新');
    });

    it('decidesShortcutCommands', 0, () => {
      // 任务 11.5：创建、启用、停用
      eq(shortcutCommand(ShortcutState.None, 0), ShortcutCommand.Create, '不存在时创建');
      eq(shortcutCommand(ShortcutState.Enabled, 1), ShortcutCommand.Disable, '已启用时停用');
      eq(shortcutCommand(ShortcutState.Disabled, 1), ShortcutCommand.Enable, '已停用时启用');
      eq(shortcutCommand(ShortcutState.None, MAX_DYNAMIC_SHORTCUTS), ShortcutCommand.None, '超过上限不再创建');
    });
  });
}
