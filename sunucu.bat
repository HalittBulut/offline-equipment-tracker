@echo off
rem Kullanim: sunucu.bat [baslangic.json] [port]
setlocal
set "DART="
for %%D in (dart.exe dart.bat) do if not defined DART set "DART=%%~$PATH:D"
if not defined DART (
    echo dart bulunamadi. Flutter veya Dart SDK kurun. 1>&2
    exit /b 1
)
for %%D in ("%DART%") do if exist "%%~dpDcache\dart-sdk\bin\dart.exe" set "DART=%%~dpDcache\dart-sdk\bin\dart.exe"
set "DOSYA=%~1"
if not defined DOSYA set "DOSYA=%~dp0ornek\baslangic.json"
set "PORT=%~2"
if not defined PORT set "PORT=8080"
"%DART%" "%~dp0sunucu\sunucu.dart" "%DOSYA%" %PORT%
