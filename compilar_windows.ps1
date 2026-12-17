# Compila la app de Windows en esta PC.
# Requisitos: Flutter 3.24.0 y Visual Studio 2022 con la carga "Desktop development with C++".
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
flutter config --enable-windows-desktop
if (-not (Test-Path "windows")) {
  flutter create --platforms=windows --org com.swasociados --project-name bio_costeo_sw .
}
Copy-Item -Force "branding\windows\app_icon.ico" "windows\runner\resources\app_icon.ico"
$rc = "windows\runner\Runner.rc"
$t = Get-Content $rc -Raw
$t = $t -replace '(VALUE "CompanyName", ")[^"]*(")', '${1}SW ASOCIADOS${2}'
$t = $t -replace '(VALUE "FileDescription", ")[^"]*(")', '${1}BioCostos - SW ASOCIADOS${2}'
$t = $t -replace '(VALUE "ProductName", ")[^"]*(")', '${1}BioCostos${2}'
$t = $t -replace '(VALUE "LegalCopyright", ")[^"]*(")', '${1}Copyright (C) 2026 SW ASOCIADOS. Todos los derechos reservados.${2}'
Set-Content -Path $rc -Value $t -NoNewline
$cpp = "windows\runner\main.cpp"
$c = Get-Content $cpp -Raw
$c = $c -replace 'L"bio_costeo_sw"', 'L"BioCostos - SW ASOCIADOS"'
Set-Content -Path $cpp -Value $c -NoNewline
flutter pub get
flutter build windows --release
Compress-Archive -Path "build\windows\x64\runner\Release\*" -DestinationPath "BioCostos-Windows.zip" -Force
Write-Host "Listo: BioCostos-Windows.zip (descomprimir toda la carpeta y abrir bio_costeo_sw.exe)"
