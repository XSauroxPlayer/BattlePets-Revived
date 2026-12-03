# BattlePets on Windows 11: notes

Goal: the original game runs on Windows 10/11 from a folder, without installing it, scaled to any resolution.
Route: our own `ddraw.dll` next to the unchanged `BattlePets.exe` (same family as Blip & Blop, Le terre dell'oro,
L'isola di Robinson, Small Soldiers).

## Material

| Path | Contents |
| --- | --- |
| `battpets.exe` | the shareware 1.01 installer (4,224,819 bytes, MD5 c66747ad5b44f25edaf64e32456b4149), the file found on MyAbandonware, SourceForge, the Internet Archive (`battpets`) and download sites. **Not used by the build.** |
| `source/BattlePets.zip` | the full version 1.0, Internet Archive item `battle-pets` ("BattlePets FULL VERSION v1.0", uploaded 2025-02-21): 6,635,753 bytes, MD5 fe72d5597ad2f9890c90db8d754a223b, 190 files. **The source of the port.** |
| `extracted/`, `extracted_full/` | the two unpacked |
| `game/` | test game folder (`tools/build.py`): the full version + our `ddraw.dll` + `battlepets.ini` |
| `decomp/bin/` | `BattlePets_full.exe`, `BattlePets_demo.exe`; `decomp/full/`, `decomp/demo/` Ghidra exports (`all.c`, `functions.tsv`, `strings.tsv`) |
| `ghidra_project/` | Ghidra project (`analyzeHeadless.bat ghidra_project BattlePets -import decomp\bin\BattlePets_full.exe -scriptPath tools\ghidra -postScript ExportDecomp.java decomp\full`, JAVA_HOME = a JDK 21) |
| `wrapper/` | our `ddraw.dll` (C, CMake, Visual Studio 2022, Win32) |

## Shareware and full version

- The shareware installer is a self-extracting zip (Easy Setup): `Disk1.esz` at offset 369152, 155 files, plus a
  129-byte trailer (`ESHDR`, the setup's button texts XOR 0x9f, including a generic password prompt that this
  archive does not use) and the file index. 7-Zip extracts it.
- The shareware `BattlePets.exe` 1.01 (PE time stamp 0x39879e71, 1 Aug 2000, "DirectX 7", Alt+Tab supported)
  has the code of the whole game: it names all zones, 30 BattlePets, 6 wizards and the ending. It lacks the
  files: `ruins.dat`, `icecave.dat`, `castle.dat`, `forest2.dat`, 18 BattlePet pictures, 4 wizard pictures and 3
  ambient loops (28 of the 128 files it names). There is no registration check: the full game was a separate
  download, so nothing can be unlocked.
- The full `BattlePets.exe` 1.0 (PE time stamp 0x379899f1, 28 Jul 1999, MD5 afaa6aae8be924a5c6c14c44bf783f76,
  163,840 bytes, readme of 15 Jul 1999 by T2R Associates) names 129 files, all present in the archive.
- BattlePets: Avalar (the sequel, 2000): only the shareware 1.01 is known online (Internet Archive `bavalar`,
  MyAbandonware, soft112; two Czech shareware CDs of 2000). No full version found (December 2026).

## The game

- MSVC, image base 0x400000, "Thom's DrawLib 97" (window class `DrawLib-V0.9`). English only. No CD check, no
  registry (no advapi32 import). Files relative to the current folder: `dat\*`, `dat\spell\*`, `help.dat`.
- Imports: `DirectDrawCreate` (IDirectDraw 1), `DirectSoundCreate` (ordinal 1), mmio for the WAVs,
  `mciSendStringA` (only "open/stop/close cdaudio" when the main loop ends), comdlg32 for load/save.
- Main loop `FUN_00409520`: `PeekMessageA(PM_NOREMOVE)` spin; when `GetTickCount() - last > 33` it calls the
  current mode's frame method. Frame captures `cap%05d.raw` (`FUN_004113f0`) when a counter is set.

## Display

- `FUN_004102e0(hinst, show, 640, 480, 16, flags)`: flags 2 = full screen (8 = windowed when `DAT_00827d30`, never
  set in practice). Window `WS_POPUP` of the screen size, `SetCooperativeLevel(0x53)` (full screen, exclusive,
  allow reboot, ModeX), `SetDisplayMode(640, 480, 16)`, primary with one back buffer; text with GDI fonts on
  surface DCs (Arial, System, fixedsys), surfaces for every sprite, `Flip(DDFLIP_WAIT)`.
- The Blip & Blop wrapper handles it unchanged: virtual 640x480 mode, picture shown 4:3, scaled (sharp / smooth /
  nearest, optional integer scale), borderless full screen or window (Alt+Enter), Direct3D 11 or GDI.
- One source rect past the 640x480 screen ([639,433 8x15], a text caret at the right edge) fails with
  DDERR_INVALIDRECT, as DirectDraw does.

## Timing

- `GetTickCount` moves every 15.6 ms on Windows NT, so the "more than 33 ms" test passed every 47 ms: 21 frames a
  second. `dd_main.c` hooks the game's `GetTickCount` with a QPC millisecond clock (same start value): 29-30 frames
  a second (log: 58-59 screen updates per 2 s).
- `present.c` hooks `PeekMessageA`: an empty queue sleeps 1 ms (`timeBeginPeriod(1)` at start), so the spin no
  longer keeps a core busy. `Flip` paces at `[display] fps` (default 60), above the game's 30.

## Load and save

- `FUN_0040a160` (Load Game) and `FUN_0040ed80` (Save Game): `OPENFILENAME` of the old size (0x4c), no folder,
  filter "GAME files / *.gam", `Flags = OFN_NOCHANGEDIR`, a 128-byte buffer for the path. Save cuts the path at its
  first '.', then writes `"%s.gam"`: a dot in a folder name broke it, and a path over 127 characters made the
  dialog fail (FNERR_BUFFERTOOSMALL: nothing saved, no message). The dialog opened in Documents.
- `dialogs.c` hooks both: the dialog opens in `saves\` next to the game (created when needed), centred on the
  game's monitor (a WH_CBT hook while it runs), with a MAX_PATH buffer; the game gets the path relative to its
  folder (`saves\name.gam`). A file outside the game folder is accepted only if its path fits and has no dot in a
  folder name; otherwise a message says so.

## Tests

- `tools/run_test.ps1 -Seconds 30 -Shots "12 20" -FrameShots 4 -Front -Keys "6:click@321,293 9:click@322,240"`:
  `click@x,y` in the 640x480 picture (Start New Game 321,293; on the island map Genwood Forest 322,240 and
  Options 592,358; in the options menu Save Game 321,323), `type=text{ENTER}` with SendKeys. `BP_SHOTS=n` saves
  the shown frame every n s in `game\shots`; `BP_LOG_LEVEL=2` logs every surface and 2-second statistics in
  `game\ddraw_log.txt`.
- Verified (2026-12-03, RTX 5070 Ti, 3440x1440): title, new game, island map with moving clouds, Genwood Forest
  maze, back to the map, options menu, save dialog in `saves\` and centred; the user played it and saved.
