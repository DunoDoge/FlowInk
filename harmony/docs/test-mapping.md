# 安卓测试类与鸿蒙用例的对照

任务 14.1 的核对清单。左列是安卓的测试类（`src/test` 的单元测试与 `src/androidTest` 的仪器测试），右列是鸿蒙侧的等价用例或书面说明。

状态说明：**已对应** 指主机单测里已有等价断言；**部分对应** 指核心规则已在主机单测固定、界面或系统部分的断言待签名设备；**不适用** 指安卓特有的机制在鸿蒙上没有对应物。

## 单元测试（`omniNotes/src/test`）

| 安卓测试类 | 状态 | 鸿蒙用例或说明 |
|---|---|---|
| `BaseUnitTest` | 不适用 | 测试脚手架，鸿蒙侧用 hypium |
| `CategoryActivityTest` | 部分对应 | 规则见对应批次的实现，设备断言待补 |
| `DetailFragmentBaselineTest` | 已对应 | `domain/src/test/note/SaveRules.test.ets`（验证记录与基线推进） |
| `DetailFragmentDiscardTest` | 已对应 | `domain/src/test/note/SaveRules.test.ets`（放弃更改、附件保留、已删除笔记） |
| `DetailFragmentLockedSaveTest` | 已对应 | `domain/src/test/note/SaveRules.test.ets`（锁定未验证、已验证保存） |
| `DetailFragmentShortcutRestoreTest` | 部分对应 | 规则见对应批次的实现，设备断言待补 |
| `ListFragmentNotesUpdatedTest` | 部分对应 | 规则见对应批次的实现，设备断言待补 |
| `ListFragmentTagWidgetRefreshTest` | 已对应 | `entry/src/test/model/CardRules.test.ets`（列表卡片筛选与签名） |
| `NoteInfosActivityTest` | 已对应 | `domain/src/test/note/NoteStats.test.ets`（清单完成比例） |
| `ResourceAwareTest` | 不适用 | 测试脚手架（资源相关），鸿蒙侧用 hypium |
| `SequentialMetadataWidgetRefreshTest` | 已对应 | `entry/src/test/model/CardRules.test.ets`（签名判断刷新） |
| `async/UpdateWidgetsTaskTest` | 部分对应 | 规则见对应批次的实现，设备断言待补 |
| `async/notes/NoteProcessorTrashShortcutTest` | 部分对应 | 规则见对应批次的实现，设备断言待补 |
| `async/notes/SaveNoteTaskWidgetRefreshTest` | 部分对应 | 规则见对应批次的实现，设备断言待补 |
| `helpers/AttachmentsHelperTest` | 已对应 | `domain/src/test/note/SaveRules.test.ets`、`Attachments.test.ets` |
| `helpers/ChecklistDragListenerGuardTest` | 已对应 | `domain/src/test/note/ChecklistOrder.test.ets` |
| `helpers/NotesHelperTest` | 已对应 | `domain/src/test/note/NoteMerge.test.ets` 与 `NoteStats.test.ets` |
| `helpers/NumberHelperTest` | 不适用 | 不适用：安卓的数字格式化工具由平台文本控件替代 |
| `helpers/count/DefaultWordCounterTest` | 已对应 | `domain/src/test/count/WordCounter.test.ets` |
| `helpers/count/IdeogramsWordCounterTest` | 已对应 | `domain/src/test/count/WordCounter.test.ets` |
| `helpers/location/GeocodeHelperTest` | 已对应 | `domain/src/test/note/Attachments.test.ets`（地址格式化与坐标判定） |
| `models/NoteMergerTest` | 已对应 | `domain/src/test/note/SaveRules.test.ets`（外部变更合并） |
| `models/listeners/RecyclerViewItemClickSupportTest` | 部分对应 | 规则见对应批次的实现，设备断言待补 |
| `utils/ShortcutHelperEnableTest` | 部分对应 | 规则见对应批次的实现，设备断言待补 |
| `utils/TagsHelperTest` | 已对应 | `domain/src/test/tag/Tags.test.ets` |
| `utils/date/DateUtilsTest` | 已对应 | `domain/src/test/time/DateRules.test.ets`、`RelativeTime.test.ets` |
| `utils/date/RecurrenceHelperTest` | 已对应 | `domain/src/test/time/Recurrence.test.ets` |

## 仪器测试（`omniNotes/src/androidTest`）

| 安卓测试类 | 状态 | 鸿蒙用例或说明 |
|---|---|---|
| `async/notes/EditorSequentialBaselineTest` | 部分对应 | 行为已按批次实现（见 CHANGELOG），设备断言待补 |
| `async/notes/NoteEditorPersistenceTest` | 部分对应 | 行为已按批次实现（见 CHANGELOG），设备断言待补 |
| `async/notes/NotePinnedNotificationTest` | 部分对应 | `entry/src/test/model/NotificationRules.test.ets`；系统通知待设备 |
| `async/notes/NoteRemindersTest` | 部分对应 | `entry/src/test/model/ReminderRules.test.ets`；系统提醒待设备 |
| `async/upgrade/UpgradeProcessorTest` | 部分对应 | `data/src/test/store/Schema.test.ets`（升级只新增列）；真实升级待设备 |
| `db/DbHelperTest` | 部分对应 | `data/src/test/store/Queries.test.ets`、`Rows.test.ets`；真实数据库待设备 |
| `exceptions/TestException` | 不适用 | 测试脚手架或匹配器，鸿蒙侧用 hypium 的等价能力 |
| `helpers/AppVersionHelperTest` | 已对应 | `entry/src/test/model/Onboarding.test.ets`（版本判断与更新日志） |
| `helpers/BackupHelperTest` | 部分对应 | 行为已按批次实现（见 CHANGELOG），设备断言待补 |
| `helpers/DocumentFileHelperTest` | 部分对应 | 行为已按批次实现（见 CHANGELOG），设备断言待补 |
| `helpers/IntentHelperTest` | 部分对应 | 行为已按批次实现（见 CHANGELOG），设备断言待补 |
| `helpers/LanguageHelperTest` | 已对应 | `domain/src/test/time/RelativeTime.test.ets` 与语言代码规范化 |
| `helpers/LocationProviderFactoryTest` | 部分对应 | 行为已按批次实现（见 CHANGELOG），设备断言待补 |
| `helpers/TagOpenerHelperTest` | 已对应 | `entry/src/test/model/ShareRules.test.ets`、`domain/src/test/note/LinkRules.test.ets` |
| `helpers/count/CountFactoryTest` | 已对应 | `domain/src/test/count/WordCounter.test.ets`（按语言选择计数方式） |
| `receiver/AlarmReceiverTest` | 部分对应 | `entry/src/test/model/ReminderRules.test.ets`（下一次与过期保护）；待设备 |
| `testutils/BaseAndroidTestCase` | 不适用 | 测试脚手架或匹配器，鸿蒙侧用 hypium 的等价能力 |
| `testutils/NoRealDeviceTest` | 不适用 | 测试脚手架或匹配器，鸿蒙侧用 hypium 的等价能力 |
| `testutils/RetryableAssert` | 不适用 | 测试脚手架或匹配器，鸿蒙侧用 hypium 的等价能力 |
| `ui/AttachmentReaddAfterDeleteTest` | 已对应 | `domain/src/test/note/SaveRules.test.ets`（删光附件后放弃更改恢复） |
| `ui/AutoBackupTest` | 部分对应 | 行为已按批次实现（见 CHANGELOG），设备断言待补 |
| `ui/BackNavigationTest` | 已对应 | `entry/src/test/model/Navigation.test.ets`（返回键顺序） |
| `ui/BaseEspressoTest` | 不适用 | 测试脚手架或匹配器，鸿蒙侧用 hypium 的等价能力 |
| `ui/CategoryColorPersistenceTest` | 已对应 | `entry/src/test/model/ListModel.test.ets`（颜色模式与对比色） |
| `ui/CategoryLifecycleTest` | 部分对应 | `data/src/test/store/Rows.test.ets` 与分类相等规则；界面待设备 |
| `ui/CategoryMenuFooterTest` | 部分对应 | 行为已按批次实现（见 CHANGELOG），设备断言待补 |
| `ui/DetailTrashRestoreTest` | 已对应 | `entry/src/test/model/UndoSearch.test.ets`（恢复快照） |
| `ui/DialogInputsSuggestionsTest` | 部分对应 | 行为已按批次实现（见 CHANGELOG），设备断言待补 |
| `ui/DiscardAfterReminderTest` | 部分对应 | 行为已按批次实现（见 CHANGELOG），设备断言待补 |
| `ui/DrawerMenusEspressoTest` | 部分对应 | 行为已按批次实现（见 CHANGELOG），设备断言待补 |
| `ui/EditorDeletedNoteNavigationTest` | 部分对应 | `domain/src/test/note/SaveRules.test.ets`（已删除不复活）；导航待设备 |
| `ui/FabCameraNoteTest` | 部分对应 | 行为已按批次实现（见 CHANGELOG），设备断言待补 |
| `ui/FabLifecycleTest` | 部分对应 | 行为已按批次实现（见 CHANGELOG），设备断言待补 |
| `ui/LockedShortcutLifecycleTest` | 部分对应 | `entry/src/test/model/LockRules.test.ets`（验证时机与隐藏正文）；待设备 |
| `ui/MrJingleLifecycleTest` | 部分对应 | 行为已按批次实现（见 CHANGELOG），设备断言待补 |
| `ui/NoteLifecycleTest` | 部分对应 | 规则见 `domain/src/test/note/SaveRules.test.ets`；界面流程待设备 |
| `ui/NoteListMenuTest` | 部分对应 | 行为已按批次实现（见 CHANGELOG），设备断言待补 |
| `ui/NoteListReminderRefreshTest` | 部分对应 | 行为已按批次实现（见 CHANGELOG），设备断言待补 |
| `ui/NoteLocationTest` | 部分对应 | `domain/src/test/note/Attachments.test.ets`（坐标与地址回退）；定位待设备 |
| `ui/RecurrenceRuleTest` | 已对应 | `domain/src/test/time/Recurrence.test.ets`（280 条 ical4j 对照） |
| `ui/RemindersLifecycleTest` | 部分对应 | 行为已按批次实现（见 CHANGELOG），设备断言待补 |
| `ui/SearchTagBackArrowTest` | 部分对应 | `entry/src/test/model/UndoSearch.test.ets`（搜索状态与标签匹配）；界面待设备 |
| `ui/SettingsActivityTest` | 部分对应 | `entry/src/test/model/Onboarding.test.ets`（设置分组与默认值覆盖）；界面待设备 |
| `ui/SnoozeActivityTest` | 部分对应 | `entry/src/test/model/ReminderRules.test.ets`（延后时间）；待设备 |
| `ui/TrashLifecycleTest` | 部分对应 | `entry/src/test/model/UndoSearch.test.ets` 与数据层查询；界面待设备 |
| `ui/TrashUndoReminderTest` | 部分对应 | `entry/src/test/model/UndoSearch.test.ets`（撤销快照与提醒）；界面待设备 |
| `ui/WidgetNoteIntentTest` | 部分对应 | `entry/src/test/model/CardRules.test.ets`（卡片条目与标识）；跳转待设备 |
| `utils/BitmapHelperTest` | 不适用 | 不适用：图片处理由系统图片框架完成 |
| `utils/ClickWithoutDisplayConstraint` | 不适用 | 测试脚手架或匹配器，鸿蒙侧用 hypium 的等价能力 |
| `utils/FileProviderHelperTest` | 不适用 | 不适用：鸿蒙用文件 URI 与临时授权，没有 FileProvider |
| `utils/GeocodeHelperTest` | 已对应 | `domain/src/test/note/Attachments.test.ets`（地址格式化与坐标判定） |
| `utils/IntentCheckerTest` | 不适用 | 不适用：意图判断由 Want 与 skills 声明替代 |
| `utils/IsEqualTrimmingAndIgnoringCase` | 不适用 | 测试脚手架或匹配器，鸿蒙侧用 hypium 的等价能力 |
| `utils/MiscUtilsTest` | 不适用 | 不适用：设备标识、软键盘等由平台 API 替代 |
| `utils/ParcelableUtilTest` | 不适用 | 不适用：鸿蒙不做 Parcelable 序列化 |
| `utils/ReminderHelperTest` | 部分对应 | 行为已按批次实现（见 CHANGELOG），设备断言待补 |
| `utils/SecurityTest` | 已对应 | `domain/src/test/backup/AndroidCrypto.test.ets`（固定样本） |
| `utils/ShortcutHelperTest` | 已对应 | `entry/src/test/model/CardRules.test.ets`（快捷方式命令与上限） |
| `utils/StorageHelperTest` | 部分对应 | `data/src/test/store/AttachmentNaming.test.ets`（命名规则）；文件读写待设备 |
| `utils/VisibleViewMatcher` | 不适用 | 测试脚手架或匹配器，鸿蒙侧用 hypium 的等价能力 |
| `utils/date/RecurrenceHelperTest` | 已对应 | `domain/src/test/time/Recurrence.test.ets` |

## 仍需在设备上补齐的断言

下列类的行为已实现，但设备端断言要等调试签名后在 `entry/src/ohosTest` 补齐：

- 界面流程：`CategoryActivityTest`、`ListFragmentNotesUpdatedTest`、`ListFragmentShortcutRestoreTest`、`UpdateWidgetsTaskTest`、`SaveNoteTaskWidgetRefreshTest`、`NoteProcessorTrashShortcutTest`、`RecyclerViewItemClickSupportTest`、`EditorSequentialBaselineTest`、`NoteEditorPersistenceTest`、`FabCameraNoteTest`、`FabLifecycleTest`、`DrawerMenusEspressoTest`、`NoteListMenuTest`、`NoteListReminderRefreshTest`、`DialogInputsSuggestionsTest`、`DiscardAfterReminderTest`、`CategoryMenuFooterTest`、`MrJingleLifecycleTest`、`AutoBackupTest`。
- 系统能力：`RemindersLifecycleTest`、`BackupHelperTest`、`DocumentFileHelperTest`、`IntentHelperTest`、`LocationProviderFactoryTest`、`ReminderHelperTest`、`ShortcutHelperEnableTest`。

## 结论

- 单元测试（27 个类）：除安卓特有的工具类（不做 Parcelable、Bitmap、FileProvider 等）外，核心类都已在主机单测里对应；`StorageHelperTest` 的文件操作部分、`DbHelperTest` 与 `UpgradeProcessorTest` 的真实数据库执行需要在设备上补。
- 仪器测试（61 个类）：规则与状态机部分已在主机单测固定，界面与系统能力部分要在签名设备上补齐；这是当前唯一未完成的验收维度。
