param(
    [ValidateRange(1, 120)]
    [int]$DurationSeconds = 15
)

$ErrorActionPreference = 'Stop'

try {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

public static class ControllerDiagnosticNative
{
    [StructLayout(LayoutKind.Sequential)]
    public struct XInputGamepad
    {
        public ushort Buttons;
        public byte LeftTrigger, RightTrigger;
        public short LeftX, LeftY, RightX, RightY;
    }

    [StructLayout(LayoutKind.Sequential)]
    public struct XInputState
    {
        public uint Packet;
        public XInputGamepad Gamepad;
    }

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct JoyCaps
    {
        public ushort ManufacturerId, ProductId;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)]
        public string Name;
        public uint XMin, XMax, YMin, YMax, ZMin, ZMax, ButtonCount, PeriodMin, PeriodMax;
        public uint RMin, RMax, UMin, UMax, VMin, VMax, Caps, MaxAxes, AxisCount, MaxButtons;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)]
        public string RegistryKey;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 260)]
        public string OemVxd;
    }

    [StructLayout(LayoutKind.Sequential)]
    public struct JoyInfo
    {
        public uint Size, Flags, X, Y, Z, R, U, V, Buttons, ButtonNumber, Pov, Reserved1, Reserved2;
    }

    [DefaultDllImportSearchPaths(DllImportSearchPath.System32)]
    [DllImport("xinput1_4.dll", EntryPoint = "XInputGetState")]
    public static extern uint GetXInputState(uint index, out XInputState state);

    [DefaultDllImportSearchPaths(DllImportSearchPath.System32)]
    [DllImport("winmm.dll", EntryPoint = "joyGetNumDevs")]
    public static extern uint GetJoystickSlotCount();

    [DefaultDllImportSearchPaths(DllImportSearchPath.System32)]
    [DllImport("winmm.dll", EntryPoint = "joyGetDevCapsW", CharSet = CharSet.Unicode)]
    public static extern uint GetJoystickCaps(UIntPtr index, out JoyCaps caps, uint size);

    [DefaultDllImportSearchPaths(DllImportSearchPath.System32)]
    [DllImport("winmm.dll", EntryPoint = "joyGetPosEx")]
    public static extern uint GetJoystickState(uint index, ref JoyInfo state);
}
'@

    Write-Output 'Controller diagnostic: move the sticks and hold buttons and triggers for two seconds each.'
    Write-Output 'This reads Windows XInput and legacy joystick APIs, not the game or SDL.'
    Write-Output 'Device names are shown. Review output before sharing; nothing is saved or sent.'
    Write-Output ''

    $slotCount = [ControllerDiagnosticNative]::GetJoystickSlotCount()
    $xinputSeen = $false
    $joystickSeen = $false
    $reportedNames = @{}

    for ($second = 0; $second -lt $DurationSeconds; $second++) {
        Write-Output ("--- Sample {0}/{1} ---" -f ($second + 1), $DurationSeconds)
        $sampleConnected = $false
        for ($index = 0; $index -lt 4; $index++) {
            $state = [ControllerDiagnosticNative+XInputState]::new()
            $result = [ControllerDiagnosticNative]::GetXInputState([uint32]$index, [ref]$state)
            if ($result -eq 0) {
                $xinputSeen = $true
                $sampleConnected = $true
                $pad = $state.Gamepad
                Write-Output ('XInput {0}: buttons=0x{1:X4} LT={2} RT={3} left=({4},{5}) right=({6},{7}) packet={8}' -f $index, $pad.Buttons, $pad.LeftTrigger, $pad.RightTrigger, $pad.LeftX, $pad.LeftY, $pad.RightX, $pad.RightY, $state.Packet)
            }
            elseif ($result -ne 1167) {
                Write-Output ("XInput {0}: Windows error {1}" -f $index, $result)
            }
        }

        for ($index = 0; $index -lt $slotCount; $index++) {
            $info = [ControllerDiagnosticNative+JoyInfo]::new()
            $info.Size = [uint32][System.Runtime.InteropServices.Marshal]::SizeOf([type][ControllerDiagnosticNative+JoyInfo])
            $info.Flags = 0xFF
            $result = [ControllerDiagnosticNative]::GetJoystickState([uint32]$index, [ref]$info)
            if ($result -eq 0) {
                $joystickSeen = $true
                $sampleConnected = $true
                if (-not $reportedNames.ContainsKey($index)) {
                    $caps = [ControllerDiagnosticNative+JoyCaps]::new()
                    $capsSize = [uint32][System.Runtime.InteropServices.Marshal]::SizeOf([type][ControllerDiagnosticNative+JoyCaps])
                    $capsResult = [ControllerDiagnosticNative]::GetJoystickCaps([UIntPtr]::new([uint32]$index), [ref]$caps, $capsSize)
                    if ($capsResult -eq 0) {
                        Write-Output ("Joystick {0}: {1} ({2} axes, {3} buttons)" -f $index, $caps.Name, $caps.AxisCount, $caps.ButtonCount)
                        $reportedNames[$index] = $true
                    }
                    else {
                        Write-Output ("Joystick {0}: cannot read device information (Windows error {1})" -f $index, $capsResult)
                    }
                }
                Write-Output ('Joystick {0}: buttons=0x{1:X8} axes=({2},{3},{4},{5},{6},{7}) POV={8}' -f $index, $info.Buttons, $info.X, $info.Y, $info.Z, $info.R, $info.U, $info.V, $info.Pov)
            }
            elseif ($result -ne 167 -and $result -ne 165) {
                Write-Output ("Joystick {0}: Windows error {1}" -f $index, $result)
            }
        }

        if (-not $sampleConnected) {
            Write-Output 'No controller readings in this sample.'
        }
        if ($second -lt ($DurationSeconds - 1)) {
            Start-Sleep -Seconds 1
        }
    }

    Write-Output ''
    Write-Output ("Seen during check: XInput={0}; legacy joystick={1}." -f $xinputSeen, $joystickSeen)
    Write-Output 'Compare readings while moving controls. This does not test the game, SDL, or the unlocker DLL.'
    Write-Output 'A detected device is not proof it will work in the game.'
}
catch {
    [Console]::Error.WriteLine("Diagnostic failed: $($_.Exception.Message)")
    exit 1
}
