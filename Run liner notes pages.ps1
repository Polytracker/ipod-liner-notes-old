# Fetches all four Liner Notes pages for the iPod in one go: artist bios,
# album notes, track notes and credits. A page switched off on the iPod
# (Settings > Appearance > Viewers > Liner Notes) is skipped by its script.
# Each script's output is also saved to a log beside this file.

Set-Location $PSScriptRoot
$env:PYTHONIOENCODING = "utf-8"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8   # names with accents and Japanese show correctly
$env:PYTHONUNBUFFERED = "1"   # show progress as it happens, not when each script ends

# the iPod drive and music folder, from iPod Liner Notes settings.txt
$conf = @{}
python -c "import artist_bios; artist_bios.batch_settings()" | ForEach-Object {
    $k, $v = $_ -split "=", 2
    $conf[$k] = $v
}
if (-not $conf["IPOD"] -or -not (Test-Path $conf["MUSIC"])) {
    Write-Host "Can't find the iPod's music folder. Is the iPod plugged in?"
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
if (Select-String -Path "iPod Liner Notes settings.txt" -Pattern '^\s*check disk before writing\s*=\s*no' -Quiet) {
    Write-Host "Disk check skipped: check disk before writing = no in the settings file."
} else {
    Write-Host "Checking the iPod's disk, read only. On a full iPod this can take 10 minutes"
    Write-Host "or more; chkdsk's own messages show below while it works. It changes"
    Write-Host "nothing, so Ctrl+C is safe."
    'N' | chkdsk $conf["IPOD"]
    if ($LASTEXITCODE -ge 3) {
        Write-Host "The disk check found errors on the iPod, or couldn't run. Nothing has been written to it."
        Write-Host "To repair it: close any programs and File Explorer windows using the iPod,"
        Write-Host "open PowerShell as administrator and run:  echo N | chkdsk $($conf['IPOD']) /f /x"
        Write-Host "Then run this again."
        exit 1
    }
    Write-Host "Disk OK."
}

Write-Host "== 1 of 4: artist bios"
python artist_bios.py $music --ipod $ipod --retry-not-found 2>&1 | Tee-Object "bios log.txt"
Write-Host "== 2 of 4: album notes"
python liner_notes.py $music --ipod $ipod --retry-not-found 2>&1 | Tee-Object "notes log.txt"
Write-Host "== 3 of 4: track notes"
python track_notes.py $music --ipod $ipod 2>&1 | Tee-Object "track notes log.txt"
Write-Host "== 4 of 4: credits"
python credits.py $music --ipod $ipod 2>&1 | Tee-Object "credits log.txt"
Write-Host "Done. Eject the iPod."
