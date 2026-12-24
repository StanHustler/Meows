# meows

一款为快速记录而生的轻量级本地笔记应用，使用 Flutter 与 shadcn_flutter 构建，优先适配桌面端。

灵感来自 flomo 的记录方式：打开即写、用 `#标签` 组织、按时间回看。界面采用 shadcn_flutter 的默认主题与组件，保持中性色、细描边和低干扰的左右分栏布局。

![meows 界面预览](docs/ui-preview.png)

## 功能

- **快速记录**：顶部编辑器始终是视觉焦点，`Ctrl/Cmd + Enter` 即可发送。
- **轻量 Markdown**：粗体、斜体、删除线、行内代码、链接、无序列表、有序列表、引用。编辑时保留语法并在正文中正确渲染。
- **标签补全**：输入 `#` 弹出标签菜单，可继续输入过滤，支持 `↑` `↓` 选择、`Enter`/`Tab` 确认、`Esc` 关闭；没有匹配项时可一键创建新标签。
- **图片附件**：支持一次选择多张图片，直接拖拽图片到编辑区，也可逐张移除；正文与图片分开存储。点击缩略图可全屏预览。
- **时间线**：笔记按时间倒序分组展示，支持点击标签筛选、编辑、复制正文和删除（删除前二次确认）。
- **响应式侧边栏**：宽窗口展开、窄窗口自动收起；手动状态会保留，窄屏通过抽屉打开导航。
- **本地优先**：每一次新增、编辑、删除都会立即写入本地磁盘，不依赖页面生命周期。

## 快捷键

| 操作 | 快捷键 |
| --- | --- |
| 切换侧边栏 | `Alt + E` |
| 打开设置 | `Alt + ,` |
| 发送笔记 | `Ctrl + Enter` / `Cmd + Enter` |
| 粗体 | `Ctrl + B` |
| 斜体 | `Ctrl + I` |
| 删除线 | `Ctrl + Shift + X` |
| 行内代码 | `` Ctrl + ` `` |
| 插入链接 | `Ctrl + K` |

界面控制与笔记输入的快捷键可在「设置 → 快捷键」中点击重新录制，或恢复默认。

## 运行

```bash
flutter pub get
flutter run -d windows
```

其他平台需要相应的 Flutter 桌面环境与插件支持。构建 Windows 发布版：

```bash
flutter build windows --release
```

## 数据位置

笔记以 JSON 保存，图片以原文件副本保存在同一目录下的 `images/` 中。Windows 下位于应用支持目录（通常为 `%APPDATA%/meows/meows/`）。数据完全保存在本机，不做网络同步。

数据文件写入时会保留一份上一版本的 `meows.json.bak` 作为轻量备份。

## 结构

```text
lib/
  app.dart                 应用入口与主题
  main.dart                启动与本地存储初始化
  data/local_store.dart    JSON / 图片持久化
  models/                  Note、NoteTag、NoteAttachment
  state/notes_controller.dart
  state/shortcut_controller.dart  可自定义快捷键的绑定与持久化
  theme/app_theme.dart
  ui/
    composer/              编辑器与附件输入
    editor/                Markdown 编辑、格式工具栏、标签补全
    markdown/              行内解析与只读渲染
    timeline/              时间线与笔记条目
    dialogs/               编辑、删除、图片预览
    sidebar.dart
    home_shell.dart
  utils/                   标签解析、日期格式、ID
```

## 测试

```bash
flutter analyze
flutter test
```

测试覆盖标签解析、Markdown 格式化命令、本地持久化、筛选逻辑以及核心编辑/发送流程。
