import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import {
  BackAction,
  BackState,
  backAction,
} from '../../main/ets/model/BackNavigation';
import {
  CategoryCount,
  MenuEntry,
  MenuOptions,
  SectionCount,
  buildMenu,
  entryIdOf,
  parseColor,
  sectionTitleResource,
  visibleEntries,
} from '../../main/ets/model/Navigation';
import { NoteSection } from 'data';

/**
 * 侧边栏与返回键的规则。返回键的部分对应安卓 BackNavigationTest 的两条用例；
 * 动态菜单与分类计数对应任务 4.2。
 */
export default function navigationTest() {
  describe('NavigationTest', () => {
    it('backCollapsesTheFabFirst', 0, () => {
      const state = new BackState();
      state.fabExpanded = true;
      state.drawerOpen = true;
      state.openDrawerOnExit = true;
      eq(backAction(state), BackAction.CollapseFab, '新建按钮展开时先收起');
    });

    it('backClosesTheDrawerBeforeLeaving', 0, () => {
      // 对应安卓 BackNavigationTest.backFromListOpensDrawerWhenEnabled 的前半段
      const state = new BackState();
      state.drawerOpen = true;
      state.openDrawerOnExit = true;
      eq(backAction(state), BackAction.CloseDrawer, '侧边栏开着时先关上');
    });

    it('backOpensTheDrawerOnExitWhenEnabled', 0, () => {
      // 对应安卓 BackNavigationTest.backFromListOpensDrawerWhenEnabled
      const state = new BackState();
      state.openDrawerOnExit = true;
      eq(backAction(state), BackAction.OpenDrawer, '设置了退出时打开侧边栏');
    });

    it('backExitsOtherwise', 0, () => {
      eq(backAction(new BackState()), BackAction.Exit, '没有可处理的就先退出');
    });

    it('showsEverySectionWhenNotDynamic', 0, () => {
      const options = new MenuOptions();
      options.dynamic = false;
      options.showUncategorized = true;
      const entries = buildMenu([], [], options);
      eq(entries.length, 5, '四个分区加未分类');
      ok(visibleEntries(entries).length === 5, '全部可见');
    });

    it('hidesEmptySectionsWhenDynamic', 0, () => {
      // 任务 4.2：分区为空时入口隐藏
      const sections: SectionCount[] = [];
      const notes = new SectionCount();
      notes.section = NoteSection.Notes;
      notes.count = 3;
      sections.push(notes);
      const options = new MenuOptions();
      options.dynamic = true;
      options.showUncategorized = true;
      const entries = buildMenu(sections, [], options);
      ok(visibleEntries(entries).length === 1, '只有笔记分区可见');
      eq(visibleEntries(entries)[0].section, NoteSection.Notes, '可见的是笔记分区');
    });

    it('keepsNotesVisibleWhenEmpty', 0, () => {
      // 安卓版 checkSkippableItem 没有笔记分区这一项
      const options = new MenuOptions();
      options.dynamic = true;
      options.showUncategorized = false;
      const visible = visibleEntries(buildMenu([], [], options));
      eq(visible.length, 1, '只有笔记分区可见');
      eq(visible[0].section, NoteSection.Notes, '可见的是笔记分区');
    });

    it('ordersSectionsLikeAndroid', 0, () => {
      // 安卓版 navigation_list：Notes、Archive、Reminders、Trash、Uncategorized
      const options = new MenuOptions();
      options.dynamic = false;
      options.showUncategorized = true;
      const ids = buildMenu([], [], options).map((entry: MenuEntry) => entry.section);
      eq(ids.join(','), [NoteSection.Notes, NoteSection.Archive, NoteSection.Reminders, NoteSection.Trash,
        NoteSection.Uncategorized].join(','), '分区顺序');
    });

    it('hidesUncategorizedUnlessEnabled', 0, () => {
      const sections: SectionCount[] = [];
      const uncategorized = new SectionCount();
      uncategorized.section = NoteSection.Uncategorized;
      uncategorized.count = 5;
      sections.push(uncategorized);
      const options = new MenuOptions();
      options.dynamic = true;
      options.showUncategorized = false;
      eq(visibleEntries(buildMenu(sections, [], options)).length, 1, '关掉开关后即使有笔记也不显示');
      options.showUncategorized = true;
      eq(visibleEntries(buildMenu(sections, [], options)).length, 2, '打开开关后显示');
    });

    it('listsCategoriesWithCountsAfterSections', 0, () => {
      const categories: CategoryCount[] = [];
      const work = new CategoryCount();
      work.categoryId = 7;
      work.name = '工作';
      work.color = '-16777216';
      work.count = 2;
      const empty = new CategoryCount();
      empty.categoryId = 8;
      empty.name = '空分类';
      empty.count = 0;
      categories.push(work, empty);
      const options = new MenuOptions();
      options.dynamic = true;
      options.showUncategorized = true;
      const entries = buildMenu([], categories, options);
      const visible = visibleEntries(entries);
      eq(visible.length, 2, '笔记分区加上有笔记的分类');
      eq(visible[1].categoryId, 7, '显示有笔记的分类');
      eq(visible[1].count, 2, '带上笔记数量');
      eq(visible[1].color, -16777216, '带上分类颜色');
      const ids = entries.map((entry: MenuEntry) => entry.id);
      ok(ids.indexOf('section:0') < ids.indexOf('category:7'), '分类排在分区之后');
    });

    it('buildsStableEntryIds', 0, () => {
      eq(entryIdOf(NoteSection.Notes, 0), 'section:0', '分区入口');
      eq(entryIdOf(NoteSection.Category, 7), 'category:7', '分类入口');
    });

    it('mapsSectionTitles', 0, () => {
      eq(sectionTitleResource(NoteSection.Notes), 'notes', '笔记');
      eq(sectionTitleResource(NoteSection.Archive), 'archive', '归档');
      eq(sectionTitleResource(NoteSection.Trash), 'trash', '回收站');
      eq(sectionTitleResource(NoteSection.Reminders), 'reminders', '提醒');
      eq(sectionTitleResource(NoteSection.Uncategorized), 'settings_show_uncategorized', '未分类');
    });

    it('parsesCategoryColors', 0, () => {
      eq(parseColor('-16777216'), -16777216, '带符号十进制');
      eq(parseColor(''), 0, '空字符串');
      eq(parseColor('red'), 0, '认不出来时用黑色');
    });
  });
}
