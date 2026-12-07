/**
 * 沉浸光感的规则（任务组 13）：哪些位置启用、内容区一律不启用、关闭开关后全部回落、
 * 分类颜色不以底色铺到标题栏上。都可以在主机上单测；材质本身由公共组件在界面层实现。
 */

/** 可以启用沉浸光感的位置。 */
export enum ImmersiveSurface {
  TitleBar = 0,
  SearchBar = 1,
  Menu = 2,
  Dialog = 3,
  Toast = 4,
  SettingsControl = 5,
  ListItem = 6,
  EditorContent = 7,
  MediaOverlay = 8,
}

/** 这些位置启用材质效果；内容区永远不启用（spec：不在内容区大范围启用）。 */
export function isImmersiveSurface(surface: ImmersiveSurface): boolean {
  switch (surface) {
    case ImmersiveSurface.TitleBar:
    case ImmersiveSurface.SearchBar:
    case ImmersiveSurface.Menu:
    case ImmersiveSurface.Dialog:
    case ImmersiveSurface.Toast:
    case ImmersiveSurface.SettingsControl:
      return true;
    default:
      return false;
  }
}

/** 某个位置这次要不要真的画材质：既要是可启用的位置，也要用户没有关闭开关。 */
export function immersiveEnabledFor(surface: ImmersiveSurface, switchOn: boolean): boolean {
  return switchOn && isImmersiveSurface(surface);
}

/**
 * 标题栏上分类颜色的呈现方式：不能铺底色，只能以色条或角标呈现（spec：与分类配色共存）。
 * 返回 'strip' 表示用色条，'none' 表示不显示。
 */
export function titleBarCategoryColorStyle(colorAvailable: boolean, colorMode: string): string {
  if (!colorAvailable || colorMode === 'disabled') {
    return 'none';
  }
  return 'strip';
}

/** 列表卡片的分类底色不受沉浸光感影响：只要配色是列表或完整，就照常使用底色。 */
export function listItemKeepsCategoryBackground(colorAvailable: boolean, colorMode: string): boolean {
  return colorAvailable && (colorMode === 'list' || colorMode === 'complete');
}

/** 搜索区域是否启用：与标题栏一致，跟随同一个开关。 */
export function searchBarImmersive(switchOn: boolean): boolean {
  return immersiveEnabledFor(ImmersiveSurface.SearchBar, switchOn);
}
