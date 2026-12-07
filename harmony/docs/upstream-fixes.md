# 上游修复的纳入情况（任务 14.5）

行为基线是安卓工程 `develop` 分支的提交 `c12ee96a`（版本 6.5.1 及其后的 20 次修复）。

## 核对方法

```bash
git log --oneline c12ee96a..develop
git rev-list --count c12ee96a..develop
```

核对日期：2026-12-07。结果：`develop` 停在本仓库同步到的 `c12ee96a`，其后没有新的上游提交（计数为 0）。因此这次没有需要纳入或推迟的上游修复。

## 基线内的修复

基线之前的 20 次修复已在行为规格中体现，其中与本次改造直接相关的几条：

| 修复 | 在鸿蒙侧的落点 |
|---|---|
| #1024 放弃更改时保留已保存的附件 | `domain/src/test/note/SaveRules.test.ets` 的“丢弃并保留已保存附件”用例 |
| #1033 持久化 snoozed 提醒时间 | `domain/src/test/note/SaveRules.test.ets` 的“编辑中提醒被推迟”用例 |
| #1035 解锁前保护锁定笔记 | `entry/src/test/model/LockRules.test.ets` 的隐藏正文与拒绝保存 |

## 后续

上游有新提交时，先更新 `develop`，再按本文件的方法列出差异，逐条标注“已纳入 / 推迟 / 不适用”，并在对应批次里补实现或说明。
