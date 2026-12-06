# Experimental XInput proxy

The user reported that the previous beta works; an earlier build was reported to crash. This updated normal-launch integration has not been tested in the real game and could still crash or affect the unlocks. The proxy does not install a driver.

The beta archive contains this prototype as `Experimental XInput Proxy\xinput1_4.dll`. It expects a separately supplied `unlocker_original.dll` beside it and forwards the original DLL's named and ordinal exports. The supplied unlocker itself is not included in this folder and was not executed in these tests. Renaming or loading that DLL could affect its initialization or unlock behavior; compatibility is unknown.

During the reported crash, the companion file was absent under the expected name. The new build avoids failing to resolve the two XInput imports when the companion is missing, but the game crash's cause is **not confirmed**, and this change has not been tested in-game. Without the companion the unlocker is unavailable. Other forwarded exports can still fail if it is missing.

## Install and test

1. Extract the full ZIP and close the game. Run `Install Gimzzy Ultimate and Vintage.cmd`, choose **Install + controller**, and select the existing game `bin` folder.
2. Enter the joystick number used with the working beta. If unsure, connect the controller and run `Controller Diagnostic\Check controller.cmd`, then move the controls and identify the **Joystick** number whose readings change. If no joystick readings change, this fallback cannot help.
3. Confirm installation and launch the game normally with your existing `play.cmd`. It is not modified.
4. If the game crashes or the beta is not useful, close it and run the installer. Choose **Restore original unlocker** and select the same `bin` folder. This restores the supplied unlocker and backs up the beta DLL. To restore a different previous DLL, use **Restore a backup**. The extra `unlocker_original.dll` and `gimzzy_controller_slot.txt` remain but are unused by the restored unlocker.

The installer saves the chosen slot in `gimzzy_controller_slot.txt` next to the proxy, backing up an existing different file. Rerun the installer if the joystick number changes, then restart the game. A process environment variable `GIMZZY_XINPUT_WINMM_SLOT` overrides the file, preserving compatibility with the earlier beta launcher.

The proxy first asks the original DLL for XInput state. Only when XInput slot 0 reports no connected device, and only with a valid configured legacy-joystick slot, it reads that slot through the Windows multimedia joystick API.

If the original XInput call succeeds, the beta forwards its result unchanged. Therefore it may not help an Xbox controller that is recognized but does not move.

The fallback assumes joystick buttons 1-10 are A, B, X, Y, LB, RB, Back, Start, LS, and RS. It maps X/Y to the left stick, R/U to the right stick when available, and POV to the D-pad. It does not support triggers or rumble in fallback mode. These assumptions are not correct for all controllers, and devices not exposed by Windows as a legacy joystick cannot be detected by this fallback. The game may also see the same physical controller through SDL, causing duplicate input. Native XInput and all other exports are forwarded to the original DLL.

Mock tests cover mappings, the opt-in fallback, normal launcher configuration, packet updates, forwarding, and loading the two XInput imports without the companion. They do not prove compatibility of this updated build with the actual unlocker, controller, game, SDL, hotplug edge cases, or every controller.
