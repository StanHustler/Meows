# Agent Instructions

- **除非用户在当次请求中明确说 `build` / `release`，否则不要主动运行发布构建**，包括 `flutter build windows --release`。只在用户明确要求构建时才执行。
