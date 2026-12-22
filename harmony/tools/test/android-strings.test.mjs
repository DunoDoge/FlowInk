/** 转换规则的单测：用 AAPT2 的行为作为判据。运行：node --test tools/test/ */
import { test } from 'node:test';
import assert from 'node:assert/strict';
import {
  FLOWINK_COPY_PREFIX,
  PICKER_LANGUAGE_CODES,
  androidDirToQualifier,
  applyBrand,
  brandNameForQualifier,
  decodeAndroidString,
  decodeEntities,
  findFlowInkCopyCollisions,
  mergeEntries,
  parseStringArrays,
  parseStringElements,
  pickerCodeToQualifier,
} from '../lib/android-strings.mjs';

test('还原反斜杠转义', () => {
  assert.equal(decodeAndroidString(`Can\\'t save`), "Can't save");
  assert.equal(decodeAndroidString(`press \\"Proceed\\" to continue`), 'press "Proceed" to continue');
  assert.equal(decodeAndroidString(`Created:\\nUpdated:`), 'Created:\nUpdated:');
  assert.equal(decodeAndroidString(`a\\tb`), 'a\tb');
  assert.equal(decodeAndroidString(`a\\\\b`), 'a\\b');
  assert.equal(decodeAndroidString(`\\@string/x \\?attr \\#fff`), '@string/x ?attr #fff');
});

test('未知的转义序列取被转义的字符本身', () => {
  assert.equal(decodeAndroidString(`a\\zb`), 'azb');
});

test('Unicode 转义与代理对', () => {
  assert.equal(decodeAndroidString(`caf\\u00e9`), 'café');
  assert.equal(decodeAndroidString(`\\ud83d\\ude00`), '😀');
  assert.throws(() => decodeAndroidString(`bad \\u00zz`), /Unicode 转义/);
});

test('引号外的连续 ASCII 空白折叠成一个空格并去掉首尾空白', () => {
  assert.equal(decodeAndroidString('  a   b\t\t c  '), 'a b c');
  assert.equal(decodeAndroidString('line one\n      line two'), 'line one line two');
});

test('转义换行之后的普通空格保留', () => {
  assert.equal(decodeAndroidString(`without \\n leaving`), 'without \n leaving');
  assert.equal(decodeAndroidString(`Omni Notes \\n The alternative`), 'Omni Notes \n The alternative');
});

test('不换行空格不参与折叠', () => {
  assert.equal(decodeAndroidString(`a\u00a0 b`), 'a\u00a0 b');
});

test('引号内的空白保留', () => {
  assert.equal(decodeAndroidString(`"  spaced  out  "`), '  spaced  out  ');
});

test('引号外未转义的撇号是资源错误', () => {
  assert.throws(() => decodeAndroidString(`it's`), /未转义的撇号/);
});

test('解 XML 实体，无法识别的实体原样保留', () => {
  assert.equal(decodeEntities('a &gt; b &lt; c &amp; d &quot;e&quot; &apos;f&apos;'), 'a > b < c & d "e" \'f\'');
  assert.equal(decodeEntities('more&#8230; &#x41;&#66;'), 'more… AB');
  assert.equal(decodeEntities('a&nbsp;b'), 'a&nbsp;b');
});

test('解析 string 元素：去注释、保持顺序、自闭合为空串', () => {
  const xml = `<resources>
    <!-- <string name="commented">x</string> -->
    <string name="b">Two</string>
    <string name="a">One</string>
    <string name="empty"></string>
    <string name="self_closed" />
  </resources>`;
  assert.deepEqual(parseStringElements(xml), [
    { name: 'b', value: 'Two' },
    { name: 'a', value: 'One' },
    { name: 'empty', value: '' },
    { name: 'self_closed', value: '' },
  ]);
});

test('name 重复或缺少 name 视为资源错误', () => {
  assert.throws(() => parseStringElements('<string name="a">1</string><string name="a">2</string>'), /重复/);
  assert.throws(() => parseStringElements('<string>1</string>'), /缺少 name/);
});

test('解析 string-array 并解码每一项', () => {
  const xml = `<resources>
    <string-array name="list">
      <item>Notes</item>
      <item>Can\\'t</item>
    </string-array>
    <string-array name="empty"></string-array>
  </resources>`;
  assert.deepEqual(parseStringArrays(xml), [
    { name: 'list', values: ['Notes', "Can't"] },
    { name: 'empty', values: [] },
  ]);
});

test('安卓资源目录名换算为鸿蒙限定词', () => {
  assert.equal(androidDirToQualifier('values-zh-rCN'), 'zh_CN');
  assert.equal(androidDirToQualifier('values-zh-rTW'), 'zh_TW');
  assert.equal(androidDirToQualifier('values-in-rID'), 'id_ID');
  assert.equal(androidDirToQualifier('values-iw-rIL'), 'he_IL');
  assert.equal(androidDirToQualifier('values-sr-rSP'), 'sr_RS');
  assert.equal(androidDirToQualifier('values-es-rXA'), 'es_XA');
  assert.throws(() => androidDirToQualifier('values'), /不是语言_地区形式/);
  assert.throws(() => androidDirToQualifier('values-sw600dp'), /不是语言_地区形式/);
});

test('语言选择器恰好 39 种且互不重复，与安卓代码一一对应', () => {
  assert.equal(PICKER_LANGUAGE_CODES.length, 39);
  assert.equal(new Set(PICKER_LANGUAGE_CODES).size, 39);
  assert.equal(pickerCodeToQualifier('iw_IL'), 'he_IL');
  assert.equal(pickerCodeToQualifier('sr_SP'), 'sr_RS');
  assert.equal(pickerCodeToQualifier('in_ID'), 'id_ID');
  assert.equal(pickerCodeToQualifier('zh_CN'), 'zh_CN');
});

test('界面文案里的上游品牌名替换为本应用名称', () => {
  assert.deepEqual(applyBrand('Welcome to Omni Notes!'), { text: 'Welcome to FlowInk!', replaced: true });
  assert.deepEqual(applyBrand('【by Omni Notes】\n'), { text: '【by FlowInk】\n', replaced: true });
  assert.deepEqual(applyBrand('Notes'), { text: 'Notes', replaced: false });
});

test('只有外文版显示 FlowInk，中文版显示流墨', () => {
  assert.equal(brandNameForQualifier('base'), 'FlowInk');
  assert.equal(brandNameForQualifier('en_US'), 'FlowInk');
  assert.equal(brandNameForQualifier('ja_JP'), 'FlowInk');
  assert.equal(brandNameForQualifier('zh_CN'), '流墨');
  assert.equal(brandNameForQualifier('zh_TW'), '流墨');
  assert.deepEqual(applyBrand('Welcome to Omni Notes!', 'en_US'), { text: 'Welcome to FlowInk!', replaced: true });
  assert.deepEqual(applyBrand('You launched Omni Note for the first time', 'en_US'), {
    text: 'You launched FlowInk for the first time',
    replaced: true,
  });
  assert.deepEqual(applyBrand('检测到新版本 Omni Notes，是否更新?', 'zh_CN'), {
    text: '检测到新版本流墨，是否更新?',
    replaced: true,
  });
  assert.deepEqual(applyBrand('顯示Omni Notes 統計資料及最近提醒', 'zh_TW'), {
    text: '顯示流墨統計資料及最近提醒',
    replaced: true,
  });
  assert.deepEqual(applyBrand('\\n【来自 Omni Notes】', 'zh_CN'), { text: '\\n【来自流墨】', replaced: true });
  assert.deepEqual(applyBrand('Omni Notes\\n 出错。是否向开发者发送报告?', 'zh_CN'), {
    text: '流墨\\n 出错。是否向开发者发送报告?',
    replaced: true,
  });
  assert.deepEqual(applyBrand('\\n【by Omni Notes】', 'zh_TW'), { text: '\\n【by 流墨】', replaced: true });
  assert.deepEqual(applyBrand('這是您初次使用Omni Note，請問是否希望觀看使用者導覽？', 'zh_TW'), {
    text: '這是您初次使用流墨，請問是否希望觀看使用者導覽？',
    replaced: true,
  });
});

test('合并时同名的以生成的为准，手写的条目保留在后面', () => {
  const generated = [{ name: 'a', value: 'new-a' }, { name: 'b', value: 'b' }];
  const existing = [{ name: 'app_name', value: 'FlowInk' }, { name: 'a', value: 'old-a' }];
  assert.deepEqual(mergeEntries(generated, existing), [
    { name: 'a', value: 'new-a' },
    { name: 'b', value: 'b' },
    { name: 'app_name', value: 'FlowInk' },
  ]);
  assert.deepEqual(mergeEntries(generated, undefined), generated);
});

test('安卓源文件里出现过的名称归转换器所有，本次未生成的旧条目被删除', () => {
  const generated = [{ name: 'a', value: 'a' }];
  const existing = [{ name: 'a', value: 'stale-a' }, { name: 'dropped', value: 'stale-dropped' }, { name: 'app_name', value: 'FlowInk' }];
  assert.deepEqual(mergeEntries(generated, existing, new Set(['a', 'dropped'])), [
    { name: 'a', value: 'a' },
    { name: 'app_name', value: 'FlowInk' },
  ]);
});

test('流墨自有文案使用保留前缀，迁移时保留并由冲突检查挡住上游同名键', () => {
  assert.equal(FLOWINK_COPY_PREFIX, 'flowink_');
  assert.deepEqual(findFlowInkCopyCollisions(['note_title', 'flowink_help', 'note_title']), ['flowink_help']);
  const generated = [{ name: 'note_title', value: 'new' }];
  const existing = [{ name: 'note_title', value: 'old' }, { name: 'flowink_help', value: '自定义帮助' }];
  assert.deepEqual(mergeEntries(generated, existing), [
    { name: 'note_title', value: 'new' },
    { name: 'flowink_help', value: '自定义帮助' },
  ]);
});
