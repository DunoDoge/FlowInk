import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import { NoteSection } from 'data';
import { Category } from 'domain';
import {
  drawerCategoryColor,
  drawerCategoryRowKey,
  drawerCategoryRows,
  shouldResetNavigation,
} from '../../main/ets/model/DrawerCategories';

/** 构造一个带计数的分类，颜色用带符号十进制 ARGB 存储（与数据层一致）。 */
function category(id: number, name: string, color: number, count: number): Category {
  const item = new Category(id, name, '', String(color | 0));
  item.count = count;
  return item;
}

/**
 * 抽屉分类行的规则，对应安卓 `CategoryMenuTask` / `CategoryBaseAdapter`：
 * 顺序、计数徽标开关与删除后的导航复位。
 *
 * 行为规格取自安卓测试：`DrawerMenusEspressoTest.categoriesMenuLoaded`（抽屉列出分类）、
 * `CategoryLifecycleTest.categoryColorChange` / `categoryDeletion`（长按编辑、删除后行消失）、
 * `CategoryMenuFooterTest.clickingSettingsFooterDoesNotCrash`（分类行与设置入口共存）。
 * 界面与设备层断言仍待 `entry/src/ohosTest` 补。
 */
export default function drawerCategoriesTest() {
  describe('DrawerCategoriesTest', () => {
    it('keepsCategoriesInDataOrder', 0, () => {
      // 数据层已按名称排好序；这里只验证不重排、不按计数过滤
      const rows = drawerCategoryRows([
        category(2, '工作', 0xFF2196F3, 3),
        category(1, '家庭', 0xFF4CAF50, 0),
        category(3, '学习', 0xFFFF5722, 7),
      ], true);
      eq(rows.length, 3, '全部分类都生成行');
      eq(rows[0].category.id, 2, '第一行保持输入顺序');
      eq(rows[1].category.id, 1, '第二行保持输入顺序');
      eq(rows[2].category.id, 3, '第三行保持输入顺序');
      eq(rows[1].category.name, '家庭', '名称原样带出');
      eq(rows[1].category.count, 0, '计数为 0 的分类仍然有行');
    });

    it('showsCountBadgeWhenEnabled', 0, () => {
      const rows = drawerCategoryRows([
        category(1, '工作', 0xFF2196F3, 3),
        category(2, '空分类', 0xFF4CAF50, 0),
      ], true);
      ok(rows[0].showBadge, '开启计数时显示徽标');
      ok(rows[1].showBadge, '计数为 0 时徽标仍然显示');
      eq(rows[1].category.count, 0, '徽标内容是 0');
    });

    it('hidesCountBadgeWhenDisabled', 0, () => {
      const rows = drawerCategoryRows([category(1, '工作', 0xFF2196F3, 3)], false);
      ok(!rows[0].showBadge, '关闭计数时不显示徽标');
      eq(rows[0].category.name, '工作', '图标与名称仍在（行本身保留）');
    });

    it('handlesAnEmptyCategoryList', 0, () => {
      eq(drawerCategoryRows([], true).length, 0, '没有分类时没有行');
    });

    it('parsesCategoryColorAndFallsBack', 0, () => {
      eq(drawerCategoryColor(category(1, '工作', 0xFF2196F3, 0)), 0xFF2196F3 | 0, '带符号十进制 ARGB');
      eq(drawerCategoryColor(category(2, '透明', 0x00000000, 0)), 0, '全透明颜色原样返回');
      const broken = new Category(3, '坏颜色', '', 'red');
      eq(drawerCategoryColor(broken), 0xFF000000, '认不出来的颜色回退到不透明黑');
    });

    it('resetsWhenDeletingTheCurrentCategory', 0, () => {
      ok(shouldResetNavigation(NoteSection.Category, 7, 7), '删掉正在浏览的分类要回笔记');
    });

    it('doesNotResetWhenDeletingAnotherCategory', 0, () => {
      ok(!shouldResetNavigation(NoteSection.Category, 7, 8), '删别的分类保持当前分类');
    });

    it('doesNotResetOutsideTheCategorySection', 0, () => {
      ok(!shouldResetNavigation(NoteSection.Notes, 7, 7), '在笔记分区删除分类不复位');
      ok(!shouldResetNavigation(NoteSection.Archive, 0, 7), '在归档分区删除分类不复位');
    });

    it('doesNotResetForAnInvalidDeletedId', 0, () => {
      // 删除流程只在拿到有效标识时才写库；0 表示没有真的删掉分类
      ok(!shouldResetNavigation(NoteSection.Category, 7, 0), '删除标识为 0 时保持当前导航');
    });

    it('doesNotResetWhenNoCategoryIsSelected', 0, () => {
      // 分类分区但当前标识为 0（例如刚复位过）：删除任何分类都不再触发复位
      ok(!shouldResetNavigation(NoteSection.Category, 0, 7), '当前没有选中分类时不复位');
    });

    it('changesTheRowKeyWhenCountChanges', 0, () => {
      // 只换数量而键不变时 ForEach 会复用旧行，徽标会停在旧计数
      const before = drawerCategoryRows([category(4, '工作', 0xFF2196F3, 0)], true)[0];
      const after = drawerCategoryRows([category(4, '工作', 0xFF2196F3, 2)], true)[0];
      ok(drawerCategoryRowKey(before, false) !== drawerCategoryRowKey(after, false), '计数变化后键要变');
    });

    it('changesTheRowKeyWhenEditingOrSelecting', 0, () => {
      const renamed = category(4, '工作', 0xFF2196F3, 0);
      const renamedRow = drawerCategoryRows([renamed], true)[0];
      const copy = category(4, '工作', 0xFF2196F3, 0).copy();
      copy.name = '工作记录';
      const nameRow = drawerCategoryRows([copy], true)[0];
      ok(drawerCategoryRowKey(renamedRow, false) !== drawerCategoryRowKey(nameRow, false), '改名后键要变');
      ok(drawerCategoryRowKey(nameRow, false) !== drawerCategoryRowKey(nameRow, true), '选中态变化后键要变');
      const noBadge = drawerCategoryRows([renamed], false)[0];
      ok(drawerCategoryRowKey(renamedRow, false) !== drawerCategoryRowKey(noBadge, false), '徽标开关变化后键要变');
    });
  });
}
