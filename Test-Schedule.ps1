# Run with Windows PowerShell or PowerShell 7 from the extracted package.
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Schedule.ps1')
$today = [datetime]::new(2027,1,5,18,30,0)
$cases = @(
    @{Name='Active: three days inclusive';Start='2027-01-01';End='2027-01-07';Total=13;Done=1;State='Active';Days=3;Target=4;Pending=12},
    @{Name='Round up';Start='';End='2027-01-07';Total=10;Done=2;State='Active';Days=3;Target=3;Pending=8},
    @{Name='Due today';Start='';End='2027-01-05';Total=13;Done=1;State='DueToday';Days=1;Target=12;Pending=12},
    @{Name='Upcoming';Start='2027-01-08';End='2027-01-10';Total=7;Done=0;State='Upcoming';Days=3;Target=3;Pending=7},
    @{Name='One-day future schedule';Start='2027-01-08';End='2027-01-08';Total=4;Done=1;State='Upcoming';Days=1;Target=3;Pending=3},
    @{Name='Overdue';Start='';End='2027-01-04';Total=5;Done=2;State='Overdue';Days=0;Target=$null;Pending=3},
    @{Name='Completed after deadline';Start='';End='2027-01-02';Total=5;Done=5;State='Completed';Days=0;Target=0;Pending=0},
    @{Name='No deadline';Start='2027-01-01';End='';Total=5;Done=2;State='NoDeadline';Days=0;Target=$null;Pending=3},
    @{Name='Empty board';Start='';End='2027-01-07';Total=0;Done=0;State='Active';Days=3;Target=$null;Pending=0},
    @{Name='Both dates empty';Start='';End='';Total=0;Done=0;State='NoDeadline';Days=0;Target=$null;Pending=0},
    @{Name='Invalid order';Start='2027-01-10';End='2027-01-08';Total=5;Done=0;State='InvalidDates';Days=0;Target=$null;Pending=5},
    @{Name='Invalid date format';Start='';End='not a date';Total=5;Done=0;State='InvalidDates';Days=0;Target=$null;Pending=5}
)
foreach ($case in $cases) {
    $actual = Get-StudySchedule -StartDate $case.Start -EndDate $case.End -Total $case.Total -Completed $case.Done -Today $today
    if ($actual.State -ne $case.State -or $actual.AvailableDays -ne $case.Days -or $actual.Pending -ne $case.Pending -or $actual.DailyTarget -ne $case.Target) {
        throw ("FAIL: {0}: {1}" -f $case.Name, ($actual | ConvertTo-Json -Compress))
    }
    Write-Host "PASS: $($case.Name)" -ForegroundColor Green
}
Write-Host "All $($cases.Count) schedule checks passed."
