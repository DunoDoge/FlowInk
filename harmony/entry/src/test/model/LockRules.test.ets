import { describe, it } from '@ohos/hypium';
import { ok } from '../TestSupport';
import {
  PasswordCheck,
  canRemovePassword,
  canSaveLockedContent,
  requiresEncryption,
  shouldHideLockedContent,
  shouldRequestPasswordForNote,
  shouldRequirePasswordOnStart,
  validateNewPassword,
} from '../../main/ets/model/LockRules';

/** 锁定相关的判断（任务组 8）。 */
export default function lockRulesTest() {
  describe('LockRulesTest', () => {
    it('requiresANonEmptyPassword', 0, () => {
      // 安卓版 PasswordActivity：密码为空时提示“密码为空”
      ok(validateNewPassword('', '', '答案') === PasswordCheck.Empty, '空密码');
      ok(validateNewPassword('   ', '   ', '答案') === PasswordCheck.Empty, '只有空白');
    });

    it('requiresMatchingConfirmation', 0, () => {
      ok(validateNewPassword('secret', 'secret2', '答案') === PasswordCheck.Mismatch, '两次不一致');
      ok(validateNewPassword('secret', 'secret', '答案') === PasswordCheck.Ok, '两次一致');
    });

    it('requiresASecurityAnswer', 0, () => {
      ok(validateNewPassword('secret', 'secret', ' ') === PasswordCheck.AnswerMissing, '没有密保答案');
    });

    it('asksForThePasswordOnStartOnlyWhenRequested', 0, () => {
      // 安卓 MainActivity.checkPassword：开关打开时启动要求验证
      ok(shouldRequirePasswordOnStart(true, true), '设置了密码且打开了访问验证');
      ok(!shouldRequirePasswordOnStart(true, false), '开关关闭时不询问');
      ok(!shouldRequirePasswordOnStart(false, true), '没有密码时不询问');
    });

    it('asksForThePasswordWhenOpeningALockedNote', 0, () => {
      ok(shouldRequestPasswordForNote(true, true, false), '锁定且未验证');
      ok(!shouldRequestPasswordForNote(true, true, true), '本次已验证过');
      ok(!shouldRequestPasswordForNote(false, true, false), '未锁定的笔记');
      ok(!shouldRequestPasswordForNote(true, false, false), '没有设置密码时不询问');
    });

    it('encryptsLockedContentOnly', 0, () => {
      ok(requiresEncryption(true), '锁定的正文要加密');
      ok(!requiresEncryption(false), '未锁定的不加密');
    });

    it('refusesToSaveLockedContentWhenStillLocked', 0, () => {
      // 数据密钥没解开时保存会把明文写进去，必须拒绝
      ok(!canSaveLockedContent(true, false), '未解锁时不能保存锁定正文');
      ok(canSaveLockedContent(true, true), '解锁后可以保存');
      ok(canSaveLockedContent(false, false), '未锁定的笔记不受影响');
    });

    it('hidesEncryptedContentUntilUnlocked', 0, () => {
      ok(shouldHideLockedContent(true, true, false), '锁定且未解锁时隐藏正文');
      ok(!shouldHideLockedContent(true, true, true), '解锁后显示');
      ok(!shouldHideLockedContent(true, false, false), '不是本应用加密的内容（如安卓遗留）不隐藏');
      ok(!shouldHideLockedContent(false, true, false), '未锁定的笔记不隐藏');
    });

    it('removesOnlyWhenAPasswordExists', 0, () => {
      ok(canRemovePassword(true), '已设置密码');
      ok(!canRemovePassword(false), '没有密码时没有可移除的');
    });
  });
}
