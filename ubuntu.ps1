# Ubuntu 24.04 (x86_64) in this console. The first time it builds the program and downloads Ubuntu.
#   .\ubuntu.ps1                       interactive bash
#   .\ubuntu.ps1 /bin/bash -c "ls /"   runs a command
$ErrorActionPreference = 'Stop'
$exe = Join-Path $PSScriptRoot 'out\wkernel64.exe'
$rootfs = Join-Path $PSScriptRoot 'ubuntu'
if (-not (Test-Path -LiteralPath $exe)) { & (Join-Path $PSScriptRoot 'build.ps1') }
if (-not (Test-Path -LiteralPath (Join-Path $rootfs '.wkernel-symlinks.tsv'))) { & (Join-Path $PSScriptRoot 'tools\fetch-ubuntu.ps1') -To $rootfs }
if ($args.Count) { & $exe --rootfs $rootfs @args } else { & $exe --rootfs $rootfs /bin/bash -il }
exit $LASTEXITCODE
