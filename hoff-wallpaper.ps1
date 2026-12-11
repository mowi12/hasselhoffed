# hoff-wallpaper.ps1 - pick a random Hasselhoff image and set it as the
# Windows desktop wallpaper. The Windows counterpart of hoff-wallpaper.
#
# Runs with NO admin rights. Invoked once at every login (via the HKCU Run
# entry the installer creates) and once directly by the installer.
#
# ASCII only on purpose: Windows PowerShell 5.1 misreads a UTF-8 file with no
# BOM, so keep every character in this file plain ASCII.
#
# Image directory can be overridden with $env:HOFF_IMAGE_DIR.

$ErrorActionPreference = 'Stop'

$ImageDir = if ($env:HOFF_IMAGE_DIR) { $env:HOFF_IMAGE_DIR } else { Join-Path $env:LOCALAPPDATA 'hoff' }
$LogFile  = if ($env:HOFF_LOG) { $env:HOFF_LOG } else { Join-Path $ImageDir 'hoff.log' }

function Write-HoffLog([string]$Message) {
    try {
        $stamp = (Get-Date).ToString('yyyy-MM-ddTHH:mm:ss')
        Add-Content -Path $LogFile -Value "$stamp $Message" -Encoding ASCII
    } catch {
        # Logging must never take the whole thing down.
        Write-Verbose "hoff log write failed: $($_.Exception.Message)"
    }
}

# --- pick a random image -----------------------------------------------------
function Get-RandomImage {
    $exts = @('.jpg', '.jpeg', '.png', '.webp', '.bmp')
    $files = Get-ChildItem -Path $ImageDir -File -ErrorAction SilentlyContinue |
        Where-Object { $exts -contains $_.Extension.ToLowerInvariant() }
    if (-not $files -or $files.Count -eq 0) { return $null }
    return ($files | Get-Random).FullName
}

# --- the Win32 call that actually sets the wallpaper -------------------------
# SystemParametersInfo(SPI_SETDESKWALLPAPER, ...) is what reujab/wallpaper and
# every native tool uses. Add-Type compiles a tiny P/Invoke shim once.
if (-not ('Hoff.Wallpaper' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
namespace Hoff {
    public static class Wallpaper {
        [DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        private static extern int SystemParametersInfo(int uAction, int uParam, string lpvParam, int fuWinIni);
        private const int SPI_SETDESKWALLPAPER = 0x0014;
        private const int SPIF_UPDATEINIFILE   = 0x01;
        private const int SPIF_SENDCHANGE      = 0x02;
        public static bool Set(string path) {
            int res = SystemParametersInfo(SPI_SETDESKWALLPAPER, 0, path, SPIF_UPDATEINIFILE | SPIF_SENDCHANGE);
            return res != 0;
        }
    }
}
'@
}

function Set-HoffWallpaper([string]$Path) {
    # Fill the screen (10 = fill, 0 = don't tile), then push the image.
    try {
        $key = 'HKCU:\Control Panel\Desktop'
        Set-ItemProperty -Path $key -Name WallpaperStyle -Value '10'
        Set-ItemProperty -Path $key -Name TileWallpaper  -Value '0'
    } catch {
        Write-HoffLog "warning: could not set fill style: $($_.Exception.Message)"
    }
    return [Hoff.Wallpaper]::Set($Path)
}

# --- main --------------------------------------------------------------------
$img = Get-RandomImage
if (-not $img) {
    Write-HoffLog "no images in $ImageDir"
    exit 1
}

if (Set-HoffWallpaper $img) {
    Write-HoffLog "set via win32: $img"
    exit 0
} else {
    # A managed/Group-Policy wallpaper is the usual reason this fails.
    Write-HoffLog "FAILED to set wallpaper (policy-enforced?): $img"
    exit 1
}
