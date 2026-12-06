# GIMZZY-Larp Ultimate Edtn + Vintage Vice City Pack Unlocker

![Larp installer project banner](assets/banner.svg)

A Windows installer for a supplied `xinput1_4.dll`, intended to unlock the Ultimate Edition and Vintage Vice City Pack. The installer supports the Gimzzy-Larp and CNF Larp folder layouts and can restore previous DLL backups. The publisher reports that the unlocks work in-game; this has not been independently verified.

[Download latest release](https://github.com/Qu34tin/GIMZZY-Larp-Ultimate-Edtn-Plus-Vintage-Vice-City-Pack-Unlocker/releases/latest) · [Project website](https://qu34tin.github.io/GIMZZY-Larp-Ultimate-Edtn-Plus-Vintage-Vice-City-Pack-Unlocker/) · [Installation](#installation) · [Backups and restore](#backups-and-restore) · [Verify the DLL](#verify-the-dll)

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

1. Download the installer ZIP from the [latest release](https://github.com/Qu34tin/GIMZZY-Larp-Ultimate-Edtn-Plus-Vintage-Vice-City-Pack-Unlocker/releases/latest) and extract it, keeping the files together. Alternatively, download this repository as a ZIP.
2. Close the game, then double-click `Install Gimzzy Ultimate and Vintage.cmd`.
3. Choose **Install DLL**, select your existing game `bin` folder, and confirm. For CNF Larp, select the `bin` folder containing `larp.exe`.
4. Read the result message. It reports whether the DLL was installed, already matched, or an error occurred.

The launcher uses `-ExecutionPolicy Bypass` for its PowerShell process; it does not change the system execution policy. You can inspect the [launcher](Install%20Gimzzy%20Ultimate%20and%20Vintage.cmd), [interface](Installer.ps1), and [file operations](InstallerCore.ps1) before running them. The installer scripts do not download files from the internet; this is not a statement about the behavior of the DLL.

## Backups and restore

If a different `xinput1_4.dll` already exists, it is saved in the same `bin` folder as `xinput1_4.dll.backup-` followed by a unique identifier. If the installed DLL already matches, nothing is changed. If no DLL was present, no backup is created.

To restore a backup:

1. Close the game and run the launcher.
2. Choose **Restore a backup** and select the same game `bin` folder.
3. Select the backup you want and confirm. The current DLL is backed up before it is replaced.

Backups remain in the `bin` folder. There is no automatic uninstall. If there was no DLL before installation, there is no previous file to restore.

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

- **Folder rejected:** Select the existing `bin` folder, not the game root. For CNF Larp it must contain `larp.exe`.
- **Permission or file-in-use error:** Close the game and use an account with permission to write to the selected folder.
- **DLL already installed:** Its contents match the bundled file, so the installer leaves it unchanged.
- **Backup not shown:** Select the same `bin` folder where the installer created the backup.

The install and restore file operations were checked using temporary test files; the DLL itself was not executed as part of that validation. The publisher reports the unlocks work in-game; compatibility has not been independently verified. For other problems, [open an issue](https://github.com/Qu34tin/GIMZZY-Larp-Ultimate-Edtn-Plus-Vintage-Vice-City-Pack-Unlocker/issues) without including private information.

## License

The installer source files listed in [LICENSE](LICENSE) are available under the MIT license. The bundled `xinput1_4.dll`, website, documentation, and artwork are not covered by that license.
