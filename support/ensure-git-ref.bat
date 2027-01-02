@echo off
rem Run in the dependency clone. Keep cached tags, branches and commit IDs usable offline.
git rev-parse --verify --quiet "%~1^{commit}" >nul
if not errorlevel 1 exit /b 0

echo Fetching missing dependency tag %~1 from origin in %CD%
git fetch --no-tags origin "refs/tags/%~1:refs/tags/%~1"
exit /b %errorlevel%
