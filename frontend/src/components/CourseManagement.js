import React, { useState } from 'react';
import axios from 'axios';

const CourseManagement = ({ token, onTokenRefresh }) => {
  const [newCourse, setNewCourse] = useState({ title: '', description: '' });
  const [message, setMessage] = useState('');
  const [error, setError] = useState('');

  const handleSubmit = async (e) => {
    e.preventDefault();
    setError('');
    setMessage('');

    try {
      const response = await axios.post('/courses', newCourse, {
        headers: {
          'Authorization': `Bearer ${token}`,
          'Content-Type': 'application/json'
        }
      });
      
      setMessage('Cours ajouté avec succès!');
      setNewCourse({ title: '', description: '' });
      
      // Notifier le parent pour rafraîchir la liste
      if (window.onCourseAdded) {
        window.onCourseAdded(response.data);
      }
    } catch (error) {
      console.error('Error adding course:', error);
      if (error.response?.status === 401) {
        onTokenRefresh();
      } else if (error.response?.status === 403) {
        setError('Accès refusé: Vous n\'avez pas les droits d\'administrateur');
      } else {
        setError(error.response?.data?.message || 'Erreur lors de l\'ajout du cours');
      }
    }
  };

  return (
    <div className="course-management">
      <h3>Ajouter un nouveau cours</h3>
      
      {message && <div className="success-message">{message}</div>}
      {error && <div className="error-message">{error}</div>}
      
      <form onSubmit={handleSubmit} className="course-form">
        <div className="form-group">
          <label htmlFor="title">Titre:</label>
          <input
            type="text"
            id="title"
            value={newCourse.title}
            onChange={(e) => setNewCourse({ ...newCourse, title: e.target.value })}
            required
          />
        </div>
        
        <div className="form-group">
          <label htmlFor="description">Description:</label>
          <textarea
            id="description"
            value={newCourse.description}
            onChange={(e) => setNewCourse({ ...newCourse, description: e.target.value })}
            required
          />
        </div>
        
        <button type="submit" className="submit-btn">
          Ajouter le cours
        </button>
      </form>
    </div>
  );
};

export default CourseManagement;
