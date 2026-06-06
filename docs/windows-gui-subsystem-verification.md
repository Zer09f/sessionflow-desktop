# Windows 安装包启动无 CMD 窗口验证流程

## 目标

验证 Windows tag 发布产物安装后，启动 SessionFlow Desktop 时不会先弹出黑色 CMD 窗口，而是直接打开桌面应用窗口。

该问题的关键技术点是主程序 `sessionflow-desktop.exe` 必须被编译为 **Windows GUI subsystem**，而不是 **Windows Console subsystem**。

## 验证范围

- Windows 本地 release 构建产物
- GitHub Actions tag 发布流程
- NSIS / MSI 安装包安装后的实际启动行为

## 前置条件

Windows 本地验证需要：

- Node.js 和 npm
- Rust 工具链：`rustup`、`rustc`、`cargo`
- Visual Studio Build Tools，包含 MSVC 和 Windows SDK
- 项目依赖已安装

```powershell
npm install
```

## 一、本地构建验证

### 1. 构建 Windows release 包

在项目根目录执行：

```powershell
npm.cmd run tauri:build
```

构建成功后，主程序应位于：

```text
src-tauri/target/release/sessionflow-desktop.exe
```

安装包通常位于：

```text
src-tauri/target/release/bundle/
```

### 2. 校验 exe 子系统

执行仓库内置校验脚本：

```powershell
powershell -ExecutionPolicy Bypass -File scripts/verify-windows-gui-subsystem.ps1 -ExePath src-tauri/target/release/sessionflow-desktop.exe
```

期望输出：

```text
Verified Windows GUI subsystem for src-tauri/target/release/sessionflow-desktop.exe
```

如果脚本报错，并提示 `Expected Windows GUI subsystem (2)`，说明该 exe 仍可能在启动时弹出 CMD 窗口，需要先修复后再发布。

### 3. 安装包启动验证

安装 NSIS 或 MSI 产物后，分别从以下入口启动应用：

- 安装完成后的“运行应用”选项
- 桌面快捷方式
- 开始菜单快捷方式
- 安装目录中的 `SessionFlow Desktop.exe` 或对应主程序入口

验收标准：

- 不出现黑色 CMD 窗口
- 直接显示 SessionFlow Desktop 桌面应用窗口
- 应用可正常加载界面

## 二、GitHub Actions 发布验证

tag 发布流程位于：

```text
.github/workflows/release.yml
```

Windows job 在上传 Release 产物前会执行：

```powershell
npm.cmd run tauri:build
.\scripts\verify-windows-gui-subsystem.ps1 -ExePath "src-tauri/target/release/sessionflow-desktop.exe"
```

如果主程序不是 Windows GUI subsystem，workflow 会在 `Preflight Windows GUI subsystem` 步骤失败，并阻止继续上传 Release 产物。

## 三、发布前检查清单

发布 tag 前确认：

- `src-tauri/src/main.rs` 包含 `windows_subsystem = "windows"`
- `src-tauri/build.rs` 会在 Windows release 构建时传入 GUI 子系统链接参数
- `scripts/verify-windows-gui-subsystem.ps1` 能在本地通过
- GitHub Actions 的 `Preflight Windows GUI subsystem` 步骤位于 release 上传步骤之前
- 本地安装包启动验证无 CMD 窗口

## 四、常见问题

### npm 在 PowerShell 中无法运行

如果遇到 `npm.ps1 cannot be loaded because running scripts is disabled`，使用：

```powershell
npm.cmd run tauri:build
```

### 找不到 sessionflow-desktop.exe

确认已经执行 release 构建，而不是仅运行前端构建：

```powershell
npm.cmd run tauri:build
```

### 校验脚本提示子系统不是 2

说明 exe 不是 Windows GUI subsystem。需要检查：

- `src-tauri/src/main.rs` 的 `windows_subsystem` 属性是否存在
- `src-tauri/build.rs` 是否为 Windows release 构建传入 `/SUBSYSTEM:WINDOWS` 或 `-mwindows`
- 当前构建是否真的是 release 构建

## 五、最终验收结论模板

```markdown
## Windows 安装包启动验证结论

- 验证版本：
- 验证日期：
- 验证环境：
- 安装包类型：NSIS / MSI
- GUI subsystem 校验：通过 / 不通过
- 安装后启动是否出现 CMD 窗口：否 / 是
- 应用窗口是否正常显示：是 / 否
- 结论：通过 / 不通过
```
