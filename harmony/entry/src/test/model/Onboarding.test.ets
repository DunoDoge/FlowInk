import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import {
  TOUR_CONTENT,
  TOUR_PAGES,
  shouldShowChangelog,
  shouldShowTour,
} from '../../main/ets/model/Onboarding';
import {
  SETTINGS_GROUPS,
  actionItems,
  allSettingKeys,
  missingSettingKeys,
} from '../../main/ets/model/SettingsGroups';
import { RELEASE_NOTES, releaseNoteForVersion } from '../../main/ets/model/ReleaseNotes';
import { SETTINGS } from 'data';

/**
 * 引导、更新日志与设置页结构。引导与更新日志的判断与安卓版 IntroActivity、Changelog 一致
 * （任务 4.6、4.7）；设置分组对应任务 4.4。
 */
export default function onboardingTest() {
  describe('OnboardingTest', () => {
    it('showsTheTourOnFirstRun', 0, () => {
      // 安卓无单测用例；来源：安卓 IntroActivity 的首次启动判断与本仓库 app-settings 规范
      ok(shouldShowTour(false, false), '首次运行显示引导');
      ok(!shouldShowTour(true, false), '看过之后不再显示');
      ok(!shouldShowTour(false, true), '开发调试版本不显示引导');
    });

    it('hasFiveFlowInkTourPages', 0, () => {
      // 安卓无对应用例；来源：flowink-localized-identity-and-help 的五页流墨导览设计与 app-settings 规范
      eq(TOUR_PAGES, 5, '流墨导览共五页');
      eq(TOUR_CONTENT.length, 5, '五页内容');
      for (const page of TOUR_CONTENT) {
        ok(page.titleResource.startsWith('flowink_'), '每页标题都用流墨自有键');
        ok(page.detailResource.startsWith('flowink_'), '每页说明都用流墨自有键');
        ok(page.imageResource.startsWith('flowink_'), '每页都有流墨自己的配图');
      }
    });

    it('showsChangelogAfterUpgradeOrNewerFirstInstall', 0, () => {
      // 安卓无对应用例；来源：安卓 Changelog 实现预期与本仓库 app-settings 更新日志规范
      ok(shouldShowChangelog('0.9.0', '1.0.0', false), '版本变化后显示');
      ok(!shouldShowChangelog('1.0.0', '1.0.0', false), '版本没变不显示');
      ok(!shouldShowChangelog('', '1.0.0', false, false), '首版首次安装不自动弹日志');
      ok(shouldShowChangelog('', '1.0.0', false, true), '更新版本首次安装展示当前版本日志');
      ok(!shouldShowChangelog('0', '0.1.0', false, false), '旧设置默认值 0 不算已升级版本');
      ok(shouldShowChangelog('0', '0.2.0', false, true), '从默认值 0 首次安装更新版本也显示日志');
      ok(!shouldShowChangelog('0.9.0', '1.0.0', true), '开发调试版本不显示');
    });

    it('usesExplicitBuildTypeInsteadOfVersionName', 0, () => {
      // 安卓无对应用例；来源：本仓库 app-settings 的构建类型与 AppTest 首次启动场景
      ok(!shouldShowTour(true, false), 'release 构建看过导览后不自动显示');
      ok(!shouldShowTour(false, true), 'debug 构建不自动显示导览');
      ok(shouldShowTour(false, false), 'release 构建首次启动显示导览');
      ok(shouldShowChangelog('0.1.0', '0.2.0', false), '0.x 的 release 构建升级后显示日志');
      ok(!shouldShowChangelog('0.1.0', '0.2.0', true), 'debug 构建不自动显示日志');
    });

    it('hasTheSixSettingsGroups', 0, () => {
      // spec `app-settings`：数据、界面、导航、行为、通知、隐私，另有帮助与应用信息
      const titles = SETTINGS_GROUPS.map((group) => group.titleResource);
      for (const title of ['settings_screen_data', 'settings_screen_interface', 'settings_screen_navigation',
        'settings_screen_behaviors', 'settings_screen_notifications', 'settings_screen_privacy',
        'flowink_help', 'flowink_about']) {
        ok(titles.includes(title), `有分组 ${title}`);
      }
    });

    it('hidesBetaAndUsesOwnedInfoEntries', 0, () => {
      // 安卓无对应用例；来源：flowink-localized-identity-and-help 的测试版分组显示条件与帮助入口规范
      const items = actionItems();
      ok(!items.some((item) => item.titleResource === 'settings_beta'), '当前不显示测试版入口');
      const help = items.find((item) => item.titleResource === 'flowink_help_manual');
      const tour = items.find((item) => item.titleResource === 'flowink_help_tour');
      ok(help !== undefined, '帮助包含在线用户手册');
      ok(tour !== undefined, '帮助包含应用导览');
      if (help !== undefined) {
        ok(help.titleResource.startsWith('flowink_'), '手册入口使用流墨自有文案');
      }
      if (tour !== undefined) {
        ok(tour.titleResource.startsWith('flowink_'), '导览入口使用流墨自有文案');
      }
    });

    it('hasOwnedReleaseNotesForCurrentVersion', 0, () => {
      // 安卓无对应用例；来源：flowink-localized-identity-and-help 的更新日志与 ReleaseNotes 设计
      ok(RELEASE_NOTES.length > 0, '更新日志有真实版本条目');
      ok(releaseNoteForVersion('0.1.0') !== null, '0.1.0 有流墨自己的更新条目');
      for (const note of RELEASE_NOTES) {
        ok(note.titleResource.startsWith('flowink_changelog_'), '版本标题使用自有键');
        ok(note.bulletResources.length > 0, '版本有至少一条变更');
        for (const key of note.bulletResources) {
          ok(key.startsWith('flowink_changelog_'), '更新条目使用自有键');
        }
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
