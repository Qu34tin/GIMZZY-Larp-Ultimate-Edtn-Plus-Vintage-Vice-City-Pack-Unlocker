#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <xinput.h>
#include <string.h>

DWORD WINAPI FakeGetState(DWORD index, XINPUT_STATE *state)
{
    if (index != 1) return ERROR_DEVICE_NOT_CONNECTED;
    memset(state, 0, sizeof(*state));
    state->dwPacketNumber = 123;
    state->Gamepad.wButtons = XINPUT_GAMEPAD_A;
    return ERROR_SUCCESS;
}

DWORD WINAPI FakeGetCapabilities(DWORD index, DWORD flags, XINPUT_CAPABILITIES *caps)
{
    (void)flags;
    if (index != 1) return ERROR_DEVICE_NOT_CONNECTED;
    memset(caps, 0, sizeof(*caps));
    caps->Type = XINPUT_DEVTYPE_GAMEPAD;
    return ERROR_SUCCESS;
}

DWORD WINAPI FakeSetState(DWORD index, XINPUT_VIBRATION *vibration)
{
    (void)index; (void)vibration;
    return 0x5678;
}

DWORD WINAPI FakeOther(void) { return 0; }
