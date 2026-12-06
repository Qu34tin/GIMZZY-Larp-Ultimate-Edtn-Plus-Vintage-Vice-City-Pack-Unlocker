# Experimental XInput proxy

This 64-bit beta is **not a verified fix**. A previous build was reported to crash the game. This build has not been tested with the real game or controller and could still crash or affect the unlocks. The proxy does not install a driver.

The beta archive contains this prototype as `Experimental XInput Proxy\xinput1_4.dll`. It expects a separately supplied `unlocker_original.dll` beside it and forwards the original DLL's named and ordinal exports. The supplied unlocker itself is not included in this folder and was not executed in these tests. Renaming or loading that DLL could affect its initialization or unlock behavior; compatibility is unknown.

During the reported crash, the companion file was absent under the expected name. The new build avoids failing to resolve the two XInput imports when the companion is missing, but the game crash's cause is **not confirmed**, and this change has not been tested in-game. Without the companion the unlocker is unavailable. Other forwarded exports can still fail if it is missing.

## Install and test

1. Extract the full beta ZIP and close the game. Run `Experimental XInput Proxy\Install Controller Beta.cmd`, select the existing game `bin` folder, and confirm. The installer places the verified unlocker at `unlocker_original.dll` and backs up a different existing `xinput1_4.dll`. It refuses to overwrite an unrelated companion.
2. Connect the controller and run `Controller Diagnostic\Check controller.cmd`. Move the controls and identify the **Joystick** number whose readings change. If no joystick readings change, this fallback cannot help yet.
3. Run `Experimental XInput Proxy\Start Controller Beta.cmd`. Select the same `bin` folder, enter that joystick number, then select your game launcher (for Gimzzy-Larp, `play.cmd`). This setting applies only to the launched process; the launcher checks both DLL hashes before starting.
4. If the game crashes or the beta is not useful, close the game and run `Install Gimzzy Ultimate and Vintage.cmd` from the extracted beta. Choose **Install DLL** and select the same `bin` folder. This restores the supplied unlocker and backs up the beta DLL. To restore a different previous DLL, use **Restore a backup** instead. The extra `unlocker_original.dll` remains in the folder.

The proxy first asks the original DLL for XInput state. Only when slot 0 reports no connected device, and only if `GIMZZY_XINPUT_WINMM_SLOT` is set to a decimal legacy-joystick slot, it reads that slot through the Windows multimedia joystick API. Without that environment variable, the fallback is off. The included `Controller Diagnostic` can show legacy slot numbers; connect and exercise the real controller to identify a slot.

If the original XInput call succeeds, the beta forwards its result unchanged. Therefore it may not help an Xbox controller that is recognized but does not move.

The fallback assumes joystick buttons 1-10 are A, B, X, Y, LB, RB, Back, Start, LS, and RS. It maps X/Y to the left stick, R/U to the right stick when available, and POV to the D-pad. It does not support triggers or rumble in fallback mode. These assumptions are not correct for all controllers, and devices not exposed by Windows as a legacy joystick cannot be detected by this fallback. The game may also see the same physical controller through SDL, causing duplicate input. Native XInput and all other exports are forwarded to the original DLL.

Mock tests cover mappings, the opt-in fallback, packet updates, forwarding, and loading the two XInput imports without the companion. They do not prove compatibility with the actual unlocker, an Xbox One controller, the game, SDL, hotplug edge cases, or every controller.
