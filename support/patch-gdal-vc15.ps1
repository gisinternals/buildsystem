param([Parameter(Mandatory = $true)][string]$SourceDir)

# MSVC 19.16 crashes on [[maybe_unused]] preceding a structured binding.
$header = Join-Path $SourceDir 'apps\argparse\argparse.hpp'
if (Test-Path -LiteralPath $header) {
    $source = [IO.File]::ReadAllText($header)
    $patched = $source.Replace('for ([[maybe_unused]] const auto &[', 'for (const auto &[')
    if ($source -cne $patched) {
        [IO.File]::WriteAllText($header, $patched)
    }
}

# The v141 STL does not provide these through transitive includes.
foreach ($file in 'apps\gdalalg_raster_calc.cpp', 'apps\gdalalg_vector_make_point.cpp', 'apps\gdalalg_raster_tile.h',
                  'frmts\stacit\stacitdataset.cpp', 'frmts\stacta\stactadataset.cpp',
                  'frmts\wmts\wmtsdrivercore.cpp', 'frmts\vrt\pixelfunctions.cpp',
                  'frmts\vrt\vrtexpression_muparser.cpp', 'frmts\mrf\QB3_band.cpp',
                  'ogr\ogrsf_frmts\adbc\ogradbcdataset.cpp', 'ogr\ogrsf_frmts\wfs\ogrwfsdriver.cpp',
                  'ogr\ogrsf_frmts\gmlas\ogrgmlasdrivercore.cpp', 'ogr\ogrsf_frmts\nas\ogrnasdriver.cpp') {
    $path = Join-Path $SourceDir $file
    if (!(Test-Path -LiteralPath $path)) { continue }
    $include = if ($file -like '*gdalalg_raster_tile.h') { '#include <atomic>' } else { '#include <cctype>' }
    $source = [IO.File]::ReadAllText($path)
    if (!$source.Contains($include)) {
        $first = $source.IndexOf('#include ')
        if ($first -lt 0) { throw "Missing include block in $path" }
        [IO.File]::WriteAllText($path, $source.Insert($first, $include + [Environment]::NewLine))
    }
}

$path = Join-Path $SourceDir 'frmts\nitf\rpftocwriter.cpp'
if (Test-Path -LiteralPath $path) {
    $source = [IO.File]::ReadAllText($path)
    $patched = $source.Replace('for ([[maybe_unused]] ', 'for (')
    if ($source -cne $patched) { [IO.File]::WriteAllText($path, $patched) }
}

# v141 still looks up the four-vector method in the discarded branch.
foreach ($file in 'rpfframewriter.cpp', 'kdtree_vq_cadrg.h') {
    $path = Join-Path $SourceDir "frmts\nitf\$file"
    if (!(Test-Path -LiteralPath $path)) { continue }
    $source = [IO.File]::ReadAllText($path)
    $anchor = 'static constexpr bool hasComputeFourSquaredDistances = false;'
    $context = 'CADRG_RGB_Type'
    if ($file -eq 'kdtree_vq_cadrg.h') {
        $context = 'ColorTableBased4x4Pixels'
        $anchor = 'static constexpr bool hasComputeFourSquaredDistances /* specialize */ =' + [Environment]::NewLine + '        false;'
        if (!$source.Contains($anchor)) { $anchor = $anchor.Replace([Environment]::NewLine, [string][char]10) }
    }
    if ($source.Contains($anchor) -and !$source.Contains('const ' + $context + ' &ctx) const')) {
        $method = @'
    void compute_four_squared_distances(
        const std::array<const Vector *const, 4> &others,
        std::array<int, 4> &distances, const CADRG_RGB_Type &ctx) const
    {
        for (size_t i = 0; i < others.size(); ++i)
            distances[i] = squared_distance(*others[i], ctx);
    }
'@
        $method = $method.Replace('CADRG_RGB_Type', $context)
        [IO.File]::WriteAllText($path, $source.Replace($anchor, $anchor + [Environment]::NewLine + $method))
    }
}

# MSVC 19.16 attempts deduction in a discarded if constexpr branch on Win32.
$path = Join-Path $SourceDir 'apps\gdalalg_raster_compare.cpp'
if (Test-Path -LiteralPath $path) {
    $source = [IO.File]::ReadAllText($path)
    $patched = $source.Replace('std::min(nValCount - 1,', 'std::min<size_t>(nValCount - 1,')
    if ($source -cne $patched) {
        [IO.File]::WriteAllText($path, $patched)
    }
}
