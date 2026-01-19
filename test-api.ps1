# Script de test des API avec Postman/PowerShell
Write-Host "Test des API de la plateforme E-Learning..." -ForegroundColor Green

# Base URLs
$KEYCLOAK_URL = "http://localhost:8080"
$BACKEND_URL = "http://localhost:8081"
$REALM = "elearning-realm"
$CLIENT_ID = "react-client"

# Fonction pour obtenir un token
function Get-Token($username, $password) {
    try {
        $response = Invoke-RestMethod -Uri "$KEYCLOAK_URL/realms/$REALM/protocol/openid-connect/token" -Method POST -Body @{
            client_id = $CLIENT_ID
            username = $username
            password = $password
            grant_type = "password"
        } -ContentType "application/x-www-form-urlencoded"
        
        Write-Host "✅ Token obtenu pour $username" -ForegroundColor Green
        return $response.access_token
    } catch {
        Write-Host "❌ Erreur lors de l'obtention du token pour $username : $_" -ForegroundColor Red
        return $null
    }
}

# Fonction pour tester un endpoint
function Test-Endpoint($method, $url, $token, $body = $null) {
    try {
        $headers = @{
            "Authorization" = "Bearer $token"
            "Content-Type" = "application/json"
        }
        
        $params = @{
            Uri = $url
            Method = $method
            Headers = $headers
        }
        
        if ($body) {
            $params.Body = $body
        }
        
        $response = Invoke-RestMethod @params
        Write-Host "✅ $method $url - Success" -ForegroundColor Green
        return $response
    } catch {
        $statusCode = $_.Exception.Response.StatusCode.value__
        Write-Host "❌ $method $url - Status: $statusCode - $_" -ForegroundColor Red
        return $null
    }
}

Write-Host "`n=== Test 1: Authentification Étudiant ===" -ForegroundColor Cyan
$studentToken = Get-Token "user1" "password"

if ($studentToken) {
    Write-Host "`nTest GET /courses (autorisé pour étudiant):" -ForegroundColor Yellow
    $courses = Test-Endpoint "GET" "$BACKEND_URL/courses" $studentToken
    if ($courses) {
        Write-Host "Cours trouvés: $($courses.Count)" -ForegroundColor White
    }
    
    Write-Host "`nTest POST /courses (interdit pour étudiant):" -ForegroundColor Yellow
    $newCourse = @{
        title = "Cours test étudiant"
        description = "Ce cours ne devrait pas être créé"
    } | ConvertTo-Json
    
    Test-Endpoint "POST" "$BACKEND_URL/courses" $studentToken $newCourse
    
    Write-Host "`nTest GET /me (infos utilisateur):" -ForegroundColor Yellow
    $userInfo = Test-Endpoint "GET" "$BACKEND_URL/me" $studentToken
    if ($userInfo) {
        Write-Host "Utilisateur: $($userInfo.preferred_username)" -ForegroundColor White
        Write-Host "Rôles: $($userInfo.roles -join ', ')" -ForegroundColor White
    }
}

Write-Host "`n=== Test 2: Authentification Administrateur ===" -ForegroundColor Cyan
$adminToken = Get-Token "admin1" "password"

if ($adminToken) {
    Write-Host "`nTest GET /courses (autorisé pour admin):" -ForegroundColor Yellow
    $courses = Test-Endpoint "GET" "$BACKEND_URL/courses" $adminToken
    if ($courses) {
        Write-Host "Cours trouvés: $($courses.Count)" -ForegroundColor White
    }
    
    Write-Host "`nTest POST /courses (autorisé pour admin):" -ForegroundColor Yellow
    $newCourse = @{
        title = "Nouveau cours admin"
        description = "Cours créé par l'administrateur via API"
    } | ConvertTo-Json
    
    $createdCourse = Test-Endpoint "POST" "$BACKEND_URL/courses" $adminToken $newCourse
    if ($createdCourse) {
        Write-Host "Cours créé avec ID: $($createdCourse.id)" -ForegroundColor Green
    }
    
    Write-Host "`nTest GET /me (infos admin):" -ForegroundColor Yellow
    $adminInfo = Test-Endpoint "GET" "$BACKEND_URL/me" $adminToken
    if ($adminInfo) {
        Write-Host "Utilisateur: $($adminInfo.preferred_username)" -ForegroundColor White
        Write-Host "Rôles: $($adminInfo.roles -join ', ')" -ForegroundColor White
    }
}

Write-Host "`n=== Test 3: Endpoint Keycloak userinfo ===" -ForegroundColor Cyan
if ($studentToken) {
    try {
        $userinfo = Invoke-RestMethod -Uri "$KEYCLOAK_URL/realms/$REALM/protocol/openid-connect/userinfo" -Method GET -Headers @{
            "Authorization" = "Bearer $studentToken"
        }
        Write-Host "✅ Keycloak userinfo - Success" -ForegroundColor Green
        Write-Host "Email: $($userinfo.email)" -ForegroundColor White
        Write-Host "Name: $($userinfo.name)" -ForegroundColor White
    } catch {
        Write-Host "❌ Keycloak userinfo - Error: $_" -ForegroundColor Red
    }
}

Write-Host "`n=== Tests terminés ===" -ForegroundColor Green
Write-Host "Tous les tests ont été exécutés avec les résultats ci-dessus." -ForegroundColor Cyan
