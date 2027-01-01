# Install Ultimate Datetime on Windows, and the programs that it can be used from.
#
# Double-click Install-Ultimate-Datetime.bat, which runs this.  It asks what to install, shows the list, and then asks again
# before it changes anything.  Run it again to update or remove Ultimate Datetime.  "Uninstall" in the Start menu, and Windows'
# own list of apps, run a copy of this with -Remove.
#
# It works with Windows PowerShell 5.1, which is part of Windows.  Keep this file in ASCII, as 5.1 misreads anything else.
# To test a release before it is published, set ULTIMATE_DATETIME_FILES to a folder with its files.

param([switch]$Remove)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue' # Downloads are many times slower with it
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

$Releases = 'https://github.com/JayDweck/Ultimate-Datetime/releases'
$Target = Join-Path $env:LOCALAPPDATA 'Programs\Ultimate Datetime'
$List = Join-Path $Target 'installed files.txt'
$ProgramList = Join-Path $Target 'installed programs.txt' # The other programs that this installed
$ThisScript = $PSCommandPath
$AppEntry = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Ultimate Datetime'
$ShortcutNames = 'Demonstrations', 'Demonstration in C#', 'Manual', 'Uninstall'
$Shortcuts = Join-Path ([Environment]::GetFolderPath('Programs')) 'Ultimate Datetime'
$Work = Join-Path ([IO.Path]::GetTempPath()) ('Ultimate Datetime ' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
$Results = New-Object System.Collections.ArrayList
$Sums = @{}

function Read-YesNo([string]$Question, [bool]$Default = $true) {
    while ($true) {
        $answer = Read-Host ($Question + $(if ($Default) { ' [Y/n]' } else { ' [y/N]' }))
        if ($null -eq $answer) { throw 'There was no answer' }
        switch -Regex ($answer.Trim()) { '^$' { return $Default } '^(y|yes)$' { return $true } '^(n|no)$' { return $false } }
        Write-Host 'Please type y or n.'
    }
}

function Write-Step([string]$Text) { Write-Host ''; Write-Host $Text -ForegroundColor Cyan }

function Invoke-Program([string]$Program, [string[]]$Arguments) {
    # Run a program and show what it says.  PowerShell 5.1 would treat anything on the error output as a failure.
    $ErrorActionPreference = 'Continue'
    & $Program @Arguments 2>&1 | ForEach-Object { Write-Host ('  ' + $_) }
    return $LASTEXITCODE
}

function Get-Output([string]$Program, [string[]]$Arguments) {
    $ErrorActionPreference = 'Continue'
    try { return (& $Program @Arguments 2>$null | Out-String).Trim() } catch { return '' }
}

function Update-Path {
    # Find programs that were installed after this window opened
    $env:Path = (@([Environment]::GetEnvironmentVariable('Path', 'Machine'), [Environment]::GetEnvironmentVariable('Path', 'User'), $env:Path) |
        Where-Object { $_ }) -join ';'
}

# ---- What is on the computer

function Get-Pythons {
    # Every 64-bit Python 3
    foreach ($key in Get-ChildItem 'HKCU:\SOFTWARE\Python\PythonCore', 'HKLM:\SOFTWARE\Python\PythonCore' -ErrorAction SilentlyContinue) {
        $name = $key.PSChildName
        if ($name -notmatch '^3\.\d+$' -or $key.GetValue('SysArchitecture') -ne '64bit') { continue }
        $install = Get-Item ($key.PSPath + '\InstallPath') -ErrorAction SilentlyContinue
        if (-not $install) { continue }
        $program = $install.GetValue('ExecutablePath')
        if (-not $program -and $install.GetValue('')) { $program = Join-Path $install.GetValue('') 'python.exe' }
        if ($program -and (Test-Path -LiteralPath $program)) { [pscustomobject]@{ Version = [version]$name; Program = $program; Wheel = '' } }
    }
}

function Find-Python {
    # The newest Python that the release has a package for
    $found = foreach ($python in Get-Pythons) {
        $python.Wheel = Get-FileName ('^ultimate_datetime-.*-cp' + "$($python.Version)".Replace('.', '') + '-win_amd64\.whl$')
        if ($python.Wheel) { $python }
    }
    return $found | Sort-Object Version -Descending | Select-Object -First 1
}

function Find-R {
    # The newest R
    $found = foreach ($key in Get-ChildItem 'HKLM:\SOFTWARE\R-core\R', 'HKCU:\SOFTWARE\R-core\R' -ErrorAction SilentlyContinue) {
        $folder = $key.GetValue('InstallPath')
        if ($key.PSChildName -match '^(\d+\.\d+\.\d+)' -and $folder -and (Test-Path -LiteralPath (Join-Path $folder 'bin\Rscript.exe'))) {
            [pscustomobject]@{ Version = [version]$Matches[1]; Program = Join-Path $folder 'bin\Rscript.exe' }
        }
    }
    return $found | Sort-Object Version -Descending | Select-Object -First 1
}

function Find-Julia {
    $programs = @(Get-Command julia.exe -ErrorAction SilentlyContinue | ForEach-Object { $_.Source }) +
        @(Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Programs\Julia*\bin\julia.exe') -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName })
    $found = foreach ($program in $programs) {
        if ((Get-Output $program @('--version')) -match '(\d+\.\d+\.\d+)' -and [version]$Matches[1] -ge [version]'1.10') {
            [pscustomobject]@{ Version = [version]$Matches[1]; Program = $program }
        }
    }
    return $found | Sort-Object Version -Descending | Select-Object -First 1
}

function Find-Postgres {
    # Every PostgreSQL that the release has an extension for: those that were installed, and those that are running
    $candidates = @(Get-ChildItem 'HKLM:\SOFTWARE\PostgreSQL\Installations' -ErrorAction SilentlyContinue | ForEach-Object { [pscustomobject]@{ Folder = [string]$_.GetValue('Base Directory'); Service = $_.PSChildName } }) +
        @(Get-Process postgres -ErrorAction SilentlyContinue | Where-Object { $_.Path } | ForEach-Object { [pscustomobject]@{ Folder = Split-Path (Split-Path $_.Path); Service = '' } })
    $seen = @()
    foreach ($candidate in $candidates) {
        $folder = $candidate.Folder.TrimEnd('\')
        if (-not $folder -or $seen -contains $folder -or -not (Test-Path -LiteralPath (Join-Path $folder 'bin\postgres.exe'))) { continue }
        $seen += $folder
        if ((Get-Output (Join-Path $folder 'bin\postgres.exe') @('--version')) -match ' (16|17|18)\.') {
            [pscustomobject]@{ Version = $Matches[1]; Folder = $folder; Service = $candidate.Service }
        }
    }
}

function Test-CCompiler {
    $finder = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
    return (Test-Path -LiteralPath $finder) -and
        [bool](Get-Output $finder @('-latest', '-products', '*', '-requires', 'Microsoft.VisualStudio.Component.VC.Tools.x86.x64', '-property', 'installationPath'))
}

function Test-DotNet {
    return [bool](Get-Command dotnet.exe -ErrorAction SilentlyContinue) -and [bool](Get-Output 'dotnet.exe' @('--list-sdks'))
}

# ---- Getting files

function Get-FileName([string]$Pattern) { return $Sums.Keys | Where-Object { $_ -match $Pattern } | Select-Object -First 1 }

function Get-ReleaseFile([string]$Name) {
    # Download a file of the release, and check that it is the one that GitHub built
    if (-not $Name) { throw 'The release does not have this file' }
    $path = Join-Path $Work $Name
    if (-not (Test-Path -LiteralPath $path)) {
        Write-Host "  Getting $Name"
        if ($env:ULTIMATE_DATETIME_FILES) { Copy-Item -LiteralPath (Join-Path $env:ULTIMATE_DATETIME_FILES $Name) $path }
        else { Invoke-WebRequest "$Releases/download/v$Version/$Name" -OutFile $path -UseBasicParsing }
    }
    if ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $Sums[$Name]) {
        Remove-Item -LiteralPath $path
        throw "$Name was damaged on the way, so it was not used.  Please try again."
    }
    return $path
}

function Install-Files([string]$Name, [string]$Folder) {
    # Extract a zip file without its first folder, and add what it has to the list
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $root = [IO.Path]::GetFullPath((Join-Path $Target $Folder))
    $archive = [IO.Compression.ZipFile]::OpenRead((Get-ReleaseFile $Name))
    try {
        foreach ($entry in $archive.Entries) {
            $inside = $entry.FullName.Substring($entry.FullName.IndexOf('/') + 1)
            if (-not $inside -or $inside.EndsWith('/')) { continue }
            $path = [IO.Path]::GetFullPath((Join-Path $root $inside))
            if (-not $path.StartsWith($root + '\')) { throw "$Name has a file outside its folder" }
            [void](New-Item -ItemType Directory -Force (Split-Path $path))
            [IO.File]::AppendAllText($List, $path.Substring($Target.Length + 1) + "`r`n")
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $path, $true)
        }
    }
    finally { $archive.Dispose() }
    return $root
}

function Remove-Files([string]$Folder) {
    # Delete only the files that this installed, and then the folders that are empty.  Without a folder, delete everything.
    if (-not (Test-Path -LiteralPath $List)) { return }
    $names = @([IO.File]::ReadAllLines($List) | Where-Object { $_ } | Select-Object -Unique)
    $remove = @($names | Where-Object { -not $Folder -or $_.StartsWith($Folder + '\') })
    foreach ($name in $remove) {
        $path = [IO.Path]::GetFullPath((Join-Path $Target $name))
        if ($path.StartsWith($Target + '\') -and (Test-Path -LiteralPath $path -PathType Leaf)) { Remove-Item -LiteralPath $path -Force }
    }
    # Python makes these when the demonstrations run
    $root = if ($Folder) { Join-Path $Target $Folder } else { $Target }
    Get-ChildItem -LiteralPath $root -Recurse -Directory -Filter '__pycache__' -ErrorAction SilentlyContinue | ForEach-Object { Remove-Item -LiteralPath $_.FullName -Recurse -Force }
    $parents = $remove | ForEach-Object { $part = Split-Path $_; while ($part) { $part; $part = Split-Path $part } } | Select-Object -Unique | Sort-Object Length -Descending
    foreach ($part in $parents) {
        $path = Join-Path $Target $part
        if ((Test-Path -LiteralPath $path) -and -not (Get-ChildItem -LiteralPath $path -Force | Select-Object -First 1)) { Remove-Item -LiteralPath $path }
    }
    $keep = @($names | Where-Object { $remove -notcontains $_ })
    if ($keep.Count) { [IO.File]::WriteAllLines($List, [string[]]$keep) } else { Remove-Item -LiteralPath $List }
}

function New-Shortcut([string]$Name, [string]$Path, [string]$Arguments = '') {
    [void](New-Item -ItemType Directory -Force $Shortcuts)
    $shortcut = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path $Shortcuts "$Name.lnk"))
    $shortcut.TargetPath = $Path
    $shortcut.Arguments = $Arguments
    $shortcut.WorkingDirectory = $(if ($Arguments) { $env:USERPROFILE } else { Split-Path $Path }) # Not a folder that it deletes
    $shortcut.Save()
}

function Install-Program([string]$Name, [string]$Id, [string]$Page, [string[]]$More = @('--silent')) {
    # Install another program with winget, which gets it from the people who make it
    Write-Step "Installing $Name"
    if (-not (Get-Command winget.exe -ErrorAction SilentlyContinue)) { throw "This computer does not have winget.  Install $Name from $Page, then run this again." }
    $code = Invoke-Program 'winget.exe' (@('install', '--id', $Id, '-e', '--source', 'winget', '--accept-source-agreements', '--accept-package-agreements') + $More)
    Update-Path
    if ($code -ne 0) { Write-Host "  winget ended with code $code"; return }
    # Remember it, to ask about it when Ultimate Datetime is removed
    if (-not (Test-Path -LiteralPath $ProgramList)) { [IO.File]::AppendAllText($List, (Split-Path $ProgramList -Leaf) + "`r`n") }
    [IO.File]::AppendAllText($ProgramList, "$Name|$Id`r`n")
}

# ---- Each part

function Install-Python {
    $python = Find-Python
    if (-not $python) {
        Install-Program 'Python 3.13' 'Python.Python.3.13' 'https://www.python.org' @('--silent', '--scope', 'user')
        $python = Find-Python
        if (-not $python) { throw 'Python was not installed' }
    }
    Write-Step "Adding Ultimate Datetime to Python $($python.Version)"
    $wheel = Get-ReleaseFile $python.Wheel
    if ((Invoke-Program $python.Program @('-m', 'pip', 'install', '--disable-pip-version-check', '--force-reinstall', '--no-deps', $wheel)) -ne 0) { throw 'pip could not install the package' }
    $numpy = (Invoke-Program $python.Program @('-m', 'pip', 'install', '--disable-pip-version-check', 'numpy')) -eq 0
    $test = Join-Path $Work 'test.py'
    Set-Content -LiteralPath $test -Encoding Ascii -Value 'import ultimate_datetime as u', 'assert str(u.UTCDatetime(2019, 7, 23, precision=u.Precision.DAY)) == "23-Jul-2019 UTC"', 'print("works", u.__version__)'
    if ((Get-Output $python.Program @($test)) -ne "works $Version") { throw 'The test of the package failed' }
    return "Python $($python.Version)" + $(if (-not $numpy) { ', but NumPy could not be installed' })
}

function Get-RVersionOfPackage([string]$Path) {
    # A package for Windows only works with the version of R that built it, such as 4.6
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = [IO.Compression.ZipFile]::OpenRead($Path)
    try {
        $entry = $archive.Entries | Where-Object { $_.FullName -match '^[^/]+/DESCRIPTION$' } | Select-Object -First 1
        $reader = New-Object IO.StreamReader($entry.Open())
        $text = $reader.ReadToEnd()
        $reader.Dispose()
    }
    finally { $archive.Dispose() }
    if ($text -notmatch '(?m)^Built: R (\d+\.\d+)') { throw 'The R package does not say which version of R it is for' }
    return [version]$Matches[1]
}

function Install-R {
    $package = Get-ReleaseFile (Get-FileName '^ultimatedatetime_.*\.zip$')
    $needed = Get-RVersionOfPackage $package
    $r = Find-R
    if (-not $r -or $r.Version.Major -ne $needed.Major -or $r.Version.Minor -ne $needed.Minor) {
        if ($r -and $r.Version -gt $needed) { throw "The package is for R $needed, and this computer has R $($r.Version).  The manual says how to build it for another version." }
        Install-Program 'R' 'RProject.R' 'https://cran.r-project.org'
        $r = Find-R
        if (-not $r) { throw 'R was not installed' }
        if ($r.Version.Major -ne $needed.Major -or $r.Version.Minor -ne $needed.Minor) { throw "The package is for R $needed, and this computer has R $($r.Version)" }
    }
    Write-Step "Adding Ultimate Datetime to R $($r.Version)"
    $script = Join-Path $Work 'install.R'
    Set-Content -LiteralPath $script -Encoding Ascii -Value @'
file <- commandArgs(TRUE)[1]
library_folder <- strsplit(Sys.getenv("R_LIBS_USER"), ";")[[1]][1]
dir.create(library_folder, recursive = TRUE, showWarnings = FALSE)
install.packages(file, lib = library_folder, repos = NULL, type = "win.binary")
library(ultimatedatetime, lib.loc = library_folder)
cat("works", as.character(packageVersion("ultimatedatetime", lib.loc = library_folder)), "\n")
'@
    $output = Get-Output $r.Program @($script, $package)
    if ($output -notmatch ('works ' + [regex]::Escape($Version))) { throw 'R could not install the package.  If R is open, close it and run this again.' }
    return "R $($r.Version)"
}

function Install-Julia {
    $julia = Find-Julia
    if (-not $julia) {
        Install-Program 'Julia' 'Julialang.Julia' 'https://julialang.org'
        $julia = Find-Julia
        if (-not $julia) { throw 'Julia was not installed' }
    }
    Write-Step "Adding packages to Julia $($julia.Version)"
    $script = Join-Path $Work 'install.jl'
    Set-Content -LiteralPath $script -Encoding Ascii -Value 'using Pkg', 'Pkg.add(["Nullables", "UnicodePlots"])'
    if ((Invoke-Program $julia.Program @($script)) -ne 0) { throw 'Julia could not install its packages' }
    Write-Step 'Running the Julia tests, which take about a minute'
    $library = Join-Path $Target 'Libraries\Julia Integration\UltimateDT.jl'
    $output = Get-Output $julia.Program @($library)
    if ($LASTEXITCODE -ne 0 -or $output -notmatch 'Test Summary') { throw 'The Julia tests failed' }
    return "Julia $($julia.Version).  In Julia: include(raw`"$library`")"
}

function Install-Libraries {
    Write-Step 'Copying the libraries'
    $name = Get-FileName '-libraries-Windows-x64\.zip$'
    [void](Get-ReleaseFile $name) # Before the old files go
    Remove-Files 'Libraries'
    $folder = Install-Files $name 'Libraries'
    if (-not ('UltimateDatetimeSetup.Native' -as [type])) {
        Add-Type -Namespace UltimateDatetimeSetup -Name Native -MemberDefinition '[DllImport("kernel32", SetLastError = true, CharSet = CharSet.Unicode)] public static extern IntPtr LoadLibraryEx(string name, IntPtr file, uint flags); [DllImport("kernel32")] public static extern bool FreeLibrary(IntPtr library);'
    }
    # 8 finds the other DLL in the same folder
    $library = [UltimateDatetimeSetup.Native]::LoadLibraryEx((Join-Path $folder 'x64\Release\LocalDatetimeDLL.dll'), [IntPtr]::Zero, 8)
    if ($library -eq [IntPtr]::Zero) { throw 'Windows could not load the libraries' }
    [void][UltimateDatetimeSetup.Native]::FreeLibrary($library)
    return $folder
}

function Install-Demonstrations {
    Write-Step 'Copying the demonstrations'
    $name = Get-FileName '-demonstrations-Windows-x64\.zip$'
    [void](Get-ReleaseFile $name) # Before the old files go
    Remove-Files 'Demonstrations'
    $folder = Install-Files $name 'Demonstrations'
    New-Shortcut 'Demonstrations' (Join-Path $folder 'launcher.bat')
    New-Shortcut 'Demonstration in C#' (Join-Path $folder 'demos\wpf\UltimateDatetimeDemo.exe')
    return 'In the Start menu, under Ultimate Datetime'
}

function Install-Manual {
    Write-Step 'Copying the manual'
    $name = Get-FileName '-manual\.pdf$'
    $file = Get-ReleaseFile $name
    Remove-Files 'Manual'
    $path = Join-Path $Target 'Manual\Ultimate Datetime.pdf'
    [void](New-Item -ItemType Directory -Force (Split-Path $path))
    [IO.File]::AppendAllText($List, "Manual\Ultimate Datetime.pdf`r`n")
    Copy-Item -LiteralPath $file $path -Force
    New-Shortcut 'Manual' $path
    return 'In the Start menu, under Ultimate Datetime'
}

function Install-Postgres {
    $servers = @(Find-Postgres)
    if (-not $servers.Count) {
        Write-Host ''
        Write-Host 'The PostgreSQL installer will open.  It asks for a password for the database: choose one, and keep it.'
        Install-Program 'PostgreSQL 18' 'PostgreSQL.PostgreSQL.18' 'https://www.postgresql.org/download/windows' @('--interactive')
        $servers = @(Find-Postgres)
        if (-not $servers.Count) { throw 'PostgreSQL was not installed' }
    }
    Write-Step 'Adding the extension to PostgreSQL'
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $folder = Join-Path $Work 'postgres'
    [IO.Compression.ZipFile]::ExtractToDirectory((Get-ReleaseFile (Get-FileName '-PostgreSQL-Windows-x64\.zip$')), $folder)
    $installer = (Get-ChildItem $folder -Recurse -Filter install.bat | Select-Object -First 1).FullName
    # Windows does not replace a library in use, so a server that has an earlier version must stop for a moment
    $commands = @('@echo off', 'set FAILED=0')
    foreach ($server in $servers) {
        $service = if ($server.Service) { Get-Service $server.Service -ErrorAction SilentlyContinue }
        $restart = $service -and $service.Status -eq 'Running' -and (Test-Path -LiteralPath (Join-Path $server.Folder 'lib\ultimate_datetime.dll'))
        if ($restart) { $commands += "net stop `"$($server.Service)`"" }
        $commands += "call `"$installer`" `"$($server.Folder)`" || set FAILED=1"
        if ($restart) { $commands += "net start `"$($server.Service)`"" }
    }
    $commands += 'exit /b %FAILED%'
    $script = Join-Path $Work 'extension.bat'
    Set-Content -LiteralPath $script -Encoding Default -Value $commands
    $admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    $options = @{ FilePath = "$env:SystemRoot\System32\cmd.exe"; ArgumentList = "/d /c `"`"$script`"`""; Wait = $true; PassThru = $true }
    if ($admin) { $options.NoNewWindow = $true } else { $options.Verb = 'RunAs'; Write-Host '  Windows will ask for permission to change the PostgreSQL folder.' }
    $process = Start-Process @options
    if ($process.ExitCode -ne 0) { throw 'The extension could not be copied to PostgreSQL.  If a server that is not a Windows service has an earlier version, stop it first.' }
    return 'PostgreSQL ' + (($servers | ForEach-Object { $_.Version }) -join ', ') + '.  In each database, run: CREATE EXTENSION ultimate_datetime;'
}

function Invoke-Part([string]$Name, [string]$Function) {
    # One part that fails does not stop the others
    try { $note = & $Function | Select-Object -Last 1; [void]$Results.Add([pscustomobject]@{ Name = $Name; Works = $true; Note = $note }) }
    catch {
        Write-Host ('  ' + $_.Exception.Message) -ForegroundColor Yellow
        [void]$Results.Add([pscustomobject]@{ Name = $Name; Works = $false; Note = $_.Exception.Message })
    }
}

# ---- Removing it

function Uninstall-UltimateDatetime {
    # Ask everything first.  Only offer to remove programs that this installed, and not those that were here before.
    $chosen = @()
    $programs = @(if (Test-Path -LiteralPath $ProgramList) { [IO.File]::ReadAllLines($ProgramList) | Where-Object { $_ -match '\|' } | Select-Object -Unique })
    if ($programs.Count) {
        Write-Host ''
        Write-Host 'These programs were installed with Ultimate Datetime.  Something else could be using them by now.'
        foreach ($line in $programs) {
            $name, $id = $line.Split('|')
            if ($name -like 'PostgreSQL*') { Write-Host '  (Its databases stay in its data folder, but you need PostgreSQL to read them)' }
            if (Read-YesNo "Remove $name too?" $false) { $chosen += [pscustomobject]@{ Name = $name; Id = $id } }
        }
    }
    Write-Step 'Removing Ultimate Datetime'
    foreach ($python in Get-Pythons) {
        if (Get-Output $python.Program @('-m', 'pip', 'show', '--disable-pip-version-check', 'ultimate-datetime')) {
            [void](Invoke-Program $python.Program @('-m', 'pip', 'uninstall', '--disable-pip-version-check', '-y', 'ultimate-datetime'))
        }
    }
    $r = Find-R
    if ($r) {
        $script = Join-Path $Work 'remove.R'
        Set-Content -LiteralPath $script -Encoding Ascii -Value 'if (nzchar(system.file(package = "ultimatedatetime"))) remove.packages("ultimatedatetime", dirname(find.package("ultimatedatetime")))'
        [void](Invoke-Program $r.Program @($script))
    }
    Remove-Files ''
    foreach ($name in $ShortcutNames) {
        $path = Join-Path $Shortcuts "$name.lnk"
        if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path }
    }
    if (Test-Path -LiteralPath $AppEntry) { Remove-Item -LiteralPath $AppEntry }
    foreach ($folder in $Shortcuts, $Target) {
        if (-not (Test-Path -LiteralPath $folder)) { continue }
        if (Get-ChildItem -LiteralPath $folder -Force | Select-Object -First 1) { Write-Host "  Your own files are still in $folder" } else { Remove-Item -LiteralPath $folder }
    }
    foreach ($program in $chosen) {
        Write-Step "Removing $($program.Name)"
        $code = Invoke-Program 'winget.exe' @('uninstall', '--id', $program.Id, '-e', '--silent', '--accept-source-agreements')
        if ($code -ne 0) { $script:ExitCode = 1; Write-Host "  $($program.Name) could not be removed.  Use Settings, Apps, Installed apps." -ForegroundColor Yellow }
    }
    Write-Host ''
    Write-Host 'Ultimate Datetime was removed.'
    $kept = @($programs | ForEach-Object { $_.Split('|')[0] } | Where-Object { @($chosen | ForEach-Object { $_.Name }) -notcontains $_ })
    if ($kept.Count) { Write-Host "Still installed: $($kept -join ', ')." }
    if (@(Find-Postgres | Where-Object { Test-Path -LiteralPath (Join-Path $_.Folder 'lib\ultimate_datetime.dll') }).Count) {
        Write-Host 'The PostgreSQL extension is still there, as your databases could need it to read their data.'
    }
}

function Add-Uninstaller {
    # Keep a copy of this script, for the Start menu and for the list of apps in Settings
    $copy = Join-Path $Target 'Setup\Install-Ultimate-Datetime.ps1'
    if ($ThisScript -ne $copy) {
        [void](New-Item -ItemType Directory -Force (Split-Path $copy))
        [IO.File]::AppendAllText($List, "Setup\Install-Ultimate-Datetime.ps1`r`n")
        Copy-Item -LiteralPath $ThisScript $copy -Force
    }
    $powershell = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
    $arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$copy`" -Remove"
    New-Shortcut 'Uninstall' $powershell $arguments
    [void](New-Item -Path $AppEntry -Force)
    foreach ($value in @{ DisplayName = 'Ultimate Datetime'; DisplayVersion = $Version; Publisher = 'Jay Dweck'; InstallLocation = $Target; UninstallString = "`"$powershell`" $arguments"; URLInfoAbout = 'https://github.com/JayDweck/Ultimate-Datetime' }.GetEnumerator()) {
        [void](New-ItemProperty -Path $AppEntry -Name $value.Key -Value $value.Value -Force)
    }
    foreach ($name in 'NoModify', 'NoRepair') { [void](New-ItemProperty -Path $AppEntry -Name $name -Value 1 -PropertyType DWord -Force) }
}

# ---- The questions

function Get-Missing($Found, [string]$Name) { if ($Found) { return "$Name $($Found.Version) is on this computer" } else { return "$Name is not on this computer, so this will install it too" } }

function Install-UltimateDatetime {
    Write-Host 'What would you like to install?  Press Enter for the answer in capitals.'
    Write-Host ''
    $python = Find-Python; $r = Find-R; $julia = Find-Julia; $servers = @(Find-Postgres)
    $choices = New-Object System.Collections.ArrayList
    $wantDemos = Read-YesNo 'The demonstrations, which show dates and times in a window?'
    Write-Host "  ($(Get-Missing $python 'Python'))"
    $wantPython = Read-YesNo 'Ultimate Datetime for Python?' $(if ($python -or $wantDemos) { $true } else { $false })
    Write-Host "  ($(Get-Missing $r 'R'))"
    $wantR = Read-YesNo 'Ultimate Datetime for R?' ([bool]$r)
    Write-Host "  ($(Get-Missing $julia 'Julia'))"
    $wantJulia = Read-YesNo 'Ultimate Datetime for Julia?' ([bool]$julia)
    $wantLibraries = Read-YesNo 'The libraries for C, C++ and C#?' $false
    $wantCompiler = $wantDotNet = $false
    if ($wantLibraries) {
        if (-not (Test-CCompiler)) { $wantCompiler = Read-YesNo '  There is no C++ compiler.  Install Visual Studio Community, which is several gigabytes?' $false }
        if (-not (Test-DotNet)) { $wantDotNet = Read-YesNo '  There is no .NET SDK, which C# needs.  Install it?' $false }
    }
    $found = if ($servers.Count) { 'PostgreSQL ' + (($servers | ForEach-Object { $_.Version }) -join ', ') + ' is on this computer' } else { 'PostgreSQL 16, 17 or 18 was not found, so this will install version 18 too' }
    Write-Host "  ($found)"
    $wantPostgres = Read-YesNo 'The PostgreSQL extension, to keep these dates and times in a database?' ([bool]$servers.Count)
    $upgrading = @($servers | Where-Object { Test-Path -LiteralPath (Join-Path $_.Folder 'lib\ultimate_datetime.dll') }).Count

    if ($wantDemos) { [void]$choices.Add('The demonstrations') }
    if ($wantPython) { if (-not $python) { [void]$choices.Add('Python 3.13') }; [void]$choices.Add('Ultimate Datetime for Python, and NumPy') }
    if ($wantR) { if (-not $r) { [void]$choices.Add('R') }; [void]$choices.Add('Ultimate Datetime for R') }
    if ($wantJulia) { if (-not $julia) { [void]$choices.Add('Julia') }; [void]$choices.Add('Ultimate Datetime for Julia, and the packages Nullables and UnicodePlots') }
    if ($wantLibraries) { [void]$choices.Add('The libraries for C, C++ and C#') }
    if ($wantCompiler) { [void]$choices.Add('Visual Studio Community with C++') }
    if ($wantDotNet) { [void]$choices.Add('The .NET SDK') }
    if ($wantPostgres) { if (-not $servers.Count) { [void]$choices.Add('PostgreSQL 18') }; [void]$choices.Add('The PostgreSQL extension' + $(if ($upgrading) { '.  The server will stop for a few seconds' })) }
    if (-not $choices.Count) { Write-Host ''; Write-Host 'Nothing was chosen, so nothing was changed.'; return }

    Write-Host ''
    Write-Host 'This will install:'
    $choices | ForEach-Object { Write-Host "  - $_" }
    Write-Host '  - The manual'
    Write-Host "The files go in $Target"
    if (-not (Read-YesNo 'Start?')) { Write-Host 'Nothing was changed.'; return }

    [void](New-Item -ItemType Directory -Force $Target)
    Add-Uninstaller
    Invoke-Part 'Manual' 'Install-Manual'
    # Julia uses the same files
    if ($wantLibraries -or $wantJulia) { Invoke-Part 'Libraries' 'Install-Libraries' }
    if ($wantDemos) { Invoke-Part 'Demonstrations' 'Install-Demonstrations' }
    if ($wantPython) { Invoke-Part 'Python' 'Install-Python' }
    if ($wantR) { Invoke-Part 'R' 'Install-R' }
    if ($wantJulia) { Invoke-Part 'Julia' 'Install-Julia' }
    if ($wantDotNet) { Invoke-Part '.NET SDK' 'Install-DotNet' }
    if ($wantCompiler) { Invoke-Part 'Visual Studio' 'Install-Compiler' }
    if ($wantPostgres) { Invoke-Part 'PostgreSQL' 'Install-Postgres' }

    Write-Step 'The results'
    foreach ($result in $Results) {
        if ($result.Works) { Write-Host "  OK      $($result.Name): $($result.Note)" -ForegroundColor Green }
        else { Write-Host "  FAILED  $($result.Name): $($result.Note)" -ForegroundColor Yellow }
    }
    if ($wantDemos -and -not (Find-Python)) { Write-Host '  The demonstrations of every language in one window need Python.  The one in C# does not.' }
    if (@($Results | Where-Object { -not $_.Works }).Count) { $script:ExitCode = 1; Write-Host ''; Write-Host 'To try again, run this again.  It keeps what already works.' }
}

function Install-DotNet {
    Install-Program '.NET SDK' 'Microsoft.DotNet.SDK.10' 'https://dotnet.microsoft.com'
    if (-not (Test-DotNet)) { throw 'The .NET SDK was not installed' }
    return 'Installed'
}

function Install-Compiler {
    Install-Program 'Visual Studio Community' 'Microsoft.VisualStudio.2022.Community' 'https://visualstudio.microsoft.com' @('--override', '--passive --wait --add Microsoft.VisualStudio.Workload.NativeDesktop --includeRecommended')
    if (-not (Test-CCompiler)) { throw 'Visual Studio was not installed' }
    return 'Installed'
}

$ExitCode = 0
try {
    if (-not [Environment]::Is64BitOperatingSystem) { throw 'Ultimate Datetime needs 64-bit Windows' }
    [void](New-Item -ItemType Directory $Work)
    if ($Remove) {
        if (Read-YesNo 'Remove Ultimate Datetime from this computer?' $false) { Uninstall-UltimateDatetime } else { Write-Host 'Nothing was changed.' }
    }
    else {
        $file = Join-Path $Work 'SHA256SUMS.txt'
        if ($env:ULTIMATE_DATETIME_FILES) { Copy-Item -LiteralPath (Join-Path $env:ULTIMATE_DATETIME_FILES 'SHA256SUMS.txt') $file }
        else {
            try { Invoke-WebRequest "$Releases/latest/download/SHA256SUMS.txt" -OutFile $file -UseBasicParsing }
            catch { throw "Could not reach GitHub.  Check the connection to the internet.  ($($_.Exception.Message))" }
        }
        foreach ($line in Get-Content -LiteralPath $file) { if ($line -match '^([0-9a-f]{64}) [ *](\S.*)$') { $Sums[$Matches[2]] = $Matches[1] } }
        if ((Get-FileName '-manual\.pdf$') -notmatch '^Ultimate-Datetime-(.+)-manual\.pdf$') { throw 'The release does not have the files that this needs' }
        $Version = $Matches[1]
        Write-Host "Ultimate Datetime $Version" -ForegroundColor Cyan
        Write-Host 'Dates and times from the Big Bang to the year 100 billion.'
        Write-Host ''
        if ((Test-Path -LiteralPath $List) -and (Read-YesNo 'It is already installed.  Do you want to remove it?' $false)) { Uninstall-UltimateDatetime }
        else { Install-UltimateDatetime }
    }
}
catch {
    Write-Host ''
    Write-Host $_.Exception.Message -ForegroundColor Yellow
    $ExitCode = 1
}
finally {
    if (Test-Path -LiteralPath $Work) { Remove-Item -LiteralPath $Work -Recurse -Force -ErrorAction SilentlyContinue }
    if ($Remove) { [void](Read-Host 'Press Enter to close') }
}
exit $ExitCode
