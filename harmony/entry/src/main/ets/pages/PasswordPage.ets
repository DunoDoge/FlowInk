import { common } from '@kit.AbilityKit';
import { promptAction } from '@kit.ArkUI';
import { AppTitleBar } from '../components/CommonComponents';
import {
  changePassword,
  getBooleanSetting,
  getSetting,
  hasPassword,
  initializePreferences,
  removePassword,
  setPassword,
  setSetting,
  unlockWithPassword,
} from 'data';
import { SETTING_PASSWORD, SETTING_PASSWORD_ANSWER, SETTING_PASSWORD_QUESTION } from 'data';
import { md5Hex } from 'domain';
import { PasswordCheck, validateNewPassword } from '../model/LockRules';

/**
 * 密码管理页（任务 8.1）：设置、修改、移除密码，以及用密保答案重置。
 *
 * 密码本身只存不补零的 MD5（与安卓版一致，备份导出时要用）；正文的加解密用数据层的
 * AES-256-GCM 与数据密钥，改密码只重新封装数据密钥。
 */
@Entry
@ComponentV2
struct PasswordPage {
  @Local hasPasswordSet: boolean = false;
  @Local password: string = '';
  @Local confirmation: string = '';
  @Local question: string = '';
  @Local answer: string = '';
  @Local oldPassword: string = '';
  @Local unlocking: boolean = false;
  private appContext: common.UIAbilityContext | null = null;

  aboutToAppear(): void {
    this.load();
  }

  private async load(): Promise<void> {
    this.appContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
    await initializePreferences(this.appContext);
    this.hasPasswordSet = await hasPassword(this.appContext);
    const params = this.getUIContext().getRouter().getParams() as PasswordParams;
    this.unlocking = params !== undefined && params !== null && (params.unlock ?? false);
    this.question = await getSetting(SETTING_PASSWORD_QUESTION);
  }

  build() {
    Column() {
      AppTitleBar({
        title: $r('app.string.settings_password'),
        showBack: !this.unlocking,
        onBack: () => {
          this.getUIContext().getRouter().back();
        },
      })

      Scroll() {
        Column() {
          if (!this.hasPasswordSet) {
            this.section($r('app.string.settings_password'))
            this.passwordField($r('app.string.password'), (value: string) => {
              this.password = value;
            })
            this.passwordField($r('app.string.confirm_password'), (value: string) => {
              this.confirmation = value;
            })
            this.passwordField($r('app.string.password_question'), (value: string) => {
              this.question = value;
            })
            this.passwordField($r('app.string.password_answer'), (value: string) => {
              this.answer = value;
            })
            Button($r('app.string.ok'))
              .width('100%')
              .margin({ top: 16 })
              .onClick(() => {
                this.createPassword();
              })
          } else {
            this.section($r('app.string.settings_password'))
            if (this.unlocking) {
              this.passwordField($r('app.string.password'), (value: string) => {
                this.oldPassword = value;
              })
              Button($r('app.string.ok'))
                .width('100%')
                .margin({ top: 16 })
                .onClick(() => {
                  this.unlock();
                })
            } else {
              this.passwordField($r('app.string.old_password'), (value: string) => {
                this.oldPassword = value;
              })
              this.passwordField($r('app.string.password'), (value: string) => {
                this.password = value;
              })
              this.passwordField($r('app.string.confirm_password'), (value: string) => {
                this.confirmation = value;
              })
              Row() {
                Button($r('app.string.cancel'))
                  .buttonStyle(ButtonStyleMode.TEXTUAL)
                  .onClick(() => {
                    this.remove();
                  })
                Blank()
                Button($r('app.string.ok'))
                  .onClick(() => {
                    this.updatePassword();
                  })
              }
              .width('100%')
              .margin({ top: 16 })
            }
          }
        }
        .width('100%')
        .padding(16)
      }
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  section(title: Resource) {
    Text(title)
      .fontSize(14)
      .fontColor($r('sys.color.ohos_id_color_secondary'))
      .width('100%')
      .margin({ bottom: 8 })
  }

  @Builder
  passwordField(placeholder: Resource, onChange: (value: string) => void) {
    TextInput({ placeholder: placeholder })
      .type(InputType.Password)
      .height(40)
      .margin({ bottom: 8 })
      .onChange((value: string) => {
        onChange(value);
      })
  }

  /** 首次设置密码：存密码与密保答案的 MD5，并生成数据密钥。 */
  private async createPassword(): Promise<void> {
    const check = validateNewPassword(this.password, this.confirmation, this.answer);
    if (check !== PasswordCheck.Ok) {
      promptAction.showToast({ message: this.messageOf(check) });
      return;
    }
    if (this.appContext === null) {
      return;
    }
    await setPassword(this.appContext, this.password);
    await setSetting(SETTING_PASSWORD, md5Hex(this.password));
    await setSetting(SETTING_PASSWORD_QUESTION, this.question);
    await setSetting(SETTING_PASSWORD_ANSWER, md5Hex(this.answer));
    this.password = '';
    this.confirmation = '';
    this.answer = '';
    this.hasPasswordSet = true;
    promptAction.showToast({ message: $r('app.string.password_successfully_changed') });
    this.getUIContext().getRouter().back();
  }

  /** 修改密码：验证旧密码后重新封装数据密钥，并更新 MD5。 */
  private async updatePassword(): Promise<void> {
    const check = validateNewPassword(this.password, this.confirmation, this.answer === '' ? '（沿用）' : this.answer);
    if (check !== PasswordCheck.Ok && check !== PasswordCheck.AnswerMissing) {
      promptAction.showToast({ message: this.messageOf(check) });
      return;
    }
    if (this.appContext === null) {
      return;
    }
    const changed = await changePassword(this.appContext, this.oldPassword, this.password);
    if (!changed) {
      promptAction.showToast({ message: $r('app.string.wrong_password') });
      return;
    }
    await setSetting(SETTING_PASSWORD, md5Hex(this.password));
    this.password = '';
    this.confirmation = '';
    this.oldPassword = '';
    promptAction.showToast({ message: $r('app.string.password_successfully_changed') });
    this.getUIContext().getRouter().back();
  }

  /** 移除密码：解锁后删除数据密钥的封装，之后用明文保存。 */
  private async remove(): Promise<void> {
    if (this.appContext === null) {
      return;
    }
    if (!(await unlockWithPassword(this.appContext, this.oldPassword))) {
      promptAction.showToast({ message: $r('app.string.wrong_password') });
      return;
    }
    await removePassword(this.appContext);
    await setSetting(SETTING_PASSWORD, '');
    await setSetting(SETTING_PASSWORD_QUESTION, '');
    await setSetting(SETTING_PASSWORD_ANSWER, '');
    this.hasPasswordSet = false;
    promptAction.showToast({ message: $r('app.string.password_removed') });
    this.getUIContext().getRouter().back();
  }

  /** 启动时解锁。 */
  private async unlock(): Promise<void> {
    if (this.appContext === null) {
      return;
    }
    if (await unlockWithPassword(this.appContext, this.oldPassword)) {
      this.oldPassword = '';
      this.getUIContext().getRouter().back();
    } else {
      promptAction.showToast({ message: $r('app.string.wrong_password') });
    }
  }

  private messageOf(check: PasswordCheck): Resource {
    switch (check) {
      case PasswordCheck.Empty:
        return $r('app.string.empty_password');
      case PasswordCheck.Mismatch:
        return $r('app.string.password_mismatch');
      default:
        return $r('app.string.password_answer_missing');
    }
  }
}

class PasswordParams {
  unlock?: boolean = undefined;
}
