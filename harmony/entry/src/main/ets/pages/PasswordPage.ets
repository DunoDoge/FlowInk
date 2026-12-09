import { common } from '@kit.AbilityKit';
import { promptAction } from '@kit.ArkUI';
import { CenteredDialog } from '../components/CenteredDialog';
import {
  allNotes,
  changePassword,
  decryptContent,
  getSetting,
  hasPassword,
  initializePreferences,
  isUnlocked,
  removePassword,
  saveNote,
  setBooleanSetting,
  setPassword,
  setSetting,
  unlockWithPassword,
} from 'data';
import {
  SETTING_PASSWORD,
  SETTING_PASSWORD_ACCESS,
  SETTING_PASSWORD_ANSWER,
  SETTING_PASSWORD_QUESTION,
} from 'data';
import { Note } from 'domain';
import { md5Hex } from 'domain';
import { PasswordCheck, validateNewPassword } from '../model/LockRules';
import { UnlockStep, unlockStepOf } from '../model/UnlockPlan';

/**
 * 密码管理页（任务 8.1、13.4）：安卓 PasswordActivity 是 Dialog 主题的居中白卡，
 * 这里用公共居中弹层呈现（管理密码 80%×80%，启动/编辑页解锁时按内容高度）。
 * 忘记密码用密保问题问答重置；移除密码先确认再解锁所有已锁定的笔记。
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
  @Local answerConfirmation: string = '';
  @Local oldPassword: string = '';
  @Local unlocking: boolean = false;
  /** 启动时被强制要求解锁：取消即退出应用（安卓 MainActivity 的 finish）。 */
  @Local startupUnlock: boolean = false;
  @Local forgotVisible: boolean = false;
  @Local forgotAnswer: string = '';
  /** 数据密钥不在内存时，忘记密码必须先输入原密码才能解密已锁定笔记。 */
  @Local forgotNeedsOldPassword: boolean = false;
  @Local forgotPasswordInput: string = '';
  @Local removeConfirmVisible: boolean = false;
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
    this.startupUnlock = params !== undefined && params !== null && (params.startup ?? false);
    this.question = await getSetting(SETTING_PASSWORD_QUESTION);
  }

  build() {
    Stack() {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor($r('app.color.materialGrey100'))

      CenteredDialog({
        cardWidth: this.unlocking ? '84%' : '80%',
        cardHeight: this.unlocking ? '' : '80%',
        maxCardHeight: '80%',
        onDismiss: () => {
          // 启动/编辑页解锁时不能点遮罩关掉（安卓版必须按确定或返回）
          if (!this.unlocking) {
            this.getUIContext().getRouter().back();
          }
        },
      }) {
        this.passwordBody()
      }

      if (this.forgotVisible) {
        CenteredDialog({
          cardWidth: '84%',
          maxCardHeight: '80%',
          onDismiss: () => {
            this.forgotVisible = false;
          },
        }) {
          this.forgotDialog()
        }
      }

      if (this.removeConfirmVisible) {
        CenteredDialog({
          cardWidth: '86%',
          maxCardHeight: '80%',
          onDismiss: () => {
            this.removeConfirmVisible = false;
          },
        }) {
          this.removeConfirmDialog()
        }
      }
    }
    .width('100%')
    .height('100%')
  }

  /** 弹层内容：解锁时按内容高度，管理密码时整块滚动。 */
  @Builder
  passwordBody() {
    if (this.unlocking) {
      Column() {
        this.passwordField($r('app.string.password'), (value: string) => {
          this.oldPassword = value;
        })
        Row() {
          Blank()
          Button($r('app.string.ok'))
            .buttonStyle(ButtonStyleMode.TEXTUAL)
            .fontColor($r('app.color.colorAccent'))
            .onClick(() => {
              this.unlock();
            })
        }
        .width('100%')
        .margin({ top: 8 })
      }
      .width('100%')
      .padding({ left: 24, right: 24, top: 16, bottom: 16 })
    } else {
      Scroll() {
        Column() {
          if (!this.hasPasswordSet) {
            Text($r('app.string.settings_password_instructions'))
              .fontSize(15)
              .fontColor($r('app.color.text_gray'))
              .width('100%')
              .lineHeight(22)
            this.passwordField($r('app.string.insert_new_password'), (value: string) => {
              this.password = value;
            })
            this.passwordField($r('app.string.confirm_new_password'), (value: string) => {
              this.confirmation = value;
            })
            Text($r('app.string.settings_password_question_instructions'))
              .fontSize(15)
              .fontColor($r('app.color.text_gray'))
              .width('100%')
              .lineHeight(22)
              .margin({ top: 16, bottom: 4 })
            this.passwordField($r('app.string.settings_password_question'), (value: string) => {
              this.question = value;
            }, false)
            this.passwordField($r('app.string.settings_password_answer'), (value: string) => {
              this.answer = value;
            })
            this.passwordField($r('app.string.settings_password_answer_check'), (value: string) => {
              this.answerConfirmation = value;
            })
            this.rightButtons(false)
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
            this.passwordField($r('app.string.settings_password_question'), (value: string) => {
              this.question = value;
            }, false)
            this.passwordField($r('app.string.settings_password_answer'), (value: string) => {
              this.answer = value;
            })
            this.passwordField($r('app.string.settings_password_answer_check'), (value: string) => {
              this.answerConfirmation = value;
            })
            this.rightButtons(true)
          }
        }
        .width('100%')
        .padding({ left: 24, right: 24, top: 24, bottom: 24 })
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .align(Alignment.Top)
    }
  }

  /** 右侧竖排按钮：忘记密码、移除密码、确定（安卓 PasswordActivity 的布局，未设置密码时也存在）。 */
  @Builder
  rightButtons(withRemove: boolean) {
    Column() {
      Button($r('app.string.password_forgot'))
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .fontColor($r('app.color.colorPrimary'))
        .alignSelf(ItemAlign.End)
        .onClick(() => {
          this.forgotPassword();
        })
      Button($r('app.string.password_remove'))
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .fontColor($r('app.color.colorPrimary'))
        .alignSelf(ItemAlign.End)
        .onClick(() => {
          this.requestRemove();
        })
      Button($r('app.string.ok'))
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .fontColor($r('app.color.colorAccent'))
        .alignSelf(ItemAlign.End)
        .onClick(() => {
          if (withRemove) {
            this.updatePassword();
          } else {
            this.createPassword();
          }
        })
    }
    .width('100%')
    .alignItems(HorizontalAlign.End)
    .margin({ top: 8 })
  }

  @Builder
  passwordField(placeholder: Resource, onChange: (value: string) => void, masked: boolean = true) {
    Column() {
      TextInput({ placeholder: placeholder })
        .type(masked ? InputType.Password : InputType.Normal)
        .showPasswordIcon(false)
        .textAlign(TextAlign.Center)
        .fontColor($r('app.color.text_color'))
        .placeholderColor($r('app.color.text_color_lighter'))
        .backgroundColor(Color.Transparent)
        .padding({ left: 0, right: 0 })
        .height(40)
        .onChange((value: string) => {
          onChange(value);
        })
      Divider()
        .strokeWidth(1)
        .color($r('app.color.text_color_lighter'))
        .opacity(0.5)
    }
    .width('100%')
    .margin({ top: 10 })
  }

  /** 忘记密码：密保问题弹层（标题是安全问题，下面输入答案）。 */
  @Builder
  forgotDialog() {
    Column() {
      Text(this.question === '' ? $r('app.string.settings_password_question') : this.question)
        .fontSize(20)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_color'))
        .width('100%')
      TextInput({ text: this.forgotAnswer, placeholder: $r('app.string.settings_password_answer') })
        .type(InputType.Password)
        .showPasswordIcon(false)
        .textAlign(TextAlign.Center)
        .fontColor($r('app.color.text_color'))
        .placeholderColor($r('app.color.text_color_lighter'))
        .backgroundColor(Color.Transparent)
        .padding({ left: 0, right: 0 })
        .height(48)
        .margin({ top: 12 })
        .onChange((value: string) => {
          this.forgotAnswer = value;
        })
      Divider()
        .strokeWidth(1)
        .color($r('app.color.text_color_lighter'))
        .opacity(0.5)
      if (this.forgotNeedsOldPassword) {
        Text($r('app.string.password_forgot_requires_password'))
          .fontSize(13)
          .fontColor($r('app.color.text_gray'))
          .width('100%')
          .margin({ top: 12 })
        this.passwordField($r('app.string.old_password'), (value: string) => {
          this.forgotPasswordInput = value;
        })
      }
      Row() {
        Blank()
        Button($r('app.string.ok'))
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .fontColor($r('app.color.colorPrimary'))
          .onClick(() => {
            this.resetWithAnswer();
          })
      }
      .width('100%')
      .margin({ top: 16 })
    }
    .width('100%')
    .padding({ left: 24, right: 24, top: 20, bottom: 4 })
    .alignItems(HorizontalAlign.Start)
  }

  /** 移除密码确认（agree_unlocking_all_notes）。 */
  @Builder
  removeConfirmDialog() {
    Column() {
      Text($r('app.string.agree_unlocking_all_notes'))
        .fontSize(16)
        .fontColor($r('app.color.text_color'))
        .width('100%')
      Row() {
        Blank()
        Button($r('app.string.ok'))
          .buttonStyle(ButtonStyleMode.TEXTUAL)
          .fontColor($r('app.color.colorPrimary'))
          .onClick(() => {
            this.removeConfirmVisible = false;
            this.remove();
          })
      }
      .width('100%')
      .margin({ top: 16 })
    }
    .width('100%')
    .padding({ left: 24, right: 24, top: 20, bottom: 4 })
    .alignItems(HorizontalAlign.Start)
  }

  /** 首次设置密码：存密码与密保答案的 MD5，并生成数据密钥。 */
  private async createPassword(): Promise<void> {
    if (this.answer !== this.answerConfirmation) {
      promptAction.showToast({ message: $r('app.string.settings_answer_not_matching') });
      return;
    }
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

  /** 修改密码：验证旧密码后重新封装数据密钥，并更新密码与密保（与安卓一致，需重新填写密保）。 */
  private async updatePassword(): Promise<void> {
    if (this.answer !== this.answerConfirmation) {
      promptAction.showToast({ message: $r('app.string.settings_answer_not_matching') });
      return;
    }
    const check = validateNewPassword(this.password, this.confirmation, this.answer);
    if (check !== PasswordCheck.Ok) {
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
    await setSetting(SETTING_PASSWORD_QUESTION, this.question);
    await setSetting(SETTING_PASSWORD_ANSWER, md5Hex(this.answer));
    this.password = '';
    this.confirmation = '';
    this.oldPassword = '';
    this.answer = '';
    this.answerConfirmation = '';
    promptAction.showToast({ message: $r('app.string.password_successfully_changed') });
    this.getUIContext().getRouter().back();
  }

  /** 移除密码前先验证旧密码，再弹确认（安卓版先 requestPassword 再弹确认框）。 */
  private async requestRemove(): Promise<void> {
    if (!this.hasPasswordSet) {
      promptAction.showToast({ message: $r('app.string.password_not_set') });
      return;
    }
    if (this.appContext === null) {
      return;
    }
    if (!(await unlockWithPassword(this.appContext, this.oldPassword))) {
      promptAction.showToast({ message: $r('app.string.wrong_password') });
      return;
    }
    this.removeConfirmVisible = true;
  }

  /** 移除密码：先把锁定笔记解密并解锁，确认没有失败后才删除数据密钥与密保设置。 */
  private async remove(): Promise<void> {
    if (this.appContext === null) {
      return;
    }
    if (!isUnlocked()) {
      promptAction.showToast({ message: $r('app.string.password_forgot_requires_password') });
      return;
    }
    if (!(await this.unlockAllLockedNotes())) {
      promptAction.showToast({ message: $r('app.string.password_unlock_failed') });
      return;
    }
    await this.finishPasswordRemoval();
  }

  /** 忘记密码：有密码时弹密保问答，答案正确就移除密码并解锁所有锁定笔记。 */
  private async forgotPassword(): Promise<void> {
    if (!this.hasPasswordSet) {
      promptAction.showToast({ message: $r('app.string.password_not_set') });
      return;
    }
    this.forgotAnswer = '';
    this.forgotPasswordInput = '';
    this.forgotNeedsOldPassword = !isUnlocked();
    this.forgotVisible = true;
  }

  private async resetWithAnswer(): Promise<void> {
    if (this.appContext === null) {
      return;
    }
    const expected = await getSetting(SETTING_PASSWORD_ANSWER);
    if (expected === '' || md5Hex(this.forgotAnswer) !== expected) {
      promptAction.showToast({ message: $r('app.string.wrong_answer') });
      return;
    }
    // 密保答案只用于授权，不能恢复数据密钥：未解锁时必须先输入原密码
    if (!isUnlocked()) {
      if (!(await unlockWithPassword(this.appContext, this.forgotPasswordInput))) {
        promptAction.showToast({ message: $r('app.string.wrong_password') });
        return;
      }
    }
    if (!(await this.unlockAllLockedNotes())) {
      promptAction.showToast({ message: $r('app.string.password_unlock_failed') });
      return;
    }
    this.forgotVisible = false;
    await this.finishPasswordRemoval();
  }

  /**
   * 删除数据密钥与密码相关设置（安卓 PasswordHelper.removePassword 还会删除密码访问开关）。
   * 调用前必须已确认所有锁定笔记都能解密并已解锁。
   */
  private async finishPasswordRemoval(): Promise<void> {
    if (this.appContext === null) {
      return;
    }
    await removePassword(this.appContext);
    await setSetting(SETTING_PASSWORD, '');
    await setSetting(SETTING_PASSWORD_QUESTION, '');
    await setSetting(SETTING_PASSWORD_ANSWER, '');
    await setBooleanSetting(SETTING_PASSWORD_ACCESS, false);
    this.hasPasswordSet = false;
    promptAction.showToast({ message: $r('app.string.password_successfully_removed') });
    this.getUIContext().getRouter().back();
  }

  /**
   * 移除密码前把锁定笔记的正文解密并取消锁定（安卓 removePassword 的等价行为）。
   * 先全部解密成功再统一写库：任一失败即中止，绝不删除数据密钥。
   */
  private async unlockAllLockedNotes(): Promise<boolean> {
    if (this.appContext === null || !isUnlocked()) {
      return false;
    }
    const notes = await allNotes();
    const pending: UnlockedNote[] = [];
    for (const note of notes) {
      const step = unlockStepOf(note.locked, note.content);
      if (step === UnlockStep.Ignore) {
        continue;
      }
      let plain = note.content;
      if (step === UnlockStep.Decrypt) {
        const decrypted = await decryptContent(note.content);
        if (decrypted === null) {
          return false;
        }
        plain = decrypted;
      }
      const item = new UnlockedNote();
      item.note = note;
      item.plain = plain;
      pending.push(item);
    }
    try {
      for (const item of pending) {
        item.note.content = item.plain;
        item.note.locked = false;
        await saveNote(this.appContext, item.note, false);
      }
    } catch (error) {
      return false;
    }
    return true;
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

  onBackPress(): boolean {
    if (this.forgotVisible) {
      this.forgotVisible = false;
      return true;
    }
    if (this.removeConfirmVisible) {
      this.removeConfirmVisible = false;
      return true;
    }
    if (this.unlocking) {
      // 启动解锁取消即退出应用；编辑页里的解锁取消只回到上一页
      if (this.startupUnlock && this.appContext !== null) {
        this.appContext.terminateSelf();
      } else {
        this.getUIContext().getRouter().back();
      }
      return true;
    }
    return false;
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
  startup?: boolean = undefined;
}

/** 一条待解锁的笔记与解密后的正文。 */
class UnlockedNote {
  note: Note = new Note();
  plain: string = '';
}
