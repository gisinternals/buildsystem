param(
    [Parameter(Mandatory = $true)]
    [string]$SourceDir
)

$cmakeFile = Join-Path $SourceDir 'swig\csharp\CMakeLists.txt'
if (-not (Test-Path -LiteralPath $cmakeFile)) {
    throw "GDAL C# CMake file was not found: $cmakeFile"
}

$needle = '    if ( "${_CSHARP_APPLICATION_SDK_NUMBER}" IN_LIST DOTNET_SDKS )'
$replacement = @'
    file(GLOB _CSHARP_APPLICATION_TARGETING_PACKS
      "$ENV{ProgramFiles}/dotnet/packs/Microsoft.NETCore.App.Ref/${_CSHARP_APPLICATION_SDK_NUMBER}.*")
    if ( "${_CSHARP_APPLICATION_SDK_NUMBER}" IN_LIST DOTNET_SDKS OR _CSHARP_APPLICATION_TARGETING_PACKS )
'@.TrimEnd()

$content = [IO.File]::ReadAllText($cmakeFile)
$patched = $content
# Newer GDAL checks compatible runtimes instead of requiring an exact SDK.
$usesRuntimeCheck = $content.Contains('foreach(RT IN LISTS DOTNET_RUNTIMES)') -and
    $content.Contains('if(RT VERSION_GREATER_EQUAL _CSHARP_APPLICATION_TFM_NUMBER)')
if (!$usesRuntimeCheck -and !$content.Contains('_CSHARP_APPLICATION_TARGETING_PACKS')) {
    if (!$content.Contains($needle)) {
        throw "Expected GDAL C# SDK check was not found in $cmakeFile"
    }
    $patched = $content.Replace($needle, $replacement)
}

# Keep GDAL's local package source and cache private to each compiler build.
# The upstream helper otherwise modifies the user's NuGet sources.
$register = 'dotnet_register_local_repository("local" ${_DN_REPO_PATH})'
$localFeed = @'
file(WRITE "${CMAKE_CURRENT_BINARY_DIR}/NuGet.Config"
    "<configuration><packageSources><add key=\"local\" value=\".\" /></packageSources></configuration>")
  set(NUGET_CACHE_PATH "${CMAKE_BINARY_DIR}/nuget-packages")
'@
$patched = $patched.Replace($register, $localFeed.TrimEnd())
if ($patched -cne $content) {
    [IO.File]::WriteAllText($cmakeFile, $patched, [Text.UTF8Encoding]::new($false))
}
