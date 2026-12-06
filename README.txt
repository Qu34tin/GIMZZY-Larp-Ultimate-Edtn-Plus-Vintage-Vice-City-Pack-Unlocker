Gimzzy Ultimate & Vintage Installer
==================================

The user reported that the single-file installer works in-game. Compatibility
with every setup has not been independently verified; an earlier experimental
build crashed.

The bundled DLL is intended to unlock the Ultimate Edition and the Vintage
Vice City Pack. The installer supports Gimzzy-Larp and CNF Larp folders.
The publisher reports the unlocks work in-game; this has not been
independently verified.

The DLL is unsigned, its source code is not included, and its origin and
publisher have not been independently verified. No independent security
review has been performed. A DLL can execute code when loaded. Use it only
if you trust its source and are entitled to use the content.

Download only "Gimzzy-Ultimate-Vintage-Unlocker-v1.3.1.exe" from the
release. Close the game, open the installer, choose "Install + controller",
select the existing game bin folder, and enter the joystick number.
For CNF Larp, select the bin folder containing larp.exe.
If unsure of the number, select "Check controller", move the controls, and
use the Joystick number with changing readings. Confirm the installation.
Afterwards, launch normally using your existing play.cmd. The executable is
unsigned and may trigger Windows security warnings.

The installer saves the joystick number in gimzzy_controller_slot.txt and
the supplied unlocker as unlocker_original.dll beside the proxy in bin.
It refuses to overwrite a different companion. It never changes play.cmd.
Run the installer again to change the number; restart the game afterwards.
Slot numbers can change when devices are reconnected.

If a different xinput1_4.dll already exists, the installer saves it in the
same bin folder as xinput1_4.dll.backup- followed by a unique identifier.
If the DLL is already identical, it is left unchanged; the controller slot
may still be updated.

To restore a backup, start the installer, choose "Restore a backup", select
the same bin folder, and select the backup you want to restore. The current
DLL is backed up before it is replaced. Backups remain in the bin folder.
To restore the supplied unlocker instead, choose "Restore original unlocker".
The companion and controller slot file remain but are unused by the restored
unlocker. Changed controller slot files are backed up in the same folder.
If installation fails, the companion or slot file may already be present.
The error reports the slot backup path when a previous slot file was changed;
use the installer to restore the previous DLL, or restore that slot backup
manually if needed.

Only the exact bundled unlocker DLL can be disabled with "Disable unlocker";
that option does not remove the controller proxy. If an earlier DLL existed,
restore its backup instead. Disabling may remove the unlocks or prevent the
game from starting.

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
