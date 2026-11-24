param(
    [ValidateSet('check', 'screenshots', 'demo', 'integration', 'run', 'repair')]
    [string]$Action = 'check',
    [string]$Device = ''
)

$ErrorActionPreference = 'Stop'
$taskRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$taskLockPath = Join-Path $taskRoot '.moneymind-command.lock'
$taskLock = $null
$taskLocationPushed = $false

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
    try {
        $taskLock = [IO.File]::Open($taskLockPath, [IO.FileMode]::OpenOrCreate, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
    } catch {
        throw 'Une commande MoneyMind est deja active. Attendez sa fin ou arretez-la avec Ctrl+C.'
    }
    Push-Location $taskRoot
    $taskLocationPushed = $true
    $script:taskFlutter = (Get-Command flutter -ErrorAction Stop).Source

    # Commands started directly or from F5 do not take our lock. Detect their
    # project-specific compiler/Gradle child before touching shared build files.
    $taskBusy = @(Get-CimInstance Win32_Process | Where-Object {
        ($_.CommandLine -like "*$taskRoot\*" -or $_.CommandLine -like "*$($taskRoot.Replace('\', '/'))/*") -and (
            ($_.Name -in @('dart.exe', 'dartvm.exe', 'dartaotruntime.exe') -and
                ($_.CommandLine -like '*frontend_server_aot*' -or $_.CommandLine -like '*hooks_runner*')) -or
            $_.Name -eq 'flutter_tester.exe' -or
            ($_.Name -eq 'java.exe' -and $_.CommandLine -like '*GradleWrapperMain*')
        )
    })
    if ($taskBusy.Count -gt 0) {
        throw 'Une compilation MoneyMind est active. Arretez flutter run (Ctrl+C) ou le debogage VS Code (Maj+F5), puis relancez.'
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
                Invoke-MoneyFlutter -FlutterArguments @('test', 'integration_test/app_test.dart', '-d', $taskAndroid[0].id)
            } else {
                Invoke-MoneyFlutter -FlutterArguments @('run', '-d', $taskAndroid[0].id)
            }
        }
    }
} finally {
    if ($taskLocationPushed) { Pop-Location }
    if ($null -ne $taskLock) { $taskLock.Dispose() }
}
