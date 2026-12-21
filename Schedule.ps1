# StudyNotes scheduling logic. Compatible with Windows PowerShell 5.1.
# Pure functions: no UI, network or persistent writes.
function Read-StudyDate {
    param([AllowNull()][string]$Value)
    if ([string]::IsNullOrWhiteSpace($Value)) { return $null }
    $parsed = [datetime]::MinValue
    if ([datetime]::TryParseExact($Value, 'yyyy-MM-dd',
        [Globalization.CultureInfo]::InvariantCulture,
        [Globalization.DateTimeStyles]::None, [ref]$parsed)) {
        return $parsed.Date
    }
    return $null
}

function Get-StudySchedule {
    param(
        [AllowNull()][string]$StartDate = '',
        [AllowNull()][string]$EndDate = '',
        [int]$Total = 0,
        [int]$Completed = 0,
        [datetime]$Today = [datetime]::Today
    )
    $todayDate = $Today.Date
    $totalCount = [math]::Max(0, $Total)
    $completedCount = [math]::Max(0, [math]::Min($totalCount, $Completed))
    $pending = $totalCount - $completedCount
    $start = Read-StudyDate $StartDate
    $end = Read-StudyDate $EndDate
    $state = 'NoDeadline'
    $status = 'Set a deadline in Settings'
    $targetText = "$pending pending"
    $available = 0
    $daily = $null
    $daysUntil = $null

    if (($StartDate -and $null -eq $start) -or
        ($EndDate -and $null -eq $end) -or
        ($null -ne $start -and $null -ne $end -and $start -gt $end)) {
        $state = 'InvalidDates'
        $status = 'Check the board dates in Settings'
    } elseif ($totalCount -gt 0 -and $pending -eq 0) {
        $state = 'Completed'
        $status = 'Schedule complete!'
        $targetText = 'All tasks checked off'
        $daily = 0
    } elseif ($null -ne $end -and $end -lt $todayDate) {
        $state = 'Overdue'
        $daysUntil = [int]($end - $todayDate).Days
        $late = -$daysUntil
        $unit = if ($late -eq 1) { 'day' } else { 'days' }
        $status = "$late $unit overdue"
        $targetText = "$pending pending | Revise deadline"
        if ($totalCount -eq 0) { $targetText = 'No tasks added' }
    } else {
        $effectiveStart = $todayDate
        if ($null -ne $start -and $start -gt $todayDate) {
            $effectiveStart = $start
            $state = 'Upcoming'
            $untilStart = [int]($start - $todayDate).Days
            $unit = if ($untilStart -eq 1) { 'day' } else { 'days' }
            $status = "Starts in $untilStart $unit"
        } elseif ($null -ne $end) {
            $state = 'Active'
        } elseif ($null -ne $start) {
            $status = 'In progress | Set a deadline'
        }

        if ($null -ne $end) {
            $daysUntil = [int]($end - $todayDate).Days
            $available = [int]($end - $effectiveStart).Days + 1
            if ($state -ne 'Upcoming') {
                if ($daysUntil -eq 0) {
                    $state = 'DueToday'
                    $status = 'Due today'
                } else {
                    $unit = if ($available -eq 1) { 'day' } else { 'days' }
                    $status = "$available $unit left (incl. today)"
                }
            }
            if ($totalCount -gt 0 -and $available -gt 0) {
                $daily = [int][math]::Ceiling($pending / [double]$available)
                $unit = if ($daily -eq 1) { 'task' } else { 'tasks' }
                $targetText = "$pending pending | $daily $unit/day"
                if ($state -eq 'Upcoming') { $targetText += ' from start' }
            }
        }
        if ($totalCount -eq 0) { $targetText = 'Add tasks to get a daily target' }
        elseif ($null -eq $end) { $targetText = "$pending pending | No daily target" }
    }
    [pscustomobject]@{
        State = $state
        Status = $status
        TargetText = $targetText
        Pending = $pending
        AvailableDays = $available
        DaysUntilDeadline = $daysUntil
        DailyTarget = $daily
    }
}
