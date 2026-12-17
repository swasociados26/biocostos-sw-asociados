# Compila el APK de Android en esta PC.
# Requisitos: Flutter 3.24.0, Android Studio con Android SDK y licencias aceptadas (flutter doctor --android-licenses).
# Aplica los mismos ajustes que el workflow de GitHub (Gradle 8.9, AGP 8.5.2, Kotlin 1.9.24, SDK 35).
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
if (Test-Path "android") { Remove-Item -Recurse -Force "android" }
flutter create --platforms=android --org com.swasociados --project-name bio_costeo_sw .

$w = "android\gradle\wrapper\gradle-wrapper.properties"
(Get-Content $w -Raw) -replace 'distributionUrl=.*', 'distributionUrl=https\://services.gradle.org/distributions/gradle-8.9-all.zip' | Set-Content $w -NoNewline

$s = "android\settings.gradle"
$t = Get-Content $s -Raw
$t = $t -replace '(id\s+.com\.android\.application.\s+version\s+.)[0-9.]+(.)', '${1}8.5.2${2}'
$t = $t -replace '(id\s+.org\.jetbrains\.kotlin\.android.\s+version\s+.)[0-9.]+(.)', '${1}1.9.24${2}'
Set-Content $s $t -NoNewline

$g = "android\app\build.gradle"
$t = Get-Content $g -Raw
$t = $t -replace '(compileSdk(?:Version)?\s*=?\s*)[^\r\n]+', '${1}35'
$t = $t -replace '(targetSdk(?:Version)?\s*=?\s*)[^\r\n]+', '${1}35'
$t = $t -replace '(ndkVersion\s*=?\s*)[^\r\n]+', '${1}"26.1.10909125"'
Set-Content $g $t -NoNewline

Copy-Item -Recurse -Force "branding\android\res\*" "android\app\src\main\res\"
$m = "android\app\src\main\AndroidManifest.xml"
(Get-Content $m -Raw) -replace 'android:label="[^"]*"', 'android:label="BioCostos"' | Set-Content $m -NoNewline
flutter pub get
flutter build apk --release
Copy-Item -Force "build\app\outputs\flutter-apk\app-release.apk" "BioCostos-Android.apk"
Write-Host "Listo: BioCostos-Android.apk"
