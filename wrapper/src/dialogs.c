/* The game's Load Game and Save Game dialogs (comdlg32 GetOpenFileNameA / GetSaveFileNameA).

   BattlePets.exe gives the dialog a 128-byte buffer for the full path and no folder, then cuts the path at its
   first '.' to put ".gam" on it. So the dialog opened in Documents, a long path failed (buffer too small: nothing
   saved) and a folder with a dot in its name broke the save. Here the dialog opens in the saves folder next to
   the game, centred on the game's monitor, and the game gets the path relative to its folder ("saves\name.gam")
   when the file is in there. */
#include "dd.h"
#include <commdlg.h>
#include <shlwapi.h>

static BOOL (WINAPI *real_GetOpenFileNameA)(OPENFILENAMEA *);
static BOOL (WINAPI *real_GetSaveFileNameA)(OPENFILENAMEA *);
static char g_game_dir[MAX_PATH];   /* the game folder, with a final backslash */
static HHOOK g_cbt;
static HWND g_owner;

/* centres the dialog on the monitor of the game window when it first shows */
static LRESULT CALLBACK cbt_proc(int code, WPARAM wp, LPARAM lp)
{
    if (code == HCBT_ACTIVATE) {
        HWND dlg = (HWND)wp;
        char cls[16];
        if (GetClassNameA(dlg, cls, sizeof cls) && !lstrcmpA(cls, "#32770")) {
            MONITORINFO mi = { sizeof mi };
            RECT r;
            if (GetMonitorInfoA(MonitorFromWindow(g_owner, MONITOR_DEFAULTTOPRIMARY), &mi) && GetWindowRect(dlg, &r)) {
                int w = r.right - r.left, h = r.bottom - r.top;
                SetWindowPos(dlg, HWND_TOP, mi.rcWork.left + (mi.rcWork.right - mi.rcWork.left - w) / 2,
                             mi.rcWork.top + (mi.rcWork.bottom - mi.rcWork.top - h) / 2, 0, 0, SWP_NOSIZE | SWP_NOZORDER);
            }
            UnhookWindowsHookEx(g_cbt);
            g_cbt = NULL;
        }
    }
    return CallNextHookEx(NULL, code, wp, lp);
}

static BOOL run_dialog(BOOL (WINAPI *real)(OPENFILENAMEA *), OPENFILENAMEA *ofn, const char *what)
{
    char saves[MAX_PATH], path[MAX_PATH];
    wsprintfA(saves, "%ssaves", g_game_dir);
    CreateDirectoryA(saves, NULL);

    OPENFILENAMEA mine = *ofn;
    lstrcpynA(path, ofn->lpstrFile ? ofn->lpstrFile : "", MAX_PATH);
    mine.lpstrFile = path;
    mine.nMaxFile = MAX_PATH;
    if (!mine.lpstrInitialDir) mine.lpstrInitialDir = saves;
    if (!mine.lpstrDefExt) mine.lpstrDefExt = "gam";
    mine.Flags |= OFN_NOCHANGEDIR;

    g_owner = ofn->hwndOwner;
    g_cbt = SetWindowsHookExA(WH_CBT, cbt_proc, NULL, GetCurrentThreadId());
    BOOL ok = real(&mine);
    if (g_cbt) UnhookWindowsHookEx(g_cbt);
    g_cbt = NULL;
    if (!ok) {
        log_line("%s dialog: cancelled (error 0x%lx)", what, CommDlgExtendedError());
        return FALSE;
    }

    /* inside the game folder: the relative path, which has no dot before the file name and fits the game's buffer */
    const char *give = path;
    size_t n = lstrlenA(g_game_dir);
    if (!_strnicmp(path, g_game_dir, n)) give = path + n;
    const char *dot = strchr(give, '.');
    BOOL dot_in_folder = dot && dot < PathFindFileNameA(give);
    if ((DWORD)lstrlenA(give) >= ofn->nMaxFile || dot_in_folder) {
        if (dot_in_folder)
            log_line("%s dialog: %s has a dot in a folder name: the game would cut the path there", what, give);
        else
            log_line("%s dialog: %s is longer than the game's %lu-byte buffer", what, give, ofn->nMaxFile);
        MessageBoxA(ofn->hwndOwner, "BattlePets cannot use this file: pick one in the game's saves folder "
                    "(or in a folder with a short path and no dots in its folder names).", "BattlePets", MB_OK | MB_ICONWARNING);
        return FALSE;
    }
    lstrcpyA(ofn->lpstrFile, give);
    ofn->nFileOffset = (WORD)(PathFindFileNameA(give) - give);
    log_line("%s dialog: %s", what, give);
    return TRUE;
}

static BOOL WINAPI my_GetOpenFileNameA(OPENFILENAMEA *ofn) { return run_dialog(real_GetOpenFileNameA, ofn, "Load Game"); }
static BOOL WINAPI my_GetSaveFileNameA(OPENFILENAMEA *ofn) { return run_dialog(real_GetSaveFileNameA, ofn, "Save Game"); }

void dialogs_install_hooks(HMODULE mod, const char *game_dir)
{
    wsprintfA(g_game_dir, "%s\\", game_dir);
    hook_iat(mod, "comdlg32.dll", "GetOpenFileNameA", my_GetOpenFileNameA, (void **)&real_GetOpenFileNameA);
    hook_iat(mod, "comdlg32.dll", "GetSaveFileNameA", my_GetSaveFileNameA, (void **)&real_GetSaveFileNameA);
}
