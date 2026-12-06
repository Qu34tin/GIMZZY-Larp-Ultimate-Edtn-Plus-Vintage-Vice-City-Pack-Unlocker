#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <mmsystem.h>
#include <string.h>

UINT test_joyGetNumDevs(void) { return 1; }

MMRESULT test_joyGetDevCapsW(UINT_PTR index, LPJOYCAPSW caps, UINT size)
{
    if (index != 0 || size != sizeof(*caps)) return JOYERR_PARMS;
    memset(caps, 0, sizeof(*caps));
    caps->wNumAxes = 2;
    caps->wNumButtons = 4;
    caps->wXmax = caps->wYmax = 65535;
    return JOYERR_NOERROR;
}

MMRESULT test_joyGetPosEx(UINT index, LPJOYINFOEX joy)
{
    if (index != 0 || joy->dwSize != sizeof(*joy)) return JOYERR_PARMS;
    joy->dwXpos = GetEnvironmentVariableW(L"TEST_MOVE", NULL, 0) ? 65535 : 0;
    joy->dwYpos = 32768;
    joy->dwButtons = 1;
    joy->dwPOV = JOY_POVCENTERED;
    return JOYERR_NOERROR;
}
