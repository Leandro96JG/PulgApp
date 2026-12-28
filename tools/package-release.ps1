<#
.SYNOPSIS
    Packages PadLink v2.0.1 Windows Host (ZIP + WiX v5 MSI) and signed Android APK.
.DESCRIPTION
    Builds the self-contained Windows x64 WPF host, compresses the portable ZIP,
    builds the WiX v5 MSI installer with Private/LocalSubnet firewall rules,
    and builds the release-signed Android APK (or debug APK with -DebugApk).
    Outputs artifacts to the 'release/' folder.
#>

param(
    [string]$Configuration = "Release",
    [switch]$SkipMobile,
    [switch]$SkipWindows,
    [switch]$SkipMsi,
    [switch]$DebugApk
)

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$ReleaseDir = Join-Path $RepoRoot "release"
$BuildDir = Join-Path $RepoRoot "build"
$WinPublishDir = [System.IO.Path]::GetFullPath((Join-Path $BuildDir "windows-publish")).TrimEnd('\')

Write-Host "========================================" -ForegroundColor Cyan
Write-Host " PadLink v2.0.1 Release Packaging Tool" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Repository root: $RepoRoot"
Write-Host "Output directory: $ReleaseDir"

if (-not (Test-Path $ReleaseDir)) {
    New-Item -ItemType Directory -Path $ReleaseDir -Force | Out-Null
}
if (-not (Test-Path $BuildDir)) {
    New-Item -ItemType Directory -Path $BuildDir -Force | Out-Null
}

# 1. Package Windows Portable ZIP
if (-not $SkipWindows) {
    Write-Host "`n[1/3] Publishing Windows Host (x64 self-contained)..." -ForegroundColor Yellow
    if (Test-Path $WinPublishDir) {
        Remove-Item -Recurse -Force $WinPublishDir
    }

    $ProjectFile = Join-Path $RepoRoot "windows/src/Pulgapp.Server.App/Pulgapp.Server.App.csproj"
    $PublishLockFile = Join-Path $BuildDir "publish.packages.lock.json"
    try {
        # Redirect NuGet lockfile during RID-specific publish so committed RID-less lockfiles stay clean for CI --locked-mode.
        dotnet restore $ProjectFile `
            -r win-x64 `
            --disable-parallel `
            "-p:NuGetLockFilePath=$PublishLockFile"

        if ($LASTEXITCODE -ne 0) {
            throw "Windows RID restore failed with exit code $LASTEXITCODE."
        }

        dotnet publish $ProjectFile `
            --configuration $Configuration `
            -r win-x64 `
            --self-contained true `
            --no-restore `
            -p:PublishSingleFile=false `
            -o $WinPublishDir

        if ($LASTEXITCODE -ne 0) {
            throw "Windows publish failed with exit code $LASTEXITCODE."
        }
    }
    finally {
        if (Test-Path $PublishLockFile) {
            Remove-Item -Force $PublishLockFile
        }
    }

    $PublishedExe = Join-Path $WinPublishDir "PadLink.exe"
    if (-not (Test-Path $PublishedExe)) {
        throw "Expected executable not found after publish: $PublishedExe"
    }

    $WinZipFile = Join-Path $ReleaseDir "PadLink-Portable-win-x64.zip"
    if (Test-Path $WinZipFile) {
        Remove-Item -Force $WinZipFile
    }

    Write-Host "Compressing to $WinZipFile..." -ForegroundColor Gray
    Compress-Archive -Path "$WinPublishDir\*" -DestinationPath $WinZipFile -CompressionLevel Optimal
    Write-Host "Windows portable ZIP ready: $WinZipFile" -ForegroundColor Green
}

# 2. Package Windows WiX v5 MSI Installer
if (-not $SkipMsi) {
    Write-Host "`n[2/3] Building Windows WiX v5 MSI installer..." -ForegroundColor Yellow
    $PublishedExe = Join-Path $WinPublishDir "PadLink.exe"
    if (-not (Test-Path $PublishedExe)) {
        throw "Windows publish output missing ($PublishedExe). Run without -SkipWindows first."
    }

    $WxsFile = Join-Path $RepoRoot "windows/installer/PadLink.wxs"
    $MsiFile = Join-Path $ReleaseDir "PadLink-Setup-win-x64.msi"
    $MsiPdbInRelease = Join-Path $ReleaseDir "PadLink-Setup-win-x64.wixpdb"
    $MsiPdbInBuild = Join-Path $BuildDir "PadLink-Setup-win-x64.wixpdb"

    if (Test-Path $MsiFile) {
        Remove-Item -Force $MsiFile
    }
    if (Test-Path $MsiPdbInRelease) {
        Remove-Item -Force $MsiPdbInRelease
    }

    Push-Location $RepoRoot
    try {
        dotnet tool restore
        if ($LASTEXITCODE -ne 0) {
            throw "dotnet tool restore failed with exit code $LASTEXITCODE."
        }

        dotnet wix extension add -g WixToolset.Firewall.wixext/5.0.2
        if ($LASTEXITCODE -ne 0) {
            throw "WiX Firewall extension restore failed with exit code $LASTEXITCODE."
        }

        dotnet wix build $WxsFile `
            -ext WixToolset.Firewall.wixext `
            -arch x64 `
            -d "PublishDir=$WinPublishDir" `
            -o $MsiFile

        if ($LASTEXITCODE -ne 0) {
            throw "WiX MSI build failed with exit code $LASTEXITCODE."
        }
    }
    finally {
        Pop-Location
    }

    if (-not (Test-Path $MsiFile)) {
        throw "Expected MSI installer not found: $MsiFile"
    }

    if (Test-Path $MsiPdbInRelease) {
        Move-Item -Path $MsiPdbInRelease -Destination $MsiPdbInBuild -Force
    }

    Write-Host "Windows MSI installer ready: $MsiFile" -ForegroundColor Green
}

# 3. Package Mobile Client (Android APK)
if (-not $SkipMobile) {
    $ApkVariant = if ($DebugApk) { "debug" } else { "release" }
    Write-Host "`n[3/3] Building Android Client APK ($ApkVariant)..." -ForegroundColor Yellow
    $MobileDir = Join-Path $RepoRoot "mobile"

    Push-Location $MobileDir
    try {
        if ($DebugApk) {
            flutter build apk --debug --no-pub
        }
        else {
            flutter build apk --release --no-pub
        }

        if ($LASTEXITCODE -ne 0) {
            throw "Flutter APK build ($ApkVariant) failed with exit code $LASTEXITCODE."
        }

        $SourceApk = Join-Path $MobileDir "build/app/outputs/flutter-apk/app-$ApkVariant.apk"
        if (-not (Test-Path $SourceApk)) {
            throw "Expected APK not found: $SourceApk"
        }

        $TargetApk = Join-Path $ReleaseDir "PadLink-Android.apk"
        Copy-Item -Path $SourceApk -Destination $TargetApk -Force
        Write-Host "Android APK ready: $TargetApk" -ForegroundColor Green
    }
    finally {
        Pop-Location
    }
}

Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host " Packaging Completed Successfully!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Get-ChildItem -Path $ReleaseDir -File | Select-Object Name, Length, LastWriteTime | Format-Table -AutoSize
