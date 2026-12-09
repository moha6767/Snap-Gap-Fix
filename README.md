# Snap-Gap-Fix

**Fixes snapped windows on Windows 10 that don't sit flush in the corner: an empty gap above them, or the top cut off above the screen.**

You snap two windows side by side (drag to the edge or `Win + ←/→`), and one of them stops a few pixels short of the top of the screen. You can see the wallpaper peeking through. Other times it's the opposite: the window sits a few pixels too high and its top is cut off. Snap-Gap-Fix notices this and puts the window back flush into the corner, usually in under a second.

## Why it happens

Windows 10 puts an invisible border of about 7 px around every window so it's easier to grab with the mouse. When it snaps a window, it takes that border into account. Apps that draw their own title bar (many Electron apps, for example) handle this border differently, so sometimes the window ends up a few pixels too low or too high. There is no Windows setting that turns it off.

## What it does

A small PowerShell script runs hidden in the background. About every 0.4 s it checks every visible window:

- Is it touching the bottom of the screen **and** the left or right edge?
- Was it really snapped by Windows? (Windows remembers a snapped window's pre-snap position. A window you placed yourself sits exactly at that position and is left alone.)
- Is its visible top edge 1–30 px below (gap) or above (cut off) the top of the screen?

If so, and it measures the same twice in a row, it puts the window flush into the corner: top and bottom on the screen edges, the outer side on the screen side. The inner edge next to the other window stays where it is.

Safeguards:

- Doesn't step in while the left mouse button is held down (you're dragging a window)
- Only touches real snapped app windows: no windows you placed yourself, no untitled helper windows, dialogs, popups or tool windows
- Ignores maximized windows, minimized windows and quarter-snapped windows
- Stops after 3 tries if an app keeps fighting the correction
- Writes every correction to a log, so you can see what it did

No install needed beyond PowerShell 5.1, which every Windows 10 has. It uses a few MB of RAM and next to no CPU.

## Install

```powershell
git clone https://github.com/moha6767/Snap-Gap-Fix.git
cd Snap-Gap-Fix
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

This copies the script to `%LOCALAPPDATA%\Programs\Snap-Gap-Fix`, adds it to your autostart and starts it right away.

Log: `%LOCALAPPDATA%\Programs\Snap-Gap-Fix\snap-gap-fix.log`

```
2026-12-07 10:22:24  closed 20 px gap: Statistics "Statistics v3.3.6"
2026-12-07 10:22:29  20 px gap left alone (placed by hand, not snapped): notepad "notepad - Editor"
2026-12-09 15:07:26  fixed: top cut off by 8 px: claude "Claude"
```

If a gap stays, the log says why (placed by hand, gap too large, dialog/popup, or the window already sits at the top and the app just doesn't paint the strip).

## Uninstall

```powershell
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1
```

## Test it

Snap a window, then shift it down by 20 px with any tool (or just wait until the bug shows up). Within a second the window snaps back into the corner and a line appears in the log.

---

## Deutsch

**Setzt angedockte Fenster unter Windows 10 exakt in die Ecke.**

Wenn du zwei Fenster nebeneinander andockst, bleibt bei einem manchmal oben ein Streifen frei, oder das Fenster sitzt zu hoch und oben ist ein Stück abgeschnitten. Snap-Gap-Fix läuft unsichtbar im Hintergrund, erkennt das und setzt das Fenster in unter einer Sekunde wieder exakt in die Ecke.

Installieren:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

Entfernen:

```powershell
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1
```

## License

MIT
