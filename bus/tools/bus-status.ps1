# bus-status.ps1 — one-shot board digest (bus-template v1.6).
# Replaces the per-cycle multi-file re-read: prints pending INBOX items,
# BROADCAST entries since the agent's last_seen_broadcast cursor (or the tail),
# TASKS rows not done, and STATUS staleness — deterministic, zero model tokens.
#
# Usage (from anywhere; the script locates the bus as its parent folder):
#   pwsh <bus>/tools/bus-status.ps1                 # whole board (orchestrator/Ryan view)
#   pwsh <bus>/tools/bus-status.ps1 -Agent ui-core  # scoped to one agent (+ its cursor)
#   pwsh <bus>/tools/bus-status.ps1 -Tail 30        # more broadcast history when no cursor
#
# NOTE: the script never writes anything. Advancing last_seen_broadcast in
# your STATUS file after you process entries is YOUR job (COORDINATION §5.1).

param(
    [string]$Agent = "",
    [int]$Tail = 15,
    [int]$StaleMinutes = 30
)

$ErrorActionPreference = "Stop"
$bus = Split-Path -Parent $PSScriptRoot
$nowUtc = (Get-Date).ToUniversalTime()

function Section($title) { Write-Output ""; Write-Output "== $title =="; }

# ── 1. INBOX — pending must-see items ────────────────────────────────────
Section "INBOX (pending items = your open musts)"
$inboxRoot = Join-Path $bus "INBOX"
if (Test-Path $inboxRoot) {
    $dirs = Get-ChildItem $inboxRoot -Directory
    if ($Agent) { $dirs = $dirs | Where-Object { $_.Name -eq $Agent } }
    $any = $false
    foreach ($d in $dirs) {
        $files = Get-ChildItem $d.FullName -File | Where-Object { $_.Name -ne ".keep" }
        if ($files) {
            $any = $true
            Write-Output "$($d.Name): $($files.Count) pending"
            $files | ForEach-Object { Write-Output "  - $($_.Name)" }
        }
    }
    if (-not $any) { Write-Output ($Agent ? "inbox empty" : "all inboxes empty") }
} else { Write-Output "no INBOX/ directory" }

# ── 2. BROADCAST — entries since cursor (or tail) ────────────────────────
Section "BROADCAST"
$broadcast = Join-Path $bus "BROADCAST.md"
if (Test-Path $broadcast) {
    $lines = Get-Content $broadcast

    # entry = heading '### <UTC-ts> · <from> · <TYPE>' + body until next heading
    $entries = @(); $current = $null
    foreach ($line in $lines) {
        if ($line -match '^###\s+(\S+)') {
            if ($current) { $entries += ,$current }
            $current = [pscustomobject]@{ Ts = $Matches[1]; Text = @($line) }
        } elseif ($current) { $current.Text += $line }
    }
    if ($current) { $entries += ,$current }

    $cursor = $null
    if ($Agent) {
        $statusFile = Join-Path $bus "STATUS\$Agent.md"
        if (Test-Path $statusFile) {
            $m = (Get-Content $statusFile) | Where-Object { $_ -match '^last_seen_broadcast:\s*(\S+)' } | Select-Object -First 1
            if ($m -and $Matches[1] -notin @("—", "-", "")) { $cursor = $Matches[1] }
        }
    }

    if ($cursor) {
        # ISO-UTC timestamps compare lexically
        $new = @($entries | Where-Object { $_.Ts -gt $cursor })
        Write-Output "$($new.Count) new entrie(s) since cursor $cursor  ($($entries.Count) total on file)"
        $new | ForEach-Object { $_.Text | Write-Output; Write-Output "" }
        if ($new.Count -gt 0) {
            Write-Output ">> after processing, set last_seen_broadcast: $($new[-1].Ts) in STATUS/$Agent.md"
        }
    } else {
        $show = @($entries | Select-Object -Last $Tail)
        $label = $Agent ? "no cursor set for '$Agent' — " : ""
        Write-Output "${label}showing last $($show.Count) of $($entries.Count) entries"
        $show | ForEach-Object { $_.Text | Write-Output; Write-Output "" }
    }
} else { Write-Output "no BROADCAST.md" }

# ── 3. TASKS — rows not done ─────────────────────────────────────────────
Section "TASKS (rows not done)"
$tasks = Join-Path $bus "TASKS.md"
if (Test-Path $tasks) {
    $open = @()
    foreach ($line in (Get-Content $tasks)) {
        if ($line -notmatch '^\|') { continue }
        $cells = $line.Trim('|') -split '\|' | ForEach-Object { $_.Trim() }
        if ($cells.Count -lt 5) { continue }
        if ($cells[0] -in @("ID", "Task", "Milestone") -or $cells[0] -match '^-+$') { continue }
        $status = $cells[4]
        if ($status -and $status -notmatch '^done') { $open += $line.Trim() }
    }
    if ($open) { $open | Write-Output } else { Write-Output "no open rows (or table uses a different shape — read TASKS.md)" }
} else { Write-Output "no TASKS.md" }

# ── 4. STATUS — board + staleness ────────────────────────────────────────
Section "STATUS (stale > $StaleMinutes min flagged; stale = maybe offline, git commits are the real heartbeat)"
$statusRoot = Join-Path $bus "STATUS"
if (Test-Path $statusRoot) {
    foreach ($f in (Get-ChildItem $statusRoot -File -Filter *.md)) {
        $content = Get-Content $f.FullName
        $state = ($content | Where-Object { $_ -match '^state:\s*(\S+)' } | Select-Object -First 1) ? $Matches[1] : "?"
        $upd = ($content | Where-Object { $_ -match '^last_updated:\s*(\S+)' } | Select-Object -First 1) ? $Matches[1] : $null
        $flag = ""
        if ($upd) {
            try {
                $t = [datetime]::Parse($upd, $null, [System.Globalization.DateTimeStyles]::AdjustToUniversal)
                $age = [int]($nowUtc - $t).TotalMinutes
                if ($age -gt $StaleMinutes) { $flag = "  << STALE (${age}m)" }
                Write-Output "$($f.BaseName): $state · updated $upd$flag"
            } catch { Write-Output "$($f.BaseName): $state · last_updated unparseable: $upd" }
        } else { Write-Output "$($f.BaseName): $state · no last_updated" }
    }
} else { Write-Output "no STATUS/ directory" }

# ── 5. RUNBOOK pointer ───────────────────────────────────────────────────
$runbook = Join-Path $bus "RUNBOOK.md"
if (Test-Path $runbook) {
    $upd = (Get-Content $runbook) | Where-Object { $_ -match '^updated:\s*(.+)$' } | Select-Object -First 1
    Section "RUNBOOK"
    Write-Output "RUNBOOK.md present$(if ($upd) { " — $($Matches[1].Trim())" }) (fresh orchestrator sessions start here)"
}
