@echo off
chcp 65001 >nul
title iPod Liner Notes (artist photos, bios, liner notes, database, art cache)

rem Run from the folder this file is in, so it finds the .py files
cd /d "%~dp0"
set "PYTHONIOENCODING=utf-8"

rem Colours, as the notes wiki shows them: an orange heading for each step,
rem a green tick for what's done, grey for notes, amber for warnings
for /f %%E in ('echo prompt $E^| cmd') do set "ESC=%%E"
set "HEAD=%ESC%[1;38;2;255;140;40m"
set "OK=%ESC%[32m"
set "DIM=%ESC%[90m"
set "WARN=%ESC%[38;2;255;200;60m"
set "BAD=%ESC%[38;2;240;70;70m"
set "OFF=%ESC%[0m"

for %%F in (art_fetch.py artist_fallback.py artist_bios.py liner_notes.py translate.py library_state.py banner.py) do (
    if not exist "%%F" (
        echo %BAD%  x Can't find %%F.%OFF%
        echo     Put this file in the same folder as the .py files it runs.
        echo.
        pause
        exit /b 1
    )
)

rem The drive, music folder and which steps run come from the settings file
if not exist "iPod Liner Notes settings.txt" (
    echo %BAD%  x Can't find iPod Liner Notes settings.txt.%OFF%
    echo     Put it in the same folder as this file.
    echo.
    pause
    exit /b 1
)
set "IPOD="
for /f "usebackq delims=" %%L in (`python -c "import artist_bios; artist_bios.batch_settings()"`) do set "%%L"
if not defined IPOD (
    echo %BAD%  x Couldn't read iPod Liner Notes settings.txt - see the message above.%OFF%
    echo.
    pause
    exit /b 1
)
rem Update iPod.bat (in the notes wiki) passes the drive it found the iPod on,
rem and has already shown the title
if defined PODBOX_IPOD (
    if /i "%MUSIC%"=="%IPOD%\Music" set "MUSIC=%PODBOX_IPOD%\Music"
    set "IPOD=%PODBOX_IPOD%"
) else (
    python banner.py "  iPod Liner Notes: artist photos, bios, liner notes, and the iPod's database and art cache"
)
set "TOOLS=%IPOD%\.rockbox\tools"

if not exist "%MUSIC%\" (
    echo %BAD%  x Can't find %MUSIC%%OFF%
    echo     Is the iPod plugged in and showing in File Explorer? If it's on a
    echo     different drive or folder, open iPod Liner Notes settings.txt and
    echo     change ipod drive or music folder.
    echo.
    pause
    exit /b 1
)

echo.
echo %HEAD%▸ Artist photos (1 of 6)%OFF%
echo %DIM%  · Artists showing an album cover are searched for again, and keep the cover%OFF%
echo %DIM%    if none is found. Press Ctrl+C at any time to stop.%OFF%
python art_fetch.py artist "%MUSIC%" --retry-not-found --quiet-skips
if errorlevel 1 (set "PHOTORESULT=FAILED - see messages above") else (set "PHOTORESULT=done")

echo.
echo %HEAD%▸ Album covers where no photo was found (2 of 6)%OFF%
python artist_fallback.py "%MUSIC%"

echo.
echo %HEAD%▸ Artist bios (3 of 6)%OFF%
if /i "%BIOS%"=="no" (
    echo %DIM%  · Skipped: bios is set to no in the settings file%OFF%
    set "BIORESULT=skipped - bios = no"
    goto :bios_done
)
if /i "%BIOS%"=="yes" goto :bios_run
findstr /m /c:"Artwork/Bios" "%IPOD%\.rockbox\rockbox.ipod" >nul 2>&1 && goto :bios_run
findstr /m /c:"No bio for this artist" "%IPOD%\.rockbox\langs\english.lng" >nul 2>&1 && goto :bios_run
echo %DIM%  · Skipped: the PodBox on this iPod has no Artist Bio screen%OFF%
echo %DIM%    (to write bios anyway, set bios = yes in the settings file)%OFF%
set "BIORESULT=skipped - no Artist Bio screen on this iPod"
goto :bios_done

:bios_run
echo %DIM%  · Artists that already have a bio are skipped%OFF%
python artist_bios.py "%MUSIC%" --ipod %IPOD%\
if errorlevel 1 (set "BIORESULT=FAILED - see messages above") else (set "BIORESULT=done")

:bios_done

echo.
echo %HEAD%▸ Liner notes (4 of 6)%OFF%
if /i "%NOTES%"=="no" (
    echo %DIM%  · Skipped: liner notes is set to no in the settings file%OFF%
    set "NOTESRESULT=skipped - liner notes = no"
    goto :notes_done
)
if /i "%NOTES%"=="yes" goto :notes_run
findstr /m /c:"Artwork/Notes" "%IPOD%\.rockbox\rockbox.ipod" >nul 2>&1 && goto :notes_run
findstr /m /c:"No liner notes for this album" "%IPOD%\.rockbox\langs\english.lng" >nul 2>&1 && goto :notes_run
echo %DIM%  · Skipped: the PodBox on this iPod has no Liner Notes screen%OFF%
echo %DIM%    (to write liner notes anyway, set liner notes = yes in the settings file)%OFF%
set "NOTESRESULT=skipped - no Liner Notes screen on this iPod"
goto :notes_done

:notes_run
echo %DIM%  · Albums that already have notes are skipped%OFF%
python liner_notes.py "%MUSIC%" --ipod %IPOD%\
if errorlevel 1 (set "NOTESRESULT=FAILED - see messages above") else (set "NOTESRESULT=done")

:notes_done

rem The database and art cache are read from the music, the pictures and the
rem PodBox build. When none of those has changed since both last succeeded,
rem there's nothing for either to do, and checking takes a second or two
rem instead of a minute and a half. A missing database is always rebuilt.
echo.
echo %HEAD%▸ Database and art cache (5 and 6 of 6)%OFF%
set "SAME="
if exist "%IPOD%\.rockbox\library\database\database_idx.tcd" (
    python library_state.py check %IPOD%\ && set "SAME=1"
)
if defined SAME (
    set "DBRESULT=skipped - nothing changed since the last update"
    set "ARTRESULT=skipped - nothing changed since the last update"
    echo %OK%  ✓%OFF% Already up to date: skipped
    goto :library_done
)
echo %DIM%  · Updating the music database%OFF%
"%TOOLS%\database_pb.exe" %IPOD%\
if errorlevel 1 (set "DBRESULT=FAILED - see messages above") else (set "DBRESULT=done")
echo %DIM%  · Updating the art cache%OFF%
"%TOOLS%\artcache_pb.exe" %IPOD%\
if errorlevel 1 (set "ARTRESULT=FAILED - see messages above") else (set "ARTRESULT=done")
if "%DBRESULT%%ARTRESULT%"=="donedone" python library_state.py save %IPOD%\

:library_done

rem A read-only disk check last, when the settings file says
rem "check disk before writing = yes" (off by default: on a full iPod it can
rem take 10 minutes or more). Last, because chkdsk leaves Windows reading the
rem iPod's folders afresh, which makes any step after it slower. chkdsk's own
rem messages show while it works; a question it asks, even read only
rem ("Convert lost chains to files?"), is answered N for you: read only, the
rem answer changes nothing.
set "DISKRESULT=skipped - check disk before writing = no"
findstr /r /i /c:"^ *check disk before writing *= *yes" "iPod Liner Notes settings.txt" >nul 2>&1
if errorlevel 1 goto :disk_done
echo.
echo %HEAD%▸ Checking the iPod's disk, read only%OFF%
echo %DIM%  · On a full iPod this can take 10 minutes or more; chkdsk's own messages show%OFF%
echo %DIM%    below. It changes nothing, so Ctrl+C is safe.%OFF%
echo %DIM%  · Windows will say "Access is denied" and that the volume is in use: that's%OFF%
echo %DIM%    normal. The check only reads the iPod, which it can do while it's in use.%OFF%
echo N| chkdsk %IPOD%
if errorlevel 3 (
    set "DISKRESULT=FAILED - errors found, see below"
    goto :disk_done
)
set "DISKRESULT=done - no problems found"
echo %OK%  ✓%OFF% Disk OK
:disk_done

echo.
echo %HEAD%▸ iPod Liner Notes finished%OFF%
call :result "Artist photos     " "%PHOTORESULT%"
call :result "Artist bios       " "%BIORESULT%"
call :result "Liner notes       " "%NOTESRESULT%"
call :result "Database update   " "%DBRESULT%"
call :result "Art cache update  " "%ARTRESULT%"
call :result "Disk check        " "%DISKRESULT%"
echo %DIM%  · Lists saved beside this file: "Artists using album cover.txt",%OFF%
echo %DIM%    "Artists without photos.txt", "Artists without bios.txt" and%OFF%
echo %DIM%    "Albums without notes.txt"%OFF%
echo %DIM%  · If a step failed, run it on the iPod instead: Settings ^> General%OFF%
echo %DIM%    Settings ^> System ^> Library Maintenance%OFF%
if "%DISKRESULT:~0,6%"=="FAILED" (
    echo.
    echo %BAD%  x The disk check found errors on the iPod, or couldn't run. Repair it%OFF%
    echo %BAD%    before writing anything else to it:%OFF%
    echo     close any programs and File Explorer windows using the iPod, open
    echo     PowerShell as administrator and run:  echo N ^| chkdsk %IPOD% /f /x
    echo     Then run this file again.
    if defined PODBOX_IPOD exit /b 1
    echo.
    pause
    exit /b 1
)
rem Run from Update iPod.bat, which says when to eject and pauses once at the end
if defined PODBOX_IPOD exit /b 0
echo   Now eject the iPod in File Explorer. It restarts itself to load the changes.
echo.
pause
exit /b 0

rem One line of the summary: a green tick when done, grey when skipped, red when it failed
:result
set "WHAT=%~2"
if "%WHAT:~0,4%"=="done" (
    echo %OK%  ✓%OFF% %~1 %OK%%~2%OFF%
) else if "%WHAT:~0,6%"=="FAILED" (
    echo %BAD%  x%OFF% %~1 %BAD%%~2%OFF%
) else (
    echo %DIM%  · %~1 %~2%OFF%
)
exit /b 0
