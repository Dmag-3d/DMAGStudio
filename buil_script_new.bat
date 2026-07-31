@echo off
setlocal

set build_type=Release

echo =====================================
echo Building Dependencies...
echo =====================================

cmake --build . --config %build_type% --target deps -- /m:1
if errorlevel 1 goto :error

echo.
echo =====================================
echo Building DMAG Studio...
echo =====================================

cmake --build . --config %build_type% --target ALL_BUILD -- /m:1
if errorlevel 1 goto :error

echo.
echo =====================================
echo BUILD COMPLETED SUCCESSFULLY
echo =====================================
goto :end

:error
echo.
echo =====================================
echo BUILD FAILED
echo =====================================
exit /b 1

:end
endlocal