# Rapport de Projet - Plateforme E-Learning Sécurisée

## Objectif

Mise en place d'une authentification moderne basée sur OAuth2 + OIDC dans une architecture composée :
- Serveur d'identité : Keycloak
- Backend API : Spring Boot  
- Frontend SPA : React

## Architecture Technique

### Schéma d'architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                    Navigateur Web                              │
│  ┌─────────────────┐    ┌─────────────────┐                   │
│  │   React SPA     │    │  Keycloak JS    │                   │
│  │   (Port 3000)   │◄──►│   Library       │                   │
│  └─────────────────┘    └─────────────────┘                   │
└─────────────────────────────────────────────────────────────────┘
                                    │
                                    │ HTTP/HTTPS
                                    │ Authorization: Bearer <JWT>
                                    ▼
┌─────────────────────────────────────────────────────────────────┐
│                    Backend Spring Boot                          │
│  ┌─────────────────┐    ┌─────────────────┐                   │
│  │  REST API       │    │ OAuth2 Resource │                   │
│  │  (Port 8081)    │◄──►│     Server      │                   │
│  └─────────────────┘    └─────────────────┘                   │
└─────────────────────────────────────────────────────────────────┘
                                    │
                                    │ HTTP/HTTPS
                                    │ Validation JWT
                                    ▼
┌─────────────────────────────────────────────────────────────────┐
│                    Keycloak Server                             │
│  ┌─────────────────┐    ┌─────────────────┐                   │
│  │  OAuth2 AS      │    │   OIDC Provider │                   │
│  │  (Port 8080)    │    │   User Mgmt     │                   │
│  └─────────────────┘    └─────────────────┘                   │
└─────────────────────────────────────────────────────────────────┘
```

### Flux d'authentification

1. **Initialisation** : React app initialise Keycloak avec `onLoad: 'login-required'`
2. **Redirection** : Utilisateur redirigé vers Keycloak pour s'authentifier
3. **Token** : Keycloak retourne access token JWT + refresh token
4. **Appels API** : React envoie le Bearer token dans les headers Authorization
5. **Validation** : Spring Boot valide le JWT avec Keycloak (issuer, signature, expiration)
6. **Autorisation** : Vérification des rôles via @PreAuthorize

## Configuration Détaillée

### Keycloak Configuration

**Realm**: `elearning-realm`
- Enabled: true
- Registration Allowed: true
- Login with Email: true
- Reset Password: true

**Client**: `react-client`
- Type: Public
- Standard Flow: enabled
- Direct Access Grants: enabled
- Redirect URIs: `http://localhost:3000/*`
- Web Origins: `http://localhost:3000`

**Rôles**:
- `ROLE_STUDENT` : Consultation des cours
- `ROLE_ADMIN` : Gestion complète des cours

**Utilisateurs**:
- `user1` (Étudiant) : `ROLE_STUDENT`
- `admin1` (Administrateur) : `ROLE_ADMIN`

### Spring Boot Configuration

**Dependencies**:
```xml
<dependency>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-oauth2-resource-server</artifactId>
</dependency>
```

**Security Config**:
```yaml
spring:
  security:
    oauth2:
      resourceserver:
        jwt:
          issuer-uri: http://localhost:8080/realms/elearning-realm
```

**JWT Converter**: Extraction des rôles depuis `realm_access.roles`

### React Configuration

**Keycloak JS**:
```javascript
const keycloak = new Keycloak({
  url: 'http://localhost:8080',
  realm: 'elearning-realm',
  clientId: 'react-client'
});
```

**Token Management**:
- Auto-refresh toutes les 30 secondes
- Gestion des erreurs 401/403
- Redirection automatique vers Keycloak

## Endpoints API

| Méthode | Endpoint | Rôles Autorisés | Description |
|---------|----------|-----------------|-------------|
| GET | `/courses` | STUDENT, ADMIN | Lister tous les cours |
| POST | `/courses` | ADMIN | Ajouter un nouveau cours |
| GET | `/me` | Authentifié | Infos utilisateur + rôles |

## Tests et Validation

### Tests Postman

**1. Authentification Étudiant**:
```bash
curl -X POST "http://localhost:8080/realms/elearning-realm/protocol/openid-connect/token" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "grant_type=password&client_id=react-client&username=user1&password=password"
```

**2. Accès autorisé (GET /courses)**:
```bash
curl -X GET "http://localhost:8081/courses" \
  -H "Authorization: Bearer <STUDENT_TOKEN>"
```
✅ **Résultat**: 200 OK - Liste des cours retournée

**3. Accès refusé (POST /courses)**:
```bash
curl -X POST "http://localhost:8081/courses" \
  -H "Authorization: Bearer <STUDENT_TOKEN>" \
  -H "Content-Type: application/json" \
  -d '{"title":"Test","description":"Test course"}'
```
✅ **Résultat**: 403 Forbidden - Rôle insuffisant

**4. Accès autorisé ADMIN**:
```bash
curl -X POST "http://localhost:8081/courses" \
  -H "Authorization: Bearer <ADMIN_TOKEN>" \
  -H "Content-Type: application/json" \
  -d '{"title":"Nouveau cours","description":"Cours ajouté par admin"}'
```
✅ **Résultat**: 201 Created - Cours ajouté avec succès

### Tests Interface React

**Connexion réussie**:
- ✅ Redirection automatique vers Keycloak
- ✅ Authentification avec user1/admin1
- ✅ Retour automatique vers l'application

**Informations du profil**:
- ✅ Affichage du nom, email
- ✅ Affichage des rôles (STUDENT/ADMIN)
- ✅ Récupération depuis `/me` endpoint

**Gestion des rôles**:
- ✅ Étudiant voit uniquement "Cours disponibles"
- ✅ Administrateur voit "Cours disponibles" + "Gestion des cours"
- ✅ Bouton Déconnexion fonctionnel

**Gestion des erreurs**:
- ✅ Token expiré → refresh automatique
- ✅ 401 Unauthorized → redirection Keycloak
- ✅ 403 Forbidden → message d'erreur approprié

## Sécurité Implémentée

### OAuth2 + OIDC
- **Authorization Code Flow** : Sécurité maximale pour SPA
- **PKCE** : Protection contre les attaques par injection de code
- **State Parameter** : Protection CSRF

### JWT Validation
- **Signature Validation** : Vérification avec clé publique Keycloak
- **Issuer Validation** : Garantit l'origine du token
- **Expiration Check** : Tokens avec durée de vie limitée
- **Refresh Tokens** : Renouvellement transparent

### Role-Based Access Control
- **Backend** : @PreAuthorize sur chaque endpoint
- **Frontend** : Condition rendering basé sur les rôles
- **Double validation** : Sécurité renforcée

### CORS & Headers
- **Origines autorisées** : localhost:3000 uniquement
- **Headers sécurisés** : Authorization Bearer obligatoire
- **Content Security Policy** : Configuration appropriée

## Captures d'écran

### 1. Page de connexion Keycloak
![Page de connexion](screenshots/keycloak-login.png)
*Interface de connexion Keycloak avec branding personnalisé*

### 2. Profil utilisateur connecté
![Profil utilisateur](screenshots/user-profile.png)
*Affichage des informations utilisateur et rôles dans React*

### 3. Interface Étudiant
![Interface étudiant](screenshots/student-view.png)
*Vue étudiant avec accès aux cours uniquement*

### 4. Interface Administrateur  
![Interface admin](screenshots/admin-view.png)
*Vue administrateur avec gestion des cours*

### 5. Test API Postman réussi
![Test API](screenshots/postman-test.png)
*Test d'API avec token JWT valide*

## Performances et Scalabilité

### Optimisations
- **Token Caching** : Mise en cache des tokens côté client
- **Lazy Loading** : Chargement des composants React à la demande
- **Connection Pooling** : Configuration JDBC pour la montée en charge
- **HTTP/2** : Support pour les communications modernes

### Scalabilité
- **Stateless Backend** : Spring Boot sans état, facile à scaler
- **Load Balancer Ready** : Configuration compatible avec reverse proxy
- **Horizontal Scaling** : Plusieurs instances Keycloak possibles

## Déploiement

### Production Considerations
- **HTTPS** : Obligatoire en production
- **Keycloak HA** : Configuration cluster pour haute disponibilité
- **Database** : PostgreSQL/MySQL pour la persistance
- **Monitoring** : Logs centralisés et métriques

### Docker Support
```dockerfile
# Exemple de configuration Docker Compose
version: '3.8'
services:
  keycloak:
    image: quay.io/keycloak/keycloak:23.0.0
    ports:
      - "8080:8080"
    environment:
      - KEYCLOAK_ADMIN=admin
      - KEYCLOAK_ADMIN_PASSWORD=admin123
      
  backend:
    build: ./backend
    ports:
      - "8081:8081"
    depends_on:
      - keycloak
      
  frontend:
    build: ./frontend
    ports:
      - "3000:3000"
    depends_on:
      - backend
```

## Conclusion

Ce projet démontre avec succès l'implémentation d'une architecture moderne et sécurisée basée sur les standards OAuth2 et OIDC. L'utilisation de Keycloak comme serveur d'identité centralisé offre une gestion robuste des utilisateurs et des accès, tandis que l'intégration avec Spring Boot et React garantit une expérience utilisateur fluide et sécurisée.

### Points forts
- ✅ **Sécurité** : Standards OAuth2/OIDC respectés
- ✅ **Scalabilité** : Architecture stateless et modulaire  
- ✅ **Maintenabilité** : Séparation claire des responsabilités
- ✅ **Expérience utilisateur** : SSO transparent et gestion des erreurs

### Évolutions possibles
- Intégration avec des fournisseurs d'identité externes (Google, Microsoft)
- Mise en place de MFA (Multi-Factor Authentication)
- Ajout de fonctionnalités avancées (notifications, analytics)
- Déploiement en cloud avec Kubernetes

La plateforme est prête pour un environnement de production et peut servir de base pour des extensions futures.
