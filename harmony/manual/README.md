# 流墨在线用户手册

这是流墨的在线用户手册，随 `harmony/` 的版本一起维护。站点使用 VitePress 1.6.4，从 Markdown 生成公开的静态页面，由应用用系统浏览器打开。

## 当前页面与地址

- 简体中文：`https://dunodoge.github.io/FlowInk/manual/zh-CN/`
- 英文：`https://dunodoge.github.io/FlowInk/manual/en/`
- 语言入口：`https://dunodoge.github.io/FlowInk/manual/`
- 项目站点根地址：`https://dunodoge.github.io/FlowInk/`，自动进入 `manual/` 手册入口。

上面的地址是 GitHub Pages 项目站路径。Pages 已启用、部署工作流成功运行且线上访问通过后，应用的 `model/OfficialLinks.ets` 中 `OFFICIAL_MANUAL_BASE_URL` 已配置为 `https://dunodoge.github.io/FlowInk/manual`；帮助入口会按界面语言打开对应手册。地址失效时入口会提示暂不可用，不会打开旧短链。

## 目录

- `zh-CN/` 与 `en/`：两套等价的页面源，主题路径必须保持一一对应。
- `zh-CN/.vitepress/`、`en/.vitepress/`：导航、侧栏、语言和构建输出目录；两套都是独立构建，避免根 locale 被迫占用 `/` 路径。
- `shared/theme/`：共用流墨品牌主题与页首的跨语言切换链接；切换时打开另一语言的同一主题。
- `shared/config.mjs`：两套构建共用的站点选项、中文搜索界面、页脚和不加视频的常态配置。
- `scripts/build.mjs`：构建两种语言、写语言入口页、为缺译主题生成回退入口。
- `scripts/check-site.mjs`：检查全部主题、内部链接、语言切换目标、每章带标注的界面截图与 alt、搜索索引，以及是否存在视频/GIF。
- `scripts/locale-fallback.mjs`：未来不完整语言的英文回退生成规则；`npm test` 用缺页夹具验证。
- `locales.json`：构建包含哪些语言；当前只有 `zh-CN`、`en`。

## 本地命令

在 `harmony/manual/` 中运行：

```sh
npm ci
npm test
npm run build
npm run check
```

- 本地预览中文：`npm run dev:zh`。
- 本地预览英文：`npm run dev:en`。
- 依赖由 `package-lock.json` 固定；`node_modules/` 与 `site-dist/` 不入库。

## 写作规则

1. 按用户任务写，不逐项抄设置项；每个步骤使用当前界面上能看到的名称。
2. 只写当前测试候选版真的能做的操作。尚未接入的功能，如 AppTest 邀请测试、外部备份文件导入或直接安卓迁移，必须写清楚尚未提供，不能沿用旧版手册的描述。
3. 首版只用文字、表格和带标注的静态截图。不要加入视频、GIF 或需要动态演示才能完成的步骤；截图必须来自当前 release 候选构建，隐藏私人笔记内容，不使用 Omni-Notes 旧图标。
4. 两种语言信息一致，可按各自语言重写，但不能出现一个语言承诺、另一个语言没有的步骤。新增章节时同时更新两种语言的 Markdown、`scripts/manual-topics.mjs` 和各自的 `.vitepress/config.mjs` 侧栏。
5. 设置名称、界面入口或备份步骤变化时，在同一次改动里更新手册，并在版本更新日志中写清面向用户的变化。

## 截图的来源与维护

- 两套手册的截图分别位于 `zh-CN/public/manual/` 与 `en/public/manual/`，目前每种语言 8 张：笔记列表、编辑页、附件菜单、备份页、设置根页、语言页、关于页和导览末页。编辑页在笔记、提醒与分享章节复用，图中 ①–⑧ 的编号在各章图注里说明。
- 截图来自当前 release 候选包在 HarmonyOS 手机模拟器上的实际界面；截图后裁掉系统状态栏，再用朱砂色编号圈标出与正文对应的控件。示例笔记使用无个人信息的演示文本。
- 修改界面或设置名称时，在同一次改动中重拍对应中英文截图并更新图注；不要用设计稿、旧版本截图或带真实笔记数据的截图替代。截图保持静态 PNG，不引入视频或 GIF。

## 新增或启用一门手册语言

1. 在 `manual/` 下创建语言目录，复制 `en/.vitepress/` 作为起点，修改其中的 `lang`、标题、`base`（`/FlowInk/manual/<locale>/`）和 `outDir`（`site-dist/manual/<locale>`）。
2. 复制已确认的流墨标记到该语言的 `public/flowink-mark.png`。
3. 在 `locales.json` 中增加该语言；并在 `LocaleCatalog.ets` 中为已通过应用语言启用门槛的同一语言补上 `manualLocale`。只完成部分主题也可以先加进构建，缺的主题会生成指向英文对应主题的回退入口。
4. 运行 `npm test`、`npm run build`、`npm run check`，再核对语言切换链接和 `/FlowInk/manual/<locale>/` 地址。

缺译页回退生成一张带语言提示、各语言切换链接并内嵌对应英文主题的说明页；读者能直接看到英文内容，也可在新窗口打开英文页。回退页只用于尚未翻译完成的语言，不能替代正常的简体中文或英文页面。

## 发布与回滚

- `.github/workflows/manual.yml` 在 `harmony` 分支的 `harmony/manual/**` 变更或手动触发时，依次运行安装、`npm test`、`npm run build`、`npm run check`，再经 GitHub Pages 发布 `harmony/manual/site-dist`。仓库的 Pages Source 需要是 GitHub Actions，`github-pages` 环境的部署分支策略需要允许 `harmony`。
- 部署后访问 `/FlowInk/`、`/FlowInk/manual/`、`/FlowInk/manual/zh-CN/`、`/FlowInk/manual/en/` 和至少一个内页，确认根入口重定向、页面与搜索资源返回成功；再把正式基地址写入应用。地址验证记录为发布清单的一部分。
- 发布前重新确认：两种语言全部主题存在、站内链接与语言切换通过、无视频/GIF、没有旧品牌名/旧图标；应用当前版本的设置名和操作步骤已同步。
- 手册是独立站点；需要回滚时回退 `harmony/manual/` 的提交并重新部署即可。不要在回滚应用时把旧 `goo.gl` 手册地址填回帮助入口。
