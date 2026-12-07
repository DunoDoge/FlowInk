import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import {
  ImmersiveSurface,
  immersiveEnabledFor,
  isImmersiveSurface,
  listItemKeepsCategoryBackground,
  searchBarImmersive,
  titleBarCategoryColorStyle,
} from '../../main/ets/model/ImmersiveRules';

/** 沉浸光感的启用范围与共存规则（任务组 13）。 */
export default function immersiveRulesTest() {
  describe('ImmersiveRulesTest', () => {
    it('enablesTheChromeSurfaces', 0, () => {
      // spec：标题栏、搜索区域、菜单、弹窗、轻提示、设置控件
      for (const surface of [ImmersiveSurface.TitleBar, ImmersiveSurface.SearchBar, ImmersiveSurface.Menu,
        ImmersiveSurface.Dialog, ImmersiveSurface.Toast, ImmersiveSurface.SettingsControl]) {
        ok(isImmersiveSurface(surface), `启用：${surface}`);
      }
    });

    it('neverEnablesContentSurfaces', 0, () => {
      // spec：列表内容区、编辑区、媒体上方不启用
      ok(!isImmersiveSurface(ImmersiveSurface.ListItem), '列表内容区不启用');
      ok(!isImmersiveSurface(ImmersiveSurface.EditorContent), '编辑区不启用');
      ok(!isImmersiveSurface(ImmersiveSurface.MediaOverlay), '媒体上方不启用');
      ok(!immersiveEnabledFor(ImmersiveSurface.ListItem, true), '即使开关打开也不启用');
    });

    it('followsTheSwitch', 0, () => {
      // spec：关闭开关后所有位置恢复普通样式
      ok(immersiveEnabledFor(ImmersiveSurface.Menu, true), '开关打开时启用');
      ok(!immersiveEnabledFor(ImmersiveSurface.Menu, false), '开关关闭后不启用');
      ok(!immersiveEnabledFor(ImmersiveSurface.Dialog, false), '弹窗同样');
      ok(searchBarImmersive(true), '搜索区域跟随开关');
      ok(!searchBarImmersive(false), '关闭后搜索区域也回落');
    });

    it('keepsCategoryColorOffTheMaterialTitleBar', 0, () => {
      // spec：分类颜色不铺在标题栏上，以色条呈现
      eq(titleBarCategoryColorStyle(true, 'complete'), 'strip', '完整模式下标题栏用色条');
      eq(titleBarCategoryColorStyle(true, 'list'), 'strip', '列表模式下也用色条');
      eq(titleBarCategoryColorStyle(false, 'complete'), 'none', '没有分类颜色时不显示');
      eq(titleBarCategoryColorStyle(true, 'disabled'), 'none', '禁用配色时不显示');
    });

    it('leavesListItemBackgroundsAlone', 0, () => {
      // spec：列表卡片的分类底色不受沉浸光感影响
      ok(listItemKeepsCategoryBackground(true, 'list'), '仅列表模式用底色');
      ok(listItemKeepsCategoryBackground(true, 'complete'), '完整模式用底色');
      ok(!listItemKeepsCategoryBackground(true, 'strip'), '仅色条时不用底色');
      ok(!listItemKeepsCategoryBackground(false, 'complete'), '没有颜色时不用');
    });
  });
}
