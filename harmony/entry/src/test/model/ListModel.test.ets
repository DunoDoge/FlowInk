import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import { Attachment, Category, Note } from 'domain';
import { NoteSection, SortColumn } from 'data';
import {
  BatchAction,
  ColorMode,
  DatePrefix,
  ListItemOptions,
  SORT_OPTIONS,
  SwipeAction,
  ViewMode,
  argbCss,
  colorLuminance,
  colorModeOf,
  contrastOn,
  displayContent,
  displayCopies,
  fabAllowed,
  isBatchActionEnabled,
  listItemOf,
  maskingStateOf,
  noteRowKey,
  parseArgb,
  saveSourceOf,
  showsArchive,
  showsUnarchive,
  sortColumnOf,
  swipeAction,
  usesCategoryBackground,
  usesCategoryStrip,
  viewModeOf,
} from '../../main/ets/model/ListModel';

const NOW = 1700000000000;

function note(title: string, content: string): Note {
  const note = new Note();
  note.creation = 1700000000000;
  note.lastModification = NOW - 3 * 24 * 60 * 60 * 1000;
  note.title = title;
  note.content = content;
  return note;
}

/**
 * 列表的展示与操作规则：视图模式、排序、锁定遮蔽、分类配色、滑动与批量操作。
 * 对应 spec `note-organization` 与 `app-settings` 的相关场景。
 */
export default function listModelTest() {
  describe('ListModelTest', () => {
    it('remembersTheViewMode', 0, () => {
      // 任务 5.1：展开与紧凑两种视图
      eq(viewModeOf(true), ViewMode.Expanded, '展开视图');
      eq(viewModeOf(false), ViewMode.Compact, '紧凑视图');
    });

    it('offersTheAndroidSortOptions', 0, () => {
      // 任务 5.2：排序，顺序与安卓版的可读名称数组一致
      eq(SORT_OPTIONS.length, 4, '四种排序');
      eq(SORT_OPTIONS[0].value, 'title', '按标题');
      eq(SORT_OPTIONS[1].value, 'creation', '按创建时间');
      eq(SORT_OPTIONS[2].value, 'last_modification', '按修改时间');
      eq(SORT_OPTIONS[3].value, 'alarm', '按提醒时间');
      for (let i = 0; i < SORT_OPTIONS.length; i++) {
        eq(SORT_OPTIONS[i].index, i, '菜单下标与数组一致');
      }
    });

    it('mapsSortSettingsToQueries', 0, () => {
      eq(sortColumnOf('title'), SortColumn.Title, '标题');
      eq(sortColumnOf('creation'), SortColumn.Creation, '创建时间');
      eq(sortColumnOf('last_modification'), SortColumn.LastModification, '修改时间');
      eq(sortColumnOf('alarm'), SortColumn.Reminder, '提醒时间');
      eq(sortColumnOf('未知'), SortColumn.Title, '认不出来时按标题');
    });

    it('masksLockedNotes', 0, () => {
      // 任务 5.2：锁定笔记在列表里隐藏正文与缩略图
      const locked = note('标题', '机密正文');
      locked.locked = true;
      locked.addAttachment(new Attachment(1, 'a.jpg', 'image/jpeg'));
      const options = new ListItemOptions();
      options.viewMode = ViewMode.Expanded;
      const item = listItemOf(locked, options, NOW);
      ok(item.masked, '标记为遮蔽');
      eq(item.title, '标题', '锁定笔记的标题原样显示');
      eq(item.content, '', '不显示正文');
      eq(item.thumbnailFile, '', '不显示缩略图');
      eq(item.attachmentCount, 1, '附件数量照常统计');
    });

    it('neverRendersStoredCiphertext', 0, () => {
      // 任务 3.1：displayContent 对 ENC1: 前缀返回空串，任何调用方都不会渲染密文
      const cipher = note('标题', 'ENC1:abcdef');
      cipher.locked = true;
      eq(displayContent(cipher), '', '密文返回空串');
      const options = new ListItemOptions();
      options.viewMode = ViewMode.Expanded;
      options.passwordAccess = true;
      const item = listItemOf(cipher, options, NOW);
      eq(item.content, '', '访问密码开启但正文是密文时也不显示密文');
      ok(item.masked, '解密失败按未解锁处理（标题可见、正文与缩略图遮蔽）');
    });

    it('masksWhenTheAccessPasswordIsOff', 0, () => {
      // spec `note-organization`：关闭访问密码后锁定笔记立即只显示标题
      const locked = note('标题', '明文正文');
      locked.locked = true;
      locked.addAttachment(new Attachment(1, 'a.jpg', 'image/jpeg'));
      const options = new ListItemOptions();
      options.viewMode = ViewMode.Expanded;
      options.passwordAccess = false;
      const item = listItemOf(locked, options, NOW);
      ok(item.masked, '关闭访问密码时遮蔽');
      eq(item.content, '', '不显示正文');
      eq(item.thumbnailFile, '', '不显示缩略图');
    });

    it('showsDecryptedContentWhenAccessIsUnlocked', 0, () => {
      // 任务 3.2：访问密码开启且已解锁时，展示副本里是明文
      const cipher = note('标题', 'ENC1:abcdef');
      cipher.locked = true;
      const decrypted = new Map<string, string>();
      decrypted.set('ENC1:abcdef', '机密正文');
      const copies = displayCopies([cipher], true, true, decrypted);
      eq(copies.length, 1, '每条笔记一份');
      eq(copies[0].content, '机密正文', '副本里是明文');
      eq(cipher.content, 'ENC1:abcdef', '原始笔记保持密文，不进入保存路径');
      const options = new ListItemOptions();
      options.viewMode = ViewMode.Expanded;
      options.passwordAccess = true;
      const item = listItemOf(copies[0], options, NOW);
      ok(!item.masked, '已解锁时不再遮蔽');
      eq(item.content, '机密正文', '列表显示解密后的正文');
    });

    it('keepsMaskingWhenDecryptionFailsOrAccessIsOff', 0, () => {
      // 任务 3.2：可解密→明文、不可解密→遮蔽、关闭访问密码→遮蔽
      const cipher = note('标题', 'ENC1:abcdef');
      cipher.locked = true;
      const failed = displayCopies([cipher], true, true, new Map<string, string>());
      eq(failed[0].content, 'ENC1:abcdef', '解密失败保持原样');
      const off = displayCopies([cipher], false, true, new Map<string, string>());
      eq(off[0].content, 'ENC1:abcdef', '关闭访问密码保持原样');
      const options = new ListItemOptions();
      options.viewMode = ViewMode.Expanded;
      options.passwordAccess = true;
      ok(listItemOf(failed[0], options, NOW).masked, '解密失败遮蔽');
      options.passwordAccess = false;
      ok(listItemOf(failed[0], options, NOW).masked, '关闭访问密码遮蔽');
    });

    it('changesTheRowKeyWithTheMaskingState', 0, () => {
      // 任务 3.3：行键包含访问密码开关与解锁态，切换后行立即重建
      const locked = note('标题', 'ENC1:abcdef');
      locked.locked = true;
      const off = maskingStateOf(false, true);
      const onLocked = maskingStateOf(true, false);
      const onUnlocked = maskingStateOf(true, true);
      ok(off !== onLocked, '开关状态不同');
      ok(onLocked !== onUnlocked, '解锁前后不同');
      ok(noteRowKey(locked, off) !== noteRowKey(locked, onLocked), '行键随开关变化');
      ok(noteRowKey(locked, onLocked) !== noteRowKey(locked, onUnlocked), '行键随解锁态变化');
      eq(noteRowKey(locked, off), noteRowKey(locked, off), '同一状态下行键稳定');
    });

    it('changesTheRowKeyWithTheCategoryColor', 0, () => {
      // 分类改色后笔记行的分类色条要重绘；行键不含分类色时 ForEach 会复用旧行
      const work = new Category(1, '工作', '', String(0xFFF44336 | 0));
      const red = note('标题', '正文');
      red.category = work;
      const recolored = work.copy();
      recolored.color = String(0xFF3F51B5 | 0);
      const blue = note('标题', '正文');
      blue.category = recolored;
      const off = maskingStateOf(false, true);
      ok(noteRowKey(red, off) !== noteRowKey(blue, off), '分类改色后行键要变');
      eq(noteRowKey(red, off), noteRowKey(red, off), '同一颜色下行键稳定');
    });

    it('doesNotHidePlainTextThatStartsWithTheEnvelopeMarker', 0, () => {
      // ENC1: 只是锁定密文的约定前缀；非锁定笔记里的同名文本不能被误判
      const plain = note('标题', 'ENC1:这不是密文');
      eq(displayContent(plain), 'ENC1:这不是密文', '非锁定笔记照常显示');
      const options = new ListItemOptions();
      options.viewMode = ViewMode.Expanded;
      eq(listItemOf(plain, options, NOW).content, 'ENC1:这不是密文', '列表不误判');
    });

    it('resolvesTheRawNoteForSaveActions', 0, () => {
      // 回归：列表行拿到解密副本时，归档/回收站/移除分类必须按标识取回原始密文笔记
      const cipher = note('标题', 'ENC1:abcdef');
      cipher.locked = true;
      const decrypted = new Map<string, string>();
      decrypted.set('ENC1:abcdef', '机密正文');
      const copy = displayCopies([cipher], true, true, decrypted)[0];
      eq(copy.content, '机密正文', '行拿到的是展示副本');
      const raw = saveSourceOf([cipher], copy);
      eq(raw === null ? '' : raw.content, 'ENC1:abcdef', '保存路径必须取回原始笔记');
      ok(saveSourceOf([], copy) === null, '找不到对应原始笔记时不保存');
    });

    it('showsContentOnlyInExpandedView', 0, () => {
      const visible = note('标题', '正文');
      const compact = listItemOf(visible, new ListItemOptions(), NOW);
      eq(compact.content, '', '紧凑视图不显示正文');
      const options = new ListItemOptions();
      options.viewMode = ViewMode.Expanded;
      eq(listItemOf(visible, options, NOW).content, '正文', '展开视图显示正文');
    });

    it('keepsTheTitleVerbatim', 0, () => {
      // 安卓版 TextHelper.parseTitleAndContent：标题原样显示，不拿正文首行兜底
      const untitled = note('', '第一行\n第二行');
      eq(listItemOf(untitled, new ListItemOptions(), NOW).title, '', '没有标题就是空标题');
    });

    it('rendersChecklistMarksAsSymbols', 0, () => {
      // 清单在列表里把 “[x] ”“ [ ] ” 换成符号，与安卓版 Html.fromHtml 的结果一致
      const list = note('清单', '[x] 牛奶\n[ ] 面包\n[ ] 鸡蛋');
      list.checklist = true;
      const options = new ListItemOptions();
      options.viewMode = ViewMode.Expanded;
      eq(listItemOf(list, options, NOW).content, '\u2713 牛奶\n\u25FB 面包\n\u25FB 鸡蛋', '清单符号');
    });

    it('prefixesTheDateBySortColumn', 0, () => {
      // 安卓版 TextHelper.getDateText：按排序方式决定显示哪个时间、带什么说明
      const item_note = note('标题', '');
      item_note.creation = NOW - 5 * 24 * 60 * 60 * 1000;
      item_note.alarm = String(NOW + 10 * 60 * 1000);

      const byModification = new ListItemOptions();
      eq(listItemOf(item_note, byModification, NOW).timePrefix, DatePrefix.LastUpdate, '默认按修改时间');
      eq(listItemOf(item_note, byModification, NOW).timeText, '3 days ago', '修改时间');

      const byCreation = new ListItemOptions();
      byCreation.sortColumn = SortColumn.Creation;
      eq(listItemOf(item_note, byCreation, NOW).timePrefix, DatePrefix.Creation, '按创建时间');
      eq(listItemOf(item_note, byCreation, NOW).timeText, '5 days ago', '创建时间');

      const byReminder = new ListItemOptions();
      byReminder.sortColumn = SortColumn.Reminder;
      const withAlarm = listItemOf(item_note, byReminder, NOW);
      eq(withAlarm.timePrefix, DatePrefix.AlarmSetOn, '按提醒时间');
      ok(withAlarm.timeText.length > 0, '提醒时间是完整的日期时间');

      const withoutAlarm = new ListItemOptions();
      withoutAlarm.sortColumn = SortColumn.Reminder;
      const noAlarm = listItemOf(note('标题', ''), withoutAlarm, NOW);
      eq(noAlarm.timePrefix, DatePrefix.NoReminderSet, '没有提醒');
      eq(noAlarm.timeText, '', '没有提醒时不显示时间');
    });

    it('marksRemindersAndAttachments', 0, () => {
      const item_note = note('标题', '');
      item_note.alarm = String(NOW + 10 * 60 * 1000);
      item_note.longitude = 9.2;
      item_note.addAttachment(new Attachment(1, 'a.jpg', 'image/jpeg'));
      const options = new ListItemOptions();
      options.viewMode = ViewMode.Expanded;
      const item = listItemOf(item_note, options, NOW);
      ok(item.hasReminder, '有提醒');
      ok(item.hasLocation, '有位置');
      eq(item.thumbnailFile, 'a.jpg', '用第一张图片附件作缩略图');
    });

    it('showsNoThumbnailForNonImageAttachments', 0, () => {
      const audio = note('标题', '');
      audio.addAttachment(new Attachment(1, 'a.amr', 'audio/amr'));
      const options = new ListItemOptions();
      options.viewMode = ViewMode.Expanded;
      eq(listItemOf(audio, options, NOW).thumbnailFile, '', '录音没有缩略图');

      const video = note('视频', '');
      video.addAttachment(new Attachment(2, 'clip.mp4', 'video/mp4'));
      eq(listItemOf(video, options, NOW).thumbnailFile, '', '视频不能直接用 Image 渲染');
    });

    it('hidesTheFabInActionModesAndArchiveSections', 0, () => {
      ok(fabAllowed(NoteSection.Notes, 0, false, false), '普通列表可新建');
      ok(!fabAllowed(NoteSection.Notes, 1, false, false), '多选时隐藏');
      ok(!fabAllowed(NoteSection.Notes, 0, true, false), '撤销条出现时隐藏');
      ok(!fabAllowed(NoteSection.Notes, 0, false, true), '抽屉打开时隐藏');
      ok(!fabAllowed(NoteSection.Archive, 0, false, false), '归档分区隐藏');
      ok(!fabAllowed(NoteSection.Reminders, 0, false, false), '提醒分区隐藏');
      ok(!fabAllowed(NoteSection.Trash, 0, false, false), '回收站隐藏');
    });

    it('decidesArchiveEntriesPerSelection', 0, () => {
      ok(showsArchive(NoteSection.Notes, 2, false), '笔记分区多选可归档');
      ok(showsArchive(NoteSection.Notes, 1, false), '单选未归档可归档');
      ok(!showsArchive(NoteSection.Notes, 1, true), '单选已归档不再显示归档');
      ok(!showsArchive(NoteSection.Archive, 1, false), '归档分区不显示归档');
      ok(!showsArchive(NoteSection.Trash, 1, false), '回收站不显示归档');

      ok(showsUnarchive(NoteSection.Archive, 1, true), '归档分区可取消归档');
      ok(!showsUnarchive(NoteSection.Archive, 1, false), '未归档不显示取消归档');
      ok(showsUnarchive(NoteSection.Category, 2, false), '分类分区多选可取消归档');
      ok(!showsUnarchive(NoteSection.Notes, 1, true), '笔记分区不显示取消归档');
    });

    it('mapsTheFourColorModes', 0, () => {
      // 任务 5.3：分类配色
      eq(colorModeOf('disabled'), ColorMode.Disabled, '禁用');
      eq(colorModeOf('strip'), ColorMode.Strip, '仅色条');
      eq(colorModeOf('list'), ColorMode.List, '仅列表');
      eq(colorModeOf('complete'), ColorMode.Complete, '完整');
      eq(colorModeOf(''), ColorMode.Strip, '默认仅色条');
      ok(usesCategoryStrip(ColorMode.Strip) && usesCategoryStrip(ColorMode.Complete), '色条');
      ok(!usesCategoryStrip(ColorMode.List) && !usesCategoryStrip(ColorMode.Disabled), '列表模式与禁用不显示色条');
      ok(usesCategoryBackground(ColorMode.List) && usesCategoryBackground(ColorMode.Complete), '列表背景');
      ok(!usesCategoryBackground(ColorMode.Strip) && !usesCategoryBackground(ColorMode.Disabled), '只有色条与禁用不用背景');
    });

    it('appliesCategoryColorsToListItems', 0, () => {
      const withCategory = note('标题', '');
      // 0xFFFF5722 的十进制表示
      withCategory.category = new Category(1, '工作', '', String(0xFFFF5722 | 0));
      const options = new ListItemOptions();
      options.colorMode = ColorMode.List;
      const item = listItemOf(withCategory, options, NOW);
      eq(item.categoryColor, 0xFFFF5722 | 0, '分类颜色');
      eq(item.background, '#ff5722', '列表背景色');
      eq(item.foreground, '#000000', '亮色背景上用深色文字');

      const disabled = new ListItemOptions();
      disabled.colorMode = ColorMode.Disabled;
      eq(listItemOf(withCategory, disabled, NOW).background, '', '禁用时不显示颜色');
    });

    it('appliesTranslucentCategoryBackground', 0, () => {
      const withCategory = note('半透明', '');
      withCategory.category = new Category(2, '工作', '', String(0x80795548 | 0));
      const options = new ListItemOptions();
      options.colorMode = ColorMode.List;
      const item = listItemOf(withCategory, options, NOW);
      eq(item.categoryColor, 0x80795548 | 0, '分类颜色保留 alpha');
      eq(item.background, '#80795548', '列表背景保留 alpha');
    });

    it('computesContrastLikeAndroid', 0, () => {
      // 与安卓版 ColorsUtil 的公式一致：亮度超过 100 用深色文字
      eq(Math.round(colorLuminance(0xffffff)), 255, '白色');
      eq(Math.round(colorLuminance(0x000000)), 0, '黑色');
      eq(contrastOn(0xffffff), '#000000', '白底黑字');
      eq(contrastOn(0x000000), '#FFFFFF', '黑底白字');
      eq(argbCss(0xFFFF5722), '#ff5722', '补足六位');
      eq(argbCss(0xFF00000A), '#00000a', '前导零');
      eq(argbCss(0x80ff5722), '#80FF5722', '半透明保留 alpha');
      eq(argbCss(0x00ffffff), '#00FFFFFF', '全透明');
      ok(parseArgb('红色') === null, '认不出来的颜色');
    });

    it('decidesSwipeActionsPerSection', 0, () => {
      // 任务 5.5：四个滑动场景
      eq(swipeAction(NoteSection.Notes, true, false), SwipeAction.Archive, '笔记分区默认归档');
      eq(swipeAction(NoteSection.Notes, true, true), SwipeAction.Trash, '开启滑动进回收站后移入回收站');
      eq(swipeAction(NoteSection.Archive, true, false), SwipeAction.Trash, '归档里滑动移入回收站');
      eq(swipeAction(NoteSection.Trash, true, false), SwipeAction.Restore, '回收站里滑动恢复');
      eq(swipeAction(NoteSection.Category, true, false), SwipeAction.RemoveCategory, '分类里滑动移除分类');
      eq(swipeAction(NoteSection.Uncategorized, true, false), SwipeAction.None, '未分类分区不能滑动');
      eq(swipeAction(NoteSection.Notes, false, false), SwipeAction.None, '关掉滑动后什么都不做');
    });

    it('gatesBatchActions', 0, () => {
      // 任务 5.4：批量操作的可用性
      ok(isBatchActionEnabled(BatchAction.SelectAll, 0, false, false), '没有选中时只有全选可用');
      ok(!isBatchActionEnabled(BatchAction.Archive, 0, false, false), '没有选中时不能归档');
      ok(!isBatchActionEnabled(BatchAction.Share, 2, false, false), '分享只在单选时可用');
      ok(isBatchActionEnabled(BatchAction.Share, 1, false, false), '单选可以分享');
      ok(!isBatchActionEnabled(BatchAction.Merge, 1, false, false), '合并需要两条以上');
      ok(isBatchActionEnabled(BatchAction.Merge, 2, false, false), '两条可以合并');
      ok(!isBatchActionEnabled(BatchAction.Archive, 2, true, false), '含锁定笔记且未验证密码时不能归档');
      ok(!isBatchActionEnabled(BatchAction.Categorize, 2, true, false), '含锁定笔记且未验证密码时不能改分类');
      ok(isBatchActionEnabled(BatchAction.Archive, 2, true, true), '验证密码后可以归档');
      ok(isBatchActionEnabled(BatchAction.SelectAll, 2, true, false), '全选不受密码限制');
      ok(isBatchActionEnabled(BatchAction.Merge, 2, true, false), '合并不受密码限制');
    });
  });
}
