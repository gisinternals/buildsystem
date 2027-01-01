@echo off
setlocal EnableExtensions DisableDelayedExpansion
cd /d "%~dp0" || exit /b 1

set "compiler=vc18"
set "vcvars=%VCVARS_VC18%"
if not defined vcvars set "vcvars=C:\Program Files\Microsoft Visual Studio\18\Community\VC\Auxiliary\Build\vcvars32.bat"
if /I "%~1"=="x64" (
    set "compiler=vc18x64"
    set "vcvars=%VCVARS_VC18X64%"
    if not defined VCVARS_VC18X64 set "vcvars=C:\Program Files\Microsoft Visual Studio\18\Community\VC\Auxiliary\Build\vcvars64.bat"
    shift
)

if /I "%~1"=="nuget" (
    echo Use makevc17x64.bat nuget for NuGet packaging.
    exit /b 2
)
if /I "%~1"=="mapmanager" exit /b 0
if not "%~1"=="" if /I not "%~1"=="dev" if /I not "%~1"=="stable" if /I not "%~1"=="rel" (
    echo Usage: make%compiler%.bat [dev^|stable^|rel]
    exit /b 2
)

call "%vcvars%" || exit /b 1
call setversions.bat || exit /b 1
if /I "%~1"=="stable" goto stable
if /I "%~1"=="rel" goto rel

set logid=%compiler%-dev
set gdal-dir=gdal
set ms-dir=mapserver
set msautotest-dir=msautotest
set pkg-version=gdal-mapserver
set MAPSERVER_BRANCH=main
set MAPCACHE_BRANCH=main
set GDAL_BRANCH=master
set gdal-tag=%gdal_dev_tag%

cmd /C makepackage-cmake.bat || exit /b 1

if /I "%~1"=="dev" exit /b 0

:stable

set logid=%compiler%-stable-%gdal_version%-%ms_version%
set gdal-dir=gdal-%gdal_version%
set ms-dir=mapserver-%ms_version%
set msautotest-dir=msautotest-%ms_version%
set pkg-version=gdal-%gdal_major%-%gdal_minor%-%ms-dir%
set MAPSERVER_BRANCH=branch-%ms_version%
set MAPCACHE_BRANCH=branch-%mapcache_major%-%mapcache_minor%
set GDAL_BRANCH=release/%gdal_major%.%gdal_minor%
set gdal-tag=%gdal_stable_tag%

cmd /C makepackage-cmake.bat || exit /b 1

set logid=%compiler%-sdk
set ms-dir=mapserver-%ms_version%

set nmakecmd=package-dev INSTALL_DIR=C:\Inetpub\wwwroot\sdk\downloads
set cmdname=Packaging-dev
for /f "tokens=1-8 delims=:.,-/ " %%a in ("%date% %time%") do set id=%%a%%b%%c-%%d-%%e-%%f-%%g-%%h-%logid%
echo %date% %time%: %cmdname% started ^&nbsp^<a href="%compiler%-%id%.txt"^>stdout^</a^>^&nbsp^<a href="%compiler%-%id%-err.txt"^>stderr^</a^>^&nbsp >>C:\Inetpub\wwwroot\sdk\build-output\%logid%.html
nmake %nmakecmd% >C:\Inetpub\wwwroot\sdk\build-output\%compiler%-%id%.txt 2>C:\Inetpub\wwwroot\sdk\build-output\%compiler%-%id%-err.txt
IF ERRORLEVEL 1 (
echo ^<span style="background-color:Red;color:Black;font-weight:bold"^>%cmdname% Failed^</span^> >C:\Inetpub\wwwroot\sdk\build-output\status-%logid%.html
echo ^<span style="background-color:Red;color:Black;font-weight:bold"^>Failed^</span^>^<br/^> >>C:\Inetpub\wwwroot\sdk\build-output\%logid%.html
exit /b 1
) else (
echo ^<span style="background-color:Lime;color:Black;font-weight:bold"^>%cmdname% OK^</span^> >C:\Inetpub\wwwroot\sdk\build-output\status-%logid%.html
echo ^<span style="background-color:Lime;color:Black;font-weight:bold"^>Success^</span^>^<br/^> >>C:\Inetpub\wwwroot\sdk\build-output\%logid%.html
)

echo ^<span style="background-color:Lime;color:Black;font-weight:bold"^>finished on %date% %time%^</span^> >C:\Inetpub\wwwroot\sdk\build-output\status-%logid%.html

echo ^<hr/^> >>C:\Inetpub\wwwroot\sdk\build-output\%logid%.html

exit /b 0

:rel

set logid=%compiler%-released-%gdal_version%-%ms_version%%variant%
set gdal-dir=gdal-%gdal_version%
set ms-dir=mapserver-%ms_version%
set msautotest-dir=msautotest-%ms_version%
set pkg-version=gdal-%gdal_major%-%gdal_minor%-%gdal_rel%-mapserver-%ms_version%-%ms_rel%%variant%
set MAPSERVER_BRANCH=rel-%ms_version%-%ms_rel%
set MAPCACHE_BRANCH=rel-%mapcache_major%-%mapcache_minor%-%mapcache_rel%
set GDAL_BRANCH=v%gdal_major%.%gdal_minor%.%gdal_rel%
set gdal-tag=%gdal_stable_tag%

echo %pkg-version%

cmd /C makepackage-cmake.bat || exit /b 1

exit /b 0
