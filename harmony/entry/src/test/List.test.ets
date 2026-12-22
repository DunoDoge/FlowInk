import navigationTest from './model/Navigation.test';
import drawerCategoriesTest from './model/DrawerCategories.test';
import onboardingTest from './model/Onboarding.test';
import listModelTest from './model/ListModel.test';
import undoSearchTest from './model/UndoSearch.test';
import lockRulesTest from './model/LockRules.test';
import reminderRulesTest from './model/ReminderRules.test';
import reminderRegistryTest from './model/ReminderRegistry.test';
import notificationRulesTest from './model/NotificationRules.test';
import shareRulesTest from './model/ShareRules.test';
import cardRulesTest from './model/CardRules.test';
import cardRegistryTest from './model/CardRegistry.test';
import backupPlanTest from './model/BackupPlan.test';
import unlockPlanTest from './model/UnlockPlan.test';
import colorRulesTest from './model/ColorRules.test';
import cardEncodingTest from './model/CardEncoding.test';
import widgetTargetsTest from './model/WidgetTargets.test';
import fabMenuRulesTest from './model/FabMenuRules.test';
import localizationTest from './model/Localization.test';
import appSettingsSwitchTest from './model/AppSettingsSwitch.test';

/**
 * entry 模块的本地单测入口。
 *
 * hvigor 会为每个模块引用 src/test/List.test.ets，缺少该文件会让仓库级 `hvigorw test` 失败。
 * 界面层中不依赖系统 API 的纯逻辑（返回规则、分区与过滤状态的推导、引导与更新日志的判断、
 * 设置分组）放在这里；界面流程的等价用例在 src/ohosTest 的设备端套件。
 */
export default function testsuite() {
  navigationTest();
  drawerCategoriesTest();
  onboardingTest();
  listModelTest();
  undoSearchTest();
  lockRulesTest();
  reminderRulesTest();
  reminderRegistryTest();
  notificationRulesTest();
  shareRulesTest();
  cardRulesTest();
  cardRegistryTest();
  backupPlanTest();
  unlockPlanTest();
  colorRulesTest();
  cardEncodingTest();
  widgetTargetsTest();
  fabMenuRulesTest();
  localizationTest();
  appSettingsSwitchTest();
}
