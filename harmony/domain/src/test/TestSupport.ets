/**
 * 本地单测共用的断言辅助。hypium 的断言在失败时只给出两个值，这里补上标签，便于定位。
 */

function show(value: string | number | boolean | null | undefined): string {
  return JSON.stringify(value);
}

/** 断言两个原始值相等。 */
export function eq(actual: string | number | boolean | null | undefined,
  expected: string | number | boolean | null | undefined, label: string): void {
  if (actual !== expected) {
    throw new Error(`${label}：期望 ${show(expected)}，实际 ${show(actual)}`);
  }
}

/** 断言条件成立。 */
export function ok(condition: boolean, label: string): void {
  if (!condition) {
    throw new Error(`${label}：期望成立，实际不成立`);
  }
}

/** 断言值不为空，并把它当作非空值返回，便于接着使用。 */
export function nonNull<T>(value: T | null, label: string): T {
  if (value === null) {
    throw new Error(`${label}：期望不为空，实际为空`);
  }
  return value;
}

/** 断言两个字符串数组逐项相等。 */
export function eqList(actual: string[], expected: string[], label: string): void {
  if (actual.length !== expected.length || actual.some((item, index) => item !== expected[index])) {
    throw new Error(`${label}：期望 ${JSON.stringify(expected)}，实际 ${JSON.stringify(actual)}`);
  }
}
