import React from 'react';

const Login = () => {
  return (
    <div className="login-container">
      <div className="login-card">
        <h1>Bienvenue sur la Plateforme E-Learning</h1>
        <p>Veuillez vous connecter pour accéder aux cours</p>
        <div className="login-info">
          <h3>Utilisateurs de test:</h3>
          <div className="user-credentials">
            <p><strong>Étudiant:</strong> user1 / password</p>
            <p><strong>Administrateur:</strong> admin1 / password</p>
          </div>
        </div>
        <div className="loading">
          Redirection vers la page de connexion...
        </div>
      </div>
    </div>
  );
};

export default Login;
