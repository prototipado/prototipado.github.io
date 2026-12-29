@echo off
:: ============================================================
::  serve.bat — Levanta el sitio Jekyll localmente
::  Uso: doble clic o desde la terminal en la raiz del repo
:: ============================================================

setlocal

:: -- Ruta a Ruby (ajustar si Ruby esta instalado en otro lugar)
set RUBY_BIN=C:\Ruby33-x64\bin
set PATH=%RUBY_BIN%;%PATH%

:: -- Verificar que bundle existe
where bundle >nul 2>&1
if errorlevel 1 (
    echo [ERROR] No se encontro 'bundle'. Verifica que Ruby este en %RUBY_BIN%
    pause
    exit /b 1
)

echo.
echo  Iniciando servidor Jekyll local...
echo  El sitio estara disponible en: http://127.0.0.1:4000
echo  Posts futuros: habilitados  ^|  Ctrl+C para detener
echo.

:: Abrir el navegador luego de 6 segundos (en segundo plano)
start "" cmd /c "timeout /t 6 >nul && start http://127.0.0.1:4000"

bundle exec jekyll serve --drafts --future --livereload --incremental --host 127.0.0.1 --port 4000

endlocal

