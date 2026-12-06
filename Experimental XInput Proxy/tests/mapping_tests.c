#include <assert.h>
#include <stdio.h>
#include "../mapping.h"

int main(void)
{
    JOYCAPSW caps = {0};
    JOYINFOEX joy = {0};
    XINPUT_GAMEPAD pad;
    caps.wNumButtons = 10;
    caps.wXmax = caps.wYmax = caps.wRmax = caps.wUmax = 65535;
    caps.wCaps = JOYCAPS_HASR | JOYCAPS_HASU | JOYCAPS_HASPOV;
    joy.dwXpos = 65535;
    joy.dwYpos = 0;
    joy.dwRpos = 0;
    joy.dwUpos = 65535;
    joy.dwButtons = (1u << 0) | (1u << 5) | (1u << 9);
    joy.dwPOV = 4500;
    map_joystick(&caps, &joy, &pad);
    assert(pad.sThumbLX == 32767 && pad.sThumbLY == 32767);
    assert(pad.sThumbRX == -32768 && pad.sThumbRY == -32768);
    assert(pad.wButtons == (XINPUT_GAMEPAD_A | XINPUT_GAMEPAD_RIGHT_SHOULDER |
                            XINPUT_GAMEPAD_RIGHT_THUMB | XINPUT_GAMEPAD_DPAD_UP |
                            XINPUT_GAMEPAD_DPAD_RIGHT));
    assert(pad.bLeftTrigger == 0 && pad.bRightTrigger == 0);
    assert((supported_buttons(&caps) & XINPUT_GAMEPAD_DPAD_UP) != 0);

    joy.dwButtons = 0;
    joy.dwPOV = JOY_POVCENTERED;
    caps.wCaps = 0;
    caps.wXmax = 0;
    map_joystick(&caps, &joy, &pad);
    assert(pad.wButtons == 0 && pad.sThumbLX == 0);
    assert(pad.sThumbRX == 0 && pad.sThumbRY == 0);
    puts("Joystick mapping tests passed.");
    return 0;
}
