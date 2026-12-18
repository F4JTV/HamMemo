@echo off
rem SPDX-License-Identifier: GPL-3.0-or-later
rem Builds HamMemo for Windows: installer and portable zip, both in dist\.
rem
rem Usage, from the "x64 Native Tools Command Prompt for VS 2022":
rem   packaging\windows\build_windows.bat [Qt folder] [--tests]
rem
rem   Qt folder   for instance C:\Qt\6.8.3\msvc2022_64; the newest C:\Qt\6.*\msvc20*_64 by default
rem   --tests     also build and run the tests
rem
rem Needs Visual Studio 2022 (C++), Qt 6.5 or later, and Inno Setup 6 for the installer.
setlocal EnableExtensions DisableDelayedExpansion

for %%I in ("%~dp0..\..") do set "ROOT=%%~fI"
set "BUILD=%ROOT%\build-windows"
set "DIST=%ROOT%\dist"
set "APP=%BUILD%\HamMemo"
set "QTDIR_ARG="
set "TESTS=OFF"

:arguments
if "%~1"=="" goto arguments_done
if /i "%~1"=="--tests" (set "TESTS=ON") else set "QTDIR_ARG=%~1"
shift
goto arguments
:arguments_done

where cl.exe >nul 2>nul || (
    echo Error: cl.exe not found. Open the "x64 Native Tools Command Prompt for VS 2022".
    exit /b 1
)
if /i not "%VSCMD_ARG_TGT_ARCH%"=="x64" (
    echo Error: this prompt does not target x64. Open the "x64 Native Tools Command Prompt for VS 2022".
    exit /b 1
)

rem --- Qt ---------------------------------------------------------------------------------------
if defined QTDIR_ARG (
    set "QT=%QTDIR_ARG%"
) else (
    for /f "usebackq delims=" %%Q in (`powershell -NoProfile -Command "Get-ChildItem 'C:\Qt\6.*\msvc20*_64' -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -notlike '*arm64*' } | Sort-Object { [version]$_.Parent.Name } | Select-Object -Last 1 -ExpandProperty FullName"`) do set "QT=%%Q"
)
if not defined QT (
    echo Error: no Qt for MSVC found in C:\Qt. Give its folder: build_windows.bat C:\Qt\6.8.3\msvc2022_64
    exit /b 1
)
if not exist "%QT%\bin\windeployqt.exe" (
    echo Error: "%QT%" does not look like a Qt folder: bin\windeployqt.exe is missing.
    exit /b 1
)
echo Qt: %QT%
set "PATH=%QT%\bin;%PATH%"

rem CMake and Ninja of the Qt installer, when they are not already in the PATH.
where cmake.exe >nul 2>nul || set "PATH=C:\Qt\Tools\CMake_64\bin;%PATH%"
where ninja.exe >nul 2>nul || set "PATH=C:\Qt\Tools\Ninja;%PATH%"
where cmake.exe >nul 2>nul || (echo Error: cmake.exe not found. & exit /b 1)
where ninja.exe >nul 2>nul || (echo Error: ninja.exe not found. & exit /b 1)

set "VERSION="
for /f "tokens=2" %%V in ('findstr /r /c:"^ *VERSION [0-9]" "%ROOT%\CMakeLists.txt"') do if not defined VERSION set "VERSION=%%V"
if not defined VERSION (echo Error: no VERSION found in CMakeLists.txt & exit /b 1)
echo HamMemo %VERSION%

rem --- Tests, in a build of their own -------------------------------------------------------------
if "%TESTS%"=="ON" (
    cmake -S "%ROOT%" -B "%BUILD%-tests" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH="%QT%" -DHAMMEMO_BUILD_TESTS=ON || exit /b 1
    cmake --build "%BUILD%-tests" || exit /b 1
    ctest --test-dir "%BUILD%-tests" --output-on-failure || exit /b 1
)

rem --- Program ----------------------------------------------------------------------------------
if exist "%BUILD%" rmdir /s /q "%BUILD%"
cmake -S "%ROOT%" -B "%BUILD%" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH="%QT%" || exit /b 1
cmake --build "%BUILD%" || exit /b 1

mkdir "%APP%" || exit /b 1
copy /y "%BUILD%\hammemo.exe" "%APP%\" >nul || exit /b 1
copy /y "%ROOT%\LICENSE" "%APP%\LICENSE.txt" >nul || exit /b 1
windeployqt --release --qmldir "%ROOT%\qml" --no-compiler-runtime "%APP%\hammemo.exe" || exit /b 1

rem The Visual C++ runtime goes next to the program: nothing else to install on the target PC.
set "CRT="
for /f "delims=" %%D in ('dir /b /ad "%VCToolsRedistDir%x64\Microsoft.VC*.CRT" 2^>nul') do set "CRT=%VCToolsRedistDir%x64\%%D"
if not defined CRT (
    echo Error: Visual C++ runtime not found in "%VCToolsRedistDir%x64".
    exit /b 1
)
copy /y "%CRT%\*.dll" "%APP%\" >nul || exit /b 1

rem --- Portable zip: portable.txt makes the program keep its data in its own folder ---------------
if not exist "%DIST%" mkdir "%DIST%"
> "%APP%\portable.txt" echo While this file is here, HamMemo keeps its data in the data folder next to the program.
set "ZIP=%DIST%\HamMemo-%VERSION%-windows-x64-portable.zip"
if exist "%ZIP%" del "%ZIP%"
powershell -NoProfile -Command "Compress-Archive -LiteralPath $env:APP -DestinationPath $env:ZIP" || exit /b 1
echo Portable: %ZIP%

rem --- Installer (hammemo.iss leaves portable.txt out) --------------------------------------------
set "ISCC="
for /f "delims=" %%I in ('where ISCC.exe 2^>nul') do if not defined ISCC set "ISCC=%%I"
if not defined ISCC if exist "%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe" set "ISCC=%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe"
if not defined ISCC if exist "%ProgramFiles%\Inno Setup 6\ISCC.exe" set "ISCC=%ProgramFiles%\Inno Setup 6\ISCC.exe"
if not defined ISCC if exist "%LOCALAPPDATA%\Programs\Inno Setup 6\ISCC.exe" set "ISCC=%LOCALAPPDATA%\Programs\Inno Setup 6\ISCC.exe"
if not defined ISCC (
    echo Error: the portable zip is ready, but the installer needs Inno Setup 6: winget install JRSoftware.InnoSetup
    exit /b 1
)
"%ISCC%" /Q "/DAppVersion=%VERSION%" "/DSourceDir=%APP%" "/DOutputDir=%DIST%" "%ROOT%\packaging\windows\hammemo.iss" || exit /b 1
echo Installer: %DIST%\HamMemo-%VERSION%-windows-x64-setup.exe
endlocal
