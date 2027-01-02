param(
    [Parameter(Mandatory = $true)][string]$Compiler,
    [Parameter(Mandatory = $true)][string]$Version
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
foreach ($sdk in "release-$Compiler", "release-$Compiler-x64") {
    $dll = Join-Path $root "$sdk\bin\gdal.dll"
    if (!(Test-Path -LiteralPath $dll -PathType Leaf)) {
        throw "Missing GDAL SDK file: $dll"
    }
    $actual = (Get-Item -LiteralPath $dll).VersionInfo.ProductVersion
    if ($actual -ne $Version) {
        throw "Expected GDAL $Version in $dll, found '$actual'. Build vc17 rel before vc17x64 rel."
    }
}
