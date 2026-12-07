/**
 * 锁定相关的判断（任务组 8）：设置密码时的校验、什么时候要输入密码。
 * 规则只依赖几个值，写成纯函数便于单测；真正的加解密与存储由数据层完成。
 */

export enum PasswordCheck {
  Ok = 0,
  Empty = 1,
  Mismatch = 2,
  AnswerMissing = 3,
}

/** 设置密码时的校验：不能为空，两次输入要一致，密保答案要有。 */
export function validateNewPassword(password: string, confirmation: string, answer: string): PasswordCheck {
  if (password.trim() === '') {
    return PasswordCheck.Empty;
  }
  if (password !== confirmation) {
    return PasswordCheck.Mismatch;
  }
  if (answer.trim() === '') {
    return PasswordCheck.AnswerMissing;
  }
  return PasswordCheck.Ok;
}

/**
 * 启动时是否需要先输入密码。
 * 安卓版：设置了密码，且没有打开“访问时不询问”的开关时，启动要求验证。
 */
export function shouldRequirePasswordOnStart(hasPassword: boolean, accessWithoutPassword: boolean): boolean {
  return hasPassword && !accessWithoutPassword;
}

/**
 * 打开一条锁定笔记时是否需要验证密码。
 * 已经设置密码、笔记处于锁定状态、且本次还没有通过验证时要求验证。
 */
export function shouldRequestPasswordForNote(locked: boolean, hasPassword: boolean, passwordChecked: boolean): boolean {
  return locked && hasPassword && !passwordChecked;
}

/** 移除密码时是否需要先确认（已经设置过密码才需要）。 */
export function canRemovePassword(hasPassword: boolean): boolean {
  return hasPassword;
}
