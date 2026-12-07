/**
 * 首次启动的引导与升级后的更新日志（任务 4.6、4.7）。
 *
 * 安卓版用首选项 `pref_tour_complete` 记住引导是否看过，用 `settings_current_app_version`
 * 记住上次运行的版本，据此决定是否显示更新日志；开发调试版本不显示更新日志。
 * 这些判断都只依赖几个值，写成纯函数便于单测。
 */

/** 引导的页数。 */
export const TOUR_PAGES: number = 6;

/**
 * 首次启动是否显示引导。与安卓版一致：开发调试版本不显示，看过之后也不再显示。
 */
export function shouldShowTour(tourComplete: boolean, isDebugBuild: boolean): boolean {
  return !isDebugBuild && !tourComplete;
}

/**
 * 是否需要显示更新日志。
 * @param lastVersion 上次运行的版本名；空字符串表示第一次运行（刚看完引导，不再显示更新日志）
 * @param currentVersion 当前版本名
 * @param isDebugBuild 是否为开发调试版本
 */
export function shouldShowChangelog(lastVersion: string, currentVersion: string, isDebugBuild: boolean): boolean {
  if (isDebugBuild) {
    return false;
  }
  if (lastVersion === '') {
    return false;
  }
  return lastVersion !== currentVersion;
}

/** 版本名看起来像开发调试版本（含 debug 或版本号为 0.x）。 */
export function isDebugVersion(versionName: string): boolean {
  const lower = versionName.toLowerCase();
  return lower.includes('debug') || lower.startsWith('0.');
}

/** 引导的一页。 */
export class TourPage {
  titleResource: string = '';
  detailResource: string = '';

  constructor(titleResource: string = '', detailResource: string = '') {
    this.titleResource = titleResource;
    this.detailResource = detailResource;
  }
}

/** 引导的六页，与安卓版的 IntroSlide1–6 一一对应。 */
export const TOUR_CONTENT: TourPage[] = [
  new TourPage('tour_listactivity_intro_title', 'tour_listactivity_final_detail'),
  new TourPage('tour_listactivity_home_title', 'tour_listactivity_home_detail'),
  new TourPage('tour_listactivity_tag_title', 'tour_listactivity_tag_detail'),
  new TourPage('tour_detailactivity_attachment_title', 'tour_detailactivity_attachment_detail'),
  new TourPage('tour_detailactivity_links_title', 'tour_detailactivity_links_detail'),
  new TourPage('tour_listactivity_final_title', 'tour_community'),
];
