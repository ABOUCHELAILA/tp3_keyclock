import React, { useState, useEffect } from 'react';
import keycloak from './keycloak';
import CourseList from './components/CourseList';
import CourseManagement from './components/CourseManagement';
import UserProfile from './components/UserProfile';
import Login from './components/Login';
import './App.css';

function App() {
  const [authenticated, setAuthenticated] = useState(false);
  const [userInfo, setUserInfo] = useState(null);
  const [token, setToken] = useState(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    keycloak.init({
      onLoad: 'login-required',
      checkLoginIframe: false,
      silentCheckSsoRedirectUri: window.location.origin + '/silent-check-sso.html'
    })
    .then((authenticated) => {
      setAuthenticated(authenticated);
      if (authenticated) {
        setToken(keycloak.token);
        loadUserInfo();
      }
      setLoading(false);
    })
    .catch((error) => {
      console.error('Keycloak initialization error:', error);
      setLoading(false);
    });
  }, []);

  const loadUserInfo = async () => {
    try {
      const info = await keycloak.loadUserInfo();
      setUserInfo(info);
      
      // Récupérer les rôles depuis le backend
      const response = await fetch('/me', {
        headers: {
          'Authorization': `Bearer ${keycloak.token}`
        }
      });
      
      if (response.ok) {
        const data = await response.json();
        setUserInfo(prev => ({ ...prev, ...data }));
      }
    } catch (error) {
      console.error('Error loading user info:', error);
    }
  };

  const handleLogout = () => {
    keycloak.logout();
  };

  const refreshToken = () => {
    keycloak.updateToken(30)
      .then(refreshed => {
        if (refreshed) {
          setToken(keycloak.token);
          console.log('Token refreshed');
        }
      })
      .catch(error => {
        console.error('Failed to refresh token:', error);
      });
  };

  if (loading) {
    return <div className="loading">Chargement...</div>;
  }

  if (!authenticated) {
    return <Login />;
  }

  const isAdmin = userInfo?.roles?.includes('ADMIN') || false;
  const isStudent = userInfo?.roles?.includes('STUDENT') || false;

  return (
    <div className="App">
      <header className="App-header">
        <h1>Plateforme E-Learning</h1>
        <UserProfile userInfo={userInfo} onLogout={handleLogout} />
      </header>
      
      <main className="App-main">
        {(isStudent || isAdmin) && (
          <section className="courses-section">
            <h2>Cours disponibles</h2>
            <CourseList token={token} onTokenRefresh={refreshToken} />
          </section>
        )}
        
        {isAdmin && (
          <section className="admin-section">
            <h2>Gestion des cours</h2>
            <CourseManagement token={token} onTokenRefresh={refreshToken} />
          </section>
        )}
      </main>
    </div>
  );
}

export default App;
