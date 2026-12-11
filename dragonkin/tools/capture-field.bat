@echo off
setlocal
pushd "%~dp0\..\.."
if errorlevel 1 exit /b 1

if not exist ".output" mkdir ".output"

".tools\cmake\distribution\bin\cmake.exe" -S dragonkin -B dragonkin\build -G Ninja
if errorlevel 1 goto :failed

".tools\ninja\ninja.exe" -C dragonkin\build
if errorlevel 1 goto :failed

for /f "tokens=2 delims==" %%P in ('findstr /b "Python3_EXECUTABLE:" dragonkin\build\CMakeCache.txt') do set "PYTHON=%%P"
if not defined PYTHON (
	echo Could not find Python3_EXECUTABLE in dragonkin\build\CMakeCache.txt
	goto :failed
)

"%PYTHON%" "dragonkin\tools\run_mesen_capture.py" --mesen ".tools\mesence\Mesen.exe" --script "dragonkin\tools\mesen_field_capture.lua" --rom "dragonkin\build\dragonkin.sfc" --settings "%USERPROFILE%\Documents\MesenCE\settings.json" --title-output ".output\title-capture.png" --output ".output\field-capture.png" --movement-dir ".output" --movement-log ".output\field-movement.log" --log ".output\field-capture.log" --timeout 30
if errorlevel 1 goto :failed
echo Title, field, and directional movement screenshots are in .output
popd
exit /b 0

:failed
set "BUILD_EXIT=%ERRORLEVEL%"
popd
exit /b %BUILD_EXIT%
