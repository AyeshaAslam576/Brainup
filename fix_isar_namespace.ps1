# Script to fix isar_flutter_libs namespace issue
# Run this script as Administrator

$isarPath = "$env:LOCALAPPDATA\Pub\Cache\hosted\pub.dev\isar_flutter_libs-3.1.0+1\android\build.gradle"

if (Test-Path $isarPath) {
    Write-Host "Found isar_flutter_libs build.gradle at: $isarPath"
    
    $content = Get-Content $isarPath -Raw
    
    if ($content -notmatch "namespace\s*['\`"]") {
        Write-Host "Adding namespace to isar_flutter_libs build.gradle..."
        
        # Add namespace after android { block
        $content = $content -replace "(android\s*\{)", "`$1`n    namespace 'dev.isar.isar_flutter_libs'"
        
        # Make file writable
        $file = Get-Item $isarPath
        $file.IsReadOnly = $false
        
        # Write the modified content
        Set-Content -Path $isarPath -Value $content -NoNewline
        
        Write-Host "✓ Successfully added namespace to isar_flutter_libs"
        Write-Host "Please run 'flutter clean' and then 'flutter pub get'"
    } else {
        Write-Host "Namespace already exists in build.gradle"
    }
} else {
    Write-Host "ERROR: isar_flutter_libs build.gradle not found at: $isarPath"
    Write-Host "Please run 'flutter pub get' first to download the package"
}
