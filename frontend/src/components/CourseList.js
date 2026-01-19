import React, { useState, useEffect } from 'react';
import axios from 'axios';

const CourseList = ({ token, onTokenRefresh }) => {
  const [courses, setCourses] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  useEffect(() => {
    const fetchCourses = async () => {
      try {
        const response = await axios.get('/courses', {
          headers: {
            'Authorization': `Bearer ${token}`
          }
        });
        setCourses(response.data);
        setLoading(false);
      } catch (error) {
        console.error('Error fetching courses:', error);
        if (error.response?.status === 401) {
          // Token expiré, essayer de rafraîchir
          onTokenRefresh();
        }
        setError(error.response?.data?.message || 'Erreur lors du chargement des cours');
        setLoading(false);
      }
    };

    fetchCourses();
  }, [token, onTokenRefresh]);

  if (loading) {
    return <div className="loading">Chargement des cours...</div>;
  }

  if (error) {
    return <div className="error">Erreur: {error}</div>;
  }

  return (
    <div className="course-list">
      {courses.length === 0 ? (
        <p>Aucun cours disponible</p>
      ) : (
        courses.map(course => (
          <div key={course.id} className="course-item">
            <h3>{course.title}</h3>
            <p>{course.description}</p>
          </div>
        ))
      )}
    </div>
  );
};

export default CourseList;
