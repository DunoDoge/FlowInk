# 署名与许可说明

## 上游项目

FlowInk 是 [Omni-Notes](https://github.com/federicoiosue/Omni-Notes) 的 HarmonyOS 版本。

Omni-Notes Copyright (C) 2013-2026 Federico Iosue (omninotes@iosue.it)，以 GNU General Public License 第 3 版或更高版本授权。

FlowInk 用 ArkTS 与 ArkUI 重写了 Omni-Notes 的功能，行为规格、测试用例与界面文案都取自上游，因此同样以 GPL-3.0-or-later 发布，全文见同目录的 [LICENSE](LICENSE)。行为基线是上游 `develop` 分支的提交 `c12ee96a`（版本 6.5.1 及其后的 20 次修复）。

## 名称与图标

“Omni-Notes”的名称与图标归其作者所有。FlowInk 使用自己的名称与图标，不代表上游项目，也未获得其背书。

当前的图标是由 `tools/generate-placeholder-icon.mjs` 程序生成的占位图，不含上游图形，品牌图标定稿后替换。

## 第三方组件

以下组件只作为开发依赖，不随应用发布。

| 组件 | 版本 | 用途 | 许可 |
|---|---|---|---|
| [@ohos/hypium](https://gitee.com/openharmony/testfwk_arkxtest) | 1.0.25 | 单元测试与界面测试框架 | Apache-2.0 |
| @ohos/hamock | 1.0.0 | 单元测试的替身与打桩 | Apache-2.0 |

## 从上游依赖引入的常量与文案

以下几项取自上游客依赖的常量或资源，随应用发布，按原许可使用。

| 来源 | 版本 | 用到的内容 | 许可 |
|---|---|---|---|
| [prettytime](https://github.com/ocpsoft/prettytime) | 3.2.7.Final | 34 种语言的相对时间文案与格式（`domain/src/main/ets/time/RelativeTimeMessages.ets`，由 `tools/generate-relative-time.mjs` 生成） | Apache-2.0 |
| FIPS PUB 46-3 | — | DES 的置换表与 S 盒（`domain/src/main/ets/backup/DesTables.ets`） | 美国联邦标准，公有领域 |

DES 的轮函数写法参照了 Bouncy Castle 的 `DESEngine`（MIT 许可）所代表的经典实现方式；常量本身是 FIPS PUB 46-3 规定的表。

相对时间与重复时间的对照数据（`domain/src/test/time/*Oracle.ets`）是用 prettytime 3.2.7.Final 与 ical4j 3.0.11 实际运行得到的输出，只用于测试，不随应用发布。

