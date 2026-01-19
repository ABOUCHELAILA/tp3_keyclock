# Plateforme E-Learning avec OAuth2 + OIDC

Architecture sécurisée basée sur Keycloak, Spring Boot et React pour la gestion des cours en ligne.

## Architecture

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   React SPA     │    │  Spring Boot    │    │    Keycloak     │
│   (Port 3000)   │◄──►│  API (Port 8081)│◄──►│  (Port 8080)   │
│                 │    │                 │    │                 │
│ - keycloak-js   │    │ - OAuth2 RS     │    │ - OAuth2 AS     │
│ - Axios         │    │ - JWT Validation│    │ - OIDC          │
│ - React Router  │    │ - Role-based    │    │ - User Mgmt     │
└─────────────────┘    └─────────────────┘    └─────────────────┘
```

## Prérequis

- Java 17+
- Node.js 16+
- Maven 3.6+
- PowerShell (pour les scripts Windows)

## Installation et Démarrage Rapide

### 1. Démarrer Keycloak

```powershell
# Installer et démarrer Keycloak
.\setup-keycloak.ps1

# Dans un autre terminal, configurer Keycloak
.\configure-keycloak.ps1
```

### 2. Démarrer le Backend Spring Boot

```powershell
cd backend
mvn spring-boot:run
```

### 3. Démarrer le Frontend React

```powershell
cd frontend
npm install
npm start
```

## Accès à l'application

- **Frontend**: http://localhost:3000
- **Backend API**: http://localhost:8081
- **Console Keycloak**: http://localhost:8080/admin

## Utilisateurs de test

| Rôle | Username | Password |
|------|----------|----------|
| Étudiant | user1 | password |
| Administrateur | admin1 | password |

## Configuration Keycloak

### Realm: elearning-realm
- **Rôles**: ROLE_STUDENT, ROLE_ADMIN
- **Client**: react-client (Public, OIDC)
- **Redirect URI**: http://localhost:3000/*

### Endpoints disponibles

#### Backend Spring Boot
- `GET /courses` - Accessible à STUDENT et ADMIN
- `POST /courses` - Réservé à ADMIN
- `GET /me` - Retourne les claims du token utilisateur

#### Keycloak
- `GET /realms/elearning-realm/protocol/openid-connect/userinfo` - Informations profil

## Flux d'authentification

1. L'utilisateur accède à l'application React
2. Redirection vers Keycloak pour l'authentification
3. Keycloak retourne un JWT access token
4. React utilise le token pour appeler l'API Spring Boot
5. Spring Boot valide le JWT avec Keycloak
6. Accès autorisé selon les rôles

## Sécurité

### Tokens JWT
- Signature RS256 avec clé de Keycloak
- Validation de l'issuer et de l'audience
- Expiration automatique avec refresh token

### Rôles et Autorisations
- **STUDENT**: Lecture des cours
- **ADMIN**: Lecture + Gestion des cours
- Validation côté backend avec @PreAuthorize

### CORS
- Configuration pour permettre les requêtes depuis localhost:3000
- Headers sécurisés avec Authorization Bearer

## Tests avec Postman

### Obtenir un token

```bash
# Étudiant
curl -X POST "http://localhost:8080/realms/elearning-realm/protocol/openid-connect/token" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "grant_type=password&client_id=react-client&username=user1&password=password"

# Administrateur  
curl -X POST "http://localhost:8080/realms/elearning-realm/protocol/openid-connect/token" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "grant_type=password&client_id=react-client&username=admin1&password=password"
```

### Tester les endpoints

```bash
# Liste des cours (token requis)
curl -X GET "http://localhost:8081/courses" \
  -H "Authorization: Bearer <ACCESS_TOKEN>"

# Ajouter un cours (ADMIN uniquement)
curl -X POST "http://localhost:8081/courses" \
  -H "Authorization: Bearer <ADMIN_TOKEN>" \
  -H "Content-Type: application/json" \
  -d '{"title":"Nouveau cours","description":"Description du cours"}'
```

## Structure du projet

```
securite/
├── backend/                    # API Spring Boot
│   ├── src/main/java/
│   │   └── com/elearning/
│   │       ├── config/         # Configuration sécurité
│   │       ├── controller/     # REST Controllers
│   │       └── ElearningBackendApplication.java
│   └── pom.xml
├── frontend/                   # Application React
│   ├── src/
│   │   ├── components/         # Composants React
│   │   ├── App.js             # Application principale
│   │   └── keycloak.js        # Configuration Keycloak
│   └── package.json
├── setup-keycloak.ps1         # Installation Keycloak
├── configure-keycloak.ps1     # Configuration automatique
└── README.md
```

## Dépannage

### Keycloak ne démarre pas
- Vérifier que le port 8080 est libre
- S'assurer que Java 17+ est installé
- Vérifier les logs dans la console

### Erreur 401 Unauthorized
- Vérifier que le token n'est pas expiré
- S'assurer que le client react-client est correctement configuré
- Valider l'issuer URI dans application.yml

### Erreur CORS
- Vérifier la configuration CORS dans Spring Boot
- S'assurer que localhost:3000 est dans les origines autorisées

### Problèmes de rôles
- Vérifier l'attribution des rôles dans Keycloak
- S'assurer que le converter JWT extrait bien les rôles
- Valider la configuration @PreAuthorize

## Développement

### Ajouter un nouvel endpoint sécurisé

```java
@RestController
@RequestMapping("/api")
public class NewController {
    
    @GetMapping("/public")
    public ResponseEntity<String> publicEndpoint() {
        return ResponseEntity.ok("Public access");
    }
    
    @GetMapping("/student")
    @PreAuthorize("hasRole('STUDENT')")
    public ResponseEntity<String> studentEndpoint() {
        return ResponseEntity.ok("Student access");
    }
    
    @GetMapping("/admin")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<String> adminEndpoint() {
        return ResponseEntity.ok("Admin access");
    }
}
```

### Ajouter un nouveau rôle

1. Créer le rôle dans Keycloak
2. Attribuer le rôle aux utilisateurs
3. Utiliser `@PreAuthorize("hasRole('NEW_ROLE')")` dans Spring Boot
4. Mettre à jour la logique React pour gérer le nouveau rôle
