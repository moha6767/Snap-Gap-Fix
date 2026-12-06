# Snap-Gap-Fix
# Closes the gap that Windows 10 sometimes leaves above snapped windows
# (most visible with apps that draw their own title bar, e.g. Electron apps).
# Runs hidden in the background. Every correction is written to snap-gap-fix.log next to this script.
$ErrorActionPreference = 'Stop'
$log = Join-Path $PSScriptRoot 'snap-gap-fix.log'

Add-Type @"
using System;
using System.IO;
using System.Text;
using System.Threading;
using System.Diagnostics;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public static class SnapGapFix {
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
  [StructLayout(LayoutKind.Sequential)] public struct MONITORINFO { public int cbSize; public RECT rcMonitor; public RECT rcWork; public uint dwFlags; }
  delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc p, IntPtr l);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] static extern bool IsZoomed(IntPtr h);
  [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] static extern int GetWindowLong(IntPtr h, int i);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] static extern IntPtr MonitorFromWindow(IntPtr h, uint f);
  [DllImport("user32.dll")] static extern bool GetMonitorInfo(IntPtr m, ref MONITORINFO mi);
  [DllImport("user32.dll")] static extern short GetAsyncKeyState(int k);
  [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int cx, int cy, uint f);
  [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr h, int a, out RECT r, int s);
  [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr h, int a, out int v, int s);

  const int MaxGap = 60;      // larger gaps are treated as intentional
  const int Tolerance = 2;    // px
  static Dictionary<IntPtr,int> seen = new Dictionary<IntPtr,int>();
  static Dictionary<IntPtr,int> tries = new Dictionary<IntPtr,int>();
  static string logPath;

  static void Log(string s) {
    try { File.AppendAllText(logPath, DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss") + "  " + s + Environment.NewLine); } catch {}
  }

  static string Describe(IntPtr h) {
    var sb = new StringBuilder(200); GetWindowText(h, sb, 200);
    string proc = "?";
    try { uint pid; GetWindowThreadProcessId(h, out pid); proc = Process.GetProcessById((int)pid).ProcessName; } catch {}
    return proc + (sb.Length > 0 ? " \"" + sb + "\"" : "");
  }

  public static void Run(string log) {
    logPath = log;
    Log("started");
    while (true) {
      try { Check(); } catch (Exception ex) { Log("error: " + ex.Message); }
      Thread.Sleep(400);
    }
  }

  static void Check() {
    // Never interfere while the left mouse button is down (window is being dragged).
    if ((GetAsyncKeyState(0x01) & 0x8000) != 0) { seen.Clear(); return; }

    var hits = new Dictionary<IntPtr,int>();
    EnumWindows((h, l) => {
      if (!IsWindowVisible(h) || IsIconic(h) || IsZoomed(h)) return true;
      if ((GetWindowLong(h, -16) & 0x00040000) == 0) return true;   // resizable windows only (WS_THICKFRAME)
      int cloaked; DwmGetWindowAttribute(h, 14, out cloaked, 4);   // DWMWA_CLOAKED
      if (cloaked != 0) return true;
      RECT r, e;
      if (!GetWindowRect(h, out r)) return true;
      if (DwmGetWindowAttribute(h, 9, out e, 16) != 0) e = r;      // DWMWA_EXTENDED_FRAME_BOUNDS = visible frame
      var mi = new MONITORINFO(); mi.cbSize = Marshal.SizeOf(mi);
      if (!GetMonitorInfo(MonitorFromWindow(h, 2), ref mi)) return true;
      RECT wa = mi.rcWork;
      int gap = e.T - wa.T;
      bool bottomOk = Math.Abs(e.B - wa.B) <= Tolerance;
      bool sideOk = Math.Abs(e.L - wa.L) <= Tolerance || Math.Abs(e.R - wa.R) <= Tolerance;
      if (bottomOk && sideOk && gap >= 1 && gap <= MaxGap) hits[h] = gap;
      return true;
    }, IntPtr.Zero);

    foreach (var kv in hits) {
      int prev;
      // Only act once the same gap was measured twice in a row (snap animation finished).
      if (!seen.TryGetValue(kv.Key, out prev) || prev != kv.Value) continue;
      int n; tries.TryGetValue(kv.Key, out n);
      if (n >= 3) continue;                                         // the app resists: give up on it
      tries[kv.Key] = n + 1;
      RECT r; GetWindowRect(kv.Key, out r);
      SetWindowPos(kv.Key, IntPtr.Zero, r.L, r.T - kv.Value, r.R - r.L, (r.B - r.T) + kv.Value, 0x0014); // NOZORDER | NOACTIVATE
      Log("closed " + kv.Value + " px gap: " + Describe(kv.Key));
    }
    foreach (var k in new List<IntPtr>(tries.Keys)) if (!hits.ContainsKey(k)) tries.Remove(k);
    seen = hits;
  }
}
"@

# Single instance
$mutex = New-Object System.Threading.Mutex($false, 'Local\Snap-Gap-Fix')
if (-not $mutex.WaitOne(0)) { exit }
[SnapGapFix]::Run($log)
