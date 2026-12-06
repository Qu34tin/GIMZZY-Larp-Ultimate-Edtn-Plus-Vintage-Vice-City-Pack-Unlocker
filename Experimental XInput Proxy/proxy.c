#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <mmsystem.h>
#include <xinput.h>
#include <strsafe.h>
#include <stdlib.h>
#include <wchar.h>
#include "mapping.h"

#ifdef PROXY_TEST
UINT test_joyGetNumDevs(void);
MMRESULT test_joyGetDevCapsW(UINT_PTR, LPJOYCAPSW, UINT);
MMRESULT test_joyGetPosEx(UINT, LPJOYINFOEX);
#define joyGetNumDevs test_joyGetNumDevs
#define joyGetDevCapsW test_joyGetDevCapsW
#define joyGetPosEx test_joyGetPosEx
#endif

typedef DWORD (WINAPI *get_state_fn)(DWORD, XINPUT_STATE *);
typedef DWORD (WINAPI *get_capabilities_fn)(DWORD, DWORD, XINPUT_CAPABILITIES *);
typedef DWORD (WINAPI *set_state_fn)(DWORD, XINPUT_VIBRATION *);
static INIT_ONCE original_once = INIT_ONCE_STATIC_INIT;
static get_state_fn original_get_state;
static get_capabilities_fn original_get_capabilities;
static set_state_fn original_set_state;
static SRWLOCK state_lock = SRWLOCK_INIT;
static XINPUT_GAMEPAD last_pad;
static DWORD packet;
static BOOL have_last_pad;
static INIT_ONCE config_once = INIT_ONCE_STATIC_INIT;
static BOOL configured_slot_available;
static DWORD configured_slot;

static BOOL CALLBACK load_config(PINIT_ONCE once, PVOID parameter, PVOID *context)
{
    WCHAR path[32768], *slash;
    HMODULE self;
    DWORD length, count;
    char text[4];
    HANDLE file;
    DWORD slot = 0;
    (void)once; (void)parameter; (void)context;
    if (!GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS |
                           GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
                           (LPCWSTR)&load_config, &self)) return TRUE;
    length = GetModuleFileNameW(self, path, ARRAYSIZE(path));
    if (!length || length >= ARRAYSIZE(path)) return TRUE;
    slash = wcsrchr(path, L'\\');
    if (!slash) return TRUE;
    slash[1] = L'\0';
    if (FAILED(StringCchCatW(path, ARRAYSIZE(path), L"gimzzy_controller_slot.txt"))) return TRUE;
    file = CreateFileW(path, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE,
                       NULL, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL);
    if (file == INVALID_HANDLE_VALUE) return TRUE;
    if (!ReadFile(file, text, sizeof(text), &count, NULL)) count = 0;
    CloseHandle(file);
    if (count < 1 || count > 3) return TRUE;
    for (DWORD i = 0; i < count; ++i) {
        if (text[i] < '0' || text[i] > '9') return TRUE;
        slot = slot * 10 + (DWORD)(text[i] - '0');
    }
    if (slot > 255) return TRUE;
    configured_slot = slot;
    configured_slot_available = TRUE;
    return TRUE;
}

static BOOL CALLBACK load_original(PINIT_ONCE once, PVOID parameter, PVOID *context)
{
    WCHAR path[32768];
    HMODULE self, original;
    DWORD length;
    WCHAR *slash;
    (void)once; (void)parameter; (void)context;
    if (!GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS |
                           GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
                           (LPCWSTR)&load_original, &self)) return TRUE;
    length = GetModuleFileNameW(self, path, ARRAYSIZE(path));
    if (!length || length >= ARRAYSIZE(path)) return TRUE;
    slash = wcsrchr(path, L'\\');
    if (!slash) return TRUE;
    slash[1] = L'\0';
    if (FAILED(StringCchCatW(path, ARRAYSIZE(path), L"unlocker_original.dll"))) return TRUE;
    original = LoadLibraryExW(path, NULL, LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR | LOAD_LIBRARY_SEARCH_SYSTEM32);
    if (!original) return TRUE;
    original_get_state = (get_state_fn)GetProcAddress(original, "XInputGetState");
    original_get_capabilities = (get_capabilities_fn)GetProcAddress(original, "XInputGetCapabilities");
    original_set_state = (set_state_fn)GetProcAddress(original, "XInputSetState");
    return TRUE;
}

static BOOL read_fallback(XINPUT_GAMEPAD *pad, JOYCAPSW *capabilities)
{
    WCHAR text[16], *end;
    DWORD len = GetEnvironmentVariableW(L"GIMZZY_XINPUT_WINMM_SLOT", text, ARRAYSIZE(text));
    unsigned long index;
    JOYCAPSW caps;
    JOYINFOEX joy;
    if (len) {
        if (len >= ARRAYSIZE(text)) return FALSE;
        for (DWORD i = 0; i < len; ++i)
            if (text[i] < L'0' || text[i] > L'9') return FALSE;
        index = wcstoul(text, &end, 10);
        if (*end) return FALSE;
    }
    else {
        InitOnceExecuteOnce(&config_once, load_config, NULL, NULL);
        if (!configured_slot_available) return FALSE;
        index = configured_slot;
    }
    if (index >= joyGetNumDevs()) return FALSE;
    memset(&caps, 0, sizeof(caps));
    memset(&joy, 0, sizeof(joy));
    joy.dwSize = sizeof(joy);
    joy.dwFlags = JOY_RETURNALL;
    if (joyGetDevCapsW((UINT_PTR)index, &caps, sizeof(caps)) != JOYERR_NOERROR ||
        joyGetPosEx((UINT)index, &joy) != JOYERR_NOERROR ||
        caps.wNumAxes < 2 || caps.wNumButtons < 4) return FALSE;
    map_joystick(&caps, &joy, pad);
    if (capabilities) *capabilities = caps;
    return TRUE;
}

DWORD WINAPI ProxyGetState(DWORD index, XINPUT_STATE *state)
{
    DWORD result;
    XINPUT_GAMEPAD pad;
    if (!state) return ERROR_BAD_ARGUMENTS;
    InitOnceExecuteOnce(&original_once, load_original, NULL, NULL);
    if (!original_get_state) return ERROR_DEVICE_NOT_CONNECTED;
    result = original_get_state(index, state);
    if (index != 0) return result;
    if (result != ERROR_DEVICE_NOT_CONNECTED || !read_fallback(&pad, NULL)) {
        AcquireSRWLockExclusive(&state_lock);
        have_last_pad = FALSE;
        ReleaseSRWLockExclusive(&state_lock);
        return result;
    }
    AcquireSRWLockExclusive(&state_lock);
    if (!have_last_pad || memcmp(&pad, &last_pad, sizeof(pad)) != 0) {
        last_pad = pad;
        ++packet;
        have_last_pad = TRUE;
    }
    state->dwPacketNumber = packet;
    state->Gamepad = pad;
    ReleaseSRWLockExclusive(&state_lock);
    return ERROR_SUCCESS;
}

DWORD WINAPI ProxySetState(DWORD index, XINPUT_VIBRATION *vibration)
{
    if (!vibration) return ERROR_BAD_ARGUMENTS;
    InitOnceExecuteOnce(&original_once, load_original, NULL, NULL);
    if (!original_set_state) return ERROR_DEVICE_NOT_CONNECTED;
    return original_set_state(index, vibration);
}

DWORD WINAPI ProxyGetCapabilities(DWORD index, DWORD flags, XINPUT_CAPABILITIES *caps)
{
    DWORD result;
    XINPUT_GAMEPAD pad;
    JOYCAPSW joystick_caps;
    if (!caps) return ERROR_BAD_ARGUMENTS;
    InitOnceExecuteOnce(&original_once, load_original, NULL, NULL);
    if (!original_get_capabilities) return ERROR_DEVICE_NOT_CONNECTED;
    result = original_get_capabilities(index, flags, caps);
    if (result != ERROR_DEVICE_NOT_CONNECTED || index != 0 ||
        (flags != 0 && flags != XINPUT_FLAG_GAMEPAD) || !read_fallback(&pad, &joystick_caps)) return result;
    memset(caps, 0, sizeof(*caps));
    caps->Type = XINPUT_DEVTYPE_GAMEPAD;
    caps->SubType = XINPUT_DEVSUBTYPE_GAMEPAD;
    caps->Gamepad.wButtons = supported_buttons(&joystick_caps);
    if (joystick_caps.wXmax > joystick_caps.wXmin) caps->Gamepad.sThumbLX = 32767;
    if (joystick_caps.wYmax > joystick_caps.wYmin) caps->Gamepad.sThumbLY = 32767;
    if ((joystick_caps.wCaps & JOYCAPS_HASR) && joystick_caps.wRmax > joystick_caps.wRmin)
        caps->Gamepad.sThumbRX = 32767;
    if ((joystick_caps.wCaps & JOYCAPS_HASU) && joystick_caps.wUmax > joystick_caps.wUmin)
        caps->Gamepad.sThumbRY = 32767;
    return ERROR_SUCCESS;
}
