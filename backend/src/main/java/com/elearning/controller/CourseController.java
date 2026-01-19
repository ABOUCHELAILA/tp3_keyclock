package com.elearning.controller;

import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.*;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/courses")
public class CourseController {

    private final List<Map<String, String>> courses = new ArrayList<>();

    public CourseController() {
        // Données de test
        courses.add(Map.of("id", "1", "title", "Introduction à la sécurité", "description", "Apprenez les bases de la cybersécurité"));
        courses.add(Map.of("id", "2", "title", "OAuth2 et OIDC", "description", "Maîtrisez l'authentification moderne"));
    }

    @GetMapping
    @PreAuthorize("hasAnyRole('STUDENT', 'ADMIN')")
    public ResponseEntity<List<Map<String, String>>> getCourses() {
        return ResponseEntity.ok(courses);
    }

    @PostMapping
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<Map<String, String>> addCourse(@RequestBody Map<String, String> course) {
        String id = String.valueOf(courses.size() + 1);
        course.put("id", id);
        courses.add(course);
        return ResponseEntity.ok(course);
    }
}
