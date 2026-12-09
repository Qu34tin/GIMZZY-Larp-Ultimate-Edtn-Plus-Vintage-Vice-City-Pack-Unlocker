<div align="center">

![Larp installer project banner](assets/banner.svg)

# Ultimate + Vintage Unlocker

**One-click unlocker for Gimzzy-Larp, CNF Larp, LarpCity, larp-amd and MiniXS/MiniVI — Ultimate Edition + Vintage Vice City Pack, with controller support.**

[![Latest release](https://img.shields.io/github/v/release/Qu34tin/VI-Larp-UED-VVC-Unlocker?style=for-the-badge&color=7c3aed)](https://github.com/Qu34tin/VI-Larp-UED-VVC-Unlocker/releases/latest)
[![Project website](https://img.shields.io/badge/website-qu34tin.github.io-2e1065?style=for-the-badge)](https://qu34tin.github.io/VI-Larp-UED-VVC-Unlocker/)
[![Platform](https://img.shields.io/badge/Windows-10%2F11-64748b?style=for-the-badge)](#installation)

</div>

A single native Windows executable (written in Rust) that installs the supplied `xinput1_4.dll` unlocker plus an experimental controller proxy into your existing game folder. No extraction, no drivers, no launcher modifications — launch the game the way you always do.

> ⚠️ **Trust note:** The bundled DLLs are unsigned and their origin has not been independently verified. A DLL executes code when loaded by the game. Only use this if you trust the source and are entitled to use the content. Windows SmartScreen may warn about the unsigned installer — choose *More info → Run anyway* only if you trust it.

## Supported game layouts

| Layout | What to select |
| --- | --- |
| Gimzzy-Larp / CNF Larp / larp-amd | The game folder or its `bin` folder containing `larp.exe` |
| LarpCity (larpcity/larp) | The game folder or its `bin` folder containing `larp.exe` — **controller support only**: the unlock patch targets the Gimzzy/CNF runner and does not apply to LarpCity's runner (the installer detects this and warns before installing) |
| Gimzzy 2.0–4.0 (any top-folder name) | The top folder or its `bin` folder containing `larp.exe` |
| MiniXS / MiniVI | The folder containing `MiniXS.exe` or `MiniVI.exe` |

The installer auto-detects a matching folder in your Documents, Desktop, Downloads and Program Files folders, and validates every selection before touching any file. You can pick either the top game folder (e.g. `…\Larp`) or its `bin` folder — the installer resolves both and shows which executable and runner it detected.

## Installation

1. Download [`GimzzyUnlockerInstaller.exe`](https://github.com/Qu34tin/VI-Larp-UED-VVC-Unlocker/releases/latest/download/GimzzyUnlockerInstaller.exe) from the latest release. Nothing else is needed.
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

## Controller diagnostic

Run `GimzzyUnlockerInstaller.exe --check-controller [seconds]` (1–120, default 15) from a terminal, or use the *Check controller* button in the wizard. It samples Windows XInput and the legacy joystick API and prints live stick/button readings plus device names. Nothing is saved or sent anywhere.

## Verify your download

SHA-256 of `GimzzyUnlockerInstaller.exe` (v1.7.0):

```text
888BFE58681E521C63C4C570528DC6A21608AE231D93A0E7ABEF66F7D5027452
```

```powershell
Get-FileHash -LiteralPath '.\GimzzyUnlockerInstaller.exe' -Algorithm SHA256
```

The hash only proves your file matches the published one — it says nothing about safety. The bundled unlocker DLL (`xinput1_4.dll`) SHA-256 is `9DFEAE0B32A3E39377906707148235792CB167432911CAC60360B05D69533ECF`.

## Build from source

Requires [Rust](https://rustup.rs) (`cargo` on PATH):

```powershell
.\installer-rust\Build.ps1 -Proxy ".\proxy\xinput1_4.dll" -Output ".\GimzzyUnlockerInstaller.exe"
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
- **After a game update:** updates may overwrite `bin` files — simply rerun the installer.

## Repository layout

| Path | Contents |
| --- | --- |
| `installer-rust/` | The native installer (Rust + egui): wizard GUI, file operations, controller diagnostic |
| `proxy/` | Controller-proxy C source and the prebuilt `xinput1_4.dll` payload |
| `xinput1_4.dll` | Bundled unlocker payload (embedded in the installer at build time) |
| `docs/` | Project website (GitHub Pages) |

## License

Installer source code is MIT licensed (see [LICENSE](LICENSE)). The bundled DLL payloads, artwork and website assets are not covered by that license and are provided as-is without warranty.
