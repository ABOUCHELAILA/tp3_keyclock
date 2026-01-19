import React from 'react';

const UserProfile = ({ userInfo, onLogout }) => {
  if (!userInfo) {
    return <div>Chargement du profil...</div>;
  }

  return (
    <div className="user-profile">
      <div className="user-info">
        <span className="user-name">
          {userInfo.name || userInfo.preferred_username}
        </span>
        <span className="user-email">{userInfo.email}</span>
        {userInfo.roles && (
          <div className="user-roles">
            Rôles: {userInfo.roles.join(', ')}
          </div>
        )}
      </div>
      <button onClick={onLogout} className="logout-btn">
        Déconnexion
      </button>
    </div>
  );
};

export default UserProfile;
