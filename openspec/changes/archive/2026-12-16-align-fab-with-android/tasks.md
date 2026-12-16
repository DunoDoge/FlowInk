# Tasks

## 1. 手势与动画规则

- [x] 1.1 在 `harmony/entry/src/main/ets/model/` 新增 `FabMenuRules.ets`，定义短按/长按、展开/收起/新建文本笔记的命令映射，以及相机、清单、文本笔记三个入口的行程倍数 3、2、1；对照 `omniNotes/.../models/views/Fab.java` 与 `FloatingActionsMenu` 确认规则，验证页面外可导入且不依赖系统 API
- [x] 1.2 新增 `entry/src/test/model/FabMenuRules.test.ets` 并登记到 `entry/src/test/List.test.ets`，覆盖设置开关、菜单展开/收起、手势的全部组合以及行程倍数，验证在 `harmony/` 下运行 `node tools/test.mjs --module entry` 通过

## 2. 列表页 FAB 动画与手势

- [x] 2.1 重写 `Index.ets` 的 `fab()` 为常驻结构：三个子按钮和标签始终布局在最终位置，收起态只做向主按钮的位移和透明度隐藏，并预留过冲空间；验证收起后菜单上方空白区域不拦截列表点击与滚动，子按钮不可点击
- [x] 2.2 接入共享 300ms 的非线性动画：子按钮同时开始，位移用过冲曲线、透明度用减速曲线，主按钮 `+` 过冲旋转到 135° 的叉号；验证展开/收起连续、动画中再次操作从当前位置反向过渡且不跳变，没有按子按钮设置错峰或独立时长
- [x] 2.3 主按钮改为互斥的短按/长按手势并调用 1.1 的规则，修正“展开按钮的行为”开关下短按、长按与菜单已展开时的行为；验证四种设置/手势组合与安卓参考一致，且一次长按不会同时展开菜单和新建笔记
- [x] 2.4 把文本笔记 FAB 的标签从 `app.string.add_note` 改为已有的 `app.string.text_note`，并把标签改成白色圆角底、深色文字并带投影；验证展开态标签与安卓版一致，三个入口顺序仍为相机、清单、文本笔记
- [x] 2.5 在 `harmony/docs/ui-parity.md` 记录 FAB 展开形态与动画的核对结果，在 `harmony/docs/test-mapping.md` 把 `FabLifecycleTest` 对应到 FAB 规则单测与设备手测；验证文档中的用例名、状态和验证方式可复查

## 3. 三个快捷动作

- [x] 3.1 验证相机入口沿用 `EditPage` 的 `capture: 'photo'` 和系统相机：拍照确认后生成带照片附件的新笔记，取消后没有笔记记录或空附件；如设备表现不符，修正 FAB 入口而不改动现有相机平台封装
- [x] 3.2 验证清单入口打开清单模式的新笔记，末尾有一条可用的空白输入行，未输入内容时返回不会保存空项或新笔记；验证 `ChecklistEditor` 的非空提交逻辑不被绕开
- [x] 3.3 验证文本笔记入口打开默认空白文本笔记、不处于清单模式，并验证三个入口点击后菜单先收起、从编辑页返回时菜单保持收起；更新 `harmony/docs/test-mapping.md` 中 `FabCameraNoteTest` 的对应说明，验证设备用例和文档结论一致

## 4. 集成验收

- [x] 4.1 在 `harmony/` 下执行 `node tools/test.mjs`、`node tools/check-layers.mjs` 与 `hvigorw --mode module -p product=default -p module=entry@default assembleHap --no-daemon`；验证全部通过且构建产物生成，未引入新的平台依赖
- [x] 4.2 在已签名设备上逐帧比对安卓版录屏，确认展开与收起时相机最快、清单居中、文本笔记最慢，主按钮从 `+` 过冲到叉号，动画无瞬跳、裁切或明显掉帧
- [x] 4.3 在设备上回归 FAB 的显示与收起时机：多选、撤销条、抽屉、归档/提醒/回收站分区、返回键收起，以及退出编辑页回到列表；验证原有显隐规则不变且菜单状态始终正确
