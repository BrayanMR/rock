# Script para arreglar el archivo rocas_coordinador_page.dart
$filePath = "lib\coordinadores\pages\rocas_coordinador_page.dart"
$content = Get-Content $filePath -Encoding UTF8

# Encontrar las líneas problemáticas y eliminarlas
$newContent = @()
$skip = $false

for ($i = 0; $i -lt $content.Length; $i++) {
    $line = $content[$i]
    
    # Comenzar a omitir desde la línea del primer print problemático
    if ($line -match "print\('.*========== INICIANDO FILTROS") {
        $skip = $true
        continue
    }
    
    # Dejar de omitir cuando llegamos a la función _toggleAsistencia
    if ($line -match "Future<void> _toggleAsistencia") {
        $skip = $false
        $newContent += $line
        continue
    }
    
    # Si no estamos omitiendo, agregar la línea
    if (-not $skip) {
        $newContent += $line
    }
}

# Escribir el contenido corregido
$newContent | Out-File $filePath -Encoding UTF8
Write-Host "Archivo corregido exitosamente"
