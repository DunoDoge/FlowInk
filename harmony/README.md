# FlowInk（鸿蒙版）

FlowInk 是安卓笔记应用 [Omni-Notes](https://github.com/federicoiosue/Omni-Notes) 的 HarmonyOS 原生版本，使用 ArkTS 与 ArkUI 重写。本目录是自成一体的 DevEco Studio 工程；仓库根目录仍是安卓工程，只作为行为参照，构建不依赖它。

- 版本基线：最低兼容、编译与目标版本统一为 26.0.0（HarmonyOS 7.0.0），全阶段不变
- 许可：GPL-3.0-or-later，全文见 [LICENSE](LICENSE)，上游署名见 [NOTICE.md](NOTICE.md)
- 实施方案：仓库根目录下的 `openspec/changes/port-omninotes-to-harmonyos/`（任务进度见其中的 `tasks.md`）
- 变更说明：[CHANGELOG.md](CHANGELOG.md)；编码约定：[docs/CONVENTIONS.md](docs/CONVENTIONS.md)

## 环境

- DevEco Studio 26.0.0（内置 SDK 26.0.0），其 hvigor、ohpm、hdc 在终端中可直接调用
- Node.js 18 及以上，仅供 `tools/` 下的脚本使用

## 快速开始

1. 生成本机的构建配置。该文件会写入签名材料的路径，所以不入库，模板才是可共享的版本：

   ```sh
   cp build-profile.template.json5 build-profile.json5
   ```

2. 安装依赖：`ohpm install --all`
3. 构建（未签名产物，用于验证工程可编译）：

   ```sh
   hvigorw --mode module -p product=default -p module=entry@default assembleHap --no-daemon
   ```

4. 安装到真机：在 DevEco Studio 中打开本目录，进入 File → Project Structure → Signing Configs，勾选 Automatically generate signature，然后运行到设备。

## 目录结构

编译期依赖只能指向更纯的层：`entry → platform → data → domain`，由 `tools/check-layers.mjs` 检查。

| 路径 | 模块类型 | 职责 |
|---|---|---|
| `domain/` | HAR | 领域层：纯 ArkTS 的模型与规则，不依赖界面与任何系统 Kit，可在主机上单测 |
| `data/` | HAR | 数据层：关系型数据库、首选项与附件文件 |
| `platform/` | HAR | 平台适配层：每项系统能力单独封装，对外一行调用，内部做能力降级 |
| `entry/` | HAP | 界面层：ArkUI 页面、Ability 与应用级编排 |
| `AppScope/` | 应用级配置 | 包名、版本、图标，以及全部界面文案（`resources/` 下按语言与地区分目录） |
| `manual/` | 在线用户手册 | VitePress 中英文静态站源、主题、构建检查与发布说明 |
| `tools/` | 开发工具 | 本地单测入口、分层检查、字符串迁移及其单测 |
| `docs/` | 文档 | 编码约定、字符串迁移清单 |

每个模块的测试分两处：`src/test/` 是本地单测，在主机上运行，只能覆盖不依赖系统 API 的逻辑；`src/ohosTest/` 是设备端测试，覆盖界面流程与依赖系统 Kit 的代码。

## 常用命令

| 目的 | 命令 |
|---|---|
| 本地单测（全部模块） | `node tools/test.mjs` |
| 本地单测（指定模块） | `node tools/test.mjs --module domain` |
| 分层依赖检查 | `node tools/check-layers.mjs` |
| 工具脚本自身的单测 | `node --test "tools/test/*.test.mjs"` |
| 设备端测试 | `hvigorw onDeviceTest -p module=entry` |
| 上游文案更新后重新生成字符串资源 | `node tools/migrate-strings.mjs` |
| 校验字符串资源与生成结果一致 | `node tools/migrate-strings.mjs --check` |
| 校验流墨自有文案与语言启用状态 | `node tools/check-localization.mjs` |
| 校验并比较本地化报告是否最新 | `node tools/check-localization.mjs --check` |
| 构建在线手册并检查链接与搜索索引 | `cd manual && npm ci && npm run build && npm run check` |
| 测试手册工具 | `cd manual && npm test` |

本地单测请始终通过 `node tools/test.mjs` 运行：`hvigorw test` 在用例失败时仍然以退出码 0 结束并打印 `BUILD SUCCESSFUL`，该脚本会解析各模块的结果文件来判定成败。
