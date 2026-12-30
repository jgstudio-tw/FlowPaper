using System.Runtime.InteropServices;
using static JGLiveWallpaper.Native;

namespace JGLiveWallpaper;

/// <summary>隱藏視窗，接收檔案總管重啟、螢幕開關與「再次開啟 App」的訊息。
/// 不用 Form：它的隱藏視窗有擁有者，收不到系統廣播。</summary>
internal sealed class ShellListener : NativeWindow, IDisposable
{
    public static readonly uint ShowMessage = RegisterWindowMessageW("JGLiveWallpaper.ShowSettings");
    private static readonly uint TaskbarCreatedMessage = RegisterWindowMessageW("TaskbarCreated");

    public event Action? TaskbarCreated;
    public event Action<bool>? DisplayStateChanged;
    public event Action? ShowRequested;

    public ShellListener()
    {
        CreateHandle(new CreateParams { Caption = "JGLiveWallpaper" });
        var setting = GUID_CONSOLE_DISPLAY_STATE;
        RegisterPowerSettingNotification(Handle, ref setting, 0);
    }

    public void Dispose() => DestroyHandle();

    protected override void WndProc(ref Message m)
    {
        if (m.Msg == (int)TaskbarCreatedMessage)
        {
            TaskbarCreated?.Invoke();
        }
        else if (m.Msg == (int)ShowMessage)
        {
            ShowRequested?.Invoke();
        }
        else if (m.Msg == WM_POWERBROADCAST && m.WParam == PBT_POWERSETTINGCHANGE)
        {
            var setting = Marshal.PtrToStructure<POWERBROADCAST_SETTING>(m.LParam);
            // 0：關閉，1：開啟，2：變暗
            if (setting.PowerSetting == GUID_CONSOLE_DISPLAY_STATE) DisplayStateChanged?.Invoke(setting.Data == 0);
        }
        base.WndProc(ref m);
    }
}

internal static class Power
{
    [StructLayout(LayoutKind.Sequential)]
    private struct SystemPowerStatus
    {
        public byte AcLineStatus, BatteryFlag, BatteryLifePercent, SystemStatusFlag;
        public uint BatteryLifeTime, BatteryFullLifeTime;
    }

    [DllImport("kernel32.dll")] private static extern bool GetSystemPowerStatus(out SystemPowerStatus status);

    public static bool IsBatterySaverOn => GetSystemPowerStatus(out var status) && status.SystemStatusFlag == 1;
}
