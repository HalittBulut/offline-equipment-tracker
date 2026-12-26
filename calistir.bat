@echo off
rem Kullanim: calistir.bat baslangic.json komutlar.jsonl > sonuclar.jsonl
setlocal
set "DART="
for %%D in (dart.exe dart.bat) do if not defined DART set "DART=%%~$PATH:D"
if not defined DART (
    echo dart bulunamadi. Flutter veya Dart SDK kurun. 1>&2
    exit /b 1
)
rem Flutter'in dart.bat dosyasi acilista kilit bekleyebilir, altindaki dart.exe dogrudan kullanilir.
for %%D in ("%DART%") do if exist "%%~dpDcache\dart-sdk\bin\dart.exe" set "DART=%%~dpDcache\dart-sdk\bin\dart.exe"
"%DART%" "%~dp0modul\bin\calistir.dart" %*
exit /b %errorlevel%
