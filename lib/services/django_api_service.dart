// lib/services/django_api_service.dart

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart'; // Importé pour debugPrint

class DjangoApiService {
  // IMPORTANT: Remplacez cette URL par l'adresse IP de votre machine ou le nom de domaine de votre backend Django
  static const String _apiBaseUrl =
      'http://192.168.100.3:8000/api'; // Mettez votre IP exacte ici

  static const String _authTokenKey = 'auth_token';
  static const String _usernameKey = 'username';
  static const String _userIdKey = 'id';
  static const String _userEmailKey = 'user_email';
  static const String _userTypeKey = 'user_type'; // NOUVELLE CLÉ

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
    await prefs.setString(_userTypeKey, userType); // Enregistrez le userType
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
    // NOUVELLE MÉTHODE
    SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userTypeKey);
  }

  Future<void> clearAuthToken() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(_authTokenKey);
    await prefs.remove(_usernameKey);
    await prefs.remove(_userIdKey);
    await prefs.remove(_userEmailKey);
    await prefs.remove(_userTypeKey); // Supprimez le userType
    debugPrint('Token, Username,  Id, Email, User Type cleared.');
  }

  final String baseUrl = "http://192.168.100.3:8000/api";

  Future<Map<String, dynamic>> _sendRequest(
    String method,
    String endpoint, {
    Map<String, dynamic>? data,
    bool isFormData = false,
  }) async {
    final url = Uri.parse('$_apiBaseUrl$endpoint');
    final headers = await _getAuthHeaders(isFormData);

    debugPrint('Tentative de requête $method vers $url');
    if (data != null && !isFormData) {
      debugPrint('Données envoyées: ${jsonEncode(data)}');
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
        default:
          return {
            'success': false,
            'message': 'Méthode HTTP non supportée: $method',
          };
      }

      debugPrint('Statut de la réponse pour $endpoint: ${response.statusCode}');
      debugPrint('Corps de la réponse pour $endpoint: ${response.body}');

      if (response.statusCode >= 200 && response.statusCode < 300) {
        try {
          final responseBody = jsonDecode(utf8.decode(response.bodyBytes));
          if (endpoint == '/login/' && responseBody['token'] != null) {
            String userType = responseBody['profile']?['role'] ?? 'mobile_user';
            await saveAuthToken(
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
        } on FormatException {
          return {
            'success': false,
            'message': "Erreur: le serveur a renvoyé une réponse non-JSON.",
            'statusCode': response.statusCode,
          };
        }
      } else {
        try {
          final errorBody = jsonDecode(utf8.decode(response.bodyBytes));
          String errorMessage = 'Erreur du serveur.';
          if (errorBody is Map) {
            if (errorBody['message'] != null) {
              errorMessage = errorBody['message'];
            } else if (errorBody['detail'] != null) {
              errorMessage = errorBody['detail'];
            } else if (errorBody.isNotEmpty) {
              errorMessage =
                  errorBody.values.first is List
                      ? errorBody.values.first[0]
                      : errorBody.values.first.toString();
            }
          } else if (errorBody is List && errorBody.isNotEmpty) {
            errorMessage = errorBody[0].toString();
          }
          return {
            'success': false,
            'message': errorMessage,
            'statusCode': response.statusCode,
          };
        } on FormatException {
          return {
            'success': false,
            'message': "Erreur du serveur (réponse non-JSON).",
            'statusCode': response.statusCode,
          };
        }
      }
    } on http.ClientException {
      debugPrint('Erreur réseau ClientException');
      return {
        'success': false,
        'message':
            "Impossible de se connecter au serveur. Vérifiez votre connexion.",
      };
    } catch (e) {
      debugPrint('Erreur inattendue dans _sendRequest: $e');
      return {
        'success': false,
        'message': "Une erreur inattendue est survenue: ${e.toString()}",
      };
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

  // --- NOUVELLES MÉTHODES POUR LES APPELS ---

  // Enregistrer un nouvel appel sur Django
  Future<Map<String, dynamic>> createCall(Map<String, dynamic> callData) async {
    debugPrint('Attempting to create call on Django backend.');
    return _sendRequest(
      'POST',
      '/calls/', // Endpoint API Django pour les appels (à créer)
      data: callData,
    );
  }

  // Récupérer les appels d'un utilisateur depuis Django
  Future<List<dynamic>> getCallsForUser(String userId) async {
    debugPrint('Attempting to get calls for user $userId from Django backend.');
    final response = await _sendRequest(
      'GET',
      '/calls/?user_id=$userId', // Endpoint API Django pour les appels (à créer)
    );
    if (response['success']) {
      // L'API DRF paginée renvoie souvent un objet avec 'results'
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
        // Gérer la déconnexion si le jeton est invalide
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

  // DÉBUT DE LA PARTIE LIÉE À LA RÉCUPÉRATION DES SAMPLEITEMS POUR L'APP MOBILE
  // Cette méthode est responsable de la récupération des SampleItems depuis le backend Django.
  // Elle appelle l'endpoint '/sample-items/' qui, côté Django (dans views.py),
  // est configuré pour retourner uniquement les SampleItems assignés à l'utilisateur connecté
  // et ayant un statut pertinent ('assigned' ou 'in_progress').
  Future<List<dynamic>> getAssignedSampleItems() async {
    debugPrint(
      'Attempting to get assigned sample items from Django backend at $_apiBaseUrl/sample-items/assigned/',
    );
    final response = await _sendRequest('GET', '/sample-items/assigned/');
    if (response['success']) {
      // Les vues de liste de Django REST Framework (DRF) peuvent paginer les résultats.
      // Si c'est le cas, les données réelles se trouvent souvent dans la clé 'results'.
      // Sinon, elles sont directement dans 'data'.
      if (response['data'] is List) {
        debugPrint('Received a list directly from API (not paginated).');
        return response['data'];
      } else if (response['data'] is Map &&
          response['data'].containsKey('results')) {
        debugPrint(
          'Received paginated data from API. Extracting from "results" key.',
        );
        return response['data']['results'];
      } else {
        // Gérer le cas où la structure de la réponse n'est ni une liste ni un map avec 'results'
        debugPrint(
          'Unexpected data structure for assigned sample items: ${response['data']}',
        );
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
