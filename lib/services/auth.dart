// lib/services/auth.dart

import 'package:calling_app/screens/tasks_screen.dart'; // Supposons que c'est votre écran principal après connexion
import 'package:calling_app/services/django_api_service.dart'; // NOUVEL IMPORT
import 'package:flutter/material.dart';

// Supprimez tous les imports de 'firebase_auth.dart' et 'google_sign_in.dart'
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:google_sign_in/google_sign_in.dart';

// Supprimez l'import de 'cloud_firestore.dart'
// import 'package:cloud_firestore/cloud_firestore.dart';

// Supprimez l'import de 'package:calling_app/services/database.dart'; si elle était spécifiquement pour Firestore/Firebase Realtime Database
// import 'package:calling_app/services/database.dart';

class AuthMethods {
  final DjangoApiService _apiService =
      DjangoApiService(); // Utiliser le nouveau service API Django

  // getCurrentUser() est obsolète dans ce contexte si Firebase Auth n'est plus utilisé.
  // La vérification de la connexion se fera par la présence du token.
  Future<bool> isAuthenticated() async {
    String? token = await _apiService.getAuthToken();
    return token != null;
  }

  // Inscription d'un nouvel utilisateur pour Django
  // La méthode renvoie un Map pour indiquer le succès et un message détaillé.
  Future<Map<String, dynamic>> inscrireUtilisateur({
    required String username, // Correspond au champ 'username' dans Django
    required String email,
    required String motDePasse, // Correspond à 'password' pour Django
    required String motDePasse2, // Correspond à 'password2' pour Django
  }) async {
    try {
      final response = await _apiService.registerUser(
        username: username,
        email: email,
        password: motDePasse,
        password2: motDePasse2,
      );
      return response; // Renvoie la réponse directement du service (qui contient déjà 'success' et 'message')
    } catch (e) {
      debugPrint(
        "Erreur inscription AuthMethods (DjangoApiService a levé une exception): $e",
      );
      // Gérer le cas où DjangoApiService a levé une exception (par exemple, problème de réseau)
      return {
        'success': false,
        'message':
            "Impossible de se connecter au serveur. Veuillez vérifier votre connexion.",
      };
    }
  }

  // Connexion d'un utilisateur existant
  // Changement ici : `email` devient `username` dans les paramètres
  Future<String?> connecterUtilisateur({
    required String username, // <--- C'EST LA LIGNE CLÉ À CHANGER
    required String motDePasse,
  }) async {
    try {
      final result = await _apiService.loginUser(
        username: username, // Passe directement le username (pas l'email)
        password: motDePasse,
      );

      if (result['success'] == true) {
        return null;
      } else {
        return result['message'];
      }
    } catch (e) {
      debugPrint("Erreur connexion AuthMethods: $e");
      return "Impossible de se connecter au serveur. Veuillez vérifier votre connexion.";
    }
  }

  Future<void> deconnecterUtilisateur() async {
    await _apiService.logoutUser();
  }

  logoutUser() {}
}

 

  // La connexion avec Google est spécifique à Firebase et doit être retirée ou refactorisée
  // pour une authentification OAuth2 si vous voulez Google Login avec Django.
  // Pour l'instant, je la supprime.
  // signInWithGoogle(BuildContext context) async {
  //   // ... (code Firebase à supprimer)
  // }

  // Supprimez également les méthodes liées à Firestore/DatabaseMethods si elles n'ont plus de raison d'être
  // dans cette classe après le passage à Django. Si elles sont utilisées pour d'autres données non-auth,
  // elles devraient être dans une classe de service séparée qui ne dépend pas de Firebase.

