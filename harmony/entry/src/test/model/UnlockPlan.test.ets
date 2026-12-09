import { describe, it } from '@ohos/hypium';
import { eq } from '../TestSupport';
import { UnlockStep, unlockStepOf } from '../../main/ets/model/UnlockPlan';

/** 移除密码前对锁定笔记的分类。 */
export default function unlockPlanTest() {
  describe('UnlockPlanTest', () => {
    it('ignoresUnlockedNotes', 0, () => {
      eq(unlockStepOf(false, '普通正文'), UnlockStep.Ignore, '未锁定');
      eq(unlockStepOf(false, 'ENC1:abc'), UnlockStep.Ignore, '未锁定即使内容带前缀也跳过');
    });

    it('decryptsEncryptedLockedNotes', 0, () => {
      eq(unlockStepOf(true, 'ENC1:abc'), UnlockStep.Decrypt, '锁定且加密');
    });

    it('clearsTheFlagForPlaintextLockedNotes', 0, () => {
      // 安卓遗留或异常状态：正文是明文但锁定，不能解密失败后静默丢弃
      eq(unlockStepOf(true, '普通正文'), UnlockStep.ClearLock, '锁定但明文');
    });
  });
}
