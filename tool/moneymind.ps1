param(
    [ValidateSet('check', 'screenshots', 'demo', 'integration', 'run', 'repair', 'status')]
    [string]$Action = 'check',
    [string]$Device = '',
    [switch]$StopRunning
)

$ErrorActionPreference = 'Stop'
$taskRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$taskLockPath = Join-Path $taskRoot '.moneymind-command.lock'
$taskLock = $null
$taskLocationPushed = $false
$taskScriptExit = 0

function Get-MoneyFlutterSession {
    $taskProcesses = @(Get-CimInstance Win32_Process)
    $taskById = @{}
    foreach ($taskProcess in $taskProcesses) { $taskById[[int]$taskProcess.ProcessId] = $taskProcess }
    $taskAnchors = @($taskProcesses | Where-Object {
        ($_.CommandLine -like "*$taskRoot\*" -or $_.CommandLine -like "*$($taskRoot.Replace('\', '/'))/*") -and (
            ($_.Name -in @('dart.exe', 'dartvm.exe', 'dartaotruntime.exe') -and
                ($_.CommandLine -like '*frontend_server_aot*' -or $_.CommandLine -like '*hooks_runner*')) -or
            $_.Name -eq 'flutter_tester.exe' -or
            ($_.Name -eq 'java.exe' -and $_.CommandLine -like '*GradleWrapperMain*')
        )
    })
    $taskSeen = @{}
    foreach ($taskAnchor in $taskAnchors) {
        $taskOwner = $taskAnchor
        $taskAncestor = $taskAnchor
        # Associate a compiler with its owning Flutter command. An interactive
        # app retains its compiler even when no build is currently running.
        for ($taskDepth = 0; $taskDepth -lt 16; $taskDepth++) {
            $taskParent = $taskById[[int]$taskAncestor.ParentProcessId]
            if ($null -eq $taskParent -or $taskParent.CreationDate -gt $taskAncestor.CreationDate) { break }
            # A reused Gradle daemon may have been started by another project.
            # Its historical parent does not own the current Flutter build.
            if ($taskParent.CommandLine -match 'GradleDaemon|KotlinCompileDaemon') { break }
            if ($taskParent.Name -in @('dart.exe', 'dartvm.exe') -and $taskParent.CommandLine -like '*flutter_tools.snapshot*') {
                $taskOwner = $taskParent
            }
            if ($taskParent.Name -notin @('dart.exe', 'dartvm.exe', 'dartaotruntime.exe', 'java.exe', 'cmd.exe', 'flutter_tester.exe')) { break }
            $taskAncestor = $taskParent
        }
        $taskOwnerId = [int]$taskOwner.ProcessId
        if (-not $taskSeen.ContainsKey($taskOwnerId)) {
            $taskSeen[$taskOwnerId] = $true
            $taskKind = 'compilateur'
            if ($taskOwner.CommandLine -match '\b(run|test|build|assemble|clean)\b') { $taskKind = $Matches[1] }
            [PSCustomObject]@{ Id=$taskOwnerId; Created=$taskOwner.CreationDate; Kind=$taskKind; Command=$taskOwner.CommandLine }
        }
    }
}

function Stop-MoneyFlutterSession {
    param([object[]]$Sessions)
    foreach ($taskSession in $Sessions) {
        # Take a fresh snapshot and check identity to avoid stopping a recycled PID.
        $taskProcesses = @(Get-CimInstance Win32_Process)
        $taskProcessById = @{}
        foreach ($taskProcess in $taskProcesses) { $taskProcessById[[int]$taskProcess.ProcessId] = $taskProcess }
        $taskOwner = $taskProcesses | Where-Object { $_.ProcessId -eq $taskSession.Id } | Select-Object -First 1
        if ($null -eq $taskOwner -or $taskOwner.CreationDate -ne $taskSession.Created -or $taskOwner.CommandLine -ne $taskSession.Command) { continue }
        $taskIds = @([int]$taskOwner.ProcessId)
        $taskChildren = @()
        do {
            $taskNew = @($taskProcesses | Where-Object {
                $taskParentProcess = $taskProcessById[[int]$_.ParentProcessId]
                $_.ParentProcessId -in $taskIds -and $_.ProcessId -notin $taskIds -and
                $null -ne $taskParentProcess -and $_.CreationDate -ge $taskParentProcess.CreationDate -and
                $_.CommandLine -notmatch 'GradleDaemon|KotlinCompileDaemon'
            } | Select-Object -ExpandProperty ProcessId)
            $taskChildren = $taskNew + $taskChildren
            $taskIds += $taskNew
        } while ($taskNew.Count -gt 0)
        Write-Host "Arret de la session Flutter MoneyMind (PID $($taskSession.Id))."
        foreach ($taskId in ($taskChildren + @([int]$taskOwner.ProcessId))) {
            $taskOriginal = $taskProcesses | Where-Object { $_.ProcessId -eq $taskId } | Select-Object -First 1
            $taskCurrent = Get-CimInstance Win32_Process -Filter "ProcessId=$taskId" -ErrorAction SilentlyContinue
            if ($null -ne $taskCurrent -and $taskCurrent.CreationDate -eq $taskOriginal.CreationDate -and $taskCurrent.CommandLine -eq $taskOriginal.CommandLine) {
                Stop-Process -Id $taskId -ErrorAction SilentlyContinue
            }
        }
    }
}

function Invoke-MoneyFlutter {
    param([string[]]$FlutterArguments)
    $taskPreviousPreference = $ErrorActionPreference
    try {
        # Windows PowerShell otherwise treats native stderr warnings as errors.
        $ErrorActionPreference = 'Continue'
        & $script:taskFlutter @FlutterArguments
        $taskExitCode = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $taskPreviousPreference
    }
    if ($taskExitCode -ne 0) {
        throw "Flutter a echoue (code $taskExitCode). Consultez le message ci-dessus."
    }
}

try {
    if ($Action -eq 'status') {
        $taskBusy = @(Get-MoneyFlutterSession)
        if ($taskBusy.Count -eq 0) { Write-Host 'Aucune session Flutter MoneyMind active.' }
        foreach ($taskSession in $taskBusy) { Write-Host "PID $($taskSession.Id) : Flutter $($taskSession.Kind)" }
        exit 0
    }
    # Stop a command's Flutter child first; its launcher can then release the
    # lock in finally. This also works when a previous launcher started the app.
    if ($StopRunning) { Stop-MoneyFlutterSession -Sessions @(Get-MoneyFlutterSession) }
    $taskLockWait = [Diagnostics.Stopwatch]::StartNew()
    while ($null -eq $taskLock) {
        try {
            $taskLock = [IO.File]::Open($taskLockPath, [IO.FileMode]::OpenOrCreate, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
        } catch {
            if (-not $StopRunning -or $taskLockWait.Elapsed.TotalSeconds -ge 10) {
                throw 'Une commande MoneyMind est deja active. Attendez sa fin, utilisez Ctrl+C, ou relancez avec -StopRunning.'
            }
            Start-Sleep -Milliseconds 250
        }
    }
    Push-Location $taskRoot
    $taskLocationPushed = $true
    $script:taskFlutter = (Get-Command flutter -ErrorAction Stop).Source

    $taskBusy = @(Get-MoneyFlutterSession)
    if ($StopRunning -and $taskBusy.Count -gt 0) {
        Stop-MoneyFlutterSession -Sessions $taskBusy
    }
    # A finished test can leave its compiler alive briefly. Let it exit before
    # rejecting the next command rather than reporting an immediate false alarm.
    $taskWait = [Diagnostics.Stopwatch]::StartNew()
    $taskReportedWait = $false
    do {
        $taskBusy = @(Get-MoneyFlutterSession)
        if ($taskBusy.Count -eq 0) { break }
        if (-not $taskReportedWait) { Write-Host 'Attente de la fermeture de la session Flutter precedente (10 s maximum)...'; $taskReportedWait = $true }
        Start-Sleep -Milliseconds 500
    } while ($taskWait.Elapsed.TotalSeconds -lt 10)
    if ($taskBusy.Count -gt 0) {
        $taskBusyIds = ($taskBusy | ForEach-Object { $_.Id }) -join ', '
        throw "Session Flutter MoneyMind encore active (PID $taskBusyIds). Arretez-la avec Ctrl+C / Maj+F5, ou relancez : .\tool\moneymind.ps1 $Action -StopRunning"
    }

    $taskDll = Join-Path $taskRoot 'build/native_assets/windows/sqlite3.dll'
    if (Test-Path -LiteralPath $taskDll) {
        $taskReleased = $false
        for ($taskAttempt = 0; $taskAttempt -lt 20; $taskAttempt++) {
            try {
                $taskProbe = [IO.File]::Open($taskDll, [IO.FileMode]::Open, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
                $taskProbe.Dispose()
                $taskReleased = $true
                break
            } catch {
                Start-Sleep -Milliseconds 250
            }
        }
        if (-not $taskReleased) {
            throw 'sqlite3.dll est utilisee par un autre processus. Arretez les autres tests Flutter ou le debogage, puis relancez. Aucun fichier ni droit Windows ne sera modifie.'
        }
    }

    switch ($Action) {
        'repair' {
            Invoke-MoneyFlutter -FlutterArguments @('clean')
            Invoke-MoneyFlutter -FlutterArguments @('pub', 'get')
            Invoke-MoneyFlutter -FlutterArguments @('test', 'test', 'tool/generate_demo_test.dart')
        }
        'check' {
            Invoke-MoneyFlutter -FlutterArguments @('analyze')
            Invoke-MoneyFlutter -FlutterArguments @('test', 'test')
        }
        'screenshots' {
            Invoke-MoneyFlutter -FlutterArguments @('test', 'test/widget_test.dart', '--dart-define=CAPTURE_SCREENSHOTS=true')
        }
        'demo' {
            Invoke-MoneyFlutter -FlutterArguments @('test', 'tool/generate_demo_test.dart')
        }
        { $_ -in 'integration', 'run' } {
            $taskDevicesJson = & $script:taskFlutter devices --machine
            if ($LASTEXITCODE -ne 0) { throw 'Impossible de lister les appareils Flutter.' }
            $taskDevices = ConvertFrom-Json -InputObject ($taskDevicesJson -join [Environment]::NewLine)
            $taskAndroid = @($taskDevices | Where-Object { $_.targetPlatform -like 'android-*' })
            if ($Device) { $taskAndroid = @($taskAndroid | Where-Object { $_.id -eq $Device }) }
            if ($taskAndroid.Count -ne 1) {
                throw 'Demarrez un emulateur Android ou branchez votre telephone. Avec plusieurs appareils, precisez -Device suivi de son identifiant affiche par flutter devices.'
            }
            if ($Action -eq 'integration') {
                $taskPreviousIntegration = $env:ORG_GRADLE_PROJECT_moneyMindIntegration
                try {
                    $env:ORG_GRADLE_PROJECT_moneyMindIntegration = 'true'
                    Write-Host 'Application de test separee : MoneyMind Test (tn.moneymind.moneymind.integration).'
                    if (-not $taskAndroid[0].emulator) {
                        Write-Host 'Gardez le telephone deverrouille et confirmez Installer/Autoriser sur son ecran.'
                    }
                    # Flutter 3.47 captures a cached APK identity before building
                    # the test listener. Never let its cleanup uninstall that app.
                    Invoke-MoneyFlutter -FlutterArguments @('build', 'apk', '--debug', '--target', 'integration_test/app_test.dart', '--target-platform', $taskAndroid[0].targetPlatform)
                    Invoke-MoneyFlutter -FlutterArguments @('test', 'integration_test/app_test.dart', '--no-uninstall', '-d', $taskAndroid[0].id)
                } finally {
                    $env:ORG_GRADLE_PROJECT_moneyMindIntegration = $taskPreviousIntegration
                }
            } else {
                Invoke-MoneyFlutter -FlutterArguments @('run', '-d', $taskAndroid[0].id)
            }
        }
    }
} catch {
    $taskScriptExit = 1
    [Console]::Error.WriteLine('MoneyMind : ' + $_.Exception.Message)
} finally {
    if ($taskLocationPushed) { Pop-Location }
    if ($null -ne $taskLock) { $taskLock.Dispose() }
}
exit $taskScriptExit
