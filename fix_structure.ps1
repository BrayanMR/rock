# Script para restaurar el archivo rocas_coordinador_page.dart
$filePath = "lib\coordinadores\pages\rocas_coordinador_page.dart"
$content = Get-Content $filePath -Encoding UTF8 -Raw

# Verificar si hay problemas con la estructura de la clase
$lines = Get-Content $filePath -Encoding UTF8

# Buscar líneas problemáticas y arreglar la estructura
$newContent = @()
$insideClass = $false
$braceCount = 0

for ($i = 0; $i -lt $lines.Length; $i++) {
    $line = $lines[$i]
    
    # Detectar el inicio de la clase
    if ($line -match "class _RocasCoordinadorPageState") {
        $insideClass = $true
        $braceCount = 0
    }
    
    # Contar llaves si estamos dentro de la clase
    if ($insideClass) {
        $braceCount += ($line.ToCharArray() | Where-Object { $_ -eq '{' }).Count
        $braceCount -= ($line.ToCharArray() | Where-Object { $_ -eq '}' }).Count
        
        # Si llegamos al final de la clase, terminar
        if ($braceCount -eq 0 -and $line -eq "}") {
            $newContent += $line
            break
        }
    }
    
    $newContent += $line
}

# Escribir el contenido corregido
$newContent | Out-File $filePath -Encoding UTF8
Write-Host "Archivo estructurado correctamente"
