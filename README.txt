Gimzzy Ultimate & Vintage Installer
==================================

CONTROLLER BETA: A previous experimental build was reported to crash the
game. This build is not verified in-game and may also crash or affect
unlocks. See "Experimental XInput Proxy\README.md" for testing and recovery.

The bundled DLL is intended to unlock the Ultimate Edition and the Vintage
Vice City Pack. The installer supports Gimzzy-Larp and CNF Larp folders.
The publisher reports the unlocks work in-game; this has not been
independently verified.

The DLL is unsigned, its source code is not included, and its origin and
publisher have not been independently verified. No independent security
review has been performed. A DLL can execute code when loaded. Use it only
if you trust its source and are entitled to use the content.

Keep all files in this folder together. Double-click
"Install Gimzzy Ultimate and Vintage.cmd", choose "Install DLL", and select
the existing game bin folder. For CNF Larp, select the bin folder containing
larp.exe. Confirm the destination to install the supplied xinput1_4.dll.

If a different xinput1_4.dll already exists, the installer saves it in the
same bin folder as xinput1_4.dll.backup- followed by a unique identifier.
If the DLL is already identical, nothing is changed.

To restore a backup, start the launcher, choose "Restore a backup", select
the same bin folder, and select the backup you want to restore. The current
DLL is backed up before it is replaced. Backups remain in the bin folder.

If there was no previous DLL, choose "Disable unlocker" to move the
installed unlocker DLL to a backup. Use "Restore a backup" to undo this.
Only the exact bundled DLL can be disabled. If an earlier DLL existed,
restore its backup instead. Disabling may remove the unlocks or prevent the
game from starting; it is not a confirmed controller fix.

For controller problems, one player reported a temporary workaround using
DualShock4 emulator 2.2 to present an Xbox controller as a virtual DS4:
https://github.com/r57zone/DualShock4-emulator/releases/tag/2.2
This is not confirmed to work for everyone. It requires the separately
installed ViGEmBus driver (now retired) and Visual C++ Redistributable.
The physical and virtual controllers may both be detected. Neither the
emulator nor its driver is included in this installer.

The selected game bin folder must already exist. If Windows reports a
permission error, choose a location your account can modify or use an account
with permission to write there. The installer does not request administrator
access. It checks that its bundled DLL matches the originally supplied file.
The hash check does not verify the DLL's publisher or safety. See README.md
for verification steps, limitations, and troubleshooting.
