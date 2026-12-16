param(
    [switch]$Clean,
    [switch]$Release,
    [switch]$Lua,
    [switch]$NoGnm,
    [string]$Native = "S:\KSOFCC\FridayNative",
    [string]$OO = $(if ($env:OO_PS4_TOOLCHAIN) { $env:OO_PS4_TOOLCHAIN } else { "S:\OpenOrbis\PS4Toolchain" })
)

$ErrorActionPreference = "Stop"

$Psych     = Split-Path -Parent $PSScriptRoot
$Tools     = "$OO\bin\windows"
$Lime      = "$Native\third_party\lime"
$Hxcpp     = "$Native\third_party\hxcpp"
$OpenFL    = "$Native\third_party\openfl"
$NativeHx  = "$Native\ps4\haxe"
$PsychHx   = "$Psych\ps4\psych"
$Out       = "$Psych\build"
$Cpp       = if ($Release) { "$Out\psych_cpp_release" } else { "$Out\psych_cpp" }
$Stage     = "$Out\pkg_psych"
$Shad      = "$Out\shadps4"
$LogOut    = "$Out\build_psych.log"
$Errors    = "$Out\build_psych_errors.txt"
$Hxml      = "$Out\psych.hxml"
$Main      = "ApplicationMain"
$Category  = if ($NoGnm) { "gde" } else { "gd" }

$Title     = "Friday Night Funkin' Psych Engine"
$Version   = "1.00"
$TitleId   = "PSYC00001"
$ContentId = "IV0000-PSYC00001_00-PSYCHENGINE00000"

$Libraries = @("flixel", "flixel-addons", "tjson", "hscript-iris", "flxanimate")
if (Test-Path -LiteralPath "$Psych\assets\base_game") { $Libraries += @("funkin.vis", "grig.audio") }
if ($Lua) { $Libraries += "linc_luajit" }
$NotFromRepo = @("lime", "openfl", "hxcpp", "hxcpp-debug-server", "hxvlc", "hxdiscord_rpc", "haxeui-core", "haxeui-flixel", "newgrounds")
$ExcludeModules = @("states.stages.Template", "unused.NoteSplashDebugState")

$FlagsOn = @("MODS_ALLOWED", "HSCRIPT_ALLOWED", "ACHIEVEMENTS_ALLOWED", "TRANSLATIONS_ALLOWED", "SHOW_LOADING_SCREEN", "PSYCH_WATERMARKS")
if (Test-Path -LiteralPath "$Psych\assets\base_game") { $FlagsOn += "BASE_GAME_FILES" }
if ($Lua) { $FlagsOn += "LUA_ALLOWED" }

New-Item -ItemType Directory -Force -Path $Out | Out-Null
"" | Out-File -FilePath $LogOut -Encoding utf8
"" | Out-File -FilePath $Errors -Encoding utf8

function Step($text) {
    Write-Host $text -ForegroundColor Cyan
    $text | Out-File -FilePath $LogOut -Append -Encoding utf8
}

function Note($text, $color = "DarkGray") {
    Write-Host "      $text" -ForegroundColor $color
    "      $text" | Out-File -FilePath $LogOut -Append -Encoding utf8
}

function Run($exe, $arguments) {
    $previous = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    $output = New-Object System.Collections.Generic.List[string]
    $writer = New-Object System.IO.StreamWriter($LogOut, $true, (New-Object System.Text.UTF8Encoding($false)))
    $writer.AutoFlush = $true
    $clock = [System.Diagnostics.Stopwatch]::StartNew()
    try {
        & $exe @arguments 2>&1 | ForEach-Object {
            $line = ("$_" -replace '\x1b\[[0-9;]*m', '')
            $output.Add($line)
            $stamp = "[{0:mm\:ss}]" -f $clock.Elapsed
            $writer.WriteLine("$stamp $line")
            $color = if ($line -match 'error:|Error:|undefined symbol|undefined reference') { "Red" } elseif ($line -match 'warning:|Warning:') { "Yellow" } else { "Gray" }
            Write-Host "      $stamp $line" -ForegroundColor $color
        }
        $code = $LASTEXITCODE
    }
    finally {
        $writer.Dispose()
        $ErrorActionPreference = $previous
    }
    if ($code -ne 0) {
        $clean = $output | ForEach-Object { $_ -replace '\x1b\[[0-9;]*m', '' }
        $lines = @($clean | Where-Object {
            $_ -notmatch '^\s*- \[' -and
            $_ -match 'error:|Error:|: characters \d+|: lines \d+|undefined symbol|undefined reference|too long|is not recognized'
        } | Select-Object -Unique)
        if ($lines.Count -eq 0) { $lines = @($clean | Select-Object -Last 20) }
        $lines | Out-File -FilePath $Errors -Encoding utf8
        Write-Host ""
        Write-Host ("Failed: {0} (exit code {1}), {2} distinct error lines" -f (Split-Path $exe -Leaf), $code, $lines.Count) -ForegroundColor Yellow
        $lines | Select-Object -First 30 | ForEach-Object { Write-Host $_ }
        Write-Host "Log:    $LogOut"
        Write-Host "Errors: $Errors"
        throw "Build stopped"
    }
}

function Slash([string]$path) { return ($path -replace '\\', '/') }

$Defined = @("cpp", "native", "sys", "orbis", "console", "static_link", "openfl", "lime", "lime-openal", "lime-cffi", "lime-opengl", "HXCPP_M64", "toolchain")

function Test-Condition([string]$expression, $set = $Defined) {
    foreach ($alternative in ($expression -split '\|\|')) {
        $all = $true
        foreach ($part in ($alternative -split '&&')) {
            $term = $part.Trim().Trim('(', ')').Trim()
            if (-not $term) { continue }
            $negate = $term.StartsWith("!")
            $name = $term.TrimStart("!").Trim()
            $value = $set -contains $name
            if ($negate) { $value = -not $value }
            if (-not $value) { $all = $false; break }
        }
        if ($all) { return $true }
    }
    return $false
}

function Test-Attributes([string]$attributes) {
    if ($attributes -match '\bif\s*=\s*"([^"]*)"' -and -not (Test-Condition $Matches[1])) { return $false }
    if ($attributes -match '\bunless\s*=\s*"([^"]*)"' -and (Test-Condition $Matches[1])) { return $false }
    return $true
}

function Test-EmptyModule([string]$path, $defines) {
    $stack = New-Object System.Collections.Generic.List[object]
    $active = $true
    foreach ($raw in [System.IO.File]::ReadAllLines($path)) {
        $line = $raw.Trim()
        if ($line -match '^#if\s+(.+?)\s*(//.*)?$') {
            $expr = $Matches[1]
            $parent = $active
            $taken = $parent -and (Test-Condition $expr $defines)
            $stack.Add(@{ Parent = $parent; Taken = $taken })
            $active = $taken
        }
        elseif ($stack.Count -gt 0 -and $line -match '^#elseif\s+(.+?)\s*(//.*)?$') {
            $expr = $Matches[1]
            $top = $stack[$stack.Count - 1]
            $take = $top.Parent -and -not $top.Taken -and (Test-Condition $expr $defines)
            if ($take) { $top.Taken = $true }
            $active = $take
        }
        elseif ($stack.Count -gt 0 -and $line -match '^#else\b') {
            $top = $stack[$stack.Count - 1]
            $active = $top.Parent -and -not $top.Taken
            $top.Taken = $true
        }
        elseif ($stack.Count -gt 0 -and $line -match '^#end\b') {
            $top = $stack[$stack.Count - 1]
            $stack.RemoveAt($stack.Count - 1)
            $active = $top.Parent
        }
        elseif ($active -and $line -match '^(@:\w+(\([^)]*\))?\s*)*((private|extern|final|abstract|inline)\s+)*(class|interface|enum|typedef|abstract)\s+\w+') {
            return $false
        }
    }
    return $true
}

function Test-LuaDependent([string]$path, $defines) {
    $stack = New-Object System.Collections.Generic.List[object]
    $active = $true
    foreach ($raw in [System.IO.File]::ReadAllLines($path)) {
        $line = $raw.Trim()
        if ($line -match '^#if\s+(.+?)\s*(//.*)?$') {
            $expr = $Matches[1]
            $parent = $active
            $taken = $parent -and (Test-Condition $expr $defines)
            $stack.Add(@{ Parent = $parent; Taken = $taken })
            $active = $taken
        }
        elseif ($stack.Count -gt 0 -and $line -match '^#elseif\s+(.+?)\s*(//.*)?$') {
            $expr = $Matches[1]
            $top = $stack[$stack.Count - 1]
            $take = $top.Parent -and -not $top.Taken -and (Test-Condition $expr $defines)
            if ($take) { $top.Taken = $true }
            $active = $take
        }
        elseif ($stack.Count -gt 0 -and $line -match '^#else\b') {
            $top = $stack[$stack.Count - 1]
            $active = $top.Parent -and -not $top.Taken
            $top.Taken = $true
        }
        elseif ($stack.Count -gt 0 -and $line -match '^#end\b') {
            $top = $stack[$stack.Count - 1]
            $stack.RemoveAt($stack.Count - 1)
            $active = $top.Parent
        }
        elseif ($active -and $line -match '\b(FunkinLua|Lua_helper)\b') {
            return $true
        }
    }
    return $false
}

function IncludeFlags([string]$library) {
    $include = Join-Path $library "include.xml"
    if (-not (Test-Path -LiteralPath $include)) { return @() }
    $text = Get-Content -LiteralPath $include -Raw
    $text = [regex]::Replace($text, '<!--.*?-->', '', 'Singleline')
    $sectionRegex = New-Object System.Text.RegularExpressions.Regex('<section\b([^>]*)>((?:(?!<section\b).)*?)</section>', 'Singleline')
    while ($sectionRegex.IsMatch($text)) {
        $text = $sectionRegex.Replace($text, [System.Text.RegularExpressions.MatchEvaluator] {
            param($m)
            if (Test-Attributes $m.Groups[1].Value) { $m.Groups[2].Value } else { "" }
        })
    }
    $flags = @()
    foreach ($match in [regex]::Matches($text, '<haxeflag\b([^>]*?)/?>')) {
        $attributes = $match.Groups[1].Value
        if (-not (Test-Attributes $attributes)) { continue }
        $name = if ($attributes -match '\bname\s*=\s*"([^"]*)"') { $Matches[1] } else { "" }
        $value = if ($attributes -match '\bvalue\s*=\s*"([^"]*)"') { $Matches[1] } else { "" }
        if (-not $name) { continue }
        $flags += $(if ($value) { "$name $value" } else { $name })
    }
    foreach ($match in [regex]::Matches($text, '<haxedef\b([^>]*?)/?>')) {
        $attributes = $match.Groups[1].Value
        if (-not (Test-Attributes $attributes)) { continue }
        $name = if ($attributes -match '\bname\s*=\s*"([^"]*)"') { $Matches[1] } else { "" }
        $value = if ($attributes -match '\bvalue\s*=\s*"([^"]*)"') { $Matches[1] } else { "" }
        if (-not $name) { continue }
        $flags += $(if ($value) { "-D $name=$value" } else { "-D $name" })
    }
    return $flags
}

function HaxelibPath([string]$name) {
    $previous = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    $output = & haxelib libpath $name 2>$null
    $code = $LASTEXITCODE
    $ErrorActionPreference = $previous
    if ($code -ne 0 -or -not $output) { return $null }
    $first = @($output | Where-Object { $_ -and "$_".Trim() })[0]
    if (-not $first) { return $null }
    $path = "$first".Trim().TrimEnd('\', '/')
    if (-not (Test-Path -LiteralPath $path)) { return $null }
    return $path
}

function ResolveLibrary([string]$name) {
    $path = HaxelibPath $name
    if (-not $path) { return $null }
    $info = $null
    if (Test-Path -LiteralPath "$path\haxelib.json") { $info = Get-Content -LiteralPath "$path\haxelib.json" -Raw | ConvertFrom-Json }
    $classPath = $path
    if ($info -and $info.classPath) { $classPath = Join-Path $path $info.classPath }
    $deps = @()
    if ($info -and $info.dependencies) { $deps = @($info.dependencies.PSObject.Properties | ForEach-Object { $_.Name }) }
    return @{ Name = $name; Path = $path; ClassPath = $classPath; Version = $(if ($info -and $info.version) { $info.version } else { "0.0.0" }); Dependencies = $deps }
}

function PatchFile([string]$path, [string]$label, [string]$pattern, [string]$replacement, [string]$marker) {
    if (-not (Test-Path -LiteralPath $path)) { throw "$label : missing $path" }
    $text = [System.IO.File]::ReadAllText($path)
    if ($text.Contains($marker)) {
        Note "$label : already applied"
        return
    }
    $nl = if ($text.Contains("`r`n")) { "`r`n" } else { "`n" }
    $regex = New-Object System.Text.RegularExpressions.Regex($pattern)
    if (-not $regex.IsMatch($text)) { throw "$label : pattern not found in $path" }
    $text = $regex.Replace($text, $replacement.Replace("{NL}", $nl), 1)
    [System.IO.File]::WriteAllText($path, $text, (New-Object System.Text.UTF8Encoding($false)))
    Note "$label : applied" "Green"
}

Step "[1/6] Checking prerequisites"
$lib = "$Lime\ndll\Orbis\liblime.a"
if (-not (Test-Path -LiteralPath $lib)) { throw "Missing $lib. Run $Native\scripts\build_lime_native.ps1 first." }
$checks = @(
    @("$Lime\project\Build.xml", "orbis:openal"),
    @("$Lime\project\Build.xml", "orbis:audio"),
    @("$Lime\project\src\backend\orbis\OrbisApplication.cpp", "orbis:openal-prims-call"),
    @("$Lime\src\lime\system\CFFI.hx", "orbis:cffi-static"),
    @("$Hxcpp\toolchain\orbis-toolchain.xml", "orbis:static-prims"),
    @("$Hxcpp\toolchain\orbis-toolchain.xml", "orbis:audioout-lib"),
    @("$Lime\project\src\bindings\opengl\OpenGLBindings.cpp", "orbis:program-status"),
    @("$Lime\project\src\bindings\opengl\OpenGLBindings.cpp", "orbis:texture-image"),
    @("$Lime\project\src\bindings\opengl\OpenGLBindings.cpp", "orbis:use-program"),
    @("$Lime\project\src\bindings\opengl\OpenGLBindings.cpp", "orbis:texture-clear"),
    @("$Lime\project\src\bindings\opengl\OpenGLBindings.cpp", "orbis:texture-retry"),
    @("$Lime\project\src\backend\orbis\OrbisGpu.cpp", "GpuTexturesReport"),
    @("$Lime\src\lime\system\System.hx", "orbis:display")
)
foreach ($check in $checks) {
    if (-not (Test-Path -LiteralPath $check[0])) { throw "Missing $($check[0]). Run $Native\scripts\setup\apply_overlay.ps1 first." }
    if (-not ([System.IO.File]::ReadAllText($check[0]).Contains($check[1]))) {
        throw "$($check[0]) is missing patch $($check[1]). Run the FunkinNative setup scripts (apply_overlay, patch_lime_orbis, patch_hxcpp_orbis) first."
    }
}
$libTime = (Get-Item -LiteralPath $lib).LastWriteTime
$newer = @(Get-ChildItem -LiteralPath "$Lime\project\src\backend\orbis" -File | Where-Object { $_.LastWriteTime -gt $libTime } | ForEach-Object { $_.Name })
if ($newer.Count -gt 0) { throw ("liblime.a is older than: " + ($newer -join ", ") + ". Run $Native\scripts\build_lime_native.ps1 first.") }
foreach ($file in @("$PsychHx\ApplicationMain.hx", "$PsychHx\ManifestResources.hx", "$NativeHx\CrashLog.hx", "$NativeHx\GameLog.hx", "$Psych\source\Main.hx")) {
    if (-not (Test-Path -LiteralPath $file)) { throw "Missing $file" }
}
$hxcppActive = HaxelibPath "hxcpp"
if ($hxcppActive -and ((Resolve-Path -LiteralPath $hxcppActive).Path.TrimEnd('\') -ne (Resolve-Path -LiteralPath $Hxcpp).Path.TrimEnd('\'))) {
    Note "haxelib hxcpp is $hxcppActive, expected $Hxcpp. Run: haxelib dev hxcpp $Hxcpp" "Yellow"
}

$resolved = [ordered]@{}
$queue = New-Object System.Collections.Queue
foreach ($name in $Libraries) { $queue.Enqueue($name) }
$missing = @()
while ($queue.Count -gt 0) {
    $name = $queue.Dequeue()
    if ($resolved.Contains($name) -or $NotFromRepo -contains $name) { continue }
    $entry = ResolveLibrary $name
    if (-not $entry) { $missing += $name; continue }
    $resolved[$name] = $entry
    foreach ($dep in $entry.Dependencies) { $queue.Enqueue($dep) }
}
if ($missing.Count -gt 0) { throw ("Haxe libraries not installed: " + ($missing -join ", ") + ". Install them with haxelib (see $Psych\setup).") }
foreach ($entry in $resolved.Values) { Note ("{0,-16} {1,-10} {2}" -f $entry.Name, $entry.Version, $entry.ClassPath) }

PatchFile "$OpenFL\src\openfl\display\BitmapData.hx" "texture freed by BitmapData.dispose" `
    "(public function dispose\(\):Void\s*\{)" `
    "`$1{NL}		#if orbis // orbis:texture-dispose{NL}		if (__texture != null) __texture.dispose();{NL}		#end" `
    "orbis:texture-dispose"

$bitmapDataPath = "$OpenFL\src\openfl\display\BitmapData.hx"
$bitmapDataText = [System.IO.File]::ReadAllText($bitmapDataPath)
$braceRegex = New-Object System.Text.RegularExpressions.Regex('(__textureContext = null;[ \t]*\r?\n)([ \t]*\r?\n[ \t]*@:beta public function disposeImage)')
if ($braceRegex.IsMatch($bitmapDataText)) {
    $braceNl = if ($bitmapDataText.Contains("`r`n")) { "`r`n" } else { "`n" }
    $bitmapDataText = $braceRegex.Replace($bitmapDataText, ('$1' + "`t}" + $braceNl + '$2'), 1)
    [System.IO.File]::WriteAllText($bitmapDataPath, $bitmapDataText, (New-Object System.Text.UTF8Encoding($false)))
    Note "BitmapData.dispose closing brace : restored" "Green"
} else {
    Note "BitmapData.dispose closing brace : already present"
}

$flixelPath = $resolved["flixel"].Path

PatchFile "$flixelPath\flixel\FlxGame.hx" "FlxGame.getTimer returns Int" `
    "return Lib\.getTimer\(\);" `
    "return Std.int(Lib.getTimer());" `
    "return Std.int(Lib.getTimer());"

PatchFile "$flixelPath\flixel\util\FlxSave.hx" "FlxSave class resolver" `
    "resolveClass: SharedObject\.__resolveClass" `
    "resolveClass: Type.resolveClass" `
    "resolveClass: Type.resolveClass"

PatchFile "$Hxcpp\src\hx\libs\std\Sys.cpp" "Sys.cpp optional xlocale.h" `
    "#include <xlocale\.h>" `
    "#if __has_include(<xlocale.h>){NL}         #include <xlocale.h>{NL}         #endif" `
    "__has_include(<xlocale.h>)"

Step "[2/6] Writing psych.hxml"
$limeVersion = (Get-Content -LiteralPath "$Lime\haxelib.json" -Raw | ConvertFrom-Json).version
$openflVersion = (Get-Content -LiteralPath "$OpenFL\haxelib.json" -Raw | ConvertFrom-Json).version
$lines = @()
$lines += ("-cp " + (Slash $NativeHx))
$lines += ("-cp " + (Slash "$Native\tests\lime"))
$lines += ("-cp " + (Slash "$Psych\source"))
$lines += ("-cp " + (Slash "$Lime\src"))
$lines += "-D lime=$limeVersion"
$lines += "-D tools=$limeVersion"
foreach ($define in @("native", "desktop", "lime-opengl", "lime-openal", "lime-cairo", "lime-harfbuzz", "lime-cffi")) {
    $lines += "-D $define"
}
$lines += ("-cp " + (Slash "$OpenFL\src"))
$lines += "-D openfl=$openflVersion"
foreach ($entry in $resolved.Values) {
    $lines += "-cp " + (Slash $entry.ClassPath)
    $lines += "-D $($entry.Name)=$($entry.Version)"
}
$lines += ("-cp " + (Slash $PsychHx))
$lines += "--macro lime._internal.macros.DefineMacro.run()"
$lines += "--macro haxe.macro.Compiler.addMetadata(""@:autoBuild(lime._internal.macros.AssetsMacro.embedBytes())"", ""haxe.io.Bytes"")"
$openflFlags = @(IncludeFlags $OpenFL)
if (-not ($openflFlags -match 'flash:openfl')) { $openflFlags += "--remap flash:openfl" }
if (-not (Test-Path -LiteralPath "$OpenFL\src\openfl\utils\_internal\ExtraParamsMacro.hx")) {
    $openflFlags = @($openflFlags | Where-Object { $_ -notmatch 'ExtraParamsMacro' })
    $openflFlags += "--macro allowPackage('flash')"
}
$lines += $openflFlags
if (Test-Path -LiteralPath "$OpenFL\extraParams.hxml") {
    $lines += @(Get-Content -LiteralPath "$OpenFL\extraParams.hxml" | ForEach-Object { $_.Trim() } | Where-Object { $_ -and -not $_.StartsWith("#") })
}
foreach ($entry in $resolved.Values) {
    $libraryFlags = @(IncludeFlags $entry.Path)
    $lines += $libraryFlags
    if ($libraryFlags.Count -gt 0) { Note ("{0} include.xml: {1}" -f $entry.Name, ($libraryFlags -join " | ")) }
    $extra = Join-Path $entry.Path "extraParams.hxml"
    if (Test-Path -LiteralPath $extra) {
        $lines += @(Get-Content -LiteralPath $extra | ForEach-Object { $_.Trim() } | Where-Object { $_ -and -not $_.StartsWith("#") })
    }
}
$lines += "-D HXCPP_DEBUG_LINK"
$lines += @("-D HXCPP_CHECK_POINTER", "-D HXCPP_STACK_LINE", "-D HXCPP_STACK_TRACE")
foreach ($flag in $FlagsOn) { $lines += "-D $flag" }
if ($Release) { $lines += "-D psych_native_release" }
$lines += @(
    "-D psych_native",
    "-D openfl-enable-handle-error",
    "-D lime_disable_assets_version",
    "-D hscriptPos",
    "-D FLX_NO_DEBUG",
    "-D FLX_NO_FOCUS_LOST_SCREEN",
    "-D NAPE_RELEASE_BUILD",
    "-D no-deprecation-warnings",
    ("-D LIME_A=" + (Slash $lib)),
    "-dce no",
    "--macro allowPackage('flash')"
)
$SourceDefines = @($FlagsOn) + @("cpp", "native", "sys", "desktop", "orbis", "ps4", "openfl", "lime", "flixel", "static_link", "console", "lime-opengl", "lime-openal", "lime-cffi", "psych_native", "hscriptPos") + @($resolved.Keys)
if ($Release) { $SourceDefines += "psych_native_release" }
if (-not $NoGnm) { $SourceDefines += "orbis_gnm" }
$sourceRoot = (Resolve-Path -LiteralPath "$Psych\source").Path
foreach ($dir in (Get-ChildItem -LiteralPath "$Psych\source" -Directory | ForEach-Object { $_.Name })) {
    if ($dir -eq "flxanimate") { continue }
    $ignored = @()
    foreach ($file in (Get-ChildItem -LiteralPath "$sourceRoot\$dir" -Recurse -File -Filter "*.hx")) {
        if ($file.Name -eq "import.hx") { continue }
        $relative = $file.FullName.Substring($sourceRoot.Length + 1)
        $expectedPackage = ([System.IO.Path]::GetDirectoryName($relative)) -replace '[\\/]', '.'
        $packageMatch = [regex]::Match([System.IO.File]::ReadAllText($file.FullName), '(?m)^\s*package\s*([\w\.]*)\s*;')
        $declaredPackage = if ($packageMatch.Success) { $packageMatch.Groups[1].Value } else { "" }
        $module = ($relative -replace '\.hx$', '') -replace '[\\/]', '.'
        if (($ExcludeModules -contains $module) -or ($declaredPackage -ne $expectedPackage) -or (Test-EmptyModule $file.FullName $SourceDefines) -or (-not $Lua -and (Test-LuaDependent $file.FullName $SourceDefines))) {
            $ignored += "'$module'"
        }
    }
    if ($ignored.Count -gt 0) {
        $lines += "--macro include('$dir', true, [" + ($ignored -join ", ") + "])"
        Note ("{0}: {1} modules empty, lua-dependent or with a mismatched package, ignored by include" -f $dir, $ignored.Count)
    } else {
        $lines += "--macro include('$dir', true)"
    }
}
$lines += @(
    "--macro include('flxanimate', true, ['flxanimate.format.JsonParser', 'flxanimate.motion.easing.*', 'flxanimate.motion.TweenManager', 'flxanimate.animate.FlxSymbolDictionary'])",
    "--macro include('openfl')",
    "--macro include('lime', true, ['lime.tools.*', 'lime._internal.*'])",
    "--macro include('flixel', true, ['flixel.addons.editors.spine.*', 'flixel.addons.nape.*', 'flixel.system.macros.*', 'flixel.addons.tile.FlxRayCastTilemap', 'flixel.addons.plugin.screengrab.*'])",
    "-main $Main",
    "-D orbis",
    "-D ps4",
    "-D toolchain=orbis"
)
if (-not $NoGnm) { $lines += "-D orbis_gnm" }
$lines += ("-cpp " + (Slash $Cpp))
$joined = @($lines | Where-Object { $_ -match '^(-cp|-cpp|-D) .* (-cp|-cpp|-D|-main) ' })
if ($joined.Count -gt 0) { throw ("psych.hxml has merged lines: " + ($joined -join " || ")) }
$lines | Out-File -FilePath $Hxml -Encoding ascii
Note ("{0} lines, {1} libraries, {2} flags on" -f $lines.Count, $resolved.Count, $FlagsOn.Count)

Step "[3/6] Compiling Haxe -> C++ -> $Main.elf (the first build takes a long time)"
$stampFile = "$Cpp\toolchain.sha256"
$toolchainHash = (Get-FileHash -Algorithm SHA256 -LiteralPath "$Hxcpp\toolchain\orbis-toolchain.xml").Hash
$previousHash = if (Test-Path -LiteralPath $stampFile) { (Get-Content -LiteralPath $stampFile -Raw).Trim() } else { "" }
if (($Clean -or $previousHash -ne $toolchainHash) -and (Test-Path -LiteralPath "$Cpp\obj")) {
    Note "clearing the object cache"
    Remove-Item -Recurse -Force -LiteralPath "$Cpp\obj"
}
$Elf = "$Cpp\$Main.elf"
if (Test-Path -LiteralPath $Elf) { Remove-Item -Force -LiteralPath $Elf }
$start = Get-Date
$env:HXCPP_COMPILE_THREADS = [Environment]::ProcessorCount
Note ("compiling with {0} threads; compiler output follows" -f $env:HXCPP_COMPILE_THREADS)
Set-Location $Psych
Run "haxe" @($Hxml)
if (-not (Test-Path -LiteralPath $Elf)) { throw "$Main.elf was not produced in $Cpp" }
Set-Content -LiteralPath $stampFile -Value $toolchainHash -Encoding ascii
Note ("$Main.elf {0:N1} MB in {1:N1} min" -f ((Get-Item -LiteralPath $Elf).Length / 1MB), ((Get-Date) - $start).TotalMinutes)

Step "[4/6] Preparing package folder and eboot.bin"
if (Test-Path -LiteralPath $Stage) { Remove-Item -Recurse -Force -LiteralPath $Stage }
New-Item -ItemType Directory -Force -Path $Stage | Out-Null
Copy-Item -Recurse "$Native\assets\sce_sys" "$Stage\sce_sys"
Copy-Item -Recurse "$Native\assets\sce_module" "$Stage\sce_module"
$icon = "$Psych\art\icons\iconOG.png"
if (Test-Path -LiteralPath $icon) {
    Add-Type -AssemblyName System.Drawing
    $source = [System.Drawing.Image]::FromFile($icon)
    $bitmap = New-Object System.Drawing.Bitmap 512, 512
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $graphics.DrawImage($source, 0, 0, 512, 512)
    $graphics.Dispose()
    New-Item -ItemType Directory -Force -Path "$Stage\sce_sys" | Out-Null
    $bitmap.Save("$Stage\sce_sys\icon0.png", [System.Drawing.Imaging.ImageFormat]::Png)
    $bitmap.Dispose()
    $source.Dispose()
    Note "icon0.png from art\icons\iconOG.png"
}
$extraFiles = @()
$GeneratedCache = "$Out\shaders\cache.bin"
$NativeCache = "$Native\build\shaders\cache.bin"
$OrbisGlCache = "$Native\third_party\graphics\OrbisGL\OrbisGL\Shaders\Shaders.bin"
$cacheSource = $null
foreach ($candidate in @($GeneratedCache, $NativeCache, $OrbisGlCache)) {
    if (Test-Path -LiteralPath $candidate) { $cacheSource = $candidate; break }
}
if ($cacheSource) {
    New-Item -ItemType Directory -Force -Path "$Stage\shaders" | Out-Null
    Copy-Item -LiteralPath $cacheSource -Destination "$Stage\shaders\cache.bin"
    $extraFiles += "shaders/cache.bin"
    Note "shader cache from $cacheSource"
}
Set-Location $Stage
Run "$Tools\create-fself.exe" @("-in=$Elf", "-out=$Stage\$Main.oelf", "--eboot", "eboot.bin", "--paid", "0x3800000000000011")
if (-not (Test-Path -LiteralPath "$Stage\eboot.bin")) { throw "eboot.bin was not produced" }

Copy-Item -LiteralPath $Elf -Destination "$Out\PsychEngine.elf" -Force
Copy-Item -LiteralPath "$Stage\$Main.oelf" -Destination "$Out\PsychEngine.oelf" -Force
Copy-Item -LiteralPath "$Stage\eboot.bin" -Destination "$Out\eboot.bin" -Force
Note ("PsychEngine.elf {0:N1} MB, PsychEngine.oelf {1:N1} MB, eboot.bin {2:N1} MB in $Out" -f ((Get-Item -LiteralPath "$Out\PsychEngine.elf").Length / 1MB), ((Get-Item -LiteralPath "$Out\PsychEngine.oelf").Length / 1MB), ((Get-Item -LiteralPath "$Out\eboot.bin").Length / 1MB)) "Green"

Step "[5/6] Creating param.sfo and pkg.gp4"
$Sfo = "sce_sys\param.sfo"
$Pkg = "$Tools\PkgTool.Core.exe"
Run $Pkg @("sfo_new", $Sfo)
Run $Pkg @("sfo_setentry", $Sfo, "APP_TYPE", "--type", "Integer", "--maxsize", "4", "--value", "1")
Run $Pkg @("sfo_setentry", $Sfo, "APP_VER", "--type", "Utf8", "--maxsize", "8", "--value", $Version)
Run $Pkg @("sfo_setentry", $Sfo, "ATTRIBUTE", "--type", "Integer", "--maxsize", "4", "--value", "0")
Run $Pkg @("sfo_setentry", $Sfo, "CATEGORY", "--type", "Utf8", "--maxsize", "4", "--value", $Category)
Run $Pkg @("sfo_setentry", $Sfo, "CONTENT_ID", "--type", "Utf8", "--maxsize", "48", "--value", $ContentId)
Run $Pkg @("sfo_setentry", $Sfo, "DOWNLOAD_DATA_SIZE", "--type", "Integer", "--maxsize", "4", "--value", "0")
Run $Pkg @("sfo_setentry", $Sfo, "SYSTEM_VER", "--type", "Integer", "--maxsize", "4", "--value", "0")
Run $Pkg @("sfo_setentry", $Sfo, "TITLE", "--type", "Utf8", "--maxsize", "128", "--value", $Title)
Run $Pkg @("sfo_setentry", $Sfo, "TITLE_ID", "--type", "Utf8", "--maxsize", "12", "--value", $TitleId)
Run $Pkg @("sfo_setentry", $Sfo, "VERSION", "--type", "Utf8", "--maxsize", "8", "--value", $Version)

if (Test-Path -LiteralPath $Shad) { Remove-Item -Recurse -Force -LiteralPath $Shad }
New-Item -ItemType Directory -Force -Path $Shad | Out-Null
Copy-Item -LiteralPath "$Stage\eboot.bin" -Destination "$Shad\eboot.bin"
Copy-Item -LiteralPath "$Stage\$Main.oelf" -Destination "$Shad\PsychEngine.elf"
Copy-Item -Recurse "$Stage\sce_sys" "$Shad\sce_sys"
Copy-Item -Recurse "$Stage\sce_module" "$Shad\sce_module"
if (Test-Path -LiteralPath "$Stage\shaders") { Copy-Item -Recurse "$Stage\shaders" "$Shad\shaders" }
Note "shadPS4 folder: $Shad"

$files = @("eboot.bin", "sce_sys/param.sfo")
if (Test-Path "sce_sys\icon0.png") { $files += "sce_sys/icon0.png" }
if (Test-Path "sce_sys\about\right.sprx") { $files += "sce_sys/about/right.sprx" }
Get-ChildItem "sce_module" -File | ForEach-Object { $files += "sce_module/$($_.Name)" }
$files += $extraFiles
Run "$Tools\create-gp4.exe" @("-out", "pkg.gp4", "--content-id=$ContentId", "--files", ($files -join " "))

$gp4Path = Join-Path $Stage "pkg.gp4"
[xml]$gp4 = Get-Content -LiteralPath $gp4Path -Raw
$rootdir = $gp4.GetElementsByTagName("rootdir") | Select-Object -First 1
if (-not $rootdir) { throw "pkg.gp4 has no rootdir element" }
foreach ($file in $files) {
    $parts = $file -split "/"
    $parent = $rootdir
    for ($i = 0; $i -lt $parts.Length - 1; $i++) {
        $existing = $null
        foreach ($child in $parent.ChildNodes) {
            if ($child.Name -eq "dir" -and $child.GetAttribute("targ_name") -eq $parts[$i]) { $existing = $child; break }
        }
        if (-not $existing) {
            $existing = $gp4.CreateElement("dir", $rootdir.NamespaceURI)
            $existing.SetAttribute("targ_name", $parts[$i])
            [void]$parent.AppendChild($existing)
        }
        $parent = $existing
    }
}
$gp4.Save($gp4Path)

Step "[6/6] Building PKG"
Run $Pkg @("pkg_build", "pkg.gp4", ".")
$pkgFile = Get-ChildItem $Stage -Filter *.pkg | Select-Object -First 1
if (-not $pkgFile) { throw "PKG not found in $Stage" }
Move-Item -Force $pkgFile.FullName "$Out\$($pkgFile.Name)"

Set-Location $Psych
Write-Host ""
Write-Host "OK: $Out\$($pkgFile.Name)" -ForegroundColor Green
Write-Host "OK: $Out\PsychEngine.elf, $Out\PsychEngine.oelf, $Out\eboot.bin, $Shad" -ForegroundColor Green
Write-Host "Assets and mods are read from /data/PsychNative on the PS4." -ForegroundColor Green
Write-Host "Log: $LogOut"
