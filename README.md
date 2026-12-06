# GIMZZY-Larp Ultimate Edtn + Vintage Vice City Pack Unlocker

> **Single-file controller beta:** The alpha was reported to work; the new single-file packaging has not been tested in-game. An earlier experimental build crashed, and this beta may still crash or affect unlocks. See [beta instructions](Experimental%20XInput%20Proxy/README.md).

![Larp installer project banner](assets/banner.svg)

A Windows installer for a supplied `xinput1_4.dll`, intended to unlock the Ultimate Edition and Vintage Vice City Pack. The installer supports the Gimzzy-Larp and CNF Larp folder layouts and can restore previous DLL backups. The publisher reports that the unlocks work in-game; this has not been independently verified.

[Download single-file beta](https://github.com/Qu34tin/GIMZZY-Larp-Ultimate-Edtn-Plus-Vintage-Vice-City-Pack-Unlocker/releases/tag/v1.3.1-beta.1) · [Stable release](https://github.com/Qu34tin/GIMZZY-Larp-Ultimate-Edtn-Plus-Vintage-Vice-City-Pack-Unlocker/releases/latest) · [Project website](https://qu34tin.github.io/GIMZZY-Larp-Ultimate-Edtn-Plus-Vintage-Vice-City-Pack-Unlocker/) · [Installation](#installation) · [Backups and restore](#backups-and-restore) · [Verify the DLL](#verify-the-dll)

> The bundled DLL is unsigned, its source code is not included, and its origin and publisher have not been independently verified. The publisher reports the unlocks work in-game; no independent security review has been performed. A DLL can execute code when loaded. Use it only if you trust its source and are entitled to use the content.

## At a glance

| | |
| --- | --- |
| **Platform** | Windows with Windows PowerShell 5.1 |
| **Destination** | An existing `Gimzzy-Larp\bin` or CNF Larp `bin` folder |
| **Installer** | PowerShell scripts and a double-clickable launcher |
| **Backups** | Existing different DLLs are preserved before replacement |
| **Privileges** | No automatic administrator elevation; write access is required |

## Installation

1. Download `Gimzzy-Controller-Installer-v1.3.1-beta.1.exe` from the beta release. The other release files are not needed to install.
2. Close the game, then double-click the downloaded installer.
3. Choose **Install + controller**, select your existing game `bin` folder, and enter the joystick number used with the working alpha. For CNF Larp, select the `bin` folder containing `larp.exe`. If unsure, choose **Check controller** and identify the joystick whose readings change as you move the controls.
4. Confirm installation, then launch using your existing `play.cmd`. No driver or launcher modification is required.

The single executable is unsigned and may trigger Windows security warnings. It unpacks its files into a temporary directory, runs the interface, and removes those temporary files afterwards. It uses `-ExecutionPolicy Bypass` only for its PowerShell process; it does not change the system execution policy. You can inspect the [wrapper](Standalone%20Installer/Installer.c), [interface](Installer.ps1), and [file operations](InstallerCore.ps1). The installer does not download files from the internet; this is not a statement about the behavior of the DLL.

## Backups and restore

If a different `xinput1_4.dll` already exists, it is saved in the same `bin` folder as `xinput1_4.dll.backup-` followed by a unique identifier. If the installed DLL already matches, nothing is changed. If no DLL was present, no backup is created.

To restore a backup:

1. Close the game and run the launcher.
2. Choose **Restore a backup** and select the same game `bin` folder.
3. Select the backup you want and confirm. The current DLL is backed up before it is replaced.

Backups remain in the `bin` folder. Choose **Restore original unlocker** to restore the supplied DLL instead. The companion and controller slot file remain in place but are unused by the original unlocker; existing slot files are backed up before changes.

If there was no previous DLL, **Disable unlocker** moves the installed unlocker DLL into a backup instead. Close the game, choose **Disable unlocker**, select its `bin` folder, and confirm. To undo this, use **Restore a backup** and select the saved DLL. Only the exact bundled unlocker DLL can be disabled this way. If an earlier DLL existed, restore its backup instead.

Disabling the unlocker may remove the unlocks or prevent the game from starting. It is a troubleshooting step, not a confirmed controller fix.

## Verify the DLL

The installer checks the bundled DLL against this SHA-256 hash:

```text
9DFEAE0B32A3E39377906707148235792CB167432911CAC60360B05D69533ECF
```

To check the extracted file yourself, open PowerShell in the extracted folder and run:

```powershell
Get-FileHash -LiteralPath '.\xinput1_4.dll' -Algorithm SHA256
```

The hash checks whether the file matches the one documented here; it does **not** prove who made it or that it is safe. The supplied binary has no Authenticode signature. The installer scripts are available for inspection, but the DLL is distributed as a binary without source in this repository.

## Troubleshooting

- **Controller beta:** For limitations and recovery steps, see [Controller beta instructions](Experimental%20XInput%20Proxy/README.md). If a joystick number changes after reconnecting a device, rerun the installer with the correct number.
- **Folder rejected:** Select the existing `bin` folder, not the game root. For CNF Larp it must contain `larp.exe`.
- **Permission or file-in-use error:** Close the game and use an account with permission to write to the selected folder.
- **DLL already installed:** Its contents match the bundled file, so the installer leaves it unchanged.
- **Backup not shown:** Select the same `bin` folder where the installer created the backup.
- **Controller not working:** Xbox One controllers have also been reported affected. A player reported that using [DualShock4 emulator 2.2](https://github.com/r57zone/DualShock4-emulator/releases/tag/2.2) to present an Xbox controller as a virtual DS4 worked for them. This is a third-party workaround, not a confirmed fix for every controller or game. The emulator requires the separately installed ViGEmBus driver, which its developer has [retired](https://docs.nefarius.at/projects/ViGEm/End-of-Life/). Its setup also requires the Microsoft Visual C++ Redistributable. The physical and virtual controllers may both be detected, causing duplicate input. Review the emulator's instructions and driver risks before deciding whether to use it; neither is included in this installer.

The install and restore file operations were checked using temporary test files; the DLL itself was not executed as part of that validation. The publisher reports the unlocks work in-game; compatibility has not been independently verified. For other problems, [open an issue](https://github.com/Qu34tin/GIMZZY-Larp-Ultimate-Edtn-Plus-Vintage-Vice-City-Pack-Unlocker/issues) without including private information.

## License

The installer source files listed in [LICENSE](LICENSE) are available under the MIT license. The bundled `xinput1_4.dll`, controller beta and diagnostic files, website, documentation, and artwork are not covered by that license.
