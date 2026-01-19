# Script d'installation et de démarrage de Keycloak
Set-Location $PSScriptRoot

Write-Host "Téléchargement de Keycloak..." -ForegroundColor Green

# Télécharger Keycloak
if (-not (Test-Path "keycloak-23.0.0.zip")) {
    Invoke-WebRequest -Uri "https://github.com/keycloak/keycloak/releases/download/23.0.0/keycloak-23.0.0.zip" -OutFile "keycloak-23.0.0.zip"
    Write-Host "Keycloak téléchargé avec succès" -ForegroundColor Green
} else {
    Write-Host "Keycloak déjà téléchargé" -ForegroundColor Yellow
}

# Extraire Keycloak
if (-not (Test-Path "keycloak-23.0.0")) {
    Expand-Archive -Path "keycloak-23.0.0.zip" -DestinationPath "."
    Write-Host "Keycloak extrait avec succès" -ForegroundColor Green
} else {
    Write-Host "Keycloak déjà extrait" -ForegroundColor Yellow
}

# Créer un utilisateur admin
if (-not (Test-Path "keycloak-23.0.0\conf\keycloak.conf")) {
    Copy-Item "keycloak-23.0.0\conf\keycloak.conf.example" "keycloak-23.0.0\conf\keycloak.conf"
    Add-Content "keycloak-23.0.0\conf\keycloak.conf" "`nkc.spi-admin-user-create=true"
    Add-Content "keycloak-23.0.0\conf\keycloak.conf" "`nkc.spi-admin-user-username=admin"
    Add-Content "keycloak-23.0.0\conf\keycloak.conf" "`nkc.spi-admin-user-password=admin123"
    Write-Host "Configuration admin créée" -ForegroundColor Green
}

Write-Host "Démarrage de Keycloak..." -ForegroundColor Green
Write-Host "Keycloak sera disponible sur http://localhost:8080" -ForegroundColor Cyan
Write-Host "Utilisateur: admin / Mot de passe: admin123" -ForegroundColor Cyan

# Démarrer Keycloak
Set-Location "keycloak-23.0.0\bin"
.\kc.bat start-dev
