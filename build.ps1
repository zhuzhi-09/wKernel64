# Builds out\wkernel64.exe. Needs the C++ build tools of Visual Studio 2022 with a Windows SDK, and git once, for Zydis.
#   build.ps1                     finds the build tools with vswhere, or takes the environment of a developer prompt
#   $env:WK_MSVC, $env:WK_WINSDK  where they are if that does not find them: ...\VC\Tools\MSVC\<version>, ...\Windows Kits\10
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$out = Join-Path $here 'out'
$deps = Join-Path $here 'deps'
New-Item -ItemType Directory -Force $out, $deps | Out-Null

function Run($exe) {
    & $exe @args
    if ($LASTEXITCODE -ne 0) { throw "$exe failed ($LASTEXITCODE)" }
}

# ---- The compiler ----
if ($env:WK_MSVC) {
    $kits = if ($env:WK_WINSDK) { $env:WK_WINSDK } else { "${env:ProgramFiles(x86)}\Windows Kits\10" }
    $v = Get-ChildItem "$kits\Include" -Directory | Where-Object { Test-Path "$($_.FullName)\um\Windows.h" } | Sort-Object { [version]$_.Name } | Select-Object -Last 1 -ExpandProperty Name
    if (!$v) { throw "no Windows SDK in $kits; set WK_WINSDK" }
    $env:INCLUDE = "$env:WK_MSVC\include;$kits\Include\$v\ucrt;$kits\Include\$v\shared;$kits\Include\$v\um"
    $env:LIB = "$env:WK_MSVC\lib\x64;$kits\Lib\$v\ucrt\x64;$kits\Lib\$v\um\x64"
    $env:PATH = "$env:WK_MSVC\bin\HostX64\x64;$kits\bin\$v\x64;$env:PATH"
} elseif (!($env:VSCMD_ARG_TGT_ARCH -eq 'x64' -and (Get-Command cl.exe -ErrorAction SilentlyContinue))) {
    $where = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
    $vs = if (Test-Path $where) { & $where -products * -latest -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath }
    if (!$vs) { throw 'No C++ build tools found. Install "Desktop development with C++" of the Visual Studio 2022 Build Tools, or set WK_MSVC and WK_WINSDK.' }
    cmd /c "`"$vs\VC\Auxiliary\Build\vcvars64.bat`" >nul && set" | ForEach-Object { $n, $x = $_ -split '=', 2; if ($n -in 'INCLUDE', 'LIB', 'LIBPATH', 'PATH') { Set-Item "env:$n" $x } }
}

# ---- Zydis, which decodes and encodes instructions, at a fixed commit ----
foreach ($d in @(
        @{ Name = 'zydis'; Url = 'https://github.com/zyantific/zydis.git'; Commit = 'bffbb610cfea643b98e87658b9058382f7522807' },
        @{ Name = 'zycore'; Url = 'https://github.com/zyantific/zycore-c.git'; Commit = '0b2432ced0884fd152b471d97ecf0258ff4d859f' })) {
    $to = Join-Path $deps $d.Name
    if (Test-Path "$to\include") { continue }
    Run git init -q $to
    Run git -C $to fetch -q --depth 1 $d.Url $d.Commit
    Run git -C $to -c core.autocrlf=false checkout -q FETCH_HEAD
}
# The formatter is not needed (and its String.c would clash with Zycore's String.obj).
$zydis = @(Get-ChildItem "$deps\zydis\src\*.c", "$deps\zycore\src\*.c", "$deps\zycore\src\API\*.c" |
    Where-Object { $_.Name -notmatch '^(Formatter|Disassembler)' -and !($_.Name -eq 'String.c' -and $_.DirectoryName -like '*zydis*') } |
    ForEach-Object { $_.FullName })

Push-Location $out
try {
    # High-entropy ASLR keeps Windows' own allocations out of the low 4 GiB, which the programs use.
    Run cl.exe /nologo /O2 /MT /MP /EHsc /std:c++20 /W3 /DZYDIS_STATIC_BUILD /DZYCORE_STATIC_BUILD `
        "/I$deps\zydis\include" "/I$deps\zycore\include" "/I$deps\zydis\src" `
        "$here\src\dbt.cpp" @zydis /Fe:wkernel64.exe user32.lib gdi32.lib /link /HIGHENTROPYVA /MANIFEST:EMBED "/MANIFESTINPUT:$here\src\wkernel64.manifest"
} finally { Pop-Location }
Write-Host "built: $out\wkernel64.exe"
