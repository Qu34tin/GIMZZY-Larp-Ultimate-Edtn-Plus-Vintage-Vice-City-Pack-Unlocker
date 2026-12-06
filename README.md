# Gimzzy Ultimate & Vintage Installer

A small Windows installer for the bundled `xinput1_4.dll`, intended to unlock the Ultimate Edition and the Vintage Vice City Pack in Gimzzy-Larp. It installs the DLL into an existing `Gimzzy-Larp\bin` folder and lets you restore a previous DLL from a backup.

## Install

1. Download this repository as a ZIP and extract it, keeping the files together.
2. Double-click `Install Gimzzy Ultimate and Vintage.cmd` and choose **Install DLL**.
3. Select your existing `Gimzzy-Larp\bin` folder and confirm.

The installer uses Windows PowerShell 5.1 and does not request administrator access. Your account needs permission to write to the selected folder.

If a different `xinput1_4.dll` is already present, it is backed up in the same folder as `xinput1_4.dll.backup-` followed by a unique identifier. If the installed DLL already matches the bundled file, no files are changed.

## Restore

Run the launcher, choose **Restore a backup**, select the same `Gimzzy-Larp\bin` folder, and choose a backup created by the installer. The current DLL is backed up before it is replaced. Backups remain in the `bin` folder.

## Bundled file

The installer checks the bundled DLL's SHA-256 hash before installing it:

```text
9DFEAE0B32A3E39377906707148235792CB167432911CAC60360B05D69533ECF
```
