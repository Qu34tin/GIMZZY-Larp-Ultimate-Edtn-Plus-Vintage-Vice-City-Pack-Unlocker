#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <xinput.h>
#include <assert.h>
#include <stdio.h>
#include <wchar.h>

typedef DWORD (WINAPI *state_fn)(DWORD, XINPUT_STATE *);
typedef DWORD (WINAPI *set_fn)(DWORD, XINPUT_VIBRATION *);
typedef DWORD (WINAPI *caps_fn)(DWORD, DWORD, XINPUT_CAPABILITIES *);

int wmain(int argc, wchar_t **argv)
{
    HMODULE proxy;
    state_fn get;
    set_fn set;
    caps_fn caps;
    XINPUT_STATE state;
    XINPUT_CAPABILITIES capabilities;
    XINPUT_VIBRATION vibration = {0};
    const unsigned ordinals[] = {2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,100,101,102,103,104};
    assert(argc == 2 || (argc == 3 && wcscmp(argv[2], L"--forward-only") == 0));
    assert(SetEnvironmentVariableW(L"GIMZZY_XINPUT_WINMM_SLOT", NULL));
    proxy = LoadLibraryW(argv[1]);
    assert(proxy != NULL);
    for (unsigned i = 0; i < sizeof(ordinals) / sizeof(ordinals[0]); ++i)
        assert(GetProcAddress(proxy, MAKEINTRESOURCEA(ordinals[i])) != NULL);
    get = (state_fn)GetProcAddress(proxy, "XInputGetState");
    set = (set_fn)GetProcAddress(proxy, "XInputSetState");
    caps = (caps_fn)GetProcAddress(proxy, "XInputGetCapabilities");
    assert(get != NULL && set != NULL && caps != NULL);
    assert(get(1, &state) == ERROR_SUCCESS && state.dwPacketNumber == 123 &&
           state.Gamepad.wButtons == XINPUT_GAMEPAD_A);
    assert(get(0, &state) == ERROR_DEVICE_NOT_CONNECTED);
    assert(get(1, NULL) == ERROR_BAD_ARGUMENTS);
    assert(caps(1, 0, &capabilities) == ERROR_SUCCESS && capabilities.Type == XINPUT_DEVTYPE_GAMEPAD);
    assert(caps(0, 0, &capabilities) == ERROR_DEVICE_NOT_CONNECTED);
    assert(set(0, &vibration) == 0x5678);
    assert(set(0, NULL) == ERROR_BAD_ARGUMENTS);

    if (argc == 2) {
        assert(SetEnvironmentVariableW(L"GIMZZY_XINPUT_WINMM_SLOT", L"0"));
        assert(SetEnvironmentVariableW(L"TEST_MOVE", NULL));
        assert(get(0, &state) == ERROR_SUCCESS && state.Gamepad.sThumbLX == -32768 &&
               state.Gamepad.wButtons == XINPUT_GAMEPAD_A && state.dwPacketNumber == 1);
        assert(get(0, &state) == ERROR_SUCCESS && state.dwPacketNumber == 1);
        assert(caps(0, 0, &capabilities) == ERROR_SUCCESS && capabilities.Type == XINPUT_DEVTYPE_GAMEPAD);
        assert(capabilities.Gamepad.wButtons == (XINPUT_GAMEPAD_A | XINPUT_GAMEPAD_B |
               XINPUT_GAMEPAD_X | XINPUT_GAMEPAD_Y));
        assert(capabilities.Gamepad.sThumbLX == 32767 && capabilities.Gamepad.sThumbRX == 0);
        assert(SetEnvironmentVariableW(L"TEST_MOVE", L"1"));
        assert(get(0, &state) == ERROR_SUCCESS && state.Gamepad.sThumbLX == 32767 && state.dwPacketNumber == 2);
        assert(SetEnvironmentVariableW(L"GIMZZY_XINPUT_WINMM_SLOT", L"invalid"));
        assert(get(0, &state) == ERROR_DEVICE_NOT_CONNECTED);
        assert(SetEnvironmentVariableW(L"GIMZZY_XINPUT_WINMM_SLOT", L"0"));
        assert(get(0, &state) == ERROR_SUCCESS && state.dwPacketNumber == 3);
    }
    FreeLibrary(proxy);
    puts("Proxy forwarding and fallback tests passed using mocks.");
    return 0;
}
