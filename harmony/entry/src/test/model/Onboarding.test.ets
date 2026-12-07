import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import {
  TOUR_CONTENT,
  TOUR_PAGES,
  isDebugVersion,
  shouldShowChangelog,
  shouldShowTour,
} from '../../main/ets/model/Onboarding';
import { SETTINGS_GROUPS, allSettingKeys, missingSettingKeys } from '../../main/ets/model/SettingsGroups';
import { SETTINGS } from 'data';

/**
 * 引导、更新日志与设置页结构。引导与更新日志的判断与安卓版 IntroActivity、Changelog 一致
 * （任务 4.6、4.7）；设置分组对应任务 4.4。
 */
export default function onboardingTest() {
  describe('OnboardingTest', () => {
    it('showsTheTourOnFirstRun', 0, () => {
      ok(shouldShowTour(false, false), '首次运行显示引导');
      ok(!shouldShowTour(true, false), '看过之后不再显示');
      ok(!shouldShowTour(false, true), '开发调试版本不显示引导');
    });

    it('hasSixTourPages', 0, () => {
      eq(TOUR_PAGES, 6, '引导共六页');
      eq(TOUR_CONTENT.length, 6, '六页内容');
      for (const page of TOUR_CONTENT) {
        ok(page.titleResource !== '', '每页都有标题资源');
        ok(page.detailResource !== '', '每页都有说明资源');
      }
    });

    it('showsChangelogOnlyAfterAnUpgrade', 0, () => {
      ok(shouldShowChangelog('0.9.0', '1.0.0', false), '版本变化后显示');
      ok(!shouldShowChangelog('1.0.0', '1.0.0', false), '版本没变不显示');
      ok(!shouldShowChangelog('', '1.0.0', false), '首次运行不显示（刚看过引导）');
      ok(!shouldShowChangelog('0.9.0', '1.0.0', true), '开发调试版本不显示');
    });

    it('detectsDebugVersions', 0, () => {
      ok(isDebugVersion('0.1.0'), '0.x 视为开发调试版本');
      ok(isDebugVersion('1.0.0-debug'), '含 debug 的视为开发调试版本');
      ok(!isDebugVersion('1.0.0'), '正式版本');
    });

    it('hasTheSixSettingsGroups', 0, () => {
      // spec `app-settings`：数据、界面、导航、行为、通知、隐私，另有帮助与应用信息
      const titles = SETTINGS_GROUPS.map((group) => group.titleResource);
      for (const title of ['settings_screen_data', 'settings_screen_interface', 'settings_screen_navigation',
        'settings_screen_behaviors', 'settings_screen_notifications', 'settings_screen_privacy',
        'settings_category_about']) {
        ok(titles.includes(title), `有分组 ${title}`);
      }
    });

    it('showsEveryStoredSetting', 0, () => {
      // 数据层定义的设置项都要在设置页里出现
      const missing = missingSettingKeys(SETTINGS.map((spec) => spec.key));
      ok(missing.length === 0, `设置页缺少：${missing.join('、')}`);
    });

    it('hasNoRepeatedKeys', 0, () => {
      const keys = allSettingKeys();
      const seen = new Set<string>();
      for (const key of keys) {
        ok(!seen.has(key), `键重复：${key}`);
        seen.add(key);
      }
    });

    it('marksPasswordProtectedItems', 0, () => {
      const protectedKeys: string[] = [];
      for (const group of SETTINGS_GROUPS) {
        for (const item of group.items) {
          if (item.requiresPassword) {
            protectedKeys.push(item.key);
          }
        }
      }
      ok(protectedKeys.includes('settings_password'), '设置密码需要先输入旧密码');
      ok(protectedKeys.includes('settings_password_access'), '密码访问开关也受保护');
    });
  });
}
