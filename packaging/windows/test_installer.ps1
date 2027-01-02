# Install everything from a folder with the files of a release, update it, and remove it.  For GitHub's computers, not yours:
# it changes the Python, R, Julia and PostgreSQL on the computer.
#
#   powershell -File packaging\windows\test_installer.ps1 FOLDER
param([string]$Files)
$ErrorActionPreference = 'Stop'
$env:ULTIMATE_DATETIME_FILES = (Resolve-Path $Files).Path
$target = Join-Path $env:LOCALAPPDATA 'Programs\Ultimate Datetime'
$menu = Join-Path ([Environment]::GetFolderPath('Programs')) 'Ultimate Datetime'
function Test-Fact([bool]$Fact, [string]$Name) { if (-not $Fact) { throw "Not true: $Name" }; Write-Host "ok: $Name" }
function Invoke-Installer([string[]]$Answers) {
    Write-Host "=== Answers: $($Answers -join ',')"
    $ErrorActionPreference = 'Continue'
    $output = $Answers | & cmd.exe /d /c (Join-Path $PSScriptRoot 'Install-Ultimate-Datetime.bat') 2>&1 | ForEach-Object { Write-Host $_; [string]$_ }
    return [pscustomobject]@{ Code = $LASTEXITCODE; Text = $output -join "`n" }
}
# Remove R, and hide Python and Julia, which did not come from an installer here.  So it must install all three.  PostgreSQL stays.
foreach ($kind in 'Machine', 'User', 'Process') {
    $path = ([Environment]::GetEnvironmentVariable('Path', $kind) -split ';' | Where-Object { $_ -and $_ -notmatch 'julia' }) -join ';'
    [Environment]::SetEnvironmentVariable('Path', $path, $kind)
}
# It can also be in the folder of another program, such as Chocolatey
Get-Command julia.exe -All -ErrorAction SilentlyContinue | ForEach-Object { Write-Host "Hiding $($_.Source)"; Rename-Item -LiteralPath $_.Source 'hidden julia.exe' }
Test-Fact (-not (Get-Command julia.exe -ErrorAction SilentlyContinue)) 'Julia is hidden'
& winget.exe uninstall --id RProject.R -e --all-versions --silent --accept-source-agreements --disable-interactivity | Out-Host
foreach ($hive in 'HKCU:', 'HKLM:') { foreach ($name in 'Python\PythonCore', 'R-core\R') { if (Test-Path "$hive\SOFTWARE\$name") { Remove-Item "$hive\SOFTWARE\$name" -Recurse -Force } } }
# The demonstrations, a shortcut on the desktop, Python, R, Julia, the libraries, PostgreSQL, and start.  Then do not open them.
# These computers have the compilers.
$everything = 'y', 'y', 'y', 'y', 'y', 'y', 'y', 'y', 'n', ''
$first = Invoke-Installer $everything
Test-Fact ($first.Code -eq 0) 'everything was installed'
foreach ($part in 'Manual', 'Libraries', 'Demonstrations', 'Python', 'R', 'Julia', 'PostgreSQL') { Test-Fact ($first.Text -match "OK +${part}:") "$part works" }
foreach ($file in 'Demonstrations\launcher.bat', 'Demonstrations\demos\wpf\UltimateDatetimeDemo.exe', 'Libraries\x64\Release\LocalDatetimeDLL.dll', 'Manual\Ultimate Datetime.pdf') { Test-Fact (Test-Path (Join-Path $target $file)) $file }
Test-Fact (@(Get-ChildItem $menu).Count -eq 4) 'four shortcuts'
$entry = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Ultimate Datetime'
Test-Fact ((Get-ItemProperty $entry).UninstallString -match '-Remove$') 'it is in the list of apps'
$record = Join-Path $target 'installed programs.txt'
$programs = @(if (Test-Path $record) { Get-Content $record })
Write-Host "Programs that it installed: $($programs -join ', ')"
Test-Fact ($programs.Count -eq 3 -and "$programs" -match 'Python' -and "$programs" -match 'RProject' -and "$programs" -match 'Julialang') 'it installed Python, R and Julia, and wrote that down'
Test-Fact ([Environment]::GetEnvironmentVariable('Path', 'User') -match 'Julia') 'other programs can find Julia'
$desktop = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Ultimate Datetime.lnk'
Test-Fact (Test-Path $desktop) 'the shortcut on the desktop'
Test-Fact (@(Get-ChildItem $menu | Where-Object { $_.Name -notmatch 'Ultimate Datetime' }).Count -eq 0) 'each shortcut can be found by the name of the program'
# The demonstrations leave these when they run
[void](New-Item -ItemType Directory (Join-Path $target 'Demonstrations\demos\__pycache__'))
Set-Content (Join-Path $target 'Demonstrations\demos\__pycache__\launcher.pyc') 'x'
$server = Get-ChildItem 'HKLM:\SOFTWARE\PostgreSQL\Installations' | Select-Object -First 1
Test-Fact (Test-Path (Join-Path $server.GetValue('Base Directory') 'lib\ultimate_datetime.dll')) 'the extension is in PostgreSQL'

# Update the libraries only.  A file of the user stays, and an old file of ours goes.
Set-Content (Join-Path $target 'Libraries\mine.txt') 'mine'
Set-Content (Join-Path $target 'Libraries\old.txt') 'old'
Add-Content (Join-Path $target 'installed files.txt') 'Libraries\old.txt'
$second = Invoke-Installer ('n', 'n', 'n', 'n', 'n', 'y', 'n', 'y', '')
Test-Fact ($second.Code -eq 0 -and $second.Text -match 'OK +Libraries:') 'the libraries were updated'
Test-Fact ((Test-Path (Join-Path $target 'Libraries\mine.txt')) -and -not (Test-Path (Join-Path $target 'Libraries\old.txt'))) 'only old files of ours were deleted'
Test-Fact (Test-Path (Join-Path $target 'Demonstrations\launcher.bat')) 'the demonstrations are still there'

# A damaged file is not used
$damaged = Join-Path $env:TEMP 'damaged'
Copy-Item $env:ULTIMATE_DATETIME_FILES $damaged -Recurse
Add-Content (Get-ChildItem $damaged -Filter '*-libraries-Windows-x64.zip').FullName 'x'
$good = $env:ULTIMATE_DATETIME_FILES
$env:ULTIMATE_DATETIME_FILES = $damaged
$third = Invoke-Installer ('n', 'n', 'n', 'n', 'n', 'y', 'n', 'y', '')
Test-Fact ($third.Code -eq 1 -and $third.Text -match 'damaged') 'a damaged file is refused'
Test-Fact ((Test-Path (Join-Path $target 'Libraries\x64\Release\LocalDatetimeDLL.dll'))) 'the earlier libraries are still there'
$env:ULTIMATE_DATETIME_FILES = $good

# Uninstall, as Windows does from its list of apps.  The first time, do not go on.
function Invoke-Uninstaller([string[]]$Answers) {
    $ErrorActionPreference = 'Continue'
    $file = Join-Path $env:TEMP 'uninstall.bat'
    Set-Content $file ('@' + (Get-ItemProperty $entry).UninstallString)
    $output = $Answers | & cmd.exe /d /c $file 2>&1 | ForEach-Object { Write-Host $_; [string]$_ }
    return [pscustomobject]@{ Code = $LASTEXITCODE; Text = $output -join "`n" }
}
$none = Invoke-Uninstaller ('n', '')
Test-Fact ($none.Text -match 'Nothing was changed' -and (Test-Path (Join-Path $target 'Demonstrations\launcher.bat'))) 'nothing is removed without a yes'
# Remove the programs that it installed, but no others
$fourth = Invoke-Uninstaller (@('y') * (1 + $programs.Count) + '')
Test-Fact ($fourth.Code -eq 0 -and $fourth.Text -match 'was removed') 'it was removed'
foreach ($program in $programs) { Test-Fact ($fourth.Text -match [regex]::Escape("Removing $($program.Split('|')[0])")) "$program was removed" }
Test-Fact (-not (Test-Path $entry)) 'it is not in the list of apps'
Test-Fact ($fourth.Text -notmatch 'could not be removed') 'nothing was left behind'
Test-Fact (-not (Test-Path $menu) -and -not (Test-Path $desktop)) 'the shortcuts are gone'
Test-Fact ([Environment]::GetEnvironmentVariable('Path', 'User') -notmatch 'Julia') 'Julia is not in the path'
Test-Fact ((@(Get-ChildItem $target -Recurse -File).Name -join ',') -eq 'mine.txt') 'only the file of the user is left'
Write-Host 'The installer works'
