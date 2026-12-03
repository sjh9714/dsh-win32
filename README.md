# dsh-win32

[![npm](https://img.shields.io/npm/v/dsh-win32?style=flat-square&label=npm&color=cb3837)](https://www.npmjs.com/package/dsh-win32)
[![CI](https://img.shields.io/github/actions/workflow/status/sjh9714/dsh-win32/ci.yml?style=flat-square&label=CI)](https://github.com/sjh9714/dsh-win32/actions/workflows/ci.yml)
[![stars](https://img.shields.io/github/stars/sjh9714/dsh-win32?style=flat-square)](https://github.com/sjh9714/dsh-win32/stargazers)
![win32](https://img.shields.io/badge/platform-win32-0078D4?style=flat-square)
[![MIT](https://img.shields.io/badge/license-MIT-blue?style=flat-square)](./LICENSE)

**Fix and live-verify DeepSeek Harness on native Windows. Official PowerShell. Workspace Write. No WSL.**

```powershell
npx dsh-win32 setup
```

[中文](./docs/README.zh.md) · [First-Run Walkthrough](./docs/windows-first-run.md) · [中文排错指南](https://github.com/sjh9714/dsh-win32/blob/master/docs/windows-first-run.zh.md) · [Coding Agent Prompt](https://github.com/sjh9714/dsh-win32/blob/master/docs/agent-setup.md) · [Disable / Uninstall](./docs/uninstall.md) · [Windows Evidence](./docs/windows-details.md)

Current DeepSeek Harness already includes persistent PowerShell and a Windows ACL sandbox. `dsh-win32` checks that official stack, finds known Windows failures, applies only repairs it can prove safe, and creates a desktop shortcut. It does not install Git, PowerShell, busybox, WSL, or another DSH bundle on the current path.

> **Important:** Use the standalone CLI above on current DSH. Do **not** run `dsh plugin --profile web add dsh-win32` for this workflow: that installs the legacy bundle, not the current Windows setup path. Need to disconnect the old plugin offline even when DSH cannot start? Run `npx dsh-win32@0.17.14 disable --profile web` (then add `--apply` after stopping DSH). See [disable / uninstall / remove](./docs/uninstall.md).

![Reproduced dsh-win32 setup on current DSH](./assets/demo.gif)

*Reproduced setup flow (not a screen recording). Checks the official persistent PowerShell and Workspace Write packages, creates the shortcut, and leaves the profile on the stock Minimal preset.*

## How dsh-win32 works

```mermaid
flowchart LR
  Setup["npx dsh-win32 setup / doctor"] --> Check["Verify Official DSH Stack<br/>PowerShell 7 · koffi · package contract"]
  Check --> Fix["Safe Targeted Repair<br/>broken koffi only · leaves stock preset"]
  Check --> Probe["Isolated Acceptance Probe<br/>persistent PTY + Windows ACL sandbox"]
  Fix --> Shortcut["Desktop Shortcut<br/>DeepSeek Harness (Web profile)"]
  Probe --> Shortcut
```

## Command overview

| Command | Mode | Platform | Purpose |
| --- | --- | --- | --- |
| `npx dsh-win32 setup` | Safe setup | Windows | Checks official DSH stack, PowerShell 7 & `koffi`, creates desktop shortcut |
| `npx dsh-win32 setup --verify` | Setup + probe | Windows | Runs `setup` followed by live isolated PTY + ACL sandbox acceptance |
| `npx dsh-win32 verify [--json]` | Isolated probe | Windows | Model- and API-key-free acceptance check against an installed DSH stack |
| `npx dsh-win32 doctor [--json]` | Read-only | Win · macOS · Linux | Verifies published Windows package contract & local failures (`dsh-doctor/v1`) |
| `npx dsh-win32 fix` | Targeted repair | Windows | Repairs known broken or non-loading `koffi` bindings and re-verifies load |
| `npx dsh-win32 preflight [--target]` | Read-only | Win · macOS · Linux | Checks plugins, Node floor, PowerShell 7 & breaking rules before upgrading |
| `npx dsh-win32 disable --profile web` | Preview / `--apply` | Win · macOS · Linux | Backs up manifest and disconnects the old legacy bundle offline |

If DSH will not launch or a check fails, start with the [Windows first-run walkthrough](./docs/windows-first-run.md) and [share your first-run result](https://github.com/sjh9714/dsh-win32/issues/new?template=first-run.md), including attempts that are still blocked.

## What setup does

- Checks the latest published DSH Windows package contract
- Checks PowerShell 7 and known broken `koffi` runtimes
- Creates a `DeepSeek Harness` desktop shortcut for the Web profile
- Leaves the official profile and preset unchanged
- Shows the exact next steps for a first session

After setup, open DSH, add a workspace, choose the stock **Minimal** preset, and keep **Workspace Write** enabled.

Use another profile without creating a shortcut:

```powershell
npx dsh-win32 setup --profile desktop --no-shortcut
```

`--sandboxed` remains accepted for old notes and scripts. Current DSH already provides the sandbox, so the flag makes no extra change.

## Live verification of an installed stack

From **0.17.12**, opt in to setup followed by one installed-stack check:

```powershell
npx dsh-win32 setup --verify
```

Use `--profile NAME --no-shortcut` when appropriate. Ordinary `setup` is unchanged; `--legacy --verify` is rejected. Setup and component acceptance are reported separately, and a failed or unsupported verification makes the command exit nonzero. This does not install DSH or prove a complete Desktop/Minimal session. For a check without setup or JSON output, use the standalone command:

```powershell
npx dsh-win32 verify
npx dsh-win32 verify --json
```

`verify` is a model- and API-key-free acceptance run against an **already installed** `@deepseek-ai/dsh` dependency tree. It does not use registry metadata as proof. In an isolated temporary home and workspace it invokes the installed model-facing persistent `pwsh` tool through the official terminal, subprocess, Workspace Write policy, and Windows ACL sandbox components.

A pass requires all of these live observations:

- 64-bit PowerShell 7 launches and reports a real executable
- two `pwsh` calls retain the same PTY, current directory, and environment state
- exact content is written and read inside the temporary workspace
- a normal-process control can write the isolated outside target, while confined PowerShell is denied and creates no file
- the shell recovers after denial; cancellation tears down its PTY; a replacement call works; and a second cancellation tears down cleanly
- every runtime resource, temporary home, and temporary workspace is removed

No user DSH profile, config, workspace, or PowerShell profile is loaded or changed. Secret-bearing environment variables are not passed to the worker, and reports contain no tested paths or terminal output. Native Windows and a DSH-supported Node release are required; Node 23 is explicitly unsupported.

If a timeout or output limit leaves worker or descendant containment unconfirmed, verification fails and preserves the isolated snapshot instead of deleting files under a potentially live process.

`verify` creates its own Workspace Write policy and Windows ACL-confined PowerShell child. If you run it from an agent that is already inside another Workspace Write or Windows ACL sandbox, approve one unsandboxed/full-access execution for **this verify command only**; otherwise the nested restricted-token/ConPTY layers can stall before PowerShell launches. This does not bypass the acceptance boundary: the inner child under test remains confined, and the outside-write denial is still required to pass. Worker timeouts report only a fixed, path-free progress checkpoint so nested-launch stalls can be distinguished without exposing terminal output or environment values.

The boundary is deliberate: this composes the installed official components and invokes the real persistent tool, but it does not start the complete stock Minimal host/preset, run the plugin installer, execute hook bridges, or make a model request. A pass must therefore be read as component-chain acceptance, not as an end-to-end stock-session or hook-enforcement claim.

Tools run under a non-driving synthetic agent with a real temporary DSH session. The verifier does not instantiate DSH's private agent-loop inbox; any attempt to use that inbox fails the check instead of returning fabricated state.

The repository CI installs `@deepseek-ai/dsh@latest` from scratch and runs this acceptance on real Windows. Pushes, pull requests, and manual runs cover npm and strict pnpm layouts on Node 24.9, the floor DSH 0.2.2 declares, and the newest Node 24. A weekly upstream watch retains both installers on Node 24.9, so a new DSH publication is checked even when dsh-win32 itself has not changed.

The pnpm lane preserves a strict 24-hour publication cooldown and an explicit build-script allowlist. It can select an older eligible release than npm. Read the installed DSH version in each result; a pass is not evidence for a release that the package manager has not installed.

## Doctor and safe repair

```powershell
npx dsh-win32 doctor
npx dsh-win32 doctor --json
npx dsh-win32 fix
```

`doctor` verifies the published DSH Windows package contract and checks local Windows failures. Its JSON output follows the `dsh-doctor/v1` envelope. Use `verify` when you need live evidence from the installed stack rather than registry metadata.

`fix` only repairs installed `koffi` versions that are known broken or fail a real runtime load. It verifies the load again after repair.

## Check an upgrade before you run it

```powershell
npx dsh-win32 preflight
npx dsh-win32 preflight --target 0.2.2-alpha.2 --profile web
npx dsh-win32 preflight --json
```

`preflight` answers one question: can this profile move to that DSH version? It is read-only and also runs on macOS and Linux. `--target` takes an exact version or a dist-tag of `@deepseek-ai/dsh` and defaults to `latest`.

- **Plugins.** It reads the third-party plugins in the profile, including disabled ones, and applies the host's own rule to the target: `engines.dsh` decides alone when present, otherwise the DSH peers must match, and prereleases count. CI compares this judgment with the installed `dsh-app-boot`. An exemption from `dsh plugin allow-version` counts only if it names the exact target.
- **Node.** It uses the target's `engines.node`. Some releases declare none, so it then falls back to `^22.19.0 || >=24` and says so.
- **Windows.** It checks that PowerShell 7 exists and that `pwsh` resolves through PATH.
- **Release rules.** It warns when the upgrade crosses a known behavior change, such as saved model IDs, API key sources, the SSH protocol, tool execution modes, web search providers, worktree cleanup, or Windows extra-directory grants. These are reminders. It does not read your settings to confirm that you are affected. A target newer than the last release reviewed for these rules gets its own warning, because nothing has checked its changes.

Exit codes follow `doctor`: 0 all pass, 1 any warning, 2 any failure. A target or profile it cannot read is a failure, so a preflight that could not finish never looks safe. For an incompatible plugin it looks up the plugin's newest release and suggests that version if it fits, or suggests staying on your installed DSH. A pass is not proof the upgrade will work. It covers declared requirements and known changes only, and it does not install or launch the target. Use `verify` after upgrading.

## Upstream plugin and hook boundaries

Two current DSH control paths sit outside repairs that dsh-win32 can safely apply:

- On Windows, `dsh plugin add` can split a local package path containing spaces, and relative package paths can resolve from an unexpected working directory ([upstream #2485](https://github.com/deepseek-ai/deepseek-harness/discussions/2485)). Prefer a published package specifier. If a local package is unavoidable, stage it at a space-free absolute path and read back the installed package identity rather than trusting a successful command alone.
- Hook logs are not proof that enforcement happened. An interpreter-backed Claude Code hook can lose its blocking exit code through PowerShell on Windows ([upstream #2485](https://github.com/deepseek-ai/deepseek-harness/discussions/2485)), while a `{"continue": false}` result can be recorded as `decision: stop` without halting the run ([upstream #1514](https://github.com/deepseek-ai/deepseek-harness/discussions/1514)). After changing hooks or upgrading DSH, run a harmless unconditional deny canary and confirm the target action is actually blocked.

`doctor` cannot prove either behavior from package metadata, and `verify` deliberately avoids user profiles, hook configuration, model requests, and plugin installation. They therefore do not report these upstream paths as passing. The canary remains a user-controlled end-to-end check until DSH exposes a safe, isolated hook acceptance interface.

## Bring an existing setup

Once the Windows checks pass, [dsh-movein](https://github.com/sjh9714/dsh-movein) can preview importing an existing Claude Code, Codex, or OpenCode setup. It is optional and separate from Windows setup: dsh-win32 does not install it for you.

Start with a preview in the project you want to move. Do not add `--apply` until you have reviewed the destinations, conflicts, and unsupported settings.

```powershell
npx dsh-movein
```

Moving configuration does not prove hook enforcement or a complete stock Minimal session. Keep the verification boundaries above.

## Legacy DSH

DSH rc.6 and older did not ship the current official PowerShell stack. The previous Git Bash and busybox presets remain available behind an explicit flag.

The package's `@deepseek-ai/dsh-subprocess-local` peer range, `>=0.1.0-rc.5 <0.1.0-rc.7`, intentionally bounds that legacy bundle. It is not the host version range for the standalone `setup`, `doctor`, or `verify` commands, which do not wire the bundle into current DSH. A successful `dsh plugin add` is not compatibility evidence; the missing host-peer warning is tracked in [upstream #6680](https://github.com/deepseek-ai/deepseek-harness/discussions/6680).

If a newer host reports `skipping profile bundle "dsh-win32"` or an incompatible subprocess peer, do not widen the range or grant an `allow-version` exemption as a repair. DSH `0.1.7-rc.1` requires a different process-inspector snapshot contract from this legacy bundle; the bundle is not compatible merely because it loads or `--dump-config` succeeds. Follow the [compatibility-warning migration guide](https://github.com/sjh9714/dsh-win32/blob/master/docs/windows-first-run.md#if-dsh-skips-the-legacy-dsh-win32-bundle). Current DSH already has its own Windows process inspector.

If a current DSH profile already lists dsh-win32 as a plugin, run `npx dsh-win32 doctor --profile NAME` with that profile's actual name. Doctor warns about the legacy bundle and suggests a removal command; it does not remove anything. Review and back up the affected profile before deciding whether to remove it.

```powershell
npx dsh-win32 setup --legacy
npx dsh-win32 setup --legacy --sandboxed
npx dsh-win32 doctor --legacy
```

Legacy setup requests the exact invoked dsh-win32 version without lowering the profile's pnpm release-age or build policy. If a new release is held, wait for the configured cooldown and retry; do not add a release-age bypass.

Legacy setup reinstalls default presets. From 0.17.10, an existing preset is first moved intact to a unique backup under `$DSH_HOME/dsh-win32/preset-backups` (or `~/.dsh/dsh-win32/preset-backups`). Custom edits remain in that backup, not in the new active preset. Plugin activation still leaves existing presets untouched. To fix only a missing persona `text`/`prefix` field without resetting your custom tools or shell settings, use the [in-place recovery instructions](./docs/windows-details.md#persona-config-recovery).

On Windows, `doctor --legacy` checks installed persona keys without rewriting rosters or printing their prompt text. A passing key check is not proof of full host/session compatibility. Add `--profile NAME` when inspecting a non-web profile; recovery commands retain that selection and legacy mode.

The legacy Git Bash preset needs `danger-full-access`. The legacy busybox preset can run in Workspace Write. Neither path installs Git automatically.

[Read the implementation evidence, compatibility history, and complete legacy limitations](./docs/windows-details.md).

## Honest limits

- `doctor` checks published package metadata; `verify` separately reports and loads the selected installed DSH identity.
- `verify` does not boot the complete stock Minimal host/preset, so host wiring and UI session ownership remain outside its pass claim.
- Neither command validates `dsh plugin add` path handling or hook enforcement; see the upstream boundaries above.
- PowerShell 7 is recommended. dsh-win32 does not install it.
- A legacy busybox session uses ash rather than Bash.
- Editing a legacy encoded file writes UTF-8.
- Treat `C:\tmp` as outside the expected legacy write fence until the upstream Windows path issue is fixed.

## License

[MIT](./LICENSE)
