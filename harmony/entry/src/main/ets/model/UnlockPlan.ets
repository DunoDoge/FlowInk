/**
 * 移除密码前如何处理锁定笔记（任务组 8）：
 * - 未锁定：跳过
 * - 锁定且正文是本应用加密的（ENC1:）：必须解开数据密钥后解密
 * - 锁定但正文是明文（安卓遗留或异常状态）：清掉锁定标记即可，绝不能解密失败后被静默丢弃
 *
 * 规则是纯函数，便于主机单测；真正的解密与写库由密码页完成。
 */
export enum UnlockStep {
  Ignore = 0,
  ClearLock = 1,
  Decrypt = 2,
}

export function unlockStepOf(locked: boolean, content: string): UnlockStep {
  if (!locked) {
    return UnlockStep.Ignore;
  }
  return content.startsWith('ENC1:') ? UnlockStep.Decrypt : UnlockStep.ClearLock;
}
