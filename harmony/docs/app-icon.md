# 应用图标（分层图标）

鸿蒙侧的应用图标是**分层图标**：背景层铺满整幅，前景层只放图形，系统按自身圆角遮罩裁切并叠加启动动效。因此背景层不预先画圆角，前景层不预先画纸缘高光。

## 1. 资源位置

| 文件 | 路径 | 用途 |
| --- | --- | --- |
| `background.png` | `AppScope/resources/base/media/` | 背景层：纸底渐变，1024 × 1024，RGB 不透明，满幅无圆角 |
| `foreground.png` | `AppScope/resources/base/media/` | 前景层：墨迹 + 两道尾流 + 朱砂句点，1024 × 1024，RGBA 透明 |
| `layered_image.json` | `AppScope/resources/base/media/` | 分层描述，被 `AppScope/app.json5` 与 `entry/src/main/module.json5` 的 `icon` 引用 |
| `startIcon.png` | `entry/src/main/resources/base/media/` | 启动页图标：两层合成后的完整图标（含纸缘高光），1024 × 1024，RGBA |
| `flowink_mark.png` | `entry/src/main/resources/base/media/` | 关于页、导览首页与手册使用的新标记（由完整图标导出），不沿用旧 Omni-Notes 图形 |

`layered_image.json` 内容固定为：

```json
{
  "layered-image":
  {
    "background" : "$media:background",
    "foreground" : "$media:foreground"
  }
}
```

## 2. 规格

| 项 | 取值 |
| --- | --- |
| 画布 | 1024 × 1024（图形基准 512，导出放大 2 倍） |
| 圆角 | 不在图片内画，由系统遮罩裁切；设计按 22.5%（230 / 1024）校核 |
| 图形占比 | 墨迹 556 × 624（占 54% × 61%），四周留白 ≥ 198 px |
| 主墨 | `#16294A` 纯色，无渐变（渐变描边在缩放时会出现接缝色块） |
| 纸底 | `#FBFAF3 → #F6F1E3 → #EFE8D6`，135° 线性渐变 |
| 朱砂 | `#E2543C`，直径 26 / 1024，面积占比 ≤ 2% |
| 尾流 | 同墨色，38% 与 22% 透明度，宽 24 / 14 |
| 格式 | PNG，8 bit；背景层 RGB，前景层与 startIcon 为 RGBA |

## 3. 生成方式

源设计在 Ardot 稿（`FlowInk · 应用图标设计方案`，页「导出母版 · 分层图标」）里以 SVG 维护，三个母版节点分别是背景层、前景层、合成预览。导出流程：

1. 从 Ardot 取 SVG（`viewBox="0 0 512 512"`），外接 `width/height=1024`；
2. 用无头浏览器渲染为 PNG（`--force-device-scale-factor=1 --default-background-color=00000000`），得到真彩色 / 带 alpha 的位图；
3. 覆盖本表的三个文件。

> 不建议直接用设计工具批量导出的 PNG：若工具把结果压成调色板图（colortype 3），纸底渐变会出现色带。

## 4. 修改须知

- 改图形时，**前景层与 `startIcon.png` 必须同步**，背景层通常不动。
- 前景层只放图形：纸缘高光属于背景层的视觉效果，放进前景层会被系统的分层动效单独位移。
- 图形四周留白不少于 198 px（1024 基准），否则系统启动动效放大时会切到笔画。
- 朱砂不要扩大面积或用于文字，超过 2% 就从「记号」变成「装饰」。
- 24 px 以下使用单色降级版（无纸底、无尾流、笔画加粗），见设计稿尺寸阶梯。
