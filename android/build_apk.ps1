$ErrorActionPreference = "Stop"

$sdk = "H:\Android\Sdk"
$bt = "$sdk\build-tools\35.0.0"
$platformJar = "$sdk\platforms\android-35\android.jar"
$root = "f:\Moneyku"
$androidDir = "$root\android"
$buildDir = "$androidDir\build"

if (Test-Path $buildDir) { Remove-Item -Recurse -Force $buildDir }
New-Item -ItemType Directory -Force "$buildDir\gen", "$buildDir\classes", "$buildDir\dex", "$buildDir\lib\x86_64", "$buildDir\lib\arm64-v8a" | Out-Null

# 1. Copy Rust Android binaries as native libs so Android sets +x permissions
Copy-Item "$root\target\x86_64-linux-android\release\moneyku" "$buildDir\lib\x86_64\libmoneyku_srv.so"
Copy-Item "$root\target\aarch64-linux-android\release\moneyku" "$buildDir\lib\arm64-v8a\libmoneyku_srv.so"

# 2. Compile & link Android resources
& "$bt\aapt2.exe" compile --dir "$androidDir\res" -o "$buildDir\res.zip"
& "$bt\aapt2.exe" link -I $platformJar --manifest "$androidDir\AndroidManifest.xml" -R "$buildDir\res.zip" --java "$buildDir\gen" -o "$buildDir\unaligned.apk" --auto-add-overlay

# 3. Compile Java sources
$javaFiles = @(
    "$androidDir\src\app\moneyku\android\MainActivity.java",
    "$buildDir\gen\app\moneyku\android\R.java"
)
& javac --release 11 -classpath $platformJar -d "$buildDir\classes" @javaFiles

# 4. Dex with d8
$classFiles = Get-ChildItem "$buildDir\classes" -Recurse -Filter "*.class" | Select-Object -ExpandProperty FullName
& "$bt\d8.bat" --lib $platformJar --min-api 26 --output "$buildDir\dex" @classFiles

# 5. Package classes.dex + lib/*.so into APK via Python zipfile
python -c "
import zipfile, pathlib
apk = r'$buildDir\unaligned.apk'
dex = r'$buildDir\dex\classes.dex'
lib_dir = pathlib.Path(r'$buildDir\lib')
with zipfile.ZipFile(apk, 'a', compression=zipfile.ZIP_DEFLATED) as z:
    z.write(dex, 'classes.dex')
    for f in lib_dir.rglob('*.so'):
        rel = 'lib/' + f.relative_to(lib_dir).as_posix()
        z.write(f, rel, compress_type=zipfile.ZIP_STORED)
"

# 6. Align & Sign APK
& "$bt\zipalign.exe" -f -p 4 "$buildDir\unaligned.apk" "$buildDir\aligned.apk"

$keystore = "$androidDir\moneyku-debug.jks"
$keytool = "C:\Program Files\Java\jdk-21\bin\keytool.exe"
if (-not (Test-Path $keystore)) {
    & $keytool -genkeypair -v -keystore $keystore -storepass moneyku123 -keypass moneyku123 -alias moneyku -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Moneyku,O=Moneyku,C=ID"
}

$outApk = "$androidDir\Moneyku.apk"
& "$bt\apksigner.bat" sign --ks $keystore --ks-pass pass:moneyku123 --key-pass pass:moneyku123 --ks-key-alias moneyku --out $outApk "$buildDir\aligned.apk"
Write-Host "Built signed APK: $outApk"
