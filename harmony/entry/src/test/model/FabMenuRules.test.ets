import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import {
  FAB_ANIMATION_DURATION,
  FAB_TRAVEL_STEP,
  FabCommand,
  FabGesture,
  FabItem,
  fabCommand,
  fabTravel,
  fabTravelTrips,
} from '../../main/ets/model/FabMenuRules';

/**
 * 列表页新建悬浮按钮的规则。
 * 安卓用例映射：FabLifecycleTest.fabOpenCloseTest（主按钮点击展开/收起）、
 * FabLifecycleTest.fabActionsTest（相机与清单子按钮可见）。
 * 安卓没有覆盖长按、展开按钮行为开关、动画行程速度的用例，相关用例在下面注明为“安卓无对应用例”。
 */
export default function fabMenuRulesTest() {
  describe('FabMenuRulesTest', () => {
    it('shortPressTogglesWhenExpansionBehaviorIsOff', 0, () => {
      // 安卓 FabLifecycleTest.fabOpenCloseTest：连续点击 fab_expand_menu_button
      eq(fabCommand(false, false, FabGesture.ShortPress), FabCommand.Expand, '关闭设置时短按展开');
      eq(fabCommand(true, false, FabGesture.ShortPress), FabCommand.Collapse, '展开后短按收起');
    });

    it('longPressOpensTextNoteWhenExpansionBehaviorIsOff', 0, () => {
      // 安卓无对应用例；长按规则取自 Fab.java 的 OnLongClickListener
      eq(fabCommand(false, false, FabGesture.LongPress), FabCommand.OpenTextNote, '关闭设置时长按新建文本笔记');
      eq(fabCommand(true, false, FabGesture.LongPress), FabCommand.Collapse, '展开后长按只收起');
    });

    it('shortPressOpensTextNoteWhenExpansionBehaviorIsOn', 0, () => {
      // 安卓无对应用例；设置与短按的分支取自 Fab.java 的构造函数
      eq(fabCommand(false, true, FabGesture.ShortPress), FabCommand.OpenTextNote, '开启设置时短按新建文本笔记');
      eq(fabCommand(true, true, FabGesture.ShortPress), FabCommand.Collapse, '展开后短按只收起');
    });

    it('longPressTogglesWhenExpansionBehaviorIsOn', 0, () => {
      // 安卓无对应用例；设置与长按的分支取自 Fab.java 的构造函数
      eq(fabCommand(false, true, FabGesture.LongPress), FabCommand.Expand, '开启设置时长按展开');
      eq(fabCommand(true, true, FabGesture.LongPress), FabCommand.Collapse, '展开后长按收起');
    });

    it('ordersTravelByMenuPosition', 0, () => {
      // 安卓 FabLifecycleTest.fabActionsTest 断言相机/清单子按钮可见；上下顺序取自 fab.xml
      eq(fabTravelTrips(FabItem.Camera), 3, '相机在最上方，行程最远');
      eq(fabTravelTrips(FabItem.Checklist), 2, '清单在中部');
      eq(fabTravelTrips(FabItem.TextNote), 1, '文本笔记在最下方，行程最近');
      ok(fabTravel(FabItem.Camera) > fabTravel(FabItem.Checklist), '相机行程大于清单');
      ok(fabTravel(FabItem.Checklist) > fabTravel(FabItem.TextNote), '清单行程大于文本笔记');
      eq(fabTravel(FabItem.Camera), FAB_TRAVEL_STEP * 3, '相机位移为三个行程');
    });

    it('keepsSpeedOrderWhenShareOneDuration', 0, () => {
      // 安卓无对应用例；共用时长与 ExpandInterpolator 取自 FloatingActionsMenu
      const cameraSpeed = fabTravel(FabItem.Camera) / FAB_ANIMATION_DURATION;
      const checklistSpeed = fabTravel(FabItem.Checklist) / FAB_ANIMATION_DURATION;
      const textSpeed = fabTravel(FabItem.TextNote) / FAB_ANIMATION_DURATION;
      ok(cameraSpeed > checklistSpeed, '相同总时长下相机平均速度最快');
      ok(checklistSpeed > textSpeed, '相同总时长下文本笔记平均速度最慢');
    });
  });
}
