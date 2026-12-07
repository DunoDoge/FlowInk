import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import { PendingReminder, planReminders } from '../../main/ets/model/ReminderRules';
import { ReminderRegistry, reconcile } from '../../main/ets/model/ReminderRegistry';

const NOW = 1700000000000;

/** 代理提醒登记表（任务 9.3）。 */
export default function reminderRegistryTest() {
  describe('ReminderRegistryTest', () => {
    it('roundTripsThroughJson', 0, () => {
      const registry = new ReminderRegistry();
      registry.put(11, 1001);
      registry.put(12, 1002);
      const restored = ReminderRegistry.decode(registry.encode());
      eq(restored.get(11), 1001, '第一条');
      eq(restored.get(12), 1002, '第二条');
      eq(restored.get(13), 0, '没有登记的返回 0');
    });

    it('decodesBrokenJsonAsEmpty', 0, () => {
      ok(ReminderRegistry.decode('').entries.size === 0, '空字符串');
      ok(ReminderRegistry.decode('not json').entries.size === 0, '不是 JSON');
      ok(ReminderRegistry.decode('[]').entries.size === 0, '不是对象');
      eq(ReminderRegistry.decode('{"1":"x"}').get(1), 0, '值不是数字时忽略');
    });

    it('removesAndListsEntries', 0, () => {
      const registry = new ReminderRegistry();
      registry.put(1, 10);
      registry.put(2, 20);
      registry.remove(1);
      eq(registry.get(1), 0, '移除后没有登记');
      eq(registry.noteIds().join(','), '2', '只剩第二条');
    });

    it('cancelsStaleRemindersAndRepublishesThePlan', 0, () => {
      const registry = new ReminderRegistry();
      registry.put(1, 10);
      registry.put(2, 20);
      const plan = planReminders([
        new PendingReminder(1, NOW + 60000),
        new PendingReminder(3, NOW + 120000),
      ], NOW, 56);
      const result = reconcile(registry, plan);
      eq(result.cancel.length, 1, '只有第二条需要取消');
      eq(result.cancel[0], 20, '取消的是旧的系统标识');
      eq(result.publish.length, 2, '两条要重新登记');
      eq(result.dropped.length, 0, '没有超出配额');
    });

    it('reportsDroppedReminders', 0, () => {
      const registry = new ReminderRegistry();
      const reminders: PendingReminder[] = [];
      for (let i = 0; i < 3; i++) {
        reminders.push(new PendingReminder(i + 1, NOW + (i + 1) * 60000));
      }
      const plan = planReminders(reminders, NOW, 2);
      const result = reconcile(registry, plan);
      eq(result.publish.length, 2, '只登记两条（配额）');
      eq(result.dropped.join(','), '3', '第三条没有登记');
    });
  });
}
