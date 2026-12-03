param(
    [ValidateSet('All', 'Windows', 'Android', 'Test')][string]$Target = 'Windows',
    [switch]$SkipTests
)
$ErrorActionPreference = 'Stop'
$taskRoot = Split-Path $PSScriptRoot -Parent
$gameRoot = Join-Path $taskRoot 'godot_game'
$enginePath = Join-Path $taskRoot '.tools/godot/Godot_v4.7.2-stable_win64_console.exe'
if (-not (Test-Path -LiteralPath $enginePath)) { throw 'Missing portable Godot 4.7.2 in .tools/godot.' }

$releaseVersion = [regex]::Match((Get-Content -LiteralPath (Join-Path $gameRoot 'scripts/main.gd') -Raw),'const VERSION="([0-9.]+)"').Groups[1].Value
if (-not $releaseVersion) { throw 'Missing game version.' }
$releaseTag = 'v' + $releaseVersion.Replace('.','')
$previousEnv = @{}
foreach ($key in @('APPDATA','TEMP','TMP','JAVA_HOME','GODOT_ANDROID_KEYSTORE_DEBUG_PATH','GODOT_ANDROID_KEYSTORE_DEBUG_USER','GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD','GODOT_ANDROID_KEYSTORE_RELEASE_PATH','GODOT_ANDROID_KEYSTORE_RELEASE_USER','GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD')) {
    $previousEnv[$key] = [Environment]::GetEnvironmentVariable($key, 'Process')
}
function Run-Godot([string]$Name, [string[]]$Arguments, [string]$Marker = '') {
    $logPath = Join-Path $PSScriptRoot ($Name + '.log')
    # Automated visual checks do not verify speaker output.
    $nativeErrorPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        & $enginePath --audio-driver Dummy @Arguments *> $logPath
        $code = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $nativeErrorPreference
    }
    $output = Get-Content -LiteralPath $logPath -Raw
    $output = [regex]::Replace($output, '\x1B\[[0-?]*[ -/]*[@-~]', '')
    if ($env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD) {
        $output = $output.Replace($env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD, '[REDACTED]')
        [IO.File]::WriteAllText($logPath,$output,[Text.UTF8Encoding]::new($false))
    }
    # Windows sandbox can deny the OS certificate store. Preserve this offline-only
    # environment warning in the log; every other engine/script error still fails.
    $checkedOutput = $output.Replace('ERROR: Failed to read the root certificate store.', 'SANDBOX NOTICE: OS certificate store unavailable.')
    if ($code -ne 0 -or $checkedOutput -match '(?m)^(ERROR:|SCRIPT ERROR:)' -or ($Marker -and -not $output.Contains($Marker))) {
        Write-Host $output
        throw "Godot failed: $Name (exit $code). Log: $logPath"
    }
    Write-Host "$Name OK"
}
try {
    $qaPath = Join-Path $taskRoot '.tools/qa-data'
    $tempPath = Join-Path $taskRoot '.tools/qa-temp'
    New-Item -ItemType Directory -Force $qaPath,$tempPath | Out-Null
    $env:APPDATA = $qaPath
    $env:TEMP = $tempPath
    $env:TMP = $tempPath
    Run-Godot "import_$releaseTag" @('--headless','--editor','--path',$gameRoot,'--import','--quit')
    if (-not $SkipTests -or $Target -eq 'Test') {
        Run-Godot "music_$releaseTag" @('--headless','--path',$gameRoot,'--script','tests/test_music_director.gd') 'MUSIC_TEST_OK'
        Run-Godot "interactive_score_$releaseTag" @('--headless','--path',$gameRoot,'--script','tests/test_interactive_score.gd') 'STEM_SCORE_OK'
        Run-Godot "puzzle_music_$releaseTag" @('--headless','--path',$gameRoot,'--script','tests/test_puzzle_music.gd') 'PUZZLE_MUSIC_OK'
        Run-Godot "audio_smoke_$releaseTag" @('--headless','--path',$gameRoot,'--script','tests/test_audio_smoke.gd') 'AUDIO_SMOKE_OK'
        Run-Godot "typography_$releaseTag" @('--headless','--path',$gameRoot,'--script','tests/test_typography.gd') 'TYPOGRAPHY_RULES_OK'
        Run-Godot "state_$releaseTag" @('--headless','--path',$gameRoot,'--script','tests/test_state.gd') 'STATE_TESTS_OK'
        Run-Godot "puzzles_$releaseTag" @('--headless','--path',$gameRoot,'--script','tests/test_puzzles.gd') 'PUZZLE_RULES_OK'
        Run-Godot "story_$releaseTag" @('--headless','--path',$gameRoot,'--script','tests/test_story.gd') 'STORY_RULES_OK'
        Run-Godot "display_rules_$releaseTag" @('--headless','--path',$gameRoot,'--script','tests/test_display.gd') 'DISPLAY_RULES_OK'
        Run-Godot "rain_state_$releaseTag" @('--headless','--path',$gameRoot,'--script','tests/test_rain_state.gd') 'RAIN_STATE_OK'
        Run-Godot "climax_state_$releaseTag" @('--headless','--path',$gameRoot,'--script','tests/test_climax.gd') 'CLIMAX_STATE_OK'
        Run-Godot "overload_state_$releaseTag" @('--headless','--path',$gameRoot,'--script','tests/test_overload.gd') 'OVERLOAD_STATE_OK'
        Run-Godot "memory_motion_$releaseTag" @('--headless','--path',$gameRoot,'--script','tests/test_memory_motion.gd','--','--localization-qa') 'MEMORY_MOTION_OK'
        Run-Godot "final_static_$releaseTag" @('--headless','--path',$gameRoot,'--script','tests/test_final_static.gd') 'FINAL_STATIC_OK'
        Run-Godot "final_save_fuzz_$releaseTag" @('--headless','--path',$gameRoot,'--script','tests/test_final_save_fuzz.gd') 'FINAL_SAVE_FUZZ_OK'
        Run-Godot "final_state_files_$releaseTag" @('--headless','--path',$gameRoot,'--script','tests/test_final_state_files.gd') 'FINAL_STATE_FILES_OK'
        Run-Godot "final_render_lifecycle_$releaseTag" @('--headless','--path',$gameRoot,'--script','tests/test_final_render_lifecycle.gd') 'FINAL_RENDER_LIFECYCLE_OK'
        Run-Godot "release_compatibility_$releaseTag" @('--headless','--path',$gameRoot,'--script','tests/test_release_compatibility.gd') 'RELEASE_COMPATIBILITY_OK'
        Run-Godot "emergent_rules_$releaseTag" @('--headless','--path',$gameRoot,'--script','tests/test_emergent_rules.gd') 'EMERGENT_RULES_OK'
        Run-Godot "playtest_fixes_$releaseTag" @('--headless','--path',$gameRoot,'--script','tests/test_playtest_fixes.gd') 'PLAYTEST_FIX_OK'
        Run-Godot "new_fixes_$releaseTag" @('--headless','--path',$gameRoot,'--script','tests/test_v063_fixes.gd') 'V063_FIX_OK'
        $env:APPDATA = Join-Path $taskRoot ".tools/qa-$releaseTag-build"
        New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
        New-Item -ItemType Directory -Force (Join-Path $taskRoot "playtest/$releaseTag"),(Join-Path $taskRoot "playtest/$releaseTag/source") | Out-Null
        Run-Godot "settings_$releaseTag" @('--path',$gameRoot,'--script','tests/test_v060_settings.gd','--','--localization-qa') 'SETTINGS_V060_OK'
        Run-Godot "resolution_scroll_$releaseTag" @('--path',$gameRoot,'--script','tests/test_resolution_scroll.gd') 'RESOLUTION_SCROLL_OK'
        Run-Godot "display_recovery_$releaseTag" @('--path',$gameRoot,'--script','tests/test_display_recovery.gd') 'DISPLAY_RECOVERY_OK'
        Run-Godot "balloon_$releaseTag" @('--path',$gameRoot,'--script','tests/test_v060_balloon.gd') 'ANCHOR_V10_OK'
        Run-Godot "onboarding_$releaseTag" @('--path',$gameRoot,'--script','tests/test_v060_onboarding.gd') 'FEEDBACK_V5_OK'
        Run-Godot "history_visual_$releaseTag" @('--path',$gameRoot,'--script','tests/test_playtest_fixes.gd','--',('--capture='+$taskRoot.Replace('\','/')+"/playtest/$releaseTag/history")) 'PLAYTEST_FIX_OK'
        Run-Godot "new_visual_$releaseTag" @('--path',$gameRoot,'--script','tests/test_v063_fixes.gd','--',('--capture='+$taskRoot.Replace('\','/')+"/playtest/$releaseTag/regression")) 'V063_FIX_OK'
        Run-Godot "rain_pointer_$releaseTag" @('--path',$gameRoot,'--resolution','1280x720','--','--rain-qa',('--capture='+$taskRoot.Replace('\','/')+"/playtest/$releaseTag/source/mouse")) 'RAIN_CHAPTER_QA_OK'
        Run-Godot "rain_touch_$releaseTag" @('--path',$gameRoot,'--resolution','1440x1080','--','--rain-qa','--silent','--mobile-layout','--touch') 'RAIN_CHAPTER_QA_OK'
        $env:APPDATA = $qaPath
    }
    if ($Target -eq 'Test') { return }
    # Adjust local export-template paths if the checkout was moved.
    $presetPath = Join-Path $gameRoot 'export_presets.cfg'
    $preset = Get-Content -LiteralPath $presetPath -Raw -Encoding UTF8
    $toolPath = (Join-Path $taskRoot '.tools').Replace('\','/')
    $preset = $preset.Replace('E:/LoseToLoop/.tools',$toolPath)
    [IO.File]::WriteAllText($presetPath,$preset,[Text.UTF8Encoding]::new($false))
    if ($Target -in @('All','Windows')) {
        New-Item -ItemType Directory -Force (Join-Path $gameRoot "builds/windows-v$releaseVersion") | Out-Null
        Run-Godot "export_windows_$releaseTag" @('--headless','--path',$gameRoot,'--export-release','Windows','--quit') '[ DONE ] savepack'
        Copy-Item -LiteralPath (Join-Path $gameRoot 'licenses') -Destination (Join-Path $gameRoot "builds/windows-v$releaseVersion") -Recurse -Force
        Copy-Item -LiteralPath (Join-Path $gameRoot 'README.md') -Destination (Join-Path $gameRoot "builds/windows-v$releaseVersion/试玩说明.md") -Force
        Copy-Item -LiteralPath (Join-Path $gameRoot "更新说明-v$releaseVersion.md") -Destination (Join-Path $gameRoot "builds/windows-v$releaseVersion") -Force
    }
    if ($Target -in @('All','Android')) {
        if (-not $preset.Contains('package/unique_name="com.quastars.losetoloop"')) { throw 'Android package must remain com.quastars.losetoloop.' }
        foreach ($iconSetting in @('launcher_icons/main_192x192="res://assets/branding/android-icon-launcher.png"','launcher_icons/adaptive_foreground_432x432="res://assets/branding/android-icon-foreground.png"','launcher_icons/adaptive_background_432x432="res://assets/branding/android-icon-background.png"','launcher_icons/adaptive_monochrome_432x432="res://assets/branding/android-icon-monochrome.png"')) {
            if (-not $preset.Contains($iconSetting)) { throw "Missing required Android icon setting: $iconSetting" }
        }
        $iconHash = (Get-FileHash -LiteralPath (Join-Path $gameRoot 'assets/branding/android-icon-source.png') -Algorithm SHA256).Hash
        if ($iconHash -ne '7A8581A466E7DBB4E51877CF6CB359A6E3BE096ADAC2C1C737A4A4075D211AA3') { throw 'Android icon differs from the user-approved artwork.' }
        $androidCode = [regex]::Match($preset,'(?m)^version/code=(\d+)')
        if (-not $androidCode.Success -or [int]$androidCode.Groups[1].Value -lt 25) { throw 'Android versionCode must be at least 25; increase it for future releases.' }
        $env:JAVA_HOME = 'C:\Program Files\Eclipse Adoptium\jdk-21.0.11.10-hotspot'
        $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = Join-Path $taskRoot 'signing/quastars-prod.jks'
        $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = 'Quastars-Prod'
        $credentialsPath = Join-Path $taskRoot 'signing/quastars-prod.passwords.txt'
        $credentialText = Get-Content -LiteralPath $credentialsPath -Raw
        $storeMatch = [regex]::Match($credentialText,'(?m)^Store password:\s*([^\r\n]+)')
        $keyMatch = [regex]::Match($credentialText,'(?m)^Key password:\s*([^\r\n]+)')
        if (-not $storeMatch.Success -or -not $keyMatch.Success -or $storeMatch.Groups[1].Value -cne $keyMatch.Groups[1].Value) {
            throw 'Release signing requires matching store and key passwords in the local credentials file.'
        }
        $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = $storeMatch.Groups[1].Value
        New-Item -ItemType Directory -Force (Join-Path $gameRoot "builds/android-v$releaseVersion") | Out-Null
        Run-Godot "export_android_release_$releaseTag" @('--headless','--path',$gameRoot,'--export-release','Android','--quit') '[ DONE ] export'
        $signer = Join-Path $taskRoot '.tools/android-sdk/build-tools/35.0.1/apksigner.bat'
        & $signer verify --verbose --print-certs (Join-Path $gameRoot "builds/android-v$releaseVersion/LoseToLoop-v$releaseVersion-release.apk")
        if ($LASTEXITCODE -ne 0) { throw 'APK signature check failed.' }
        Copy-Item -LiteralPath (Join-Path $gameRoot 'licenses') -Destination (Join-Path $gameRoot "builds/android-v$releaseVersion") -Recurse -Force
        Copy-Item -LiteralPath (Join-Path $gameRoot "更新说明-v$releaseVersion.md") -Destination (Join-Path $gameRoot "builds/android-v$releaseVersion") -Force
    }
    Write-Host "Deliverables: $gameRoot\builds"
} finally {
    foreach ($key in $previousEnv.Keys) { [Environment]::SetEnvironmentVariable($key,$previousEnv[$key],'Process') }
}
