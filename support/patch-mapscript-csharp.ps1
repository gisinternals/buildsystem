param([Parameter(Mandatory = $true)][string]$SourceDir)

$csharp = Join-Path $SourceDir 'src\mapscript\csharp'
if (!(Test-Path -LiteralPath $csharp)) { return }

# SWIG 4 looks up csconstruct by struct type, not by constructor signature.
# Keep the parent alive while the managed child still references native data.
$module = Join-Path $csharp 'csmodule.i'
$source = [IO.File]::ReadAllText($module)
$patched = $source.Replace(' layerObj(mapObj map) %{: this(', ' struct layerObj %{: this(').
                   Replace(' classObj(layerObj layer) %{: this(', ' struct classObj %{: this(').
                   Replace(' styleObj(classObj parent_class) %{: this(', ' struct styleObj %{: this(')
if ($patched -cne $source) {
    [IO.File]::WriteAllText($module, $patched)
    # CMake tracks mapscript.i but not the included SWIG typemaps.
    (Get-Item (Join-Path $csharp '..\mapscript.i')).LastWriteTime = Get-Date
}

# Unoptimized CLR code keeps discarded remove* results alive across GC.Collect.
$cmake = Join-Path $csharp 'CMakeLists.txt'
$source = [IO.File]::ReadAllText($cmake)
$patched = $source.Replace('/r:mapscript_csharp.dll /out:RFC24.exe', '/optimize+ /r:mapscript_csharp.dll /out:RFC24.exe')
if ($patched -cne $source) {
    [IO.File]::WriteAllText($cmake, $patched)
}
