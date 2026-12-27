@echo off
setlocal

rem Toki Tori - download the latest ZX Spectrum snapshot and launch it in Fuse.

set "FUSE=C:\Program Files\Fuse\fuse.exe"
set "SNAPSHOT=%~dp0tokitori.sna"
set "URL=https://raw.githubusercontent.com/Staytoo-speccy/toki/main/tokitori.sna"

if not exist "%FUSE%" (
    echo ERROR: Fuse was not found:
    echo "%FUSE%"
    echo.
    echo Edit the FUSE path near the top of this .bat file.
    pause
    exit /b 1
)

echo Downloading the latest tokitori.sna from GitHub...
curl.exe --fail --location --silent --show-error --output "%SNAPSHOT%" "%URL%?cache=%RANDOM%"
if errorlevel 1 (
    echo.
    echo ERROR: Download failed. Check your internet connection and try again.
    pause
    exit /b 1
)

if not exist "%SNAPSHOT%" (
    echo ERROR: tokitori.sna was not created.
    pause
    exit /b 1
)

echo Starting Fuse...
start "" "%FUSE%" "%SNAPSHOT%"

endlocal
