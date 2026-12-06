#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <xinput.h>
#include <strsafe.h>
#include <assert.h>
#include <stdio.h>
#include <wchar.h>

int main(void)
{
    XINPUT_STATE state;
    XINPUT_VIBRATION vibration = {0};
    WCHAR expected[MAX_PATH], actual[MAX_PATH];
    WCHAR *slash;
    HMODULE proxy = GetModuleHandleW(L"xinput1_4.dll");
    assert(proxy != NULL);
    assert(GetModuleFileNameW(NULL, expected, MAX_PATH) > 0);
    slash = wcsrchr(expected, L'\\');
    assert(slash != NULL);
    slash[1] = L'\0';
    assert(SUCCEEDED(StringCchCatW(expected, MAX_PATH, L"xinput1_4.dll")));
    assert(GetModuleFileNameW(proxy, actual, MAX_PATH) > 0);
    assert(_wcsicmp(expected, actual) == 0);
    assert(XInputGetState(0, &state) == ERROR_DEVICE_NOT_CONNECTED);
    assert(XInputSetState(0, &vibration) == ERROR_DEVICE_NOT_CONNECTED);
    puts("A missing companion does not prevent the XInput client from starting.");
    return 0;
}
