import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import { Attachment, Category, Note } from 'domain';
import { NoteSection, SortColumn } from 'data';
import {
  BatchAction,
  ColorMode,
  ListItemOptions,
  SORT_OPTIONS,
  SwipeAction,
  ViewMode,
  argbCss,
  colorLuminance,
  colorModeOf,
  contrastOn,
  isBatchActionEnabled,
  listItemOf,
  parseArgb,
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
      eq(item.content, '', '不显示正文');
      ok(!item.showThumbnail, '不显示缩略图');
      eq(item.attachmentCount, 1, '附件数量照常统计');
    });

    it('showsContentOnlyInExpandedView', 0, () => {
      const visible = note('标题', '正文');
      const compact = listItemOf(visible, new ListItemOptions(), NOW);
      eq(compact.content, '', '紧凑视图不显示正文');
      const options = new ListItemOptions();
      options.viewMode = ViewMode.Expanded;
      eq(listItemOf(visible, options, NOW).content, '正文', '展开视图显示正文');
    });

    it('fallsBackToTheFirstContentLineAsTitle', 0, () => {
      const untitled = note('', '第一行\n第二行');
      eq(listItemOf(untitled, new ListItemOptions(), NOW).title, '第一行', '没有标题时用正文第一行');
    });

    it('formatsTimesAndBadges', 0, () => {
      const item_note = note('标题', '');
      item_note.checklist = true;
      item_note.content = '[x] a\n[ ] b\n[ ] c';
      item_note.alarm = String(NOW + 10 * 60 * 1000);
      item_note.longitude = 9.2;
      const item = listItemOf(item_note, new ListItemOptions(), NOW);
      eq(item.checklistText, '1/3', '清单进度');
      eq(item.reminderText, '10 minutes from now', '提醒的相对时间');
      ok(item.hasLocation, '有位置');
      ok(item.timeText.length > 0, '有修改时间文字');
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
      // 0xFF5722 的十进制表示
      withCategory.category = new Category(1, '工作', '', String(0xff5722 | 0));
      const options = new ListItemOptions();
      options.colorMode = ColorMode.List;
      const item = listItemOf(withCategory, options, NOW);
      eq(item.categoryColor, 0xff5722 | 0, '分类颜色');
      eq(item.background, '#ff5722', '列表背景色');
      eq(item.foreground, '#000000', '亮色背景上用深色文字');

      const disabled = new ListItemOptions();
      disabled.colorMode = ColorMode.Disabled;
      eq(listItemOf(withCategory, disabled, NOW).background, '', '禁用时不显示颜色');
    });

    it('computesContrastLikeAndroid', 0, () => {
      // 与安卓版 ColorsUtil 的公式一致：亮度超过 100 用深色文字
      eq(Math.round(colorLuminance(0xffffff)), 255, '白色');
      eq(Math.round(colorLuminance(0x000000)), 0, '黑色');
      eq(contrastOn(0xffffff), '#000000', '白底黑字');
      eq(contrastOn(0x000000), '#FFFFFF', '黑底白字');
      eq(argbCss(0xff5722), '#ff5722', '补足六位');
      eq(argbCss(0x00000a), '#00000a', '前导零');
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
