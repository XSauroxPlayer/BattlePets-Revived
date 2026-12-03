# BattlePets Revived

*[Leggi in italiano](README.it.md)*

[![Support me on Ko-fi](https://ko-fi.com/img/githubbutton_sm.svg)](https://ko-fi.com/xsauroxplayer)

![The island of Enchantia](docs/screenshot.png)

**BattlePets** (Thom Robertson / Aggressive Game Designs, 1999), a monster-collecting RPG in the vein of Pokémon,
running on Windows 10 and 11 from a folder, scaled to modern resolutions. You explore dark caves and haunted
castles, catch and train BattlePets, and challenge six evil wizards to free the island of Enchantia.

This is the **full version 1.0**. The shareware 1.01 that is easy to find online has only the first two areas:
it lacks 4 maps, 18 BattlePets, 4 wizards and 3 music loops, and no patch can unlock what is not on the disk.

The game sets a 640x480 16-bit display mode in exclusive full screen with DirectDraw. This project gives it its
own `ddraw.dll`, so it runs in a window or a borderless full screen at any resolution. `BattlePets.exe` and the
game data are the original ones.

## Play

1. Download `BattlePets-Revived.zip` from the [Releases](../../releases) page and unzip it.
2. Run `BattlePets\BattlePets.exe`.

You don't need to install anything. The game runs in a borderless full-screen window, scaled to your monitor in
4:3. Alt+Enter switches to a window and back. It is played with the mouse; Return shows your BattlePets.
Saved games go to `saves\` inside the game folder, so keep it somewhere you can write to (not Program Files).

## What it fixes

- **Display.** The new `ddraw.dll` implements the DirectDraw the game uses (16-bit surfaces, colour keys, GDI text
  on surfaces, a flipping chain) in system memory and shows the picture with Direct3D 11 (GDI as a fallback),
  scaled to the monitor with a sharp filter. The desktop keeps its resolution, and Alt+Tab is safe (the original
  readme says it crashed the game).
- **Frame rate.** The game draws a frame when `GetTickCount` has moved on by 33 ms. On Windows NT that clock only
  moves every 15.6 ms, so it ran at 21 frames a second instead of 30; it now gets a millisecond clock. Its busy
  wait between frames no longer keeps a CPU core at 100%.
- **Saving and loading.** The game gives the file dialog a 128-byte buffer for the full path and cuts the path at
  its first dot to add `.gam`: long paths failed silently and folders with a dot in their name broke the save.
  The dialog now opens in `saves\` next to the game, centred, and the game gets a short relative path.
- **No installation.** The game never touches the registry; the CD-audio stop it sends at exit is harmless without a CD drive.

## Status

Tested on Windows 11 (3440x1440): title, new game, the island map, Genwood Forest (walking the maze), the options
menu, the save dialog, full screen and window. Not tested by the automated runs: the later areas and wizards, long
sessions. Reports are welcome.

## Settings

`battlepets.ini`, next to the game:

| Section | Key | Values (default first) | Effect |
| --- | --- | --- | --- |
| `[display]` | `mode` | `fullscreen`, `window` | fullscreen is a borderless window covering the monitor |
| `[display]` | `filter` | `sharp`, `smooth`, `nearest` | scaling: crisp even pixels, bilinear, or plain pixel repetition |
| `[display]` | `integer_scale` | `0`, `1` | scale by whole numbers only (black borders) |
| `[display]` | `renderer` | `gpu`, `gdi` | Direct3D 11, or GDI if the graphics card gives trouble |
| `[display]` | `fps` | `60` | most frames per second shown (the game draws about 30; its speed does not change) |
| `[debug]` | `log` | `1`, `0`, `2` | `ddraw_log.txt`: 0 none, 1 setup and problems, 2 everything |

## Building

Needs Python 3 (with `capstone` and `pefile` only for the analysis tools), 7-Zip and Visual Studio 2022 with C++.
The game is not in this repository: the build takes `BattlePets.zip` from the Internet Archive item
`battle-pets` ("BattlePets FULL VERSION v1.0", 6,635,753 bytes, MD5 `fe72d5597ad2f9890c90db8d754a223b`). Put it in
`source\`, or pass its path.

```
pwsh -File tools/make_dist.ps1 [-Zip "path\to\BattlePets.zip"]
```

It runs `build.bat` (the DLL) and `tools\build.py` (the game folder, which checks the exe's MD5), then writes
`dist\BattlePets\` and `dist\BattlePets-Revived.zip`. `build.bat` followed by `python tools/build.py --force` makes
the test folder `game\` (settings and saves are kept).

| Path | Contents |
| --- | --- |
| `wrapper\src\` | the `ddraw.dll` sources (C): `ddraw.c`, `surface.c` DirectDraw; `present.c` the window, frame pacing and Direct3D 11 / GDI presentation; `dialogs.c` the save and load dialogs; `dd_main.c` exports, the game's clock, crash log |
| `wrapper\battlepets.ini` | the default settings |
| `tools\` | `build.py`, `make_dist.ps1`, `run_test.ps1`, `disasm.py`, `strings.py`, Ghidra export script |
| `NOTES.md` | how the game and the port work, and the findings behind each fix |

## Testing

`tools\run_test.ps1` starts the game, clicks and presses keys at given seconds, takes screenshots, closes it and
prints the log:

```
pwsh -File tools/run_test.ps1 -Seconds 30 -Shots "12 20" -FrameShots 4 -Front -Keys "6:click@321,293 9:click@322,240"
```

`click@x,y` clicks that point of the 640x480 picture; `type=name{ENTER}` types into the focused window. It refuses
to start while `BattlePets.exe` is running. Environment variables read by `ddraw.dll`:

| Variable | Effect |
| --- | --- |
| `BP_LOG_LEVEL=n` | log level, overrides `[debug] log`; 2 adds every surface and statistics every 2 s |
| `BP_LOG=path` | log file instead of `ddraw_log.txt` |
| `BP_SHOTS=n` | save the shown frame every n seconds in `shots\` |

## License

The code in this repository is under the [MIT License](LICENSE). BattlePets and its data belong to their rights
holders.

## Support

This project is free. If it is useful to you, you can [buy me a coffee on Ko-fi](https://ko-fi.com/xsauroxplayer).
