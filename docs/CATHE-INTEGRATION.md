# CATHE RENTAL × RustDesk 集成

本分支是 CATHE RENTAL 的开发分支，不是上游官方版本。2026-12-23 的 ARM64 预发布已通过构建、签名和 Mac602 启动/安装器预检验证，但仍不是 Apple 公证的正式交付版。

## 上游来源

- 上游仓库：<https://github.com/rustdesk/rustdesk>
- 基线：标签 `1.5.5`，Git commit `c8fcee54fa301850cbe22190e0c2dc38ba4f67bf`
- 主项目许可证：GNU Affero General Public License v3.0，原文见仓库根目录 `LICENCE`。
- Git 子模块：`libs/hbb_common`；对应版本由此分支 Git 记录中的 gitlink 固定，获取源码时须运行 `git submodule update --init --recursive`。

## 修改记录

- 2026-12-23：Mac602 真实报名成功后完整安装实测发现 RustDesk 1.5.5 的实际 IPC 为 `/tmp/RustDesk-<uid>/ipc`（进程 lsof 已确认），旧检测路径 `/tmp/RustDesk-service/ipc_service` 导致漏报。现已默认使用实际路径并保留 `CATHE_IPC_PATH` 覆盖；待新包复测。
- 2026-12-23：安装器新增显式自动登录入口：仅当 `CATHE_TENANT_AUTOLOGIN=1` 且提供格式合法的 `CATHE_TENANT_PASSWORD` 时，才把 handover 收尾/自动登录开关与密码写入 0600 env，并安装只允许 `rent` 执行 handover 固定命令的受限 `/etc/sudoers.d/cathe-rentagent-handover`；不授予任意 shell/文件权限，默认不修改 sudoers。重复运行且未启用时保留旧 env 设置。本地 `bash -n` 和隔离回归通过；仍待 Mac602 新构建、真机授权及自动登录重启验收，尚未发布包含此选项的包。
- 2026-12-23：随包加入已有 `handover-macos.sh`（`handover-2026-12-15`，SHA-256 `b408e783560cea69013ff5906ed85b02dbbed30d0bc4c6f2bfd4beb67603ff4e`），集成安装器把它与 `rent-agent.sh`、`reset-macos.sh` 一样校验后原子安装到 `~/.rent-agent/`，Flutter 入口同时释放并设置可执行位。默认仍是 dry-run，自动登录/重启必须由运维显式 opt-in；脚本不会自动关闭 FileVault。该变更已过本地检查，尚待重新打包及真机验收，当前已发布 DMG 对应旧提交 `6ed476f7`。
- 2026-12-23：提交 `6ed476f7` 的 GitHub ARM64 构建运行 `51291293016` 成功；产物 DMG 31,720,539 bytes，SHA-256 `6425ef7f4a59995e86074b746ae535080ed83c0f45e46371f32918d1bf711cd0`，为 ad-hoc 签名预发布（无 Developer ID、未公证）。Mac602 实际安装并启动该产物后显示 CATHE 入口；点击后 Terminal 显示安装器标题、读取硬件身份并停在 SN 确认 `[y/N]`，不再出现变量名错误。未确认 SN、未输入装机码、未报名、未修改订单或管理员密码。公开下载路径已由故障旧包切换到此 CI 产物，完整下载哈希一致。
- 2026-12-23：同一源码 `6ed476f7` 也在 Mac602（macOS 27.3、Xcode 27.3、Flutter 3.44.9、Rust 1.81.0）本机构建成功并复测入口通过。为兼容 Xcode 27.3 的最低部署版本限制，该次本机构建临时把 Pods targets 的 `MACOSX_DEPLOYMENT_TARGET` 提升到 12.3；这项环境侧调整不包含在已发布的 CI 产物中。本地完整 RustDesk/Flutter 构建、ad-hoc `codesign --verify --deep --strict` 与安装后的预检均通过。本次测试应用与临时挂载已卸载清理，Mac602 的构建工具链保留。
- 2026-12-23：修复集成安装器可能将自身替换为官方 RustDesk 的问题；在报名之前核对应用内安装器资源，每次启动使用独立释放目录，打包前对应用作 ad-hoc 重签名和严格校验。源码提交与构建运行以 `AnJianhe/cathe-rustdesk-build` 的相应发布记录为准；此前 Terminal 未绑定变量报错已在 Mac602 的真实 Bash 3.2 PTY 中定位为多字节标点被并入变量名，随后为所有同类展开加花括号并在 PTY 中复测进入预检。
- 2026-12-23：关于页源码链接修正为实际公开构建仓库，第三方说明明确区分集成版与原独立安装器。具体版本需以发布记录标注的构建提交为准。
- 2026-12-23：Mac602 的新 ARM64 CI 候选 DMG 通过 `codesign --verify --deep --strict`，可安装并显示主页 CATHE 卡片；按钮释放目录使用独立子目录，但真实 Terminal 暴露 Bash 3.2 相邻全角字节导致的变量名错误，证明该候选不能作为可交付安装包。
- 2026-12-22：新增本文，记录来源和发布门槛。尚未修改上游 RustDesk 代码或制作集成二进制。
- 2026-12-22：桌面设置关于页增加 CATHE 源码与 GNU AGPL-3.0 许可入口（`flutter/lib/desktop/pages/desktop_setting_page.dart`，PR #2 / commit `03ba94b8`）；保留上游版权、隐私和许可 UI。
- 2026-12-22：`.github/workflows/flutter-tag.yml` 为 tag 构建显式授予 `contents: write`，解决 fork 默认只读令牌导致的可复用工作流启动失败（`fed3eacf`）。
- 2026-12-22：新增仅构建 macOS ARM64 的工作流 `.github/workflows/cathe-macos-arm64.yml`（从上游 `flutter-build.yml` 精简，runner 为 `macos-15`，commit `4df710db`）。GitHub-hosted ARM64 runner 在本次运行中未分配到机器，构建尚未完成，不能当作已验证产物。
- 2026-12-23：新增桌面主页 CATHE 一键装机入口；将安装器 0.1.1 的脚本、agent/reset 副本、root helper、jq 与许可说明放入 `flutter/assets/cathe/`，并由 `flutter/lib/desktop/widgets/cathe_installer_card.dart` 在用户点击时释放到应用支持目录、通过 Terminal 打开。修改 `flutter/lib/desktop/pages/desktop_home_page.dart` 仅在 macOS 非 outgoing-only 主页显示入口。安装器资源来源为 `https://github.com/AnJianhe/my-website` 的 `d63d5820be8e`。此 UI 尚未经过 Flutter analyze/build 或真机运行验证，当前先记录为开发分支，不发布为成品。
- 2026-12-23：用 Flutter 3.44.9 的 Dart 分析器检查入口文件，修复两处 `withOpacity` 弃用调用并通过分析（`5e095bde`）；在 `flutter/pubspec.yaml` 增加 `- assets/cathe/`，修复安装器资源未打进 Flutter 资产包的问题（fork `fd62dfda6`，构建镜像 `c2a7b35d`）。
- 2026-12-23：独立构建镜像 `AnJianhe/cathe-rustdesk-build` 的 GitHub ARM64 runner 运行 `51254628752` 成功，产出 `rustdesk-unsigned-macos-aarch64`。已核对 DMG 内有 11 个 `flutter_assets/assets/cathe/` 文件、Info.plist 为 RustDesk 1.5.5 (73)、主 Mach-O 为 arm64。DMG 31,745,807 bytes，SHA-256 `c5938155c3d8375e262ade1276075ce87e6283bcd7aa8fd6b7fe72b370e7d348`。
- 2026-12-23：将上述 unsigned 预发布上传至 `https://dl.mycathe.cn/rustdesk/cathe-rental/CATHE-RustDesk-arm64-1.5.5-unsigned.dmg`，并完整下载核对 SHA-256 一致。它是未签名、未公证的预发布，尚未在实体 Mac 上完成启动及远控验收，不应称为正式验收版。构建镜像源码提交 `c2a7b35d` 与本分支 `fd62dfda6` 只有 CI runner 标签不同。

后续每次修改均应在 Git 历史和本节记录修改路径、日期、目的和对应提交；保留原有版权和许可证声明。

## 发布门槛

发布的每个二进制版本，都必须能关联其准确的源码 commit、完整对应源码及构建/安装脚本，包含适用的第三方许可证和声明。下载页与应用内须清晰提供源码和 AGPL-3.0 许可证入口。任何 CATHE 代码若与 RustDesk 组合成受 AGPL 覆盖的同一作品，也随对应源码按适用许可发布；是否构成衍生作品及商标使用应由合格法律顾问按实际架构确认。

对租赁硬件或其他 User Product 的分发，还须核对 AGPL-3.0 第 6 节的安装信息要求。请勿将 API 密钥、设备 token、租客凭据、管理员密码或私钥提交进公开源码、构建日志、发布包或第三方许可证清单。

## 源码获取与初步构建

```sh
git clone --branch cathe-installer-entry https://github.com/AnJianhe/rustdesk.git
cd rustdesk
git submodule update --init --recursive
```

RustDesk 桌面 Flutter 客户端还需 Rust、Flutter、vcpkg 和平台依赖。上游构建说明及 `.github/workflows/flutter-build.yml` 为依据；CATHE 可复现的固定版本构建脚本、所有依赖及最终产品改动尚未完成，不能将这段克隆命令当作已验证的一键构建。

## 当前开发分支与验证边界

- `6ed476f7` 的 GitHub macOS ARM64 构建成功，实机已验证生成有效 ad-hoc 签名、启动、CATHE 入口和 Terminal 预检；**未完成完整报名、token/env、helper、LaunchAgent、UU 或远控链路验收**。发布物是 ad-hoc 预发布，不可写成 Apple 公证版。旧包的签名无效、Bash 3.2 变量名问题均已修复并被新 CI 包替代，旧下载记录仅作追溯。
- 仓库中 `flutter/lib/generated_bridge.dart`、`src/bridge_generated*.rs` 等文件由构建流程生成，不应手工提交。
- 官网独立的 `CATHE 一键装机` 0.1.1 与集成版内嵌安装副本不同：集成版预检要求当前 CATHE RustDesk 已在 `/Applications` 且资源匹配，然后保留应用，不下载/替换成官方 RustDesk。独立安装器的原始构建和下载官方 RustDesk 的说明仅属历史背景。
- 当前安装器仍只读检测 UU Remote，不自动安装/登录 UU（需要人工图形界面操作，可能涉及验证码/2FA）；管理员初始密码也没有自动设置成功并验证的实机记录。完整报名到交付链路、租客登录与远控验收仍待完成；需有有效测试装机码和备份/可重装前提，生产订单不应作为试跑对象。
- 发布前仍需 Developer ID 签名与公证、完整实机功能验收、进一步核对 AGPL-3.0 分发义务；发布页/Release 须保留 ad-hoc 预发布标识、准确源码提交和已知限制。
