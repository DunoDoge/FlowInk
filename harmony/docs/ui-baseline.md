# UI 基线映射表（任务 13.1）

安卓版视觉基线到鸿蒙版资源的逐项映射。来源：

- `omniNotes/src/main/res/values/colors.xml` → 颜色资源
- `omniNotes/src/main/res/values/dimens.xml`、布局中的 sp 字号 → float 资源（dp/sp 与 vp/fp 一比一换算）
- `omniNotes/src/main/res/drawable*/`、菜单与适配器里的图标引用 → 媒体资源

修改界面颜色、尺寸、字号或图标时先查本表，再改 `resources` 里的取值；新增引用必须补进映射表。

> **2026-12-17 范围更新：** `flowink-localized-identity-and-help` 已把应用导览、关于页和设置中的信息入口改为流墨自有设计。旧关于页的 `about_bg`、旧六页引导的 `intro_*` 留白等 Android 基线不再约束这些页面；它们仍可被其他上游移植界面使用。自有视觉令牌见下方“流墨自有信息页的视觉令牌”，强对齐范围仍以本表其余规则为准。

## 1. 颜色映射

鸿蒙侧资源：`entry/src/main/resources/base/element/color.json`（浅色）、`dark/element/color.json`（深色）。
资源名沿用安卓 `colors.xml` 的名字（camelCase），便于追溯。

| colors.xml | 浅色值 | 深色值（派生） | 用途 |
| --- | --- | --- | --- |
| colorPrimary | #FF3F51B5 | 同浅色 | 标题栏、FAB 清单按钮、主操作 |
| colorPrimaryDark | #FF303F9F | 同浅色 | 抽屉选中态、状态栏、CAB 底色 |
| colorAccent | #FFF44336 | 同浅色 | FAB、强调操作 |
| colorAccentPressed | #FFD32F2F | 同浅色 | FAB 按压 |
| materialGrey100 | #FFF5F5F5 | #FF2A2A2A | Material 灰 |
| statusbar_overlay | #20000000 | 同浅色 | 状态栏遮罩 |
| half_black | #FF808080 | 同浅色 | 保留 |
| white | #FFFAFAFA | 同浅色 | FAB 加号颜色、抽屉品牌字 |
| white_pressed | #FFF1F1F1 | #FF2D2D2D | 保留 |
| action_color | #FFB78B00 | 同浅色 | FAB 相机按钮 |
| action_color_pressed | #FF916E02 | 同浅色 | FAB 相机按压 |
| white_overlay | #BBFFFFFF | 同浅色 | 搜索占位字 |
| labels_background | #DD222222 | 同浅色 | FAB 标签底色 |
| navigation_bg | #FFFFFFFF | #FF212121 | 抽屉背景 |
| gray_bg | #FFE2E2E2 | #FF212121 | 页面底色、编辑区底色 |
| list_bg | #EEFFFFFF | #EE2D2D2D | 列表卡片、编辑卡片底色 |
| kitkat_gray_light | #19000000 | 同浅色 | 保留 |
| list_bg_pressed | #88336699 | 同浅色 | 列表按压态 |
| list_bg_selected | #4E3F51B5 | 同浅色 | 列表选中态 |
| list_note_title | #CC000000 | #E6FFFFFF | 列表标题字 |
| list_note_dates | #AA000000 | #B3FFFFFF | 列表日期字、空列表字 |
| about_bg | #DD222222 | 同浅色 | 旧关于弹窗底（流墨自有关于页已不使用） |
| drawer_text | #B9000000 | #E6FFFFFF | 抽屉文字 |
| drawer_line | #EE222222 | #EE333333 | 抽屉分隔线 |
| text_gray | #FF2D2D2D | #E6FFFFFF | 附件对话框条目字 |
| selected | #8833B5E5 | 同浅色 | 保留 |
| transparent | #00FFFFFF | 同浅色 | 透明 |
| audio_attachment_text | #AA000000 | #B3FFFFFF | 音频附件文字 |
| text_color | #B9000000 | #E6FFFFFF | 正文（Text 基础色） |
| text_color_lighter | #9B000000 | #B3FFFFFF | 次要文字、占位字 |
| confirm / warning / alert / info | #FF303F9F / #FFFF9800 / #FFE51C23 / #EE33B5E5 | 同浅色 | 提示色 |
| black_overlay | #33000000 | 同浅色 | 全屏遮罩 |
| card_undobar_material_background_color | #FF323232 | 同浅色 | 撤销条底色 |
| card_undobar_material_text_color | #FF4CAF50 | 同浅色 | 撤销条"撤销"字色（按 spec；安卓 styles.xml 的 UndoBarButton 实际用 colorAccent，见"已知差异"） |
| colorPickerAccent（MaterialDialogs 库默认） | #FF009688 | 同浅色 | 分类颜色弹层的按钮色（安卓库默认，动态着色关闭） |
| dialog_scrim（MaterialDialog 遮罩） | #80000000 | #99000000 | 居中弹层的遮罩 |
| dialog_background | #FFFFFFFF | #FF2D2D2D | 居中弹层卡片底色、菜单底色 |
| radio_unchecked（单选未选中） | #FF757575 | #B3FFFFFF | 排序/单选菜单的描边 |
| location_text（位置行文字） | #9B000000 | #B3FFFFFF | 编辑页位置行 |
| about_link（about.html 链接色） | #FF0099CC | #FF66B2FF | 流墨关于页与许可来源页的链接字色 |

分类预设色板沿用安卓 `arrays.xml` 的 `material_colors`（19 色，`#F44336`…`#607D8B`），写在 `components/CategoryEditor.ets` 的常量里；它不是 `colors.xml` 的语义色。抽屉分类行的图标与选中文字直接用分类自身的 ARGB（含 alpha），不做额外对比度补偿。

### 流墨自有信息页的视觉令牌

以下取值用于设置中的流墨信息入口、五页应用导览、关于页与许可页的自有视觉；不来自 `colors.xml`，也不参与与 Android 的像素比对：

| 令牌 | 取值 | 用途 |
| --- | --- | --- |
| paper | `#FFF9EE` | 导览页的浅纸底、导览图标底色和主按钮字色 |
| paper_deep | `#F7F2E7` | 导览页背景 |
| ink | `#16294A` | 导览标题、正文主色与主按钮底色 |
| muted_ink | `#53627A` | 导览说明、次要文字与次级按钮 |
| cinnabar | `#E2543C` | 流墨标记与导览插图的强调色 |
| secondary_teal / warm_gold | `#2E7D77` / `#E6B655` | 导览插图里的组织、提示卡片色 |

这些颜色写在 `TourPage.ets` 的自有主题常量中；图标资源为 `flowink_mark.png` 与 `flowink_tour_capture/organize/remind/keep.svg`。

### 深色取值的派生规则
安卓版没有 `values-night` 色板。HarmonyOS 应用默认跟随系统深浅色（无需在 `app.json5` 配置 `colorMode`），`dark/element/color.json` 覆盖的令牌会自动生效。深色值按以下规则从浅色派生（任务 14.3 界面回归的依据）：

1. 品牌色（colorPrimary/colorPrimaryDark/colorAccent/colorAccentPressed/action_color/撤销条两色）与提示色保持不变。
2. 中性色反转：页面与卡片底用 Material 深色面（#FF212121 页面、#EE2D2D2D 卡片），文字反白（正文 #E6FFFFFF、次要 #B3FFFFFF），透明度层级与浅色对应（浅色 #B9000000 → 深色 #E6FFFFFF）。
3. 分隔线用 #EE333333。
4. 弹层与菜单底色 `dialog_background` 用 #FF2D2D2D，遮罩加深到 #99000000；页面与组件不得再硬编码 `Color.White` 作为面板底色。

## 2. 尺寸映射（dp → vp 一比一）

鸿蒙侧资源：`entry/src/main/resources/base/element/float.json`。资源名沿用 `dimens.xml`。FAB 主按钮/迷你按钮的尺寸、间距与右边距与动画行程共用同一组几何值，集中定义在 `entry/src/main/ets/model/FabMenuRules.ets`，不另建 float 资源；下表的 FAB 行保留对应 Android 基线供核对。

| dimens.xml / 布局 | 值 (vp) | 用途 |
| --- | --- | --- |
| navigation_drawer_width | 264 | 抽屉宽 |
| navigation_drawer_line_height | 48 | 抽屉行高（分类行同） |
| navigation_drawer_icon_size | 28 | 抽屉图标（分类行的文件夹图标同） |
| navigation_drawer_header_height | 90 | 抽屉分区头高 |
| navigation_drawer_image_height | 130 | 抽屉品牌头高 |
| category_count_badge_radius | 10 | 抽屉分类计数徽标圆角（`category_count_bg` 10dp） |
| category_count_badge_padding_horizontal | 7 | 计数徽标左右内边距（7dp） |
| category_count_badge_padding_vertical | 1 | 计数徽标上下内边距（1dp） |
| activity_horizontal_margin / horizontal_margin | 16 | 通用边距 |
| activity_vertical_margin / vertical_margin | 16 | 通用边距 |
| padding_half | 8 | 半距 |
| toolbar_elevation | 4 | 标题栏投影 |
| toolbar_height（= actionBarSize） | 56 | 标题栏高 |
| icon_text_margin | 12 | 图标与文字间距 |
| menu_icon_size | 24 | 标题栏与菜单图标 |
| actionbar_icon_padding | 8 | 标题栏图标内边距 |
| note_layout_padding_start | 6 | 列表行文字左侧留白（分类色条后） |
| note_layout_padding_v | 7 | 列表行上下留白 |
| note_item_min_height | 102 | 列表项最小高（展开） |
| note_item_min_height_inner | 100 | 列表项内部最小高 |
| note_item_min_height_reduced | 71 | 列表项最小高（紧凑） |
| attachment_dialog_text_size | 16 (sp) | 附件对话框条目字号 |
| attachment_dialog_drawable_padding | 12 | 附件对话框图标与文字间距 |
| attachment_dialog_items_padding | 12 | 附件对话框条目内边距 |
| fab_right_margin | 8 | FAB 右边距（`FabMenuRules.FAB_EDGE_MARGIN`） |
| fab_size_normal / fab_size_mini | 56 / 40 | FAB 主按钮 / 迷你按钮（`FabMenuRules.FAB_MAIN_SIZE` / `FAB_MINI_SIZE`） |
| fab_radius_normal / fab_radius_mini | 28 / 20 | FAB 圆角（= 半径） |
| intro_top_padding / intro_bottom_padding / intro_side_padding | 32 / 24 / 64 | 旧上游引导页图文留白（流墨五页导览已不使用） |
| tag_circle_padding | 25 | 标签弹层圆形图标留白 |
| undobar_margin_bottom | 20 | 撤销条底边距 |
| undobar_height（UndoBar 样式） | 56 | 撤销条高 |
| note_icon_size（布局里的 15dp 小图标） | 15 | 列表项小图标 |
| category_marker_width（布局 7dp） | 7 | 分类色条宽 |
| list_padding（fragment_list 8dp） | 8 | 列表左右内边距 |
| list_divider（dividerHeight 8dp） | 8 | 卡片间距 |
| detail_title_size / detail_content_size | 16 (sp) | 编辑页标题/正文字号 |
| drawer_title_size（navdrawer_title 30sp） | 30 | 抽屉品牌字 |
| toolbar_title_size | 20 (sp) | 标题栏标题 |
| empty_list_text_size | 20 (sp) | 空列表提示 |
| category_dialog_width | 屏幕宽 60% | 分类编辑弹层宽（CategoryActivity 的 0.6 倍屏宽） |
| category_color_circle | 60 | 分类色圆（`gray_circle.xml` 60dp） |
| color_palette_circle / spacing | 56 / 8 | 预设色板色圆直径 / 间距（`md_colorchooser_circlesize`、网格 8dp） |
| color_palette_grid_padding | 16 | 预设色板内边距（`md_stub_colorchooser_grid`） |
| color_custom_preview_height | 120 | 自定义页颜色预览高度（`md_colorIndicator`） |
| color_custom_ring | 32 / 3 | 选中环内圈直径 / 描边，随 56vp 圆等比 |
| color_custom_padding | 24 / 12 | 自定义页滑杆左右留白 / 行间距 |
| color_hex_field | 140 × 40 | 十六进制输入框宽高（20fp，`#` 前缀） |
| color_dialog_width | 86% 且 maxWidth 356vp（近似 Android min(屏宽 - 56dp, 356dp)，360vp 屏约 310vp） | 颜色选择弹层宽 |
| category_confirm_width | 屏幕宽 86% | 删除分类确认弹层宽（按真机实测） |
| category_dialog_radius | 2 | 弹层卡片圆角（`bg_card` 直角 + 窗口 2dp） |
| checklist_checkbox_width（checklistview 行内留白） | 42 | 复选框容器宽（安卓 CheckBox 42dp），文字左边缘因此为 82vp |
| checklist_row_height | 42 | 清单行高（`checklistview_item.xml`） |
| overflow_menu_width（menu_detail 实测） | 177 | 编辑页与列表页溢出菜单宽 |
| stats_dialog_width / height | 85% / 80% | 统计居中弹层 |
| password_dialog_width / height | 80% / 80% | 密码管理居中弹层 |
| widget_height | 56 | 卡片工具条高度（与 `widget_layout_toolbar.xml` 一致） |

桌面卡片模板里的行高（80）、缩略图宽（80）与分类色条宽（10）写在 `card/CardViews.ets` 的字面量里，不经过 `float.json`（表单模板不引用应用资源）；映射值以该文件为准。

抽屉分类行沿用 `navigation_drawer_line_height`（48vp）、`navigation_drawer_icon_size`（28vp）、`icon_text_margin`（12vp）与 `text_big`（16fp）；计数徽标文字用 `text_small`（11fp）、底色 `colorPrimary`，与安卓 `drawer_list_item.xml` + `category_count_bg.xml` 一致。

## 3. 字号层级（sp → fp 一比一）

| 样式 | sp | 鸿蒙 float 资源 |
| --- | --- | --- |
| Text.Big | 16 | text_big |
| Text.Medium | 16 | text_medium（撤销条） |
| Text.Normal | 13 | text_normal |
| Text.Small | 11 | text_small |
| Text.Big.Widget | 14 | text_big_widget |
| Text.Normal.Widget | 12 | text_normal_widget |
| Text.Small.Widget | 10 | text_small_widget |

字体家族：安卓用 pixlui 内嵌 Roboto/RobotoSlab；鸿蒙按 spec 沿用系统字体，仅对齐字号与字重（标题栏标题 Medium 20，列表标题 Bold 16，正文 Regular）。

## 4. 图标清单

来源：`drawable-xxxhdpi/`（PNG，取最高密度直接复制）、`drawable/`（向量 XML，转 SVG）、框架图标（Material 路径重绘）。

| 鸿蒙资源 | 安卓来源 | 使用位置 |
| --- | --- | --- |
| ic_file_document_black_48dp.png | drawable-xxxhdpi | 抽屉-Notes |
| ic_archive_black_48dp.png | drawable-xxxhdpi | 抽屉-Archive、编辑页归档 |
| ic_alarm_black_48dp.png | drawable-xxxhdpi | 抽屉-Reminders、列表提醒小图标 |
| ic_delete_black_48dp.png | drawable-xxxhdpi | 抽屉-Trash |
| ic_folder_open_black_48dp.png | drawable-xxxhdpi | 抽屉-Uncategorized |
| ic_settings_black_36dp.png | drawable-xxxhdpi | 抽屉-Settings |
| ic_archive_black_18dp.png | drawable-xxxhdpi | 列表已归档小图标 |
| ic_pin_drop_black_18dp.png | drawable-xxxhdpi | 列表位置小图标 |
| ic_alarm_black_18dp.png | drawable-xxxhdpi | 列表提醒小图标（展开布局） |
| ic_attachment_black_18dp.png | drawable-xxxhdpi | 列表附件小图标 |
| ic_lock_black_24dp.png | drawable-xxxhdpi | 列表锁定小图标 |
| ic_photo_camera_black_24dp.png | drawable-xxxhdpi | 附件对话框-相机 |
| ic_videocam_black_24dp.png | drawable-xxxhdpi | 附件对话框-视频 |
| ic_insert_drive_file_black_24dp.png | drawable-xxxhdpi | 附件对话框-文件 |
| ic_mic_black_24dp.png | drawable-xxxhdpi | 附件对话框-录音 |
| ic_action_draw.png | drawable-xxxhdpi | 附件对话框-涂鸦 |
| ic_pin_drop_black_24dp.png | drawable-xxxhdpi | 附件对话框-位置 |
| ic_clock_outline_black_24dp.png | drawable-xxxhdpi | 附件对话框-时间戳 |
| ic_drawer.png | drawable-xxxhdpi | 列表标题栏菜单按钮 |
| ic_search_white_24dp.png | drawable-xxxhdpi | 列表标题栏搜索 |
| ic_sort_white_24dp.png | drawable-xxxhdpi | 列表标题栏排序 |
| ic_attachment_white_24dp.png | drawable-xxxhdpi | 编辑页标题栏附件 |
| ic_folder_special_white_24dp.png | drawable-xxxhdpi | 编辑页标题栏分类、抽屉分类行（按分类色着色） |
| ic_loyalty_white_24dp.png | drawable-xxxhdpi | 编辑页标题栏标签 |
| ic_share_white_24dp.png | drawable-xxxhdpi | 编辑页标题栏分享 |
| ic_select_all_white_24dp.png | drawable-xxxhdpi | 多选栏全选 |
| ic_call_merge_white_24dp.png | drawable-xxxhdpi | 多选栏合并 |
| ic_archive_white_24dp.png | drawable-xxxhdpi | 多选栏归档 |
| ic_unarchive_white_24dp.png | drawable-xxxhdpi | 保留（取消归档） |
| ic_undelete_white_24dp.png | drawable-xxxhdpi | 多选栏还原 |
| ic_cancel_white_24dp.png | drawable-xxxhdpi | 搜索关闭 |
| text_box_white.svg | drawable/text_box_white.xml（路径原样转 SVG） | FAB 文字笔记、清单转纯文本 |
| camera_white.svg | drawable/camera_white.xml（路径原样转 SVG） | FAB 拍照 |
| checklist_white.svg | drawable/checklist_white.xml（路径原样转 SVG） | FAB 清单 |
| ic_arrow_back.svg | 框架 up 指示（Material ic_arrow_back 路径重绘） | 返回按钮 |
| ic_more_vert.svg | 框架溢出菜单（Material ic_more_vert 路径重绘） | 溢出菜单按钮 |
| ic_add.svg | getbase FAB 库绘制的加号（Material add 路径重绘） | FAB 主按钮 |
| ic_file_document_white_48dp.png | drawable-xxxhdpi | 桌面卡片工具条-列表 |
| ic_add_circle_white_48dp.png | drawable-xxxhdpi | 桌面卡片工具条-新建 |
| ic_camera_alt_white_48dp.png | drawable-xxxhdpi | 桌面卡片工具条-拍照 |

PNG 图标需要着色时用 `Image().colorFilter(颜色)`（API 26 起可直接传 `ResourceColor`，对应安卓 `setColorFilter`），抽屉分类行用的是这种方式；抽屉入口图标沿用 `renderMode(ImageRenderMode.Template)` + `fillColor(颜色)`，两者都能给 PNG 着色。`fillColor` 单独设置只对 SVG 生效，`renderMode` 不适用于 SVG。

## 5. 已知差异（书面豁免）

1. 撤销条"撤销"字色：spec（`ui-fidelity`）定为 #4CAF50（card_undobar_material_text_color），安卓 `styles.xml` 的 UndoBarButton 实际引用 colorAccent #F44336。按 spec 实现。
2. ic_arrow_back / ic_more_vert / ic_add：安卓侧来自框架与第三方库，不在应用资源里；鸿蒙侧按同款 Material 路径重绘为 SVG，视觉一致。
3. 系统手势区、安全区与不可定制的系统组件（选择器、系统弹窗等）遵循 HarmonyOS 规范，不强行 1:1。
4. 分类颜色弹层：安卓 MaterialDialogs 的 ColorChooserDialog 没有中文文案，按钮显示 CUSTOM / PRESETS / CANCEL / DONE；鸿蒙按界面语言用字符串资源「自定义 / 预设 / 取消 / 确定」，按钮色沿用库默认 `#009688`。自定义页按库布局实现 120dp 预览、8 位十六进制与 A/R/G/B 滑杆，alpha 端到端保存并参与列表背景、分类色条的渲染；两处有意偏差（十六进制非法长度不跳黑、确定始终应用当前色）见 `ui-parity.md` CG-13/CG-14。
5. 桌面卡片的颜色沿用 `colorPrimary` 与 `colors.xml` 的取值，但卡片运行时不引用 `@app.color`，模板里写成同值字面量；尺寸采用 `form_config` 的 2×2 / 4×4 规格（系统不提供 3×1），行高与图标按映射值。
