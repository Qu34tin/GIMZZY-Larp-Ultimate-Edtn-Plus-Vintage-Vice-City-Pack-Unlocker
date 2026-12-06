Gimzzy Ultimate & Vintage Installer
==================================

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

The selected game bin folder must already exist. If Windows reports a
permission error, choose a location your account can modify or use an account
with permission to write there. The installer does not request administrator
access. It checks that its bundled DLL matches the originally supplied file.
The hash check does not verify the DLL's publisher or safety. See README.md
for verification steps, limitations, and troubleshooting.
