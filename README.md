<div align="center">

![Larp installer project banner](assets/banner.svg)

# Ultimate + Vintage Unlocker

**One-click unlocker for Gimzzy-Larp, CNF Larp, LarpCity, larp-amd, Vodka and MiniXS/MiniVI — Ultimate Edition + Vintage Vice City Pack, with controller support.**

[![Latest release](https://img.shields.io/github/v/release/Qu34tin/VI-Larp-UED-VVC-Unlocker?style=for-the-badge&color=7c3aed)](https://github.com/Qu34tin/VI-Larp-UED-VVC-Unlocker/releases/latest)
[![Project website](https://img.shields.io/badge/website-qu34tin.github.io-2e1065?style=for-the-badge)](https://qu34tin.github.io/VI-Larp-UED-VVC-Unlocker/)
[![Platform](https://img.shields.io/badge/Windows-10%2F11-64748b?style=for-the-badge)](#installation)

</div>

A single native Windows executable (written in Rust) that installs the supplied `xinput1_4.dll` unlocker plus a controller proxy into your existing game folder. On Vodka and LarpCity the proxy also applies the `is_license_valid` override in memory at every launch, so executable updates cannot strip the unlock. No extraction, no drivers, no launcher modifications — launch the game the way you always do.

## Supported game layouts

| Layout | What to select |
| --- | --- |
| Gimzzy-Larp / CNF Larp / larp-amd | The game folder or its `bin` folder containing `larp.exe` |
| LarpCity (larpcity/larp) | The game folder or its `bin` folder containing `larp.exe` — unlock and controller both apply: setup also patches `larp.exe` in place (original backed up as `larp.exe.backup-<id>`) so the LarpCity runner reports content as owned. Use **Recovery → Restore original larp.exe** (or `--restore-larp-backup`) to undo. Unrecognised `larp.exe` builds are still patched via the `is_license_valid` override fallback (backup created first) |
| Vodka (vodka-win64) | The folder containing `vodka.exe` — standalone NVIDIA RTX runner launching your own copy of the Xbox Series title. Setup patches `vodka.exe` (the `is_license_valid` override; original backed up as `vodka.exe.backup-<id>` first) and installs the controller proxy with the full standard XInput surface (GetState, SetState, GetCapabilities, Enable, battery, keystroke, audio-device queries) that SDL3 loads by name, so controller input works. The proxy re-applies the override in memory at every launch, so game updates cannot strip the unlock |
| Gimzzy 2.0–4.0 (any top-folder name) | The top folder or its `bin` folder containing `larp.exe` |
| MiniXS / MiniVI | The folder containing `MiniXS.exe` or `MiniVI.exe` |

The installer auto-detects a matching folder in your Documents, Desktop, Downloads and Program Files folders, and validates every selection before touching any file. You can pick either the top game folder (e.g. `…\Larp`) or its `bin` folder — the installer resolves both and shows which executable and runner it detected.

## Installation

1. Download [`UltimateVintageUnlocker.exe`](https://github.com/Qu34tin/VI-Larp-UED-VVC-Unlocker/releases/latest/download/UltimateVintageUnlocker.exe) from the latest release. Nothing else is needed.
2. Close the game, then double-click the installer.
3. **Choose your game folder** — the auto-detected folder is pre-filled; use *Browse…* to pick another one.
4. **Pick your controller** — select the joystick number (usually `0`). Not sure? Click *Check controller* and move your sticks/buttons; the diagnostic shows live readings and the joystick index.
5. **Confirm and play** — click *Install + controller*, confirm, then start the game with your existing launcher (`play.cmd`, LarpCity/larp-amd launcher, MiniXS, …).

No administrator rights are required, but the selected folder must be writable.

## Recovery

Every replaced file is backed up first (`xinput1_4.dll.backup-<id>` in the same folder). The **Recovery** card in the installer can, at any time:

- **Restore a backup** — put back any installer-created DLL backup.
- **Restore original unlocker** — reinstall the bundled unlocker DLL (controller proxy disabled).
- **Disable unlocker** — move the exact bundled unlocker DLL into a backup.
- **Restore original larp.exe** — put back the pristine `larp.exe` from the newest `larp.exe.backup-<id>` (LarpCity; the patched exe is backed up first).

From a terminal you can also patch/restore the LarpCity executable directly:

```powershell
UltimateVintageUnlocker.exe --patch-larpcity-exe <game-or-bin-folder>
UltimateVintageUnlocker.exe --restore-larp-backup <game-or-bin-folder>
```

And the MiniXS executable (patches the license-object references in `MiniXS.exe`/`MiniVI.exe`):

```powershell
UltimateVintageUnlocker.exe --patch-minixs-exe <game-or-bin-folder>
UltimateVintageUnlocker.exe --restore-minixs-backup <game-or-bin-folder>
```

## Controller diagnostic

Run `UltimateVintageUnlocker.exe --check-controller [seconds]` (1–120, default 15) from a terminal, or use the *Check controller* button in the wizard. It samples Windows XInput and the legacy joystick API and prints live stick/button readings plus device names. Nothing is saved or sent anywhere.

## Verify your download

SHA-256 of `UltimateVintageUnlocker.exe` (v2.0.7):

```text
F94E286B8DA0953646D18DC362F05EF7418094E5C9913AC73D760A666264536D
```

```powershell
Get-FileHash -LiteralPath '.\UltimateVintageUnlocker.exe' -Algorithm SHA256
```

The hash only proves your file matches the published one — it says nothing about safety. The bundled unlocker DLL (`xinput1_4.dll`) SHA-256 is `9DFEAE0B32A3E39377906707148235792CB167432911CAC60360B05D69533ECF`. The controller-proxy DLL installed with controller support (`proxy/xinput1_4.dll`) SHA-256 is `2F080DCC3B116133003AEBB59D2F94A6767907E85B5A4AC41F7AA6C45AA5023A`.

## Build from source

Requires [Rust](https://rustup.rs) (`cargo` on PATH):

```powershell
.\installer-rust\Build.ps1 -Proxy ".\proxy\xinput1_4.dll" -Output ".\UltimateVintageUnlocker.exe"
```

The script verifies the payload hashes, runs `cargo build --release`, and copies the result to `-Output`. Or build directly:

```powershell
cargo build --release --manifest-path installer-rust/Cargo.toml
cargo test --manifest-path installer-rust/Cargo.toml
```

## Troubleshooting

- **Folder rejected:** pick the `bin` folder containing `larp.exe` (not the game root) — or, for MiniXS, the folder containing `MiniXS.exe`.
- **File-in-use / permission error:** close the game and make sure your account can write to the selected folder.
- **"Already installed":** the DLL in the folder already matches the bundled one; nothing was changed. The controller slot may still update.
- **Controller not detected in game:** rerun the installer and try a different joystick number; if you reconnect devices, numbers can shift. Use *Check controller* to identify the right index.
- **After a game update:** updates may overwrite `bin` files — simply rerun the installer. On Vodka and LarpCity the proxy DLL additionally re-applies the `is_license_valid` override in memory at every launch, so an update to the game executable alone no longer strips the unlock.

## Repository layout

| Path | Contents |
| --- | --- |
| `installer-rust/` | The native installer (Rust + egui): wizard GUI, file operations, controller diagnostic |
| `proxy/` | Controller-proxy C source and the prebuilt `xinput1_4.dll` payload |
| `xinput1_4.dll` | Bundled unlocker payload (embedded in the installer at build time) |
| `docs/` | Project website (GitHub Pages) |

## License

Installer source code is MIT licensed (see [LICENSE](LICENSE)). The bundled DLL payloads, artwork and website assets are not covered by that license and are provided as-is without warranty.
