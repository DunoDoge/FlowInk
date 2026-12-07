import { describe, it } from '@ohos/hypium';
import { ok } from '../TestSupport';
import {
  PasswordCheck,
  canRemovePassword,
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

    it('asksForThePasswordOnStartUnlessDisabled', 0, () => {
      ok(shouldRequirePasswordOnStart(true, false), '设置了密码且未允许免验证');
      ok(!shouldRequirePasswordOnStart(true, true), '允许免验证时不询问');
      ok(!shouldRequirePasswordOnStart(false, false), '没有密码时不询问');
    });

    it('asksForThePasswordWhenOpeningALockedNote', 0, () => {
      ok(shouldRequestPasswordForNote(true, true, false), '锁定且未验证');
      ok(!shouldRequestPasswordForNote(true, true, true), '本次已验证过');
      ok(!shouldRequestPasswordForNote(false, true, false), '未锁定的笔记');
      ok(!shouldRequestPasswordForNote(true, false, false), '没有设置密码时不询问');
    });

    it('removesOnlyWhenAPasswordExists', 0, () => {
      ok(canRemovePassword(true), '已设置密码');
      ok(!canRemovePassword(false), '没有密码时没有可移除的');
    });
  });
}
