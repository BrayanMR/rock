# Script para ejecutar pruebas de calidad
# Uso: ./run_tests.ps1

Write-Host "========================================" -ForegroundColor Green
Write-Host "  PRUEBAS DE CALIDAD - SOMOS ROCAS APP" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""

# Verificar que flutter está instalado
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    Write-Host "❌ Error: Flutter no está instalado o no está en el PATH" -ForegroundColor Red
    exit 1
}

Write-Host "📦 Obteniendo dependencias..." -ForegroundColor Yellow
flutter pub get

Write-Host ""
Write-Host "🧪 Ejecutando pruebas unitarias..." -ForegroundColor Yellow
Write-Host "  - Pruebas de fecha viernes" -ForegroundColor Cyan
Write-Host "  - Pruebas de caché de asistencia" -ForegroundColor Cyan
Write-Host "  - Pruebas de búsqueda y filtros" -ForegroundColor Cyan
Write-Host ""

# Ejecutar todos los tests
flutter test --coverage

if ($LASTEXITCODE -eq 0) {
    Write-Host ""
    Write-Host "✅ TODAS LAS PRUEBAS PASARON" -ForegroundColor Green
    Write-Host ""
    Write-Host "📊 Información de cobertura:" -ForegroundColor Yellow
    Write-Host "  - Archivo: coverage/lcov.info" -ForegroundColor Gray
    Write-Host ""
} else {
    Write-Host ""
    Write-Host "❌ ALGUNAS PRUEBAS FALLARON" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "✨ Script completado exitosamente" -ForegroundColor Green
