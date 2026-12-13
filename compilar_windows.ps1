# Compila la app de Windows en esta PC.
# Requisitos: Flutter 3.24.0 y Visual Studio 2022 con la carga "Desktop development with C++".
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
flutter config --enable-windows-desktop
if (-not (Test-Path "windows")) {
  flutter create --platforms=windows --org com.swasociados --project-name bio_costeo_sw .
}
Copy-Item -Force "branding\windows\app_icon.ico" "windows\runner\resources\app_icon.ico"
flutter pub get
flutter build windows --release
Compress-Archive -Path "build\windows\x64\runner\Release\*" -DestinationPath "BioCostos-Windows.zip" -Force
Write-Host "Listo: BioCostos-Windows.zip (descomprimir toda la carpeta y abrir bio_costeo_sw.exe)"
