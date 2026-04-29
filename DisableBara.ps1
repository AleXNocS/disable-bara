#Requires -Version 5.0
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# Hide console window + GDI helpers
Add-Type -Name Window -Namespace Console -MemberDefinition '
[DllImport("Kernel32.dll")] public static extern IntPtr GetConsoleWindow();
[DllImport("User32.dll")]   public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
[DllImport("User32.dll")]   public static extern bool DestroyIcon(IntPtr hIcon);
'
[Console.Window]::ShowWindow([Console.Window]::GetConsoleWindow(), 0) | Out-Null

# Single-instance guard
$script:mutex = New-Object System.Threading.Mutex($false, "Global\DisableBaraService")
if (-not $script:mutex.WaitOne(0)) {
    [System.Windows.Forms.MessageBox]::Show(
        "DisableBara is already running.", "DisableBara", "OK", "Information") | Out-Null
    exit
}

$TaskName  = "DisableBaraService"
$ScriptPath = $MyInvocation.MyCommand.Path

# --- Icon helpers ---
function New-ColorIcon([string]$Color) {
    $bmp   = New-Object System.Drawing.Bitmap 16, 16
    $g     = [System.Drawing.Graphics]::FromImage($bmp)
    $brush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::$Color)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.FillEllipse($brush, 1, 1, 13, 13)
    $g.Dispose(); $brush.Dispose()
    $hIcon = $bmp.GetHicon()
    $bmp.Dispose()
    # Clone into a managed Icon so we can release the raw GDI handle immediately
    $icon  = [System.Drawing.Icon]::FromHandle($hIcon).Clone()
    [Console.Window]::DestroyIcon($hIcon) | Out-Null
    return $icon
}

$iconGray  = New-ColorIcon "Gray"
$iconGreen = New-ColorIcon "Green"
$iconRed   = New-ColorIcon "OrangeRed"

# --- Background loop state ---
$script:isRunning = $false
$script:ps        = $null
$script:runspace  = $null
$script:handle    = $null

function Start-BaraLoop {
    if ($script:isRunning) { return }

    $script:runspace = [runspacefactory]::CreateRunspace()
    $script:runspace.Open()

    $script:ps = [powershell]::Create()
    $script:ps.Runspace = $script:runspace
    [void]$script:ps.AddScript({
        while ($true) {
            for ($x = 0; $x -lt 6; $x++) {
                try {
                    Get-Service *baramundi* -ErrorAction SilentlyContinue |
                        Stop-Service -Force -ErrorAction SilentlyContinue
                } catch {}
                Start-Sleep -Seconds 55
            }
        }
    })

    $script:handle    = $script:ps.BeginInvoke()
    $script:isRunning = $true

    $trayIcon.Icon = $iconGreen
    $trayIcon.Text = "DisableBara - Running"
    $menuStart.Enabled = $false
    $menuStop.Enabled  = $true
}

function Stop-BaraLoop {
    if (-not $script:isRunning) { return }

    try { $script:ps.Stop() } catch {}
    $script:ps.Dispose()
    $script:runspace.Close()
    $script:runspace.Dispose()
    $script:ps        = $null
    $script:runspace  = $null
    $script:handle    = $null
    $script:isRunning = $false

    $trayIcon.Icon = $iconRed
    $trayIcon.Text = "DisableBara - Stopped"
    $menuStart.Enabled = $true
    $menuStop.Enabled  = $false
}

# --- Auto-start (Task Scheduler) ---
function Get-AutoStartEnabled {
    return $null -ne (Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue)
}

function Set-AutoStart([bool]$Enable) {
    if ($Enable) {
        if (-not $ScriptPath) {
            [System.Windows.Forms.MessageBox]::Show(
                "Cannot register auto-start: script path is unknown.`nRun the script as a saved .ps1 file.",
                "DisableBara", "OK", "Warning") | Out-Null
            return
        }
        $action   = New-ScheduledTaskAction -Execute "powershell.exe" `
                        -Argument "-ExecutionPolicy Bypass -WindowStyle Hidden -File `"$ScriptPath`""
        $trigger  = New-ScheduledTaskTrigger -AtLogOn
        $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
        Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger `
            -Settings $settings -RunLevel Highest -Force | Out-Null
    } else {
        Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false -ErrorAction SilentlyContinue
    }
    $menuAutoStart.Checked = Get-AutoStartEnabled
}

# --- Build tray icon ---
$trayIcon                = New-Object System.Windows.Forms.NotifyIcon
$trayIcon.Icon           = $iconGray
$trayIcon.Text           = "DisableBara"
$trayIcon.Visible        = $true

$contextMenu = New-Object System.Windows.Forms.ContextMenuStrip

$menuStart     = New-Object System.Windows.Forms.ToolStripMenuItem "Start"
$menuStop      = New-Object System.Windows.Forms.ToolStripMenuItem "Stop"
$menuStop.Enabled = $false
$menuAutoStart = New-Object System.Windows.Forms.ToolStripMenuItem "Start with Windows"
$menuAutoStart.Checked = Get-AutoStartEnabled
$menuExit      = New-Object System.Windows.Forms.ToolStripMenuItem "Exit"

$menuStart.add_Click({     Start-BaraLoop })
$menuStop.add_Click({      Stop-BaraLoop })
$menuAutoStart.add_Click({ Set-AutoStart (-not $menuAutoStart.Checked) })
$menuExit.add_Click({
    Stop-BaraLoop
    $trayIcon.Visible = $false
    $trayIcon.Dispose()
    $script:mutex.ReleaseMutex()
    $script:mutex.Dispose()
    [System.Windows.Forms.Application]::Exit()
})

[void]$contextMenu.Items.Add($menuStart)
[void]$contextMenu.Items.Add($menuStop)
[void]$contextMenu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))
[void]$contextMenu.Items.Add($menuAutoStart)
[void]$contextMenu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))
[void]$contextMenu.Items.Add($menuExit)

$trayIcon.ContextMenuStrip = $contextMenu

# Start loop immediately on launch
Start-BaraLoop

# Run message loop (keeps script alive, processes UI events)
[System.Windows.Forms.Application]::Run()
