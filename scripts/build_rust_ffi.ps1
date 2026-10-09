# Cross-compile moneyku_core FFI shared libraries for Android (x86_64 + arm64-v8a) and Windows
$ErrorActionPreference = "Stop"

$rustupHome = "H:\rustup"
$env:RUSTUP_HOME = $rustupHome

Write-Host "Building Windows moneyku_core.dll (MSVC)..."
cargo build --release --offline --lib
Copy-Item -Force "target\release\moneyku_core.dll" "moneyku_core.dll"

Write-Host "Building Android libmoneyku_core.so (x86_64 & aarch64)..."
$ndkBin = "H:\Android\Sdk\ndk\27.0.12077973\toolchains\llvm\prebuilt\windows-x86_64\bin"
$ndkClangLib = "H:\Android\Sdk\ndk\27.0.12077973\toolchains\llvm\prebuilt\windows-x86_64\lib\clang\18\lib\linux"
$env:CC_x86_64_linux_android = "$ndkBin\x86_64-linux-android26-clang.cmd"
$env:AR_x86_64_linux_android = "$ndkBin\llvm-ar.exe"
$env:CARGO_TARGET_X86_64_LINUX_ANDROID_LINKER = "$ndkBin\x86_64-linux-android26-clang.cmd"
$env:CARGO_TARGET_X86_64_LINUX_ANDROID_RUSTFLAGS = "-L $ndkClangLib\x86_64"

$env:CC_aarch64_linux_android = "$ndkBin\aarch64-linux-android26-clang.cmd"
$env:AR_aarch64_linux_android = "$ndkBin\llvm-ar.exe"
$env:CARGO_TARGET_AARCH64_LINUX_ANDROID_LINKER = "$ndkBin\aarch64-linux-android26-clang.cmd"
$env:CARGO_TARGET_AARCH64_LINUX_ANDROID_RUSTFLAGS = "-L $ndkClangLib\aarch64"

cargo +stable-x86_64-pc-windows-gnu build --release --offline --lib --target x86_64-linux-android --target aarch64-linux-android

New-Item -ItemType Directory -Force -Path "android\app\src\main\jniLibs\x86_64" | Out-Null
New-Item -ItemType Directory -Force -Path "android\app\src\main\jniLibs\arm64-v8a" | Out-Null
Copy-Item -Force "target\x86_64-linux-android\release\libmoneyku_core.so" "android\app\src\main\jniLibs\x86_64\libmoneyku_core.so"
Copy-Item -Force "target\aarch64-linux-android\release\libmoneyku_core.so" "android\app\src\main\jniLibs\arm64-v8a\libmoneyku_core.so"
& "$ndkBin\llvm-strip.exe" --strip-unneeded "android\app\src\main\jniLibs\x86_64\libmoneyku_core.so" "android\app\src\main\jniLibs\arm64-v8a\libmoneyku_core.so"

Write-Host "FFI libraries updated."
