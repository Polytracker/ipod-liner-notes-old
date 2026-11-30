# Fetches all four Liner Notes pages for the iPod in one go: artist bios,
# album notes, track notes and credits. A page switched off on the iPod
# (Settings > Appearance > Viewers > Liner Notes) is skipped by its script.
# Each script's output is also saved to a log beside this file.

Set-Location $PSScriptRoot
$env:PYTHONIOENCODING = "utf-8"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8   # names with accents and Japanese show correctly
$env:PYTHONUNBUFFERED = "1"   # show progress as it happens, not when each script ends

# The notes wiki's look: an orange heading per step, a green tick when done,
# grey notes. Written as character codes, as Windows PowerShell reads a script
# without a byte order mark in the PC's own code page.
$arrow, $tick, $dot = [char]0x25B8, [char]0x2713, [char]0x00B7
function Step($text) { Write-Host ""; Write-Host "$arrow $text" -ForegroundColor DarkYellow }
function Note($text) { Write-Host "  $dot $text" -ForegroundColor DarkGray }
function Done($text) { Write-Host "  $tick " -ForegroundColor Green -NoNewline; Write-Host $text }
function Fail($text) { Write-Host "  x $text" -ForegroundColor Red }

python banner.py "  iPod Liner Notes: artist bios, album notes, track notes and credits"

# the iPod drive and music folder, from iPod Liner Notes settings.txt
$conf = @{}
python -c "import artist_bios; artist_bios.batch_settings()" | ForEach-Object {
    $k, $v = $_ -split "=", 2
    $conf[$k] = $v
}
if (-not $conf["IPOD"] -or -not (Test-Path $conf["MUSIC"])) {
    Fail "Can't find the iPod's music folder. Is the iPod plugged in?"
    exit 1
}
$ipod = $conf["IPOD"] + "\"
$music = $conf["MUSIC"]

# A read-only disk check first, unless the settings file says
# "check disk before writing = no" (on a full iPod it can take 10 minutes or
# more). Writing to a disk that already has errors can spread them, so on
# errors stop and say how to repair it. chkdsk's own messages show while it
# works; a question it asks, even read only ("Convert lost chains to
# files?"), is answered N: read only, the answer changes nothing.
Step "Checking the iPod's disk, read only"
if (Select-String -Path "iPod Liner Notes settings.txt" -Pattern '^\s*check disk before writing\s*=\s*no' -Quiet) {
    Note "Skipped: check disk before writing = no in the settings file"
} else {
    Note "On a full iPod this can take 10 minutes or more; chkdsk's own messages show below."
    Note "It changes nothing, so Ctrl+C is safe."
    Note "Windows will say 'Access is denied' and that the volume is in use: that's normal. The check only reads the iPod."
    'N' | chkdsk $conf["IPOD"]
    if ($LASTEXITCODE -ge 3) {
        Fail "The disk check found errors on the iPod, or couldn't run. Nothing has been written to it."
        Write-Host "    To repair it: close any programs and File Explorer windows using the iPod,"
        Write-Host "    open PowerShell as administrator and run:  echo N | chkdsk $($conf['IPOD']) /f /x"
        Write-Host "    Then run this again."
        exit 1
    }
    Done "Disk OK"
}

Step "Artist bios (1 of 4)"
python artist_bios.py $music --ipod $ipod --retry-not-found 2>&1 | Tee-Object "bios log.txt"
Step "Album notes (2 of 4)"
python liner_notes.py $music --ipod $ipod --retry-not-found 2>&1 | Tee-Object "notes log.txt"
Step "Track notes (3 of 4)"
python track_notes.py $music --ipod $ipod 2>&1 | Tee-Object "track notes log.txt"
Step "Credits (4 of 4)"
python credits.py $music --ipod $ipod 2>&1 | Tee-Object "credits log.txt"
Step "Finished"
Note "Each step's output is saved beside this file: bios log.txt, notes log.txt, track notes log.txt, credits log.txt"
Done "Eject the iPod in File Explorer before unplugging it."
