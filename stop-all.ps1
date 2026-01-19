# Script d'arrêt de tous les services
Write-Host "Arrêt de la plateforme E-Learning..." -ForegroundColor Yellow

# Arrêter les jobs PowerShell
Write-Host "Arrêt des services Keycloak et Spring Boot..." -ForegroundColor Yellow
try {
    Stop-Job -Name "Keycloak" -ErrorAction SilentlyContinue
    Stop-Job -Name "SpringBoot" -ErrorAction SilentlyContinue
    Remove-Job -Name "Keycloak" -ErrorAction SilentlyContinue
    Remove-Job -Name "SpringBoot" -ErrorAction SilentlyContinue
    Write-Host "Services arrêtés avec succès" -ForegroundColor Green
} catch {
    Write-Host "Erreur lors de l'arrêt des services: $_" -ForegroundColor Red
}

# Tuer les processus Node.js (React)
Write-Host "Arrêt du processus Node.js..." -ForegroundColor Yellow
try {
    Get-Process -Name "node" -ErrorAction SilentlyContinue | Stop-Process -Force
    Write-Host "Processus Node.js arrêté" -ForegroundColor Green
} catch {
    Write-Host "Aucun processus Node.js trouvé" -ForegroundColor Gray
}

# Tuer les processus Java (Keycloak/Spring Boot)
Write-Host "Arrêt des processus Java..." -ForegroundColor Yellow
try {
    Get-Process -Name "java" -ErrorAction SilentlyContinue | Stop-Process -Force
    Write-Host "Processus Java arrêtés" -ForegroundColor Green
} catch {
    Write-Host "Aucun processus Java trouvé" -ForegroundColor Gray
}

Write-Host "Tous les services ont été arrêtés!" -ForegroundColor Green
