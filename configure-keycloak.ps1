# Script de configuration automatique de Keycloak
Add-Type -AssemblyName System.Web

Write-Host "Configuration de Keycloak..." -ForegroundColor Green

# Attendre que Keycloak soit démarré
Write-Host "Attente du démarrage de Keycloak..." -ForegroundColor Yellow
$ready = $false
$maxAttempts = 30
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

# Obtenir le token d'admin
Write-Host "Obtention du token d'administration..." -ForegroundColor Yellow
$tokenResponse = Invoke-RestMethod -Uri "http://localhost:8080/realms/master/protocol/openid-connect/token" -Method POST -Body @{
    client_id = "admin-cli"
    username = "admin"
    password = "admin123"
    grant_type = "password"
} -ContentType "application/x-www-form-urlencoded"

$adminToken = $tokenResponse.access_token
$headers = @{
    "Authorization" = "Bearer $adminToken"
    "Content-Type" = "application/json"
}

# Créer le realm elearning-realm
Write-Host "Création du realm elearning-realm..." -ForegroundColor Yellow
$realmBody = @{
    realm = "elearning-realm"
    enabled = $true
    displayName = "E-Learning Realm"
    registrationAllowed = $true
    loginWithEmailAllowed = $true
    duplicateEmailsAllowed = $false
    resetPasswordAllowed = $true
    editUsernameAllowed = $true
    bruteForceProtected = $true
} | ConvertTo-Json -Depth 10

try {
    Invoke-RestMethod -Uri "http://localhost:8080/admin/realms" -Method POST -Headers $headers -Body $realmBody
    Write-Host "Realm créé avec succès!" -ForegroundColor Green
} catch {
    Write-Host "Le realm existe déjà ou erreur de création" -ForegroundColor Yellow
}

# Créer les rôles
Write-Host "Création des rôles..." -ForegroundColor Yellow

$roles = @("ROLE_STUDENT", "ROLE_ADMIN")
foreach ($role in $roles) {
    $roleBody = @{
        name = $role
        description = "Rôle $role pour la plateforme e-learning"
    } | ConvertTo-Json

    try {
        Invoke-RestMethod -Uri "http://localhost:8080/admin/realms/elearning-realm/roles" -Method POST -Headers $headers -Body $roleBody
        Write-Host "Rôle $role créé avec succès!" -ForegroundColor Green
    } catch {
        Write-Host "Le rôle $role existe déjà ou erreur de création" -ForegroundColor Yellow
    }
}

# Créer le client react-client
Write-Host "Création du client react-client..." -ForegroundColor Yellow
$clientBody = @{
    clientId = "react-client"
    name = "React Client"
    description = "Client React pour l'application e-learning"
    enabled = $true
    clientAuthenticatorType = "client-secret"
    secret = ""
    redirectUris = @("http://localhost:3000/*")
    webOrigins = @("http://localhost:3000")
    publicClient = $true
    directAccessGrantsEnabled = $true
    serviceAccountsEnabled = $false
    standardFlowEnabled = $true
    implicitFlowEnabled = $false
    bearerOnly = $false
    consentRequired = $false
    fullScopeAllowed = $false
    protocol = "openid-connect"
    attributes = @{
        "saml.assertion.signature" = "false"
        "saml.multivalued.roles" = "false"
        "saml.force.post.binding" = "false"
        "saml.encrypt" = "false"
        "saml.server.signature" = "false"
        "saml.server.signature.keyinfo.ext" = "false"
        "exclude.session.state.from.auth.response" = "false"
        "saml_force_name_id_format" = "false"
        "saml.client.signature" = "false"
        "tls.client.certificate.bound.access.tokens" = "false"
        "saml.authnstatement" = "false"
        "display.on.consent.screen" = "false"
        "saml.onetimeuse.condition" = "false"
    }
} | ConvertTo-Json -Depth 10

try {
    Invoke-RestMethod -Uri "http://localhost:8080/admin/realms/elearning-realm/clients" -Method POST -Headers $headers -Body $clientBody
    Write-Host "Client react-client créé avec succès!" -ForegroundColor Green
} catch {
    Write-Host "Le client existe déjà ou erreur de création" -ForegroundColor Yellow
}

# Créer les utilisateurs
Write-Host "Création des utilisateurs..." -ForegroundColor Yellow

# Utilisateur user1 (étudiant)
$user1Body = @{
    username = "user1"
    firstName = "Étudiant"
    lastName = "Test"
    email = "user1@elearning.com"
    enabled = $true
    credentials = @(
        @{
            type = "password"
            value = "password"
            temporary = $false
        }
    )
} | ConvertTo-Json -Depth 10

try {
    $user1Response = Invoke-RestMethod -Uri "http://localhost:8080/admin/realms/elearning-realm/users" -Method POST -Headers $headers -Body $user1Body
    Write-Host "Utilisateur user1 créé avec succès!" -ForegroundColor Green
    
    # Ajouter le rôle ROLE_STUDENT à user1
    Start-Sleep -Seconds 2
    $user1Id = (Invoke-RestMethod -Uri "http://localhost:8080/admin/realms/elearning-realm/users?username=user1" -Headers $headers)[0].id
    $studentRoleId = (Invoke-RestMethod -Uri "http://localhost:8080/admin/realms/elearning-realm/roles/ROLE_STUDENT" -Headers $headers).id
    
    $roleMappingBody = @(@{
        id = $studentRoleId
        name = "ROLE_STUDENT"
    }) | ConvertTo-Json -Depth 10
    
    Invoke-RestMethod -Uri "http://localhost:8080/admin/realms/elearning-realm/users/$user1Id/role-mappings/realm" -Method POST -Headers $headers -Body $roleMappingBody
    Write-Host "Rôle ROLE_STUDENT attribué à user1!" -ForegroundColor Green
} catch {
    Write-Host "L'utilisateur user1 existe déjà ou erreur de création" -ForegroundColor Yellow
}

# Utilisateur admin1 (administrateur)
$admin1Body = @{
    username = "admin1"
    firstName = "Admin"
    lastName = "Test"
    email = "admin1@elearning.com"
    enabled = $true
    credentials = @(
        @{
            type = "password"
            value = "password"
            temporary = $false
        }
    )
} | ConvertTo-Json -Depth 10

try {
    Invoke-RestMethod -Uri "http://localhost:8080/admin/realms/elearning-realm/users" -Method POST -Headers $headers -Body $admin1Body
    Write-Host "Utilisateur admin1 créé avec succès!" -ForegroundColor Green
    
    # Ajouter le rôle ROLE_ADMIN à admin1
    Start-Sleep -Seconds 2
    $admin1Id = (Invoke-RestMethod -Uri "http://localhost:8080/admin/realms/elearning-realm/users?username=admin1" -Headers $headers)[0].id
    $adminRoleId = (Invoke-RestMethod -Uri "http://localhost:8080/admin/realms/elearning-realm/roles/ROLE_ADMIN" -Headers $headers).id
    
    $roleMappingBody = @(@{
        id = $adminRoleId
        name = "ROLE_ADMIN"
    }) | ConvertTo-Json -Depth 10
    
    Invoke-RestMethod -Uri "http://localhost:8080/admin/realms/elearning-realm/users/$admin1Id/role-mappings/realm" -Method POST -Headers $headers -Body $roleMappingBody
    Write-Host "Rôle ROLE_ADMIN attribué à admin1!" -ForegroundColor Green
} catch {
    Write-Host "L'utilisateur admin1 existe déjà ou erreur de création" -ForegroundColor Yellow
}

Write-Host "`nConfiguration de Keycloak terminée!" -ForegroundColor Green
Write-Host "URL de la console d'administration: http://localhost:8080/admin" -ForegroundColor Cyan
Write-Host "Utilisateur: admin / Mot de passe: admin123" -ForegroundColor Cyan
Write-Host "Utilisateurs créés:" -ForegroundColor Cyan
Write-Host "  - user1 (étudiant): password" -ForegroundColor Cyan
Write-Host "  - admin1 (administrateur): password" -ForegroundColor Cyan
Write-Host "Realm: elearning-realm" -ForegroundColor Cyan
Write-Host "Client: react-client" -ForegroundColor Cyan
