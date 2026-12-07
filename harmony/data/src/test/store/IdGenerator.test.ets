import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import { IdGenerator } from '../../main/ets/store/IdGenerator';

/**
 * 标识生成。设计 D2：笔记、分类、附件都用 13 位毫秒时间戳作主键，
 * 同一毫秒内连续创建时加一毫秒重试。
 */
export default function idGeneratorTest() {
  describe('IdGeneratorTest', () => {
    it('usesTheCurrentMillisecond', 0, () => {
      const generator = new IdGenerator(() => 1700000000000, () => false);
      eq(generator.next(), 1700000000000, '标识就是当前毫秒');
    });

    it('neverRepeatsWithinTheSameMillisecond', 0, () => {
      // 任务 3.8 的“同一毫秒内连续创建不产生重复标识”
      const generator = new IdGenerator(() => 1700000000000, () => false);
      const first = generator.next();
      const second = generator.next();
      const third = generator.next();
      eq(first, 1700000000000, '第一个用当前毫秒');
      eq(second, 1700000000001, '第二个加一毫秒');
      eq(third, 1700000000002, '第三个继续加');
      ok(first !== second && second !== third, '三个标识互不相同');
    });

    it('skipsTakenIdentifiers', 0, () => {
      const taken = new Set<number>([1700000000000, 1700000000001, 1700000000002]);
      const generator = new IdGenerator(() => 1700000000000, (id) => taken.has(id));
      eq(generator.next(), 1700000000003, '跳过已被占用的标识');
    });

    it('movesForwardAfterObservingAnExistingId', 0, () => {
      const generator = new IdGenerator(() => 1700000000000, () => false);
      generator.observe(1800000000000);
      eq(generator.next(), 1800000000001, '比已知的最大标识更大');
    });

    it('keepsGrowingWhenTheClockStandsStill', 0, () => {
      const generator = new IdGenerator(() => 1700000000000, () => false);
      const ids: number[] = [];
      for (let i = 0; i < 5; i++) {
        ids.push(generator.next());
      }
      for (let i = 1; i < ids.length; i++) {
        ok(ids[i] > ids[i - 1], '标识递增');
      }
    });

    it('producesThirteenDigitIds', 0, () => {
      const generator = new IdGenerator(() => 1700000000000, () => false);
      eq(String(generator.next()).length, 13, '13 位');
    });
  });
}
