Controller diagnostic
=====================

This tool helps investigate controller problems. It does not fix them.
It reads Windows XInput and legacy joystick APIs. It does not read the
game's SDL input or determine whether the unlocker DLL caused a problem.
No driver is installed and the game and its files are not changed.

1. Connect the controller.
2. Double-click "Check controller.cmd".
3. During the 15-second check, move both sticks and hold buttons and
   triggers for two seconds each. Readings should change as you use them.
4. Share the relevant output if you want help diagnosing it. Device names
   are shown; remove any personal paths and other details you prefer not
   to share. Nothing is saved or sent automatically.

Windows XInput and the legacy joystick API may list the same device
separately. Some controllers are unavailable through one or both APIs.
Passing this check does not guarantee that the game will detect a device.
