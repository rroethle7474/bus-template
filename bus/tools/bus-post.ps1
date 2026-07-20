# bus-post.ps1 — one-command bus post (bus-template v1.15).
# Makes a correct post atomic: stamps real UTC, writes the right file
# (INBOX with -To, BROADCAST without), and commits the bus repo — the
# three-step ritual agents drop under load. Manual posting stays legal;
# this is the paved road.
#
# Usage (from anywhere; the script locates the bus as its parent folder):
#   pwsh <bus>/tools/bus-post.ps1 -Agent ui-core -Type READY -Re "ui-M2" -Msg "verified at agent/ui-core@abc1234"
#   pwsh <bus>/tools/bus-post.ps1 -Agent ui-core -Type QUESTION -To ryan -Re "D12 scope" -Msg "..."
#   pwsh <bus>/tools/bus-post.ps1 -Agent api -Type HANDOFF -To api -File handoff-draft.md
#
#   -To present  -> writes INBOX/<recipient>/<UTC-ts>-<agent>-<TYPE>.md
#   -To absent   -> appends the entry to BROADCAST.md (low-stakes types only;
#                   must-be-seen types are refused without -To)
#   -File <path> -> multi-line body from a file (alternative to -Msg)
#
# Stamps are ALWAYS taken from this machine's clock in UTC — never passed in
# (clock-source gotcha: sources can disagree on one box; append order stays
# authoritative over stamps).

param(
    [Parameter(Mandatory)][string]$Agent,
    [Parameter(Mandatory)][string]$Type,
    [string]$Msg = "",
    [string]$File = "",
    [string]$To = "",
    [string]$Re = ""
)

$ErrorActionPreference = "Stop"
$bus = Split-Path -Parent $PSScriptRoot
$Type = $Type.ToUpperInvariant()

if (($Msg -and $File) -or (-not $Msg -and -not $File)) {
    throw "Provide exactly one of -Msg or -File."
}
$body = $File ? (Get-Content $File -Raw).TrimEnd() : $Msg

# Routing guard (COORDINATION §4): must-be-seen types never go to BROADCAST.
$mustBeSeen = @("CONTRACT-CHANGE","QUESTION","BLOCKED","ACK","ANSWER","BOOTSTRAP","HANDOFF","RESPAWN")
if (-not $To -and $Type -in $mustBeSeen) {
    throw "$Type is a must-be-seen type — it goes to an INBOX. Re-run with -To <recipient> (HANDOFF/RESPAWN: your OWN inbox)."
}

$now = (Get-Date).ToUniversalTime()
$stamp = $now.ToString("yyyy-MM-ddTHH:mm") + "Z"       # heading form
$fnameStamp = $now.ToString("yyyy-MM-ddTHHmm") + "Z"   # filename form (no colon on Windows)

if ($To) {
    $inbox = Join-Path $bus "INBOX\$To"
    if (-not (Test-Path $inbox)) {
        $known = (Get-ChildItem (Join-Path $bus "INBOX") -Directory | ForEach-Object Name) -join ", "
        throw "No inbox for '$To'. Known recipients: $known"
    }
    $target = Join-Path $inbox "$fnameStamp-$Agent-$Type.md"
    $lines = @("# $stamp · $Agent · $Type", "")
    if ($Re) { $lines += "**Re:** $Re" }
    $lines += $body
    Set-Content -Path $target -Value (($lines -join "`n") + "`n")
    $dest = "INBOX/$To"
} else {
    $target = Join-Path $bus "BROADCAST.md"
    if (-not (Test-Path $target)) { throw "No BROADCAST.md at $target" }
    $entry = @("", "### $stamp · $Agent · $Type")
    if ($Re) { $entry += "**Re:** $Re" }
    $entry += $body
    Add-Content -Path $target -Value ($entry -join "`n")
    $dest = "BROADCAST"
}

# Commit the bus — the delta check reads committed history (COORDINATION §5.10).
git -C $bus add -- $target
git -C $bus commit -q -m "${Agent}: $Type -> $dest"
if ($LASTEXITCODE -ne 0) {
    Write-Warning "post written to $target but the bus commit FAILED (not a git repo, or nothing staged?) — commit it yourself."
} else {
    $sha = git -C $bus rev-parse --short HEAD
    Write-Output "posted: $stamp · $Agent · $Type -> $dest"
    Write-Output "committed: $sha"
}
if (-not $To) {
    # Append-race rule: re-read the tail to confirm the append stuck.
    Write-Output "-- BROADCAST tail --"
    Get-Content $target -Tail 6 | Write-Output
}
