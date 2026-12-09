import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import { WidgetConfig } from '../../main/ets/store/WidgetConfig';

/** 桌面卡片的配置：按实例读写，两个实例互不影响。 */
export default function widgetConfigTest() {
  describe('WidgetConfigTest', () => {
    it('roundTripsEveryField', 0, () => {
      const config = new WidgetConfig();
      config.widgetId = 'widget-1';
      config.categoryId = 7;
      config.searchPattern = '购物';
      config.sortColumn = 2;
      config.showThumbnails = false;
      config.showTimestamps = false;
      config.enabled = false;

      const restored = WidgetConfig.decode(config.encode());
      ok(restored !== null, '可以解析');
      const copy = restored as WidgetConfig;
      eq(copy.widgetId, 'widget-1', '实例标识');
      eq(copy.categoryId, 7, '分类');
      eq(copy.searchPattern, '购物', '搜索词');
      eq(copy.sortColumn, 2, '排序');
      ok(!copy.showThumbnails, '缩略图开关');
      ok(!copy.showTimestamps, '时间戳开关');
      ok(!copy.enabled, '开关');
    });

    it('omitsEmptyOptionalFields', 0, () => {
      const config = new WidgetConfig();
      config.widgetId = 'w1';
      const json = config.encode();
      ok(!json.includes('categoryId'), '没有分类时不写');
      ok(!json.includes('searchPattern'), '没有搜索词时不写');
      ok(json.includes('"enabled":true'), '开关总是写出');
    });

    it('keepsTwoInstancesApart', 0, () => {
      // 任务 3.5：两个实例的配置互不影响
      const first = new WidgetConfig();
      first.widgetId = 'w1';
      first.categoryId = 1;
      const second = new WidgetConfig();
      second.widgetId = 'w2';
      second.categoryId = 2;

      const firstRestored = WidgetConfig.decode(first.encode()) as WidgetConfig;
      const secondRestored = WidgetConfig.decode(second.encode()) as WidgetConfig;
      eq(firstRestored.categoryId, 1, '第一个实例自己的分类');
      eq(secondRestored.categoryId, 2, '第二个实例自己的分类');
      ok(firstRestored.widgetId !== secondRestored.widgetId, '标识不同');
    });

    it('copiesWithoutSharingState', 0, () => {
      const config = new WidgetConfig();
      config.widgetId = 'w1';
      config.categoryId = 3;
      const copy = config.copy();
      copy.categoryId = 9;
      eq(config.categoryId, 3, '原配置不受影响');
    });

    it('rejectsBrokenJson', 0, () => {
      ok(WidgetConfig.decode('') === null, '空字符串');
      ok(WidgetConfig.decode('not json') === null, '不是 JSON');
      ok(WidgetConfig.decode('[]') === null, '不是对象');
    });

    it('fallsBackToDefaultsForMissingFields', 0, () => {
      const config = WidgetConfig.decode('{}') as WidgetConfig;
      eq(config.widgetId, '', '没有实例标识');
      ok(config.categoryId === null, '没有分类');
      eq(config.searchPattern, '', '没有搜索词');
      ok(config.enabled, '默认启用');
    });
  });
}
