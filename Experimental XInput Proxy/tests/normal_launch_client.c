#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <xinput.h>
#include <stdio.h>
#include <wchar.h>

typedef DWORD (WINAPI *state_fn)(DWORD, XINPUT_STATE *);

int wmain(int argc, wchar_t **argv)
{
    HMODULE proxy;
    state_fn get;
    XINPUT_STATE state;
    DWORD result, expected;
    if (argc != 3) return 1;
    expected = wcscmp(argv[2], L"connected") == 0 ? ERROR_SUCCESS : ERROR_DEVICE_NOT_CONNECTED;
    proxy = LoadLibraryW(argv[1]);
    if (!proxy) return 2;
    get = (state_fn)GetProcAddress(proxy, "XInputGetState");
    if (!get) return 3;
    result = get(0, &state);
    if (result != expected) return 4;
    if (result == ERROR_SUCCESS && (state.Gamepad.sThumbLX != -32768 ||
                                     state.Gamepad.wButtons != XINPUT_GAMEPAD_A)) return 5;
    puts("Normal launcher mock controller check passed.");
    FreeLibrary(proxy);
    return 0;
}
