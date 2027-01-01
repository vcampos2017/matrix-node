@echo off
rem Update the Matrix node: copy only the changed files to the board.
rem
rem Double-click this file with the Matrix Portal plugged in by USB. It finds the
rem CIRCUITPY drive by its name (any drive letter), copies code.py and the
rem chatty_*.mpy files that are new or different, and leaves everything else on
rem the board alone (secrets.py, lib, fonts, moon). Then press RESET on the board.
rem
rem Files come from the CIRCUITPY_MPY folder next to this scripts folder. To use
rem another folder of .mpy files, drag that folder onto this file, or put this
rem file inside that folder and double-click it there.
rem
rem A chatty_*.py on the board is used before the .mpy of the same name, so the
rem script offers to delete those.

setlocal EnableExtensions EnableDelayedExpansion
title Update the Matrix node

rem ---- Where the new files are ----
set "SRC=%~1"
if not defined SRC if exist "%~dp0chatty_matrix.mpy" set "SRC=%~dp0"
if not defined SRC set "SRC=%~dp0..\CIRCUITPY_MPY"
for %%I in ("%SRC%\.") do set "SRC=%%~fI"
if not exist "%SRC%\chatty_matrix.mpy" (
    echo I can't find the board files ^(chatty_matrix.mpy^) in:
    echo   !SRC!
    echo Drag the folder with the .mpy files onto this script, or keep this
    echo script in the repo's scripts folder.
    goto :end
)
if not exist "%SRC%\code.py" (
    echo code.py is missing from !SRC!
    goto :end
)

rem ---- Find the CIRCUITPY drive by its name ----
set "DRIVE="
for /f "usebackq delims=" %%L in (`powershell -NoProfile -Command "(Get-Volume -FileSystemLabel CIRCUITPY -ErrorAction SilentlyContinue | Select-Object -First 1).DriveLetter" 2^>nul`) do (
    if not "%%L"=="" set "DRIVE=%%L:"
)
if not defined DRIVE (
    for %%L in (D E F G H I J K L M N O P Q R S T U V W X Y Z) do (
        if not defined DRIVE if exist "%%L:\boot_out.txt" (
            vol %%L: 2>nul | find /i "CIRCUITPY" >nul && set "DRIVE=%%L:"
        )
    )
)
if not defined DRIVE (
    echo I can't find the CIRCUITPY drive.
    echo Plug the Matrix Portal into USB, wait until the CIRCUITPY drive shows up
    echo in File Explorer, then run this again. ^(Only one RESET press: a double
    echo press opens MATRIXBOOT instead, which is for CircuitPython updates.^)
    goto :end
)
echo Board found on %DRIVE%
echo New files from %SRC%
echo.

rem ---- Old .py copies that would win over the new .mpy files ----
set "STRAYS="
for %%F in ("%DRIVE%\chatty_*.py") do (
    if exist "%SRC%\%%~nF.mpy" set "STRAYS=!STRAYS! %%~nxF"
)
if defined STRAYS (
    echo These .py files on the board are used INSTEAD of the new .mpy files:
    for %%F in (!STRAYS!) do echo   %%F
    choice /C YN /M "Delete them from the board now"
    if not errorlevel 2 (
        for %%F in (!STRAYS!) do del /q "%DRIVE%\%%F"
        echo Deleted.
    ) else (
        echo Kept. The board will keep running those old .py files.
    )
    echo.
)

rem ---- Copy only what changed ----
rem /FFT: the board's drive keeps time in 2-second steps. /DST: ignore a
rem one-hour daylight saving difference. No /MIR or /PURGE: nothing on the
rem board is ever deleted here (secrets.py, lib, fonts and moon stay).
echo Copying the changed files:
robocopy "%SRC%" %DRIVE%\ code.py chatty_*.mpy /FFT /DST /R:2 /W:2 /NJH /NJS /NDL /NP /NS /NC
set "RC=%ERRORLEVEL%"
echo.
if %RC% GEQ 8 (
    echo Something went wrong while copying ^(robocopy code %RC%^).
    echo Check that the board is still plugged in, then run this again.
    goto :end
)
if %RC% EQU 0 (
    echo Nothing to copy: the board already has these files.
) else (
    echo Copied. Now press RESET on the board once.
)

:end
echo.
pause
endlocal
