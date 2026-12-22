# Agent Instructions

## 修改后的验证与运行

- 每次修改代码后，主动重新拉起 Windows Debug 应用，并确认窗口可见：

  ```powershell
  flutter run -d windows --debug --no-pub
  ```

  如果旧的 `flutter run` / `meows.exe` 仍在运行，先结束旧进程再重新拉起，避免构建文件被占用或调试窗口仍是旧代码。

- **除非用户在当次请求中明确说 `build` / `release`，否则不要主动运行发布构建**，包括 `flutter build windows --release`。只在用户明确要求构建时才执行。

- 可以用 `flutter analyze` 和 `flutter test` 做日常验证；不要为了验证而主动生成 Release 产物。

- 不要改动用户的本地笔记数据；需要演示数据或截图时使用临时目录。
