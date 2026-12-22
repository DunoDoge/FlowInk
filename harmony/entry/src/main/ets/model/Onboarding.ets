/**
 * 首次启动的导览与后续版本的更新日志。
 *
 * 是否自动显示只依赖几个布尔值/版本值，写成纯函数便于单测。调用方从生成的
 * BuildProfile.DEBUG 传入真实构建类型，不再通过版本号猜调试构建。
 */

/** 导览的页数。 */
export const TOUR_PAGES: number = 5;

/**
 * 首次启动是否自动显示流墨导览。本地 debug 构建跳过自动展示，release 与 AppTest
 * 构建按是否看过决定；设置中的主动重看不受此限制。
 */
export function shouldShowTour(tourComplete: boolean, isDebugBuild: boolean): boolean {
  return !isDebugBuild && !tourComplete;
}

/**
 * 是否需要自动显示更新日志。
 * @param lastVersion 上次运行并记下的版本；空字符串或旧设置默认值 "0" 表示没有记录
 * @param currentVersion 当前版本名
 * @param isDebugBuild 是否为本地开发调试构建
 * @param hasEarlierRelease 版本历史里是否已有更早版本；首个版本的全新安装不自动弹日志，
 *   但更新版本的首次安装和升级都要展示当前版本日志
 */
export function shouldShowChangelog(lastVersion: string, currentVersion: string, isDebugBuild: boolean,
  hasEarlierRelease: boolean = false): boolean {
  if (isDebugBuild) {
    return false;
  }
  if (lastVersion === currentVersion) {
    return false;
  }
  if (lastVersion === '' || lastVersion === '0') {
    return hasEarlierRelease;
  }
  return true;
}

/** 流墨导览的一页：自有标题、说明与配图资源名。 */
export class TourPage {
  titleResource: string = '';
  detailResource: string = '';
  imageResource: string = '';

  constructor(titleResource: string = '', detailResource: string = '', imageResource: string = '') {
    this.titleResource = titleResource;
    this.detailResource = detailResource;
    this.imageResource = imageResource;
  }
}

/** 五页流墨导览：先建立功能地图，不逐个教学，也不使用上游文案或图片。 */
export const TOUR_CONTENT: TourPage[] = [
  new TourPage('flowink_tour_welcome_title', 'flowink_tour_welcome_body', 'flowink_mark'),
  new TourPage('flowink_tour_capture_title', 'flowink_tour_capture_body', 'flowink_tour_capture'),
  new TourPage('flowink_tour_organize_title', 'flowink_tour_organize_body', 'flowink_tour_organize'),
  new TourPage('flowink_tour_remind_title', 'flowink_tour_remind_body', 'flowink_tour_remind'),
  new TourPage('flowink_tour_keep_title', 'flowink_tour_keep_body', 'flowink_tour_keep'),
];
