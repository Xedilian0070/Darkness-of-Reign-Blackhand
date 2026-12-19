using System;
using System.IO;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Threading;

public class ReturnTimer {
    bool seen, away;
    long due = -1;
    public bool Tick(bool front, bool request, long now) {
        if (!front) { away = seen; due = -1; return false; }
        if (away || request) due = now + 350;
        seen = true; away = false;
        if (due < 0 || now < due) return false;
        due = -1;
        return true;
    }
}
public static class Blackhand {
    [StructLayout(LayoutKind.Sequential)]
    struct Msg { public IntPtr hwnd; public uint message; public UIntPtr wp; public IntPtr lp; public uint time; public int x,y; public uint extra; }
    [DllImport("user32.dll")] static extern bool RegisterHotKey(IntPtr h,int id,uint mod,uint key);
    [DllImport("user32.dll")] static extern bool UnregisterHotKey(IntPtr h,int id);
    [DllImport("user32.dll")] static extern bool PeekMessage(out Msg msg,IntPtr h,uint lo,uint hi,uint flags);
    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h,out uint pid);
    [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
    [DllImport("user32.dll")] static extern bool ShowWindowAsync(IntPtr h,int cmd);
    [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr h);
    [DllImport("user32.dll")] static extern bool PostMessage(IntPtr h,uint m,IntPtr wp,IntPtr lp);
    static void Log(string s) {
        try { File.AppendAllText("Blackhand-focus.log",DateTime.Now.ToString("s")+" "+s+Environment.NewLine); } catch(IOException) {} catch(UnauthorizedAccessException) {}
    }
    static bool Own(IntPtr h,int id) {
        uint pid;
        return h != IntPtr.Zero && GetWindowThreadProcessId(h,out pid)!=0 && pid==id;
    }
    public static int Run() {
        string dir=Directory.GetCurrentDirectory();
        ProcessStartInfo start=new ProcessStartInfo(Path.Combine(dir,"dkreign.exe"));
        start.WorkingDirectory=dir; start.UseShellExecute=false;
        using(Process p=Process.Start(start)) {
            bool hot=RegisterHotKey(IntPtr.Zero,731,0x4003,0x77);
            try {
                Log("0.8 started. Ctrl+Alt+F8 registered = "+hot);
                Console.WriteLine(hot ? "Ctrl+Alt+F8 requests game restore." : "Shortcut unavailable. Automatic recovery active.");
                ReturnTimer timer=new ReturnTimer();
                Stopwatch clock=Stopwatch.StartNew();
                bool last=false;
                while(!p.WaitForExit(120)) {
                    Msg msg;
                    bool manual=hot && PeekMessage(out msg,IntPtr.Zero,0x312,0x312,1);
                    p.Refresh();
                    IntPtr h;
                    try { h=p.MainWindowHandle; } catch(InvalidOperationException) { if(p.HasExited) break; continue; }
                    if(!Own(h,p.Id)) { timer.Tick(false,false,clock.ElapsedMilliseconds); continue; }
                    if(manual) {
                        if(IsIconic(h)) ShowWindowAsync(h,9);
                        Log("Manual restore, foreground requested = "+SetForegroundWindow(h));
                    }
                    bool front=h==GetForegroundWindow() && !IsIconic(h);
                    if(front!=last) { Log(front?"Active":"Away"); last=front; }
                    if(timer.Tick(front,manual,clock.ElapsedMilliseconds) && h==GetForegroundWindow() && Own(h,p.Id) && !IsIconic(h))
                        Log("Activation reminder queued = "+PostMessage(h,0x1c,new IntPtr(1),IntPtr.Zero));
                }
                Log("Exit "+p.ExitCode);
                return p.ExitCode;
            } finally { if(hot) UnregisterHotKey(IntPtr.Zero,731); }
        }
    }
}
