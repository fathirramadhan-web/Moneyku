param(
    [string]$RustupHome = "",
    [string]$NdkDir = "",
    [string]$AndroidToolchain = ""
)

$ErrorActionPreference = "Stop"
$repoRoot = Split-Path -Parent $PSScriptRoot

function Resolve-RustupHome {
    param([string]$Override)
    $candidates = @($Override, $env:RUSTUP_HOME, (Join-Path $env:USERPROFILE ".rustup"), "H:\rustup")
    foreach ($dir in $candidates) {
        if ($dir -and (Test-Path $dir)) { return $dir }
    }
    return $null
}

function Resolve-AndroidNdk {
    param([string]$Override, [string]$ProjectRoot)
    if ($Override -and (Test-Path $Override)) { return $Override }

    foreach ($envNdk in @($env:ANDROID_NDK_HOME, $env:ANDROID_NDK_ROOT)) {
        if ($envNdk -and (Test-Path $envNdk)) { return $envNdk }
    }

    $localPropsSdk = $null
    $localPropsPath = Join-Path $ProjectRoot "android\local.properties"
    if (Test-Path $localPropsPath) {
        $sdkLine = Get-Content $localPropsPath | Where-Object { $_ -match "^\s*sdk\.dir=" } | Select-Object -First 1
        if ($sdkLine) {
            $raw = ($sdkLine -replace "^\s*sdk\.dir=", "").Trim()
            $localPropsSdk = $raw -replace "\\\\", "\" -replace "\\:", ":"
        }
    }

    $sdkCandidates = @(
        $env:ANDROID_HOME,
        $env:ANDROID_SDK_ROOT,
        $localPropsSdk,
        (Join-Path $env:LOCALAPPDATA "Android\Sdk"),
        "H:\Android\Sdk"
    )
    foreach ($sdk in $sdkCandidates) {
        if (-not $sdk) { continue }
        $ndkParent = Join-Path $sdk "ndk"
        if (Test-Path $ndkParent) {
            $latest = Get-ChildItem -Directory $ndkParent | Sort-Object Name -Descending | Select-Object -First 1
            if ($latest) { return $latest.FullName }
        }
    }
    throw "Android NDK not found. Set ANDROID_NDK_HOME, ANDROID_HOME, sdk.dir in android/local.properties, or pass -NdkDir."
}

function Resolve-AndroidToolchain {
    param([string]$Override, [string[]]$RequiredTargets)
    if ($Override) { return "+$Override" }

    $candidates = @("")
    $installedToolchains = (& rustup toolchain list) | ForEach-Object { ($_ -split "\s+")[0] } | Where-Object { $_ }
    $candidates += $installedToolchains

    foreach ($tc in $candidates) {
        $rustupArgs = @("target", "list", "--installed")
        if ($tc) { $rustupArgs += @("--toolchain", $tc) }
        $installed = & rustup @rustupArgs 2>$null
        $missing = $RequiredTargets | Where-Object { $installed -notcontains $_ }
        if (-not $missing) {
            return $(if ($tc) { "+$tc" } else { "" })
        }
    }
    throw "No Rust toolchain has all Android targets installed: $($RequiredTargets -join ', '). Run 'rustup target add $($RequiredTargets -join ' ')'."
}

$resolvedRustup = Resolve-RustupHome -Override $RustupHome
if ($resolvedRustup) {
    $env:RUSTUP_HOME = $resolvedRustup
}

$resolvedNdk = Resolve-AndroidNdk -Override $NdkDir -ProjectRoot $repoRoot
$ndkPrebuilt = Join-Path $resolvedNdk "toolchains\llvm\prebuilt\windows-x86_64"
$ndkBin = Join-Path $ndkPrebuilt "bin"
if (-not (Test-Path $ndkBin)) {
    throw "NDK toolchain bin directory not found at: $ndkBin"
}

$clangLibRoot = Join-Path $ndkPrebuilt "lib\clang"
$clangVerDir = Get-ChildItem -Directory $clangLibRoot | Sort-Object Name -Descending | Select-Object -First 1
if (-not $clangVerDir) {
    throw "NDK Clang library directory not found under: $clangLibRoot"
}
$ndkClangLib = Join-Path $clangVerDir.FullName "lib\linux"

$androidTargets = @(
    @{ Triple = "x86_64-linux-android"; EnvKey = "X86_64_LINUX_ANDROID"; CargoKey = "x86_64_linux_android"; Abi = "x86_64"; ClangDir = "x86_64" },
    @{ Triple = "aarch64-linux-android"; EnvKey = "AARCH64_LINUX_ANDROID"; CargoKey = "aarch64_linux_android"; Abi = "arm64-v8a"; ClangDir = "aarch64" }
)
$toolchainFlag = Resolve-AndroidToolchain -Override $AndroidToolchain -RequiredTargets ($androidTargets | ForEach-Object { $_.Triple })

Push-Location $repoRoot
try {
    Write-Host "Using RUSTUP_HOME=$($env:RUSTUP_HOME)"
    Write-Host "Using Android NDK=$resolvedNdk"

    Write-Host "Building Windows moneyku_core.dll (MSVC)..."
    cargo build --release --offline --lib
    Copy-Item -Force "target\release\moneyku_core.dll" "moneyku_core.dll"

    Write-Host "Building Android libmoneyku_core.so (x86_64 & arm64-v8a)..."
    $cargoTargetArgs = @()
    foreach ($t in $androidTargets) {
        $clangCmd = Join-Path $ndkBin "$($t.Triple)26-clang.cmd"
        Set-Item -Path "Env:CC_$($t.CargoKey)" -Value $clangCmd
        Set-Item -Path "Env:AR_$($t.CargoKey)" -Value (Join-Path $ndkBin "llvm-ar.exe")
        Set-Item -Path "Env:CARGO_TARGET_$($t.EnvKey)_LINKER" -Value $clangCmd
        Set-Item -Path "Env:CARGO_TARGET_$($t.EnvKey)_RUSTFLAGS" -Value "-L $ndkClangLib\$($t.ClangDir)"
        $cargoTargetArgs += @("--target", $t.Triple)
    }

    if ($toolchainFlag) {
        cargo $toolchainFlag build --release --offline --lib @cargoTargetArgs
    } else {
        cargo build --release --offline --lib @cargoTargetArgs
    }

    $soOutputs = @()
    foreach ($t in $androidTargets) {
        $abiDir = Join-Path "android\app\src\main\jniLibs" $t.Abi
        New-Item -ItemType Directory -Force -Path $abiDir | Out-Null
        $destSo = Join-Path $abiDir "libmoneyku_core.so"
        Copy-Item -Force "target\$($t.Triple)\release\libmoneyku_core.so" $destSo
        $soOutputs += $destSo
    }
    & (Join-Path $ndkBin "llvm-strip.exe") --strip-unneeded @soOutputs

    Write-Host "FFI libraries updated."
} finally {
    Pop-Location
}
