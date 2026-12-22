# 候选语言启用排查审计（2026-12）

本文件记录 `flowink-localized-identity-and-help` 任务 2.5 的排查结果：对准备启用的候选语言，
排查可达译文中的旧品牌与旧平台名，并给出是否启用的结论。自动覆盖统计见
[flowink-localization-report.md](flowink-localization-report.md)（由 `tools/check-localization.mjs`
生成，请勿手改）；上游译文完整度见 [i18n-report.md](i18n-report.md)。

## 排查范围与方法

- 清单语言：`hr_HR`、`my_MM`、`nl_NL`、`sl_SI`、`sv_SE`（资源目录限定词与
  `entry/src/main/ets/model/LocaleCatalog.ets` 一致）。
- 品牌词正则覆盖 `Omni Notes / Omni-Notes / OmniNotes / Omninotes / Omni notes / Omni Bilješke /
  Omni Tools / Federico / Iosue / feio`；旧平台词覆盖 Springpad、Android、Google Play、Google Drive 等。
- 可达性以 `harmony/entry/src/main/ets/` 中 `$r('app.string.*')`、动态名称查询与字符串字面量键为准
  （共识别 288 个可达键：55 个 `flowink_*` + 184 个上游键 + 49 个鸿蒙侧通用键）。

## 结论：五种语言均保持 `enabled: false`

| 限定词 | `flowink_*`（55） | 上游译文（414） | 可达键缺失 | 品牌/平台命中 | 启用 |
| --- | --- | --- | --- | --- | --- |
| `hr_HR` | 0（缺 55） | 缺 80 | 78 | 品牌 5 + 平台 5 | 否 |
| `my_MM` | 0（缺 55） | 缺 31 | 54 | 品牌 8 + 平台 5 | 否 |
| `nl_NL` | 0（缺 55） | 缺 16 | 50 | 品牌 1 + 平台 5 | 否 |
| `sl_SI` | 0（缺 55） | 缺 31 | 54 | 品牌 2 + 平台 5 | 否 |
| `sv_SE` | 0（缺 55） | 缺 17 | 50 | 品牌 2 + 平台 6 | 否 |

不启用的硬门槛（任一即否）：

1. `flowink_*` 自有文案 0/55：一旦标为启用，`tools/check-localization.mjs` 立即非零退出。
2. 通用译文不完整：五种语言都缺同一批 49 个鸿蒙侧通用键（与 `en_US` 相同，靠 `base` 逐条回退），
   启用后界面会英/本地语混排；`hr_HR` 还缺 29 个可达上游键。
3. 无对应手册章节（`manualLocale` 为空），不满足 `docs/CONVENTIONS.md` 的启用顺序。
4. 未完成真机/模拟器界面走查与 RTL（如适用）验收。

因此语言选择列表与跟随系统匹配仍只包含 `zh-Hans` 与 `en`；系统语言为上述候选语言时回退英文，
不会把半成品旧译文对外呈现。

## 命中的旧品牌/旧平台词条（均为上游迁移键，当前界面不可达）

- `hr_HR`：`title_activity_list`（"Omni Bilješke"）、`dashclock_description`、`tour_request_start`、
  `tour_listactivity_intro_title`、`tour_listactivity_final_detail`；平台：
  `settings_import_from_springpad(_summary)`、`settings_simple_calendar_summary`、
  `settings_sync_drive(_summary)`。
- `my_MM`：`crash_dialog_text`、`crash_toast`、`new_update_available`、`dashclock_description`、
  `settings_import_legacy_summary`、`tour_request_start`（"Omninotes"）、`tour_listactivity_intro_title`、
  `tour_listactivity_final_detail`；平台：`settings_import_from_springpad_summary`、
  `settings_sync_drive(_summary)`、`settings_simple_calendar_summary`。
- `nl_NL`：`settings_import_legacy_summary`（"Omni notes"）；平台：`settings_import_from_springpad(_summary)`、
  `settings_simple_calendar_summary`、`settings_sync_drive(_summary)`。
- `sl_SI`：`crash_dialog_text`、`settings_import_legacy_summary`；平台同 `nl_NL`。
- `sv_SE`：`dashclock_description`、`tour_request_start`（旧上游名 "Omni Tools"）；平台：
  `settings_import_from_springpad(_summary)`、`settings_simple_calendar_summary`、
  `tour_detailactivity_save_detail`、`settings_sync_drive(_summary)`。

这些键在当前鸿蒙界面均无调用方（Springpad 入口已按任务 2.7 移除、旧导览键已按 5.1/5.4 移除、
DashClock/崩溃上报/Drive 同步无鸿蒙入口），因此不构成可达界面泄漏；应用名与入口标签在所有语言下
均回退 `base` 的 `FlowInk`。将来补齐译文启用某语言时，应一并清理或本地化替换上表词条。

## 其他未启用语言

用同一品牌正则扫描其余非 `base` 语言目录：除上表五种外没有非署名品牌残留；`zh_CN` 的 4 条匹配
全部属于上游署名豁免键（`about_upstream`、`flowink_about_upstream_*`），符合规范。
不可达的旧平台键（Springpad/Drive/Android 日历说明）在多数语言与 `base` 中同样保留，
属于上游迁移现状，不单独阻塞启用。
