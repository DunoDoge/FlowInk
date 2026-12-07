/**
 * 列表页的返回键规则（安卓版 MainActivity 的返回处理，任务 4.3）：
 *
 * 1. 新建按钮展开着：先收起
 * 2. 侧边栏开着：先关上
 * 3. 设置了“退出时打开侧边栏”：打开侧边栏
 * 4. 都不适用：退出应用
 *
 * 列表页之外（编辑页、设置页）的返回由各自页面处理：编辑页保存后返回，设置页直接返回。
 */

export enum BackAction {
  CollapseFab = 0,
  CloseDrawer = 1,
  OpenDrawer = 2,
  Exit = 3,
}

/** 判断返回键该做什么所需的状态。 */
export class BackState {
  /** 新建按钮是否展开（长按后出现子按钮）。 */
  fabExpanded: boolean = false;
  /** 侧边栏是否已经打开。 */
  drawerOpen: boolean = false;
  /** 设置里的“退出时打开侧边栏”。 */
  openDrawerOnExit: boolean = false;
}

/** 根据当前状态决定返回键的动作。 */
export function backAction(state: BackState): BackAction {
  if (state.fabExpanded) {
    return BackAction.CollapseFab;
  }
  if (state.drawerOpen) {
    return BackAction.CloseDrawer;
  }
  if (state.openDrawerOnExit) {
    return BackAction.OpenDrawer;
  }
  return BackAction.Exit;
}
