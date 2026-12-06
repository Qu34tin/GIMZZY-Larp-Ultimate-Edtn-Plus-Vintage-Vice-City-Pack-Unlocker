#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <objbase.h>
#include <strsafe.h>
#include <string.h>

typedef struct {
    WORD id;
    const WCHAR *relative;
} Payload;

static const Payload payloads[] = {
    {101, L"Installer.ps1"},
    {102, L"InstallerCore.ps1"},
    {103, L"xinput1_4.dll"},
    {104, L"Experimental XInput Proxy\\BetaInstallerCore.ps1"},
    {105, L"Experimental XInput Proxy\\xinput1_4.dll"},
    {106, L"Controller Diagnostic\\CheckController.ps1"},
    {107, L"Controller Diagnostic\\Check controller.cmd"}
};

static BOOL path_for(WCHAR *path, size_t count, const WCHAR *root, const WCHAR *relative)
{
    return SUCCEEDED(StringCchPrintfW(path, count, L"%s\\%s", root, relative));
}

static BOOL make_directory(const WCHAR *root, const WCHAR *name)
{
    WCHAR path[32768];
    return path_for(path, ARRAYSIZE(path), root, name) && CreateDirectoryW(path, NULL);
}

static BOOL resource_data(WORD id, const void **data, DWORD *size)
{
    HRSRC resource = FindResourceW(NULL, MAKEINTRESOURCEW(id), RT_RCDATA);
    HGLOBAL loaded;
    if (!resource) return FALSE;
    *size = SizeofResource(NULL, resource);
    if (!*size) return FALSE;
    loaded = LoadResource(NULL, resource);
    if (!loaded) return FALSE;
    *data = LockResource(loaded);
    return *data != NULL;
}

static BOOL extract_payloads(const WCHAR *root)
{
    WCHAR path[32768];
    for (size_t i = 0; i < ARRAYSIZE(payloads); ++i) {
        const void *data;
        DWORD size, written;
        HANDLE file;
        BOOL ok;
        if (!resource_data(payloads[i].id, &data, &size) ||
            !path_for(path, ARRAYSIZE(path), root, payloads[i].relative)) return FALSE;
        file = CreateFileW(path, GENERIC_WRITE, 0, NULL, CREATE_NEW, FILE_ATTRIBUTE_NORMAL, NULL);
        if (file == INVALID_HANDLE_VALUE) return FALSE;
        ok = WriteFile(file, data, size, &written, NULL) && written == size;
        if (!CloseHandle(file)) ok = FALSE;
        if (!ok) return FALSE;
    }
    return TRUE;
}

static BOOL verify_payloads(const WCHAR *root)
{
    WCHAR path[32768];
    BYTE buffer[4096];
    for (size_t i = 0; i < ARRAYSIZE(payloads); ++i) {
        const void *data;
        DWORD size, read, offset = 0;
        HANDLE file;
        BOOL ok = TRUE;
        if (!resource_data(payloads[i].id, &data, &size) ||
            !path_for(path, ARRAYSIZE(path), root, payloads[i].relative)) return FALSE;
        file = CreateFileW(path, GENERIC_READ, FILE_SHARE_READ, NULL, OPEN_EXISTING, 0, NULL);
        if (file == INVALID_HANDLE_VALUE) return FALSE;
        while (ok && offset < size) {
            DWORD remaining = size - offset;
            DWORD chunk = remaining < sizeof(buffer) ? remaining : (DWORD)sizeof(buffer);
            if (!ReadFile(file, buffer, chunk, &read, NULL) || read != chunk ||
                memcmp(buffer, (const BYTE *)data + offset, chunk) != 0) ok = FALSE;
            offset += chunk;
        }
        if (ok && (!ReadFile(file, buffer, 1, &read, NULL) || read != 0)) ok = FALSE;
        if (!CloseHandle(file)) ok = FALSE;
        if (!ok) return FALSE;
    }
    return TRUE;
}

static BOOL cleanup(const WCHAR *root)
{
    WCHAR path[32768];
    const WCHAR *folders[] = {L"Experimental XInput Proxy", L"Controller Diagnostic"};
    BOOL ok = TRUE;
    for (size_t i = 0; i < ARRAYSIZE(payloads); ++i) {
        if (!path_for(path, ARRAYSIZE(path), root, payloads[i].relative)) { ok = FALSE; continue; }
        if (!DeleteFileW(path) && GetLastError() != ERROR_FILE_NOT_FOUND &&
            GetLastError() != ERROR_PATH_NOT_FOUND) ok = FALSE;
    }
    for (size_t i = 0; i < ARRAYSIZE(folders); ++i) {
        if (!path_for(path, ARRAYSIZE(path), root, folders[i])) { ok = FALSE; continue; }
        if (!RemoveDirectoryW(path) && GetLastError() != ERROR_FILE_NOT_FOUND &&
            GetLastError() != ERROR_PATH_NOT_FOUND) ok = FALSE;
    }
    if (!RemoveDirectoryW(root)) ok = FALSE;
    return ok;
}

static BOOL run_installer(const WCHAR *root)
{
    WCHAR system[32768], powershell[32768], script[32768], command[32768];
    STARTUPINFOW startup = {0};
    PROCESS_INFORMATION process = {0};
    DWORD length, exit_code;
    BOOL ok;
    length = GetSystemDirectoryW(system, ARRAYSIZE(system));
    if (!length || length >= ARRAYSIZE(system)) return FALSE;
    if (!path_for(powershell, ARRAYSIZE(powershell), system, L"WindowsPowerShell\\v1.0\\powershell.exe") ||
        !path_for(script, ARRAYSIZE(script), root, L"Installer.ps1") ||
        FAILED(StringCchPrintfW(command, ARRAYSIZE(command),
               L"\"%s\" -NoProfile -STA -ExecutionPolicy Bypass -File \"%s\"", powershell, script))) return FALSE;
    startup.cb = sizeof(startup);
    if (!CreateProcessW(powershell, command, NULL, NULL, FALSE, CREATE_NO_WINDOW, NULL, root, &startup, &process))
        return FALSE;
    ok = WaitForSingleObject(process.hProcess, INFINITE) == WAIT_OBJECT_0 &&
         GetExitCodeProcess(process.hProcess, &exit_code) && exit_code == 0;
    CloseHandle(process.hThread);
    CloseHandle(process.hProcess);
    return ok;
}

int WINAPI wWinMain(HINSTANCE instance, HINSTANCE previous, PWSTR command, int show)
{
    WCHAR temp[32768], guid_text[40], root[32768], message[32768];
    DWORD length;
    GUID guid;
    BOOL show_errors = TRUE;
    BOOL ok, cleaned;
    (void)instance; (void)previous; (void)command; (void)show;
#ifdef STANDALONE_TEST
    show_errors = FALSE;
#endif
    length = GetTempPathW(ARRAYSIZE(temp), temp);
    if (!length || length >= ARRAYSIZE(temp) || FAILED(CoCreateGuid(&guid)) ||
        !StringFromGUID2(&guid, guid_text, ARRAYSIZE(guid_text)) ||
        FAILED(StringCchPrintfW(root, ARRAYSIZE(root), L"%sGimzzyInstaller-%s", temp, guid_text)) ||
        !CreateDirectoryW(root, NULL)) {
        if (show_errors) MessageBoxW(NULL, L"Could not create the temporary installer folder.", L"Installer error", MB_OK | MB_ICONERROR);
        return 1;
    }
    ok = make_directory(root, L"Experimental XInput Proxy") &&
         make_directory(root, L"Controller Diagnostic") &&
         extract_payloads(root) && verify_payloads(root);
    if (ok) ok = run_installer(root);
    cleaned = cleanup(root);
    if (!ok && show_errors)
        MessageBoxW(NULL, L"The installer could not start or finish. Check the game folder for any files or backups it created.", L"Installer error", MB_OK | MB_ICONERROR);
    if (!cleaned && show_errors) {
        if (SUCCEEDED(StringCchPrintfW(message, ARRAYSIZE(message), L"Could not remove temporary installer files from:\n%s", root)))
            MessageBoxW(NULL, message, L"Installer cleanup", MB_OK | MB_ICONWARNING);
    }
    return ok && cleaned ? 0 : 1;
}
