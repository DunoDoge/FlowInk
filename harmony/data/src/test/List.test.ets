import schemaTest from './store/Schema.test';
import tagRegistryTest from './store/TagRegistry.test';
import queriesTest from './store/Queries.test';
import rowsTest from './store/Rows.test';
import idGeneratorTest from './store/IdGenerator.test';
import attachmentNamingTest from './store/AttachmentNaming.test';
import widgetConfigTest from './store/WidgetConfig.test';
import contentEnvelopeTest from './store/ContentEnvelope.test';
import settingsTest from './prefs/Settings.test';

/**
 * data 模块的本地单测入口。
 *
 * hvigor 会为每个模块引用 src/test/List.test.ets，缺少该文件会让仓库级 `hvigorw test` 失败。
 * 数据层里需要系统能力的部分（关系型数据库、首选项读写、文件、AES-256-GCM）无法在主机单测里加载，
 * 其用例在 `entry/src/ohosTest`；不依赖系统 API 的纯逻辑（建表语句、查询拼装、行映射、标识生成、
 * 附件命名、设置项、卡片配置、加密正文格式）放在这里。
 */
export default function testsuite() {
  schemaTest();
  tagRegistryTest();
  queriesTest();
  rowsTest();
  idGeneratorTest();
  attachmentNamingTest();
  widgetConfigTest();
  contentEnvelopeTest();
  settingsTest();
}
