import { describe, it } from '@ohos/hypium';
import { eq } from '../TestSupport';
import { Category, CategoryNameProblem, categoryNameProblem } from '../../main/ets/note/Category';

/**
 * 分类名称校验。没有对应的安卓测试类：安卓 `CategoryActivity.saveCategory` 只拦空名，
 * 重名规则是本端口新增的约束；行为取自 spec `note-organization` 的「分类的增删改」。
 */
export default function categoryTest() {
  const work = new Category(1, 'Work', '', '#111111');
  const travel = new Category(2, 'Travel', '', '#222222');
  const existing = [work, travel];

  describe('CategoryTest', () => {
    it('emptyNameIsRejected', 0, () => {
      eq(categoryNameProblem('', existing, null), CategoryNameProblem.Empty, '空名被拒绝');
    });

    it('whitespaceOnlyNameIsRejected', 0, () => {
      eq(categoryNameProblem('   ', existing, null), CategoryNameProblem.Empty, '全空白名称被拒绝');
    });

    it('newNameIsAccepted', 0, () => {
      eq(categoryNameProblem('Ideas', existing, null), CategoryNameProblem.None, '不重名的新名称可用');
    });

    it('creatingWithExistingNameIsDuplicate', 0, () => {
      eq(categoryNameProblem('Work', existing, null), CategoryNameProblem.Duplicate, '新建时与已有分类同名被拒绝');
    });

    it('surroundingWhitespaceIsIgnoredWhenComparing', 0, () => {
      eq(categoryNameProblem('  Work  ', existing, null), CategoryNameProblem.Duplicate, '首尾空白不参与重名比较');
    });

    it('comparisonIsCaseSensitive', 0, () => {
      eq(categoryNameProblem('work', existing, null), CategoryNameProblem.None, '大小写不同不算重名');
    });

    it('renamingToItsOwnNameIsAllowed', 0, () => {
      eq(categoryNameProblem('Work', existing, work.id), CategoryNameProblem.None, '编辑分类自身不算重名');
    });

    it('renamingToAnotherCategoryNameIsDuplicate', 0, () => {
      eq(categoryNameProblem('Travel', existing, work.id), CategoryNameProblem.Duplicate, '改名撞上其他分类被拒绝');
    });
  });
}
