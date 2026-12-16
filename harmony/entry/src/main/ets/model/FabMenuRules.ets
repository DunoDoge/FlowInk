/**
 * 列表页新建悬浮按钮的规则（安卓版 Fab.java 与 FloatingActionsMenu 1.10.1）：
 *
 * 1. “展开按钮的行为”默认关闭。关闭时短按切换展开/收起、长按直接新建文本笔记；
 *    开启时短按直接新建文本笔记、长按切换展开/收起。
 * 2. 菜单已经展开时，短按或长按都只收起菜单，不新建笔记。
 * 3. 三个子按钮同时开始、共享 300ms 动画时长。相机在菜单最上方，到主按钮的行程是
 *    文本笔记的三倍，所以视觉上相机最快、文本笔记最慢。
 * 4. 菜单尺寸、间距、边距和共享时长也集中在这里，页面不再维护同名资源或常量，
 *    调整几何后速度顺序和动画行程会自动一起更新。
 */

export enum FabGesture {
  ShortPress = 0,
  LongPress = 1,
}

export enum FabCommand {
  Expand = 0,
  Collapse = 1,
  OpenTextNote = 2,
}

export enum FabItem {
  Camera = 0,
  Checklist = 1,
  TextNote = 2,
}

/** 与安卓 FloatingActionsMenu 一致的动画总时长。 */
export const FAB_ANIMATION_DURATION: number = 300;

/**
 * FAB 的几何参数只在这里定义，页面直接用这些常量做布局和动画，
 * 不再另外维护同名 float 资源，避免尺寸和动画行程各改一处。
 */
export const FAB_MAIN_SIZE: number = 56;
export const FAB_MINI_SIZE: number = 40;
export const FAB_MINI_SPACING: number = 8;
export const FAB_EDGE_MARGIN: number = 8;
export const FAB_MINI_RIGHT_MARGIN: number = FAB_EDGE_MARGIN + (FAB_MAIN_SIZE - FAB_MINI_SIZE) / 2;
/** 子按钮 40vp 加 8vp 间距，一次行程为 48vp。 */
export const FAB_TRAVEL_STEP: number = FAB_MINI_SIZE + FAB_MINI_SPACING;

/** 根据设置、菜单状态和手势决定主按钮的动作。 */
export function fabCommand(expanded: boolean, expansionBehavior: boolean, gesture: FabGesture): FabCommand {
  if (expanded) {
    return FabCommand.Collapse;
  }
  if (gesture === FabGesture.ShortPress) {
    return expansionBehavior ? FabCommand.OpenTextNote : FabCommand.Expand;
  }
  return expansionBehavior ? FabCommand.Expand : FabCommand.OpenTextNote;
}

/** 子按钮收起时到主按钮的行程数：文本笔记 1、清单 2、相机 3。 */
export function fabTravelTrips(item: FabItem): number {
  switch (item) {
    case FabItem.Camera:
      return 3;
    case FabItem.Checklist:
      return 2;
    case FabItem.TextNote:
      return 1;
  }
}

/** 子按钮收起时的位移，单位 vp。 */
export function fabTravel(item: FabItem): number {
  return fabTravelTrips(item) * FAB_TRAVEL_STEP;
}

/**
 * 子按钮行最终的 bottom margin：主按钮底边距 + 主按钮高度 + 主/最小按钮的间距，
 * 再为比文本笔记更上方的每个行程加一个步长。
 */
export function fabMiniBottomMargin(item: FabItem): number {
  return FAB_EDGE_MARGIN + FAB_MAIN_SIZE + FAB_MINI_SPACING
    + (fabTravelTrips(item) - 1) * FAB_TRAVEL_STEP;
}
