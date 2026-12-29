# ============================================================
#  serve.ps1 — Levanta el sitio Jekyll localmente
#  Uso: desde PowerShell en la raiz del repo
#       .\serve.ps1
#  Opciones:
#       .\serve.ps1 -NoBrowser   (no abre el navegador)
#       .\serve.ps1 -Port 4001   (cambia el puerto)
# ============================================================

param(
    [int]   $Port      = 4000,
    [switch]$NoBrowser = $false
)

$RubyBin = "C:\Ruby33-x64\bin"
$env:PATH = "$RubyBin;$env:PATH"

# Verificar bundle
if (-not (Get-Command bundle -ErrorAction SilentlyContinue)) {
    Write-Error "No se encontro 'bundle'. Verifica que Ruby este instalado en $RubyBin"
    exit 1
}

$url = "http://127.0.0.1:$Port"

Write-Host ""
Write-Host "  Iniciando servidor Jekyll local..." -ForegroundColor Cyan
Write-Host "  Sitio disponible en: $url" -ForegroundColor Green
Write-Host "  Posts futuros: habilitados | Ctrl+C para detener"
Write-Host ""

# Abrir navegador en segundo plano tras 6 segundos
if (-not $NoBrowser) {
    Start-Job -ScriptBlock {
        param($u) Start-Sleep 6; Start-Process $u
    } -ArgumentList $url | Out-Null
}

bundle exec jekyll serve --drafts --future --livereload --incremental --host 127.0.0.1 --port $Port
