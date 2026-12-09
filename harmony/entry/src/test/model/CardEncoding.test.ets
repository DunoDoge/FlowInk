import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import { CardRow, encodeRows, sanitizeField, cardDateText, FIELD_SEPARATOR, ROW_SEPARATOR } from '../../main/ets/model/CardEncoding';

/** 卡片载荷的纯编码规则。 */
export default function cardEncodingTest() {
  describe('CardEncodingTest', () => {
    it('sanitizesRowSeparators', 0, () => {
      eq(sanitizeField('a\u001Fb\u001Ec'), 'a b c', '控制字符换成空格');
    });

    it('encodesFieldsAndRows', 0, () => {
      const first = new CardRow();
      first.noteId = '1';
      first.title = '标题';
      first.content = '正文';
      const second = new CardRow();
      second.noteId = '2';
      second.title = '第二';
      const text = encodeRows([first, second]);
      const rows = text.split(ROW_SEPARATOR);
      eq(rows.length, 2, '两行');
      eq(rows[0].split(FIELD_SEPARATOR)[1], '标题', '第一行标题');
      ok(rows[0].includes(FIELD_SEPARATOR), '字段分隔符');
    });

    it('formatsDatesOnlyWhenPresent', 0, () => {
      eq(cardDateText('更新于', 0, false, 'zh_CN'), '', '没有时间');
      ok(cardDateText('更新于', 1700000000000, false, 'zh_CN').startsWith('更新于 '), '带前缀的绝对时间');
    });
  });
}
