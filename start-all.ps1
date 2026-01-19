# Script de démarrage complet de la plateforme E-Learning
Write-Host "Démarrage de la plateforme E-Learning..." -ForegroundColor Green

# Vérifier les prérequis
Write-Host "Vérification des prérequis..." -ForegroundColor Yellow

# Vérifier Java
try {
    $javaVersion = java -version 2>&1 | Select-Object -First 1
    Write-Host "Java trouvé: $javaVersion" -ForegroundColor Green
} catch {
    Write-Host "Erreur: Java n'est pas installé ou pas dans le PATH" -ForegroundColor Red
    exit 1
}

# Vérifier Node.js
try {
    $nodeVersion = node --version
    Write-Host "Node.js trouvé: $nodeVersion" -ForegroundColor Green
} catch {
    Write-Host "Erreur: Node.js n'est pas installé ou pas dans le PATH" -ForegroundColor Red
    exit 1
}

# Vérifier Maven
try {
    $mavenVersion = mvn --version | Select-Object -First 1
    Write-Host "Maven trouvé: $mavenVersion" -ForegroundColor Green
} catch {
    Write-Host "Erreur: Maven n'est pas installé ou pas dans le PATH" -ForegroundColor Red
    exit 1
}

Write-Host "Prérequis vérifiés avec succès!" -ForegroundColor Green

# Démarrer Keycloak en arrière-plan
Write-Host "Démarrage de Keycloak..." -ForegroundColor Yellow
Start-Job -ScriptBlock {
    Set-Location $using:PWD
    powershell -ExecutionPolicy Bypass -File setup-keycloak.ps1
} -Name "Keycloak"

# Attendre que Keycloak soit prêt
Write-Host "Attente du démarrage de Keycloak..." -ForegroundColor Yellow
$ready = $false
$maxAttempts = 60
$attempt = 0

while (-not $ready -and $attempt -lt $maxAttempts) {
    try {
        $response = Invoke-WebRequest -Uri "http://localhost:8080" -TimeoutSec 5 -ErrorAction Stop
        if ($response.StatusCode -eq 200) {
            $ready = $true
            Write-Host "Keycloak est prêt!" -ForegroundColor Green
        }
    } catch {
        Write-Host "Tentative $attempt/$maxAttempts..." -ForegroundColor Gray
        Start-Sleep -Seconds 2
        $attempt++
    }
}

if (-not $ready) {
    Write-Host "Keycloak n'a pas pu démarrer correctement" -ForegroundColor Red
    exit 1
}

# Configurer Keycloak
Write-Host "Configuration de Keycloak..." -ForegroundColor Yellow
powershell -ExecutionPolicy Bypass -File configure-keycloak.ps1

# Démarrer le backend Spring Boot en arrière-plan
Write-Host "Démarrage du backend Spring Boot..." -ForegroundColor Yellow
Start-Job -ScriptBlock {
    Set-Location "$using:PWD\backend"
    mvn spring-boot:run
} -Name "SpringBoot"

# Attendre que le backend soit prêt
Write-Host "Attente du démarrage du backend..." -ForegroundColor Yellow
$backendReady = $false
$maxAttempts = 30
$attempt = 0

while (-not $backendReady -and $attempt -lt $maxAttempts) {
    try {
        $response = Invoke-WebRequest -Uri "http://localhost:8081/me" -TimeoutSec 5 -ErrorAction Stop
        if ($response.StatusCode -eq 401) {
            $backendReady = $true
            Write-Host "Backend Spring Boot est prêt!" -ForegroundColor Green
        }
    } catch {
        Write-Host "Tentative $attempt/$maxAttempts..." -ForegroundColor Gray
        Start-Sleep -Seconds 2
        $attempt++
    }
}

# Démarrer le frontend React
Write-Host "Démarrage du frontend React..." -ForegroundColor Yellow
Set-Location "frontend"
npm install
Start-Process powershell -ArgumentList "-NoExit", "-Command", "npm start"

Write-Host "`n=== Plateforme E-Learning démarrée avec succès! ===" -ForegroundColor Green
Write-Host "Frontend: http://localhost:3000" -ForegroundColor Cyan
Write-Host "Backend API: http://localhost:8081" -ForegroundColor Cyan
Write-Host "Console Keycloak: http://localhost:8080/admin" -ForegroundColor Cyan
Write-Host "`nUtilisateurs de test:" -ForegroundColor Cyan
Write-Host "  Étudiant: user1 / password" -ForegroundColor Cyan
Write-Host "  Administrateur: admin1 / password" -ForegroundColor Cyan
Write-Host "`nPour arrêter tous les services:" -ForegroundColor Yellow
Write-Host "Stop-Job -Name Keycloak, SpringBoot; Remove-Job -Name Keycloak, SpringBoot" -ForegroundColor Gray
