# Runs game\BattlePets.exe for a few seconds, takes screenshots, lists the process windows (catches message boxes),
# closes it and prints any crash and the wrapper log.
# Usage: pwsh -File tools/run_test.ps1 [-Seconds 20] [-Shots "5 10 15"] [-FrameShots 3] [-Front]
# -Front: bring the game window to the foreground once it appears (the game idles while inactive).
# -FrameShots n: our ddraw.dll saves the frame it shows every n seconds in game\shots (works when covered).
# -Keys "10:enter 12:down 15:altenter 20:front 25:esc": key presses at those seconds (scan codes, as DirectInput
# reads them): esc, enter, space, up, down, left, right, ctrl, alt, altenter, alttab; `name*2.5` holds the key
# 2.5 s; `front` gives the game the foreground again; `click@320,240` clicks the left button at that point of the
# game's 640x480 picture (shown 4:3, centred in the window); `type=name{ENTER}` types into the focused window.
# -GameDir path: the game folder to run (default game\).
param([int]$Seconds = 20, [string]$Shots = "5 10 15", [int]$FrameShots = 0, [string]$Keys = "",
      [switch]$Front, [string]$GameDir = "")
$Exe = "BattlePets.exe"

$root = Split-Path -Parent $PSScriptRoot
$game = if ($GameDir) { (Resolve-Path $GameDir).Path } else { Join-Path $root "game" }
$out = Join-Path $root "logs"
New-Item -ItemType Directory -Force $out | Out-Null

Add-Type -AssemblyName System.Drawing, System.Windows.Forms
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices; using System.Collections.Generic;
public static class W {
  delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32")] static extern bool EnumWindows(EnumProc f, IntPtr l);
  [DllImport("user32")] static extern bool EnumChildWindows(IntPtr p, EnumProc f, IntPtr l);
  [DllImport("user32")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32")] static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32")] static extern IntPtr GetForegroundWindow();
  public static bool IsFront(uint pid) { uint p; GetWindowThreadProcessId(GetForegroundWindow(), out p); return p == pid; }
  [DllImport("user32")] static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32")] static extern void keybd_event(byte vk, byte sc, uint f, UIntPtr x);
  [DllImport("user32")] static extern uint MapVirtualKey(uint c, uint t);
  // a synthetic Alt press lets a background process hand the foreground to another window
  public static void Front(uint pid) {
    foreach (var h in Handles(pid)) { keybd_event(0x12, 0, 0, UIntPtr.Zero); keybd_event(0x12, 0, 2, UIntPtr.Zero); SetForegroundWindow(h); }
  }
  // a key press with its scan code (DirectInput reads scan codes); arrows are extended keys
  static void Press(byte vk, bool up) {
    bool ext = vk >= 0x25 && vk <= 0x28;
    keybd_event(vk, (byte)MapVirtualKey(vk, 0), (up ? 2u : 0u) | (ext ? 1u : 0u), UIntPtr.Zero);
  }
  public static void Key(string k, int ms) {
    var map = new Dictionary<string, byte> { {"esc", 0x1B}, {"enter", 0x0D}, {"space", 0x20}, {"up", 0x26}, {"down", 0x28},
      {"left", 0x25}, {"right", 0x27}, {"ctrl", 0x11}, {"alt", 0x12}, {"altenter", 0x0D}, {"alttab", 0x09} };
    byte vk = map[k];
    bool alt = k.StartsWith("alt") && k != "alt";
    if (alt) Press(0x12, false);
    Press(vk, false); System.Threading.Thread.Sleep(ms); Press(vk, true);
    if (alt) { System.Threading.Thread.Sleep(60); Press(0x12, true); }
  }
  [DllImport("user32")] static extern bool SetCursorPos(int x, int y);
  [DllImport("user32")] static extern void mouse_event(uint f, int x, int y, uint d, UIntPtr e);
  [DllImport("user32")] static extern bool GetClientRect(IntPtr h, out RECT r);
  [DllImport("user32")] static extern bool ClientToScreen(IntPtr h, ref POINT p);
  public struct POINT { public int X, Y; }
  // a left click at (x, y) of the 640x480 picture, which is shown 4:3 and centred in the client area
  public static void Click(IntPtr h, int x, int y) {
    RECT c; GetClientRect(h, out c); int cw = c.R, ch = c.B;
    double k = Math.Min(cw / 640.0, ch / 480.0);
    var p = new POINT { X = (int)((cw - 640 * k) / 2 + (x + 0.5) * k), Y = (int)((ch - 480 * k) / 2 + (y + 0.5) * k) };
    ClientToScreen(h, ref p); SetCursorPos(p.X, p.Y); System.Threading.Thread.Sleep(60);
    mouse_event(2, 0, 0, 0, UIntPtr.Zero); System.Threading.Thread.Sleep(80); mouse_event(4, 0, 0, 0, UIntPtr.Zero);
  }
  [DllImport("user32")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint f);
  public static List<IntPtr> Handles(uint pid) {
    var res = new List<IntPtr>();
    EnumWindows((h, l) => { uint p; GetWindowThreadProcessId(h, out p); if (p == pid && IsWindowVisible(h)) res.Add(h); return true; }, IntPtr.Zero);
    return res;
  }
  public static int[] Rect(IntPtr h) { RECT r; GetWindowRect(h, out r); return new[] { r.L, r.T, r.R - r.L, r.B - r.T }; }
  public struct RECT { public int L, T, R, B; }
  static string Txt(IntPtr h) { var s = new StringBuilder(512); GetWindowText(h, s, 512); return s.ToString(); }
  static string Cls(IntPtr h) { var s = new StringBuilder(256); GetClassName(h, s, 256); return s.ToString(); }
  public static List<string> List(uint pid) {
    var res = new List<string>();
    EnumWindows((h, l) => {
      uint p; GetWindowThreadProcessId(h, out p);
      if (p == pid && IsWindowVisible(h)) {
        RECT r; GetWindowRect(h, out r);
        res.Add(string.Format("[{0}] '{1}' {2}x{3} at {4},{5}", Cls(h), Txt(h), r.R - r.L, r.B - r.T, r.L, r.T));
        EnumChildWindows(h, (c, l2) => { var t = Txt(c); if (t.Length > 0) res.Add("    child [" + Cls(c) + "] '" + t + "'"); return true; }, IntPtr.Zero);
      }
      return true; }, IntPtr.Zero);
    return res;
  }
}
"@

if (Get-Process BattlePets -ErrorAction SilentlyContinue) { "BattlePets.exe is already running (the user may be playing): not starting"; exit 1 }
$env:BP_LOG_LEVEL = if ($env:BP_TEST_LOG_LEVEL) { $env:BP_TEST_LOG_LEVEL } else { 2 }
if ($FrameShots) { $env:BP_SHOTS = $FrameShots; Remove-Item (Join-Path $game "shots") -Recurse -ErrorAction SilentlyContinue }
$t0 = Get-Date
$p = Start-Process -FilePath (Join-Path $game $Exe) -WorkingDirectory $game -PassThru
if ($Front) {
    for ($i = 0; $i -lt 40 -and -not $p.HasExited -and [W]::Handles([uint32]$p.Id).Count -eq 0; $i++) { Start-Sleep -Milliseconds 100 }
    Start-Sleep -Milliseconds 300; [W]::Front([uint32]$p.Id)
}
# one timeline of screenshots (seconds) and keys (seconds:key)
$events = @($Shots -split "[, ]+" | Where-Object { $_ } | ForEach-Object { [pscustomobject]@{ At = [double]$_; Click = $null } })
$events += @($Keys -split " +" | Where-Object { $_ } | ForEach-Object { $t, $k = $_ -split ":"; [pscustomobject]@{ At = [double]$t; Click = $null; Key = $k } })
foreach ($e in ($events | Sort-Object At)) {
    $at = $e.At
    $left = $at * 1000 - ((Get-Date) - $t0).TotalMilliseconds
    if ($left -gt 0 -and $p.WaitForExit([int]$left)) { break }
    if ($e.Key -eq "front") { [W]::Front([uint32]$p.Id); "front at $at s"; continue }
    if ($e.Key -like "type=*") {   # text for the focused window (a file dialog): SendKeys syntax, {ENTER}
        [System.Windows.Forms.SendKeys]::SendWait($e.Key.Substring(5)); "typed $($e.Key.Substring(5)) at $at s"; continue
    }
    if ($e.Key -like "click@*") {
        $x, $y = ($e.Key.Substring(6) -split ",") | ForEach-Object { [int]$_ }
        $h = [W]::Handles([uint32]$p.Id) | Select-Object -First 1
        if ($h) { [W]::Click($h, $x, $y) }; "click $x,$y at $at s"; continue
    }
    if ($e.Key) {
        $k, $hold = $e.Key -split "\*"; $ms = if ($hold) { [int]([double]$hold * 1000) } else { 80 }
        [W]::Key($k, $ms); "key $($e.Key) at $at s"; continue
    }
    $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    $bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
    $shot = Join-Path $out "shot_$at.png"
    $bmp.Save($shot); $g.Dispose(); $bmp.Dispose()
    "screenshot $shot (screen $($b.Width)x$($b.Height))"
    [W]::List($p.Id) | ForEach-Object { "  window $_" }
    $i = 0
    foreach ($h in [W]::Handles([uint32]$p.Id)) {   # PrintWindow works when the window is covered
        $r = [W]::Rect($h); if ($r[2] -le 0 -or $r[3] -le 0) { continue }
        $wb = New-Object System.Drawing.Bitmap $r[2], $r[3]; $wg = [System.Drawing.Graphics]::FromImage($wb)
        $dc = $wg.GetHdc(); [W]::PrintWindow($h, $dc, 2) | Out-Null; $wg.ReleaseHdc($dc)
        $wb.Save((Join-Path $out "win_${at}_$i.png")); $wg.Dispose(); $wb.Dispose(); $i++
    }
    "  game window in front: $([W]::IsFront([uint32]$p.Id))"
}
$p.WaitForExit([Math]::Max(0, $Seconds * 1000 - ((Get-Date) - $t0).TotalMilliseconds)) | Out-Null
if ($p.HasExited) { "game exited after {0:n1}s with code 0x{1:X8}" -f ((Get-Date) - $t0).TotalSeconds, $p.ExitCode }
else { "game still running after $Seconds s: closing it"; Stop-Process -Id $p.Id -Force }
Start-Sleep -Seconds 2
Get-WinEvent -FilterHashtable @{ LogName = 'Application'; Id = 1000; StartTime = $t0 } -ErrorAction SilentlyContinue |
    Where-Object { $_.Message -match [regex]::Escape($Exe) } | ForEach-Object { "WER: " + (($_.Message -split "`n")[0..4] -join " | ") }
$log = Join-Path $game "ddraw_log.txt"
if (Test-Path $log) { "---- ddraw_log.txt"; Get-Content $log -TotalCount 120 }
