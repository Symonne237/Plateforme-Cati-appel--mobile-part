// lib/services/django_api_service.dart

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart'; // Importé pour debugPrint

class DjangoApiService {
  // IMPORTANT: Remplacez cette URL par l'adresse IP de votre machine ou le nom de domaine de votre backend Django
  static const String _apiBaseUrl =
      'http://192.168.1.172:8000/api'; // Mettez votre IP exacte ici 192.168.2.115, 192.168.1.226, 192.168.1.172

  static const String _authTokenKey = 'auth_token';
  static const String _usernameKey = 'username';
  static const String _userIdKey = 'id';
  static const String _userEmailKey = 'user_email';
  static const String _userTypeKey = 'user_type';
  Future<void> saveAuthToken(
    String token,
    String username,
    int id,
    String email,
    String userType,
  ) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_authTokenKey, token);
    await prefs.setString(_usernameKey, username);
    await prefs.setInt(_userIdKey, id);
    await prefs.setString(_userEmailKey, email);
    await prefs.setString(_userTypeKey, userType);
    debugPrint('Token, Username, Id, Email, User Type saved.');
  }

  Future<String?> getAuthToken() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString(_authTokenKey);
  }

  Future<int?> getUserId() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_userIdKey);
  }

  Future<String?> getUsername() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString(_usernameKey);
  }

  Future<String?> getUserEmail() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userEmailKey);
  }

  Future<String?> getUserType() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userTypeKey);
  }

  Future<void> clearAuthToken() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(_authTokenKey);
    await prefs.remove(_usernameKey);
    await prefs.remove(_userIdKey);
    await prefs.remove(_userEmailKey);
    await prefs.remove(_userTypeKey);
    debugPrint('Token, Username, Id, Email, User Type cleared.');
  }

  // NOUVELLE MÉTHODE : Gestion centralisée des réponses
  Map<String, dynamic> _handleResponse(
    http.Response response,
    String endpoint,
  ) {
    // Décode le corps de la réponse
    final responseString = utf8.decode(response.bodyBytes);

    // Si le corps est vide mais le statut est OK
    if (responseString.isEmpty &&
        response.statusCode >= 200 &&
        response.statusCode < 300) {
      return {'success': true, 'message': 'Opération réussie', 'data': null};
    }

    try {
      final responseBody = jsonDecode(responseString);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        // SUCCÈS
        return _handleSuccessResponse(responseBody, endpoint);
      } else {
        // ERREUR
        return _handleErrorResponse(responseBody, response.statusCode);
      }
    } on FormatException {
      // Gestion améliorée des réponses non-JSON
      return _handleNonJsonResponse(response, responseString);
    }
  }

  // Gestion des réponses de succès
  Map<String, dynamic> _handleSuccessResponse(
    dynamic responseBody,
    String endpoint,
  ) {
    if (responseBody is List) {
      return {
        'success': true,
        'message': 'Opération réussie',
        'data': responseBody,
      };
    } else if (responseBody is Map) {
      // Ne pas traiter le login ici, laisser la méthode login le faire
      if (endpoint == '/login/' && responseBody['token'] != null) {
        String userType = responseBody['profile']?['role'] ?? 'mobile_user';
        saveAuthToken(
          responseBody['token'],
          responseBody['user']['username'],
          responseBody['user']['id'] as int,
          responseBody['user']['email'],
          userType,
        );
      }
      return {
        'success': true,
        'message': responseBody['message'] ?? 'Opération réussie',
        'data': responseBody,
      };
    } else {
      return {
        'success': true,
        'message': 'Opération réussie',
        'data': responseBody,
      };
    }
  }

  // Gestion des réponses d'erreur
  Map<String, dynamic> _handleErrorResponse(dynamic errorBody, int statusCode) {
    String errorMessage = 'Erreur du serveur (${statusCode})';

    if (errorBody is Map) {
      if (errorBody['detail'] != null) {
        errorMessage = errorBody['detail'];
      } else if (errorBody['message'] != null) {
        errorMessage = errorBody['message'];
      } else if (errorBody['error'] != null) {
        errorMessage = errorBody['error'];
      } else if (errorBody.isNotEmpty) {
        // Essayer d'extraire le premier message d'erreur
        final firstValue = errorBody.values.first;
        if (firstValue is List && firstValue.isNotEmpty) {
          errorMessage = firstValue[0].toString();
        } else {
          errorMessage = firstValue.toString();
        }
      }
    } else if (errorBody is String) {
      errorMessage = errorBody;
    }

    return {
      'success': false,
      'message': errorMessage,
      'statusCode': statusCode,
    };
  }

  // Gestion spécifique des réponses non-JSON
  Map<String, dynamic> _handleNonJsonResponse(
    http.Response response,
    String responseString,
  ) {
    debugPrint('⚠️ Réponse non-JSON reçue: ${responseString}');

    if (response.statusCode >= 200 && response.statusCode < 300) {
      // Si le statut est OK mais le contenu n'est pas JSON
      return {
        'success': true,
        'message': 'Action réussie',
        'raw_response': responseString,
      };
    } else {
      // Si c'est une erreur non-JSON
      String errorMessage = 'Erreur du serveur (${response.statusCode})';

      // Essayer d'extraire un message d'erreur même du HTML/texte
      if (responseString.contains('Error') ||
          responseString.contains('Exception')) {
        // Extraire les premières lignes pour le débogage
        final lines = responseString.split('\n');
        for (final line in lines) {
          if (line.trim().isNotEmpty &&
              !line.contains('<!DOCTYPE') &&
              !line.contains('<html')) {
            errorMessage = 'Erreur serveur: ${line.trim()}';
            break;
          }
        }
      }

      return {
        'success': false,
        'message': errorMessage,
        'statusCode': response.statusCode,
        'raw_response':
            responseString.length > 200
                ? '${responseString.substring(0, 200)}...'
                : responseString,
      };
    }
  }

  Future<Map<String, dynamic>> _sendRequest(
    String method,
    String endpoint, {
    Map<String, dynamic>? data,
    bool isFormData = false,
  }) async {
    final url = Uri.parse('$_apiBaseUrl$endpoint');
    final headers = await _getAuthHeaders(isFormData);

    debugPrint('🌐 Tentative de requête $method vers $url');
    if (data != null && !isFormData) {
      debugPrint('📤 Données envoyées: ${jsonEncode(data)}');
    }

    try {
      http.Response response;
      Object? body =
          isFormData ? data : (data != null ? jsonEncode(data) : null);

      switch (method) {
        case 'POST':
          response = await http.post(url, headers: headers, body: body);
          break;
        case 'GET':
          response = await http.get(url, headers: headers);
          break;
        case 'PATCH':
          response = await http.patch(url, headers: headers, body: body);
          break;
        default:
          return {
            'success': false,
            'message': 'Méthode HTTP non supportée: $method',
          };
      }

      debugPrint(
        '📥 Statut de la réponse pour $endpoint: ${response.statusCode}',
      );
      debugPrint('📥 Corps de la réponse pour $endpoint: ${response.body}');

      // Utilisation de la nouvelle gestion centralisée des réponses
      return _handleResponse(response, endpoint);
    } on http.ClientException catch (e) {
      debugPrint('❌ Erreur réseau ClientException: $e');
      return {
        'success': false,
        'message':
            "Impossible de se connecter au serveur. Vérifiez votre connexion internet.",
      };
    } catch (e) {
      debugPrint('❌ Erreur inattendue dans _sendRequest: $e');
      return {
        'success': false,
        'message': "Erreur de connexion: ${e.toString()}",
      };
    }
  }

  Future<Map<String, String>> _getAuthHeaders(bool isFormData) async {
    String? token = await getAuthToken();
    final Map<String, String> headers = {};
    if (token != null) {
      headers['Authorization'] = 'Token $token';
    }
    if (!isFormData) {
      headers['Content-Type'] = 'application/json';
    }
    return headers;
  }

  // Méthode pour tester la connexion
  Future<Map<String, dynamic>> testConnection() async {
    try {
      debugPrint('🧪 Test de connexion au serveur...');

      final response = await _sendRequest('GET', '/');

      if (response['success'] == true) {
        debugPrint('✅ Connexion au serveur réussie');
        return {'success': true, 'message': 'Connexion réussie'};
      } else {
        debugPrint('❌ Échec de connexion: ${response['message']}');
        return response;
      }
    } catch (e) {
      debugPrint('❌ Exception lors du test: $e');
      return {'success': false, 'message': 'Exception: $e'};
    }
  }

  // Les fonctions loginUser et registerUser renvoient le message d'API directement
  Future<Map<String, dynamic>> registerUser({
    required String username,
    required String email,
    required String password,
    required String password2,
  }) async {
    final response = await _sendRequest(
      'POST',
      '/register/',
      data: {
        'username': username,
        'email': email,
        'password': password,
        'password2': password2,
      },
    );
    return response;
  }

  Future<Map<String, dynamic>> loginUser({
    required String username,
    required String password,
  }) async {
    final response = await _sendRequest(
      'POST',
      '/login/',
      data: {'username': username, 'password': password},
    );
    return response;
  }

  Future<Map<String, dynamic>> logoutUser() async {
    final response = await _sendRequest('POST', '/logout/');
    if (response['success']) {
      await clearAuthToken();
    }
    return response;
  }

  // CORRECTION: Ajout de la méthode createCall pour envoyer les données d'appel au backend.
  Future<Map<String, dynamic>> createCall(Map<String, dynamic> callData) async {
    debugPrint("Attempting to create call on Django backend at /calls/");
    return await _sendRequest('POST', '/calls/', data: callData);
  }

  // CORRECTION : Méthode updateCall avec POST au lieu de PATCH
  Future<Map<String, dynamic>> updateCall(
    int callId,
    Map<String, dynamic> updateData,
  ) async {
    debugPrint("Attempting to update call record ID $callId on Django.");
    return await _sendRequest(
      'POST', // CHANGÉ DE PATCH À POST
      '/calls/$callId/update-status/',
      data: updateData,
    );
  }

  // MÉTHODE CORRIGÉE : Mise à jour du statut d'appel
  Future<Map<String, dynamic>> updateCallStatus(
    int callId,
    String qualification, {
    String? scheduledTime,
    Map<String, dynamic>? extraData,
  }) async {
    try {
      // 1. Initialiser les données avec la qualification
      final data = <String, dynamic>{'qualification': qualification};

      // 2. Ajouter l'heure planifiée si elle existe
      if (scheduledTime != null) {
        data['scheduled_time'] = scheduledTime;
      }

      // 3. Fusionner les données supplémentaires
      if (extraData != null) {
        data.addAll(extraData);
      }

      // Affiche les données envoyées pour débogage
      debugPrint('🔧 Data sent to update-status for call $callId: $data');

      // CORRECTION : Utiliser POST au lieu de PATCH
      final response = await _sendRequest(
        'POST', // CHANGÉ DE PATCH À POST
        '/calls/$callId/update-status/',
        data: data,
      );

      // CORRECTION : Meilleure gestion de la réponse
      if (response['success'] == true) {
        return {
          'success': true,
          'message': 'Statut mis à jour avec succès',
          'data': response['data'],
        };
      } else {
        return {
          'success': false,
          'message': response['message'] ?? 'Erreur lors de la mise à jour',
          'statusCode': response['statusCode'],
        };
      }
    } catch (e) {
      debugPrint('❌ Exception in updateCallStatus: $e');
      return {
        'success': false,
        'message': "Erreur lors de la mise à jour: ${e.toString()}",
      };
    }
  }

  // AJOUT : MÉTHODE POUR CRÉER UN ENREGISTREMENT D'APPEL (UTILISÉE POUR LA SYNCHRONISATION)
  Future<Map<String, dynamic>> createCallRecord(
    Map<String, dynamic> callData,
  ) async {
    debugPrint('Attempting to create CallRecord on Django backend.');
    final response = await _sendRequest('POST', '/calls/', data: callData);

    if (response['success']) {
      debugPrint('CallRecord created successfully on Django.');
    } else {
      debugPrint('Failed to create CallRecord: ${response['message']}');
    }
    return response;
  }

  // Récupérer les appels d'un utilisateur depuis Django
  Future<List<dynamic>> getCallsForUser(String userId) async {
    debugPrint('Attempting to get calls for user $userId from Django backend.');
    final response = await _sendRequest('GET', '/calls/?user_id=$userId');
    if (response['success']) {
      return response['data']['results'] ?? response['data'];
    } else {
      throw Exception(
        response['message'] ?? 'Failed to load calls from Django.',
      );
    }
  }

  // NOUVELLE MÉTHODE : Récupérer les SampleItems assignés à l'utilisateur
  Future<List<Map<String, dynamic>>> fetchAssignedSampleItems() async {
    final token = await getAuthToken();
    if (token == null) {
      debugPrint('No auth token found. Cannot fetch assigned sample items.');
      return [];
    }

    final url = Uri.parse('$_apiBaseUrl/sample-items/assigned-to-user/');
    debugPrint('Fetching assigned sample items from: $url');

    try {
      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(utf8.decode(response.bodyBytes));
        debugPrint(
          'Assigned sample items fetched successfully: ${data.length} items.',
        );
        return data.cast<Map<String, dynamic>>();
      } else if (response.statusCode == 401) {
        debugPrint('Unauthorized: Token might be invalid or expired.');
        return [];
      } else {
        debugPrint(
          'Failed to fetch assigned sample items. Status code: ${response.statusCode}',
        );
        debugPrint('Response body: ${response.body}');
        return [];
      }
    } catch (e) {
      debugPrint('Error fetching assigned sample items: $e');
      return [];
    }
  }

  // Méthode pour récupérer les SampleItems assignés
  Future<List<dynamic>> getAssignedSampleItems() async {
    debugPrint(
      'Attempting to get assigned sample items from Django backend at $_apiBaseUrl/sample-items/assigned/',
    );
    final response = await _sendRequest('GET', '/sample-items/assigned/');

    if (response['success']) {
      if (response['data'] is List) {
        debugPrint(
          'Received assigned sample items list: ${response['data'].length} items',
        );
        return response['data'];
      } else {
        debugPrint('Unexpected data structure: ${response['data']}');
        return [];
      }
    } else {
      debugPrint(
        'Failed to fetch assigned sample items: ${response['message']}',
      );
      throw Exception(
        'Failed to fetch assigned sample items: ${response['message']}',
      );
    }
  }
}
