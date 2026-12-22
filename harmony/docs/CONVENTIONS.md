# 编码约定

本约定适用于 `harmony/` 下的全部代码。其中能机械检查的条目已交给脚本，提交前运行 `node tools/check-layers.mjs` 与 `node tools/test.mjs`；其余条目列在 `code-linter.json5` 的 `reviewChecklist` 里，供代码评审对照。

## 分层与依赖

编译期依赖只能指向更纯的层：`entry → platform → data → domain`，由 `tools/check-layers.mjs` 检查。

| 模块 | 允许依赖 | 说明 |
|---|---|---|
| `entry` | `platform`、`data`、`domain`、系统 Kit | 页面、Ability 与应用级编排。界面通过这里调用各层 |
| `platform` | `data`、`domain`、系统 Kit | 每项系统能力一个文件，对外只暴露一行调用的函数，能力有无的判断写在内部 |
| `data` | `domain`、系统 Kit | 仓库类、首选项、附件文件。只做存取，不含业务规则 |
| `domain` | 无 | 纯 ArkTS 的模型与规则，不得导入 ArkUI 与任何 `@kit.*`、`@ohos.*`、`@system.*` |

设计文档里的调用方向（界面 → 领域规则 → 数据 → 平台）体现在运行时：由 `entry` 的编排代码依次调用各层。`domain` 因为不含任何输入输出，所以在编译期不依赖其他层。

判断一段逻辑该放哪一层，看它需不需要系统 API：需要的进 `platform` 或 `data`，不需要的进 `domain`。这样它就能在主机上单测。

## 目录与命名

- 模块内按主题分目录：`src/main/ets/<主题>/X.ets`；测试放在 `src/test/<主题>/X.test.ets`，与被测文件同名。
- 类、组件与 ArkTS 文件用大驼峰（`NoteRepository`、`NoteListPage`）；函数与变量用小驼峰；常量用大写加下划线。
- 资源名沿用安卓版的名字（小写加下划线，如 `note_updated`），便于与上游文案逐条对照。
- 每个模块都必须有 `src/test/List.test.ets`，并在其中登记该模块的全部本地测试文件，否则仓库级测试会失败。
- `hvigorw` 与 `ohpm` 一律在 `harmony/` 目录内运行。在仓库根目录运行会在那里生成 `.hvigor/` 目录，污染安卓工程的根。

## 界面与状态

- 状态管理只用 V2：组件统一为 `@ComponentV2`，装饰器只用 `@Local`、`@Param`、`@Event`、`@Provider`、`@Consumer`、`@ObservedV2`、`@Trace`、`@Monitor`、`@Computed`。禁止 V1 装饰器（`@State`、`@Link`、`@Prop`、`@ObjectLink`、`@Observed`）。
- 唯一例外：桌面卡片的 `SimpleCard` / `ListCard`（含 `CardViews` 子组件）由表单宿主注入 `LocalStorage`，无法使用 V2 的 `@ComponentV2`，保留 V1 装饰器（`@LocalStorageProp`、`@Prop`）；公共组件（如 `CenteredDialog`）与其他页面必须为 V2。
- V2 装饰器修饰的成员必须显式声明类型。
- 页面只负责展示与转发事件；可单测的判断（能否保存、是否显示某入口、返回键该做什么）写成 `domain` 里的纯函数或页面外的普通函数。
- 本阶段不启用沉浸光感（见 spec `immersive-visuals` 的推迟基线）：公共组件与各页面都用普通样式，后续作为独立变更再引入。

## 文案与资源

- 用户可见的文字一律用字符串资源 `$r('app.string.xxx')`，代码里不硬编码文案。
- 从安卓迁移的文案由 `tools/migrate-strings.mjs` 生成并入库，不要手工修改生成的内容；上游文案有更新时重新运行脚本。
- 流墨自有的品牌、帮助、手册入口、导览、关于与更新日志使用 `flowink_` 保留前缀，手工维护在 `AppScope/resources/`，迁移脚本不得覆盖或删除它们；上游源若出现同前缀名称，迁移直接失败。英文基准放 `base`，简体中文提供在 `zh_CN`，其他语言通过启用审核后再补齐；`en_US` 由 `base` 回退。
- 运行 `node tools/check-localization.mjs --check` 校验自有文案基线、占位符一致、重复键与旧品牌词泄漏，并核对 `docs/flowink-localization-report.md`。报告分开统计自有文案、上游迁移译文的参考覆盖与各语言启用状态。
- 共用按钮等准确的上游译文可以继续使用原键；自有信息页面不读取旧导览、旧关于或旧测试版键。详情与当前启用列表见 `docs/flowink-localization-report.md`。
- 新增或启用语言以 `entry/src/main/ets/model/LocaleCatalog.ets` 为准：资源目录、BCP 47 设置标签、资源限定词、手册语言和方向要一起维护，`enabled` 只能给通过完整度与走查的语言。候选语言可以缺译，但已启用的语言必须完整；未启用语言不进入选择列表，系统语言命中时回退英文。`zh-Hans` 与 `en` 是现有设置值，不要改名。语言条目要与 `AppScope/resources` 的真实目录一致，`check-localization` 会核对。新增或启用语言后至少重跑 `node tools/check-localization.mjs`、`node tools/migrate-strings.mjs --check`，并按手册章节补齐对应语言。
- 从右到左语言必须先做方向验收再标为启用。页面根容器使用目录中的方向，公共标题栏和新增信息页使用 start/end 对齐与可翻转图标；设置、帮助、关于、导览以及返回的主界面和编辑页标题栏都要检查。未启用 RTL 语言时可用内部测试语言验证，但不要把未验收的语言放入公开列表。
- 新增语言或界面改名的验收顺序：资源目录 → `LocaleCatalog.ets` → 自有文案与占位符检查 → 简体中文基线 → 界面走查（包括 RTL 适用项）→ 手册对应章节 → 将语言标为启用。任何一步没有完成都保持 `enabled: false`，由英文回退。
- `check-localization` 的品牌词检查只覆盖 `flowink_*` 自有键；启用候选语言前必须另外人工排查上游迁移键里的旧品牌与旧平台名（Springpad、Android、Google Drive 等），并核对这些键在当前界面是否可达。排查证据与启用结论记录在 `docs/locale-candidate-audit.md`，自动检查「通过」不等于达到启用门槛。
- 在线手册位于 `manual/`，按主题分为简体中文与英文两套 VitePress 构建；新增章节时同时更新两种语言的 `manual-topics.mjs` 与侧栏。首版只使用文字、表格和标注截图，不加入视频或 GIF。构建后运行 `npm run check` 校验主题、链接、语言切换与搜索索引。
- 安卓的文案没有格式占位符，需要带数字的提示语时新增带占位符的资源（如 `%d`），不要用字符串拼接。

## 测试

| 被测对象 | 放在哪里 | 怎么运行 |
|---|---|---|
| 不依赖系统 API 的纯逻辑 | 模块的 `src/test/` | `node tools/test.mjs`，在主机上执行 |
| 依赖系统 Kit 的代码、界面流程 | `entry/src/ohosTest/` | `hvigorw onDeviceTest`，需要已签名的真机或模拟器 |
| `tools/` 下的脚本 | `tools/test/` | `node --test "tools/test/*.test.mjs"` |

- 把安卓的测试类当作行为规格：每个鸿蒙用例注明对应的安卓测试类与用例名；安卓端没有对应用例的新增行为，注明“安卓无对应用例”以及安卓实现或本仓库规格来源。
- 本地单测只能覆盖不依赖系统 API 的代码，所以需要在主机上验证的算法要写成纯 ArkTS。
- 安卓兼容算法（不补零的 MD5、DES）只允许出现在导入导出的边界模块，不得用于鸿蒙端自身的数据保护；后者使用系统 CryptoArchitectureKit 的 AES-256-GCM。
- 新增模块时同步补 `src/test/List.test.ets`；`tools/test.mjs` 以该文件识别带本地单测的模块。
- 与上游库逐条对等的行为，用上游库产生的对照数据来验证，不手写期望值。对照程序放在 `tools/<主题>-oracle/`，生成的文件放在 `src/test/<主题>/XOracle.ets`，文件头注明生成方式与“请勿手改”。重新生成需要对应的库与 JDK，日常构建与持续集成不需要它们：
  - `tools/relative-time-oracle/Oracle.java`：prettytime 的 34 种语言输出 → `time/RelativeTimeOracle.ets`
  - `tools/recurrence-oracle/RRuleOracle.java`：ical4j 的重复规则计算结果 → `time/RecurrenceOracle.ets`
  - `tools/crypto-oracle/CryptoOracle.java`：JDK 的 DES/MD5 与安卓风格的 Base64 → `backup/AndroidCryptoOracle.ets`
- 从上游资源生成的数据表（如 `time/RelativeTimeMessages.ets`）由 `tools/generate-relative-time.mjs` 生成，用法写在脚本头部，生成的成果入库。

## 持续集成

仓库有四条工作流，按改动的路径分流：

| 工作流 | 触发的改动 | 内容 |
|---|---|---|
| `CI`（main.yml） | 除 `harmony/`、`openspec/` 之外的任何改动 | 安卓构建与模拟器测试 |
| `CodeQL`（codeql-analysis.yml） | 同上，且只在 `develop` 分支或定时 | 安卓代码的静态扫描 |
| `HarmonyOS CI`（harmony.yml） | `harmony/`、`openspec/` 或该工作流自身 | 工具检查，以及鸿蒙构建与本地单测 |
| `FlowInk manual`（manual.yml） | `harmony/manual/**` 或该工作流自身，且推送到 `harmony` 分支或手动触发 | 测试、构建并检查中英文手册，部署 GitHub Pages |

路径过滤的预期由 `tools/test/ci-paths.test.mjs` 针对实际的工作流文件做离线核对；真实的触发结果以推送后的运行为准。

鸿蒙构建的作业跑在 Windows 上，因为 `hvigorw test` 不支持 Linux。它需要鸿蒙的 Command Line Tools，而下载中心没有稳定的公开地址，所以要在仓库设置里配置：

| 位置 | 名称 | 内容 |
|---|---|---|
| Variables | `HARMONYOS_COMMANDLINE_TOOLS_URL` | Command Line Tools（Windows 版）压缩包的下载地址，需让 GitHub 的 runner 能访问 |
| Secrets（可选） | `HARMONYOS_COMMANDLINE_TOOLS_SHA256` | 该压缩包的 SHA-256，用于校验完整性 |

未配置该变量时，构建作业会明确失败并提示配置；只依赖 Node.js 的工具检查不受影响。

## 提交

- 遵循 Conventional Commits，标题为 `type: 英文描述`，不使用 scope：分支、目录与 CI 路径过滤已经把改动范围说清楚了，scope 只会与它们重复。
- 描述用英文，首字母大写，不加句号；详情写进正文的无序列表，每行一条，不使用破折号。
- 一个实施批次对应一次提交，批次与 `tasks.md` 的任务组一一对应；提交前把该批已完成任务的复选框勾上。
- 开发在 `harmony` 分支进行，`develop` 保持为上游镜像。
