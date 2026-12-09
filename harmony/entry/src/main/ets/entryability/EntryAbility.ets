import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { handleReminderLaunch } from './ReminderLaunch';
import { handleLaunch } from './ShareLaunch';

const DOMAIN: number = 0x0000;
const TAG: string = 'FlowInkAbility';

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onCreate');
    handleReminderLaunch(this.context, want);
    handleLaunch(this.context, want);
  }

  onNewWant(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onNewWant');
    handleReminderLaunch(this.context, want);
    handleLaunch(this.context, want);
  }

  onDestroy(): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, TAG, '%{public}s', 'Succeeded in loading the content.');
    });
    this.applySystemBarColors(windowStage);
  }

  /** 安卓版主题把状态栏与导航栏都设成 colorPrimaryDark，这里对齐。 */
  private applySystemBarColors(windowStage: window.WindowStage): void {
    const argb = this.context.resourceManager.getColorSync($r('app.color.colorPrimaryDark').id);
    const color = `#${argb.toString(16).padStart(8, '0').toUpperCase()}`;
    windowStage.getMainWindowSync().setWindowSystemBarProperties({
      statusBarColor: color,
      statusBarContentColor: '#FFFFFFFF',
      navigationBarColor: color,
      navigationBarContentColor: '#FFFFFFFF',
    });
  }

  onWindowStageDestroy(): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onForeground');
  }

  onBackground(): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onBackground');
  }
}
