import { describe, it } from '@ohos/hypium';
import { eq, eqList, ok } from '../TestSupport';
import { CardEntry } from '../../main/ets/model/CardRegistry';
import {
  FORM_ID_KEYS,
  formIdOf,
  parameterKeys,
  resolveWidgetTargets,
} from '../../main/ets/model/WidgetTargets';

function entry(formId: string, name: string): CardEntry {
  const item = new CardEntry();
  item.formId = formId;
  item.name = name;
  return item;
}

/**
 * 卡片配置页的目标解析（任务 5.1、5.2）：入参 → 最近添加 → 唯一已登记 list 卡片。
 * 桌面长按“编辑”的入参键名不可靠，解析链保证总能定位到被编辑的实例。
 */
export default function widgetTargetsTest() {
  describe('WidgetTargetsTest', () => {
    it('readsTheFormIdFromEveryKnownParameterKey', 0, () => {
      const byIdentity: Record<string, Object> = {};
      byIdentity['ohos.extra.param.key.form_identity'] = 'form-1';
      eq(formIdOf(byIdentity), 'form-1', '标准键');
      const byCamel: Record<string, Object> = {};
      byCamel['formId'] = 'form-2';
      eq(formIdOf(byCamel), 'form-2', 'formId 键');
      const bySnake: Record<string, Object> = {};
      bySnake['form_id'] = 'form-3';
      eq(formIdOf(bySnake), 'form-3', 'form_id 键');
      eq(formIdOf(undefined), '', '没有参数');
      eq(formIdOf({}), '', '参数里没有实例标识');
    });

    it('logsParameterKeysForDiagnosis', 0, () => {
      const parameters: Record<string, Object> = {};
      parameters['formId'] = 'form-1';
      parameters['ohos.extra.param.key.form_name'] = 'list';
      eqList(parameterKeys(parameters), ['formId', 'ohos.extra.param.key.form_name'], '键名排序后记录');
      eqList(parameterKeys(undefined), [], '没有参数');
    });

    it('prefersTheParameterFormId', 0, () => {
      const entries = [entry('form-a', 'list')];
      eqList(resolveWidgetTargets('form-param', 'form-last', entries), ['form-param'], '入参优先');
    });

    it('fallsBackToTheMostRecentlyAddedListCard', 0, () => {
      const entries = [entry('form-a', 'list'), entry('form-b', 'list')];
      eqList(resolveWidgetTargets('', 'form-b', entries), ['form-b'], '入参缺失时用最近添加的列表卡片');
      // 还没登记（添加后立刻编辑）也按最近添加的实例处理
      eqList(resolveWidgetTargets('', 'form-new', []), ['form-new'], '未登记也按最近添加');
      // 最近添加的是简单卡片时不误用
      eqList(resolveWidgetTargets('', 'form-simple', [entry('form-simple', 'simple'), entry('form-list', 'list')]),
        ['form-list'], '最近添加的不是列表卡片时退回唯一 list 卡片');
    });

    it('fallsBackToTheOnlyRegisteredListCard', 0, () => {
      const entries = [entry('form-simple', 'simple'), entry('form-list', 'list')];
      eqList(resolveWidgetTargets('', '', entries), ['form-list'], '唯一的 list 卡片');
      const ambiguous = [entry('form-1', 'list'), entry('form-2', 'list')];
      eqList(resolveWidgetTargets('', '', ambiguous), [], '多个 list 卡片且无入参时不误配');
      eqList(resolveWidgetTargets('', 'form-1', [entry('form-1', 'simple')]), [], '参数全部缺失');
    });

    it('listsTheCandidateParameterKeys', 0, () => {
      ok(FORM_ID_KEYS.includes('ohos.extra.param.key.form_identity'), '标准键');
      ok(FORM_ID_KEYS.includes('formId'), 'formId');
      ok(FORM_ID_KEYS.includes('form_id'), 'form_id');
    });
  });
}
