// lib/services/call_service.dart

import 'dart:typed_data'; // Importé pour gzip.encode
import 'package:flutter/foundation.dart';
import 'dart:io';
import 'dart:convert';
import 'package:calling_app/models/call_model.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:calling_app/services/local_db.dart'; // Assurez-vous que le chemin est correct
import 'package:calling_app/services/django_api_service.dart'; // NOUVEL IMPORT

class AppelService {
  // Suppression de FirebaseFirestore, car nous utilisons Django
  // final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final LocalDatabase _localDb = LocalDatabase.instance;
  final DjangoApiService _djangoApiService =
      DjangoApiService(); // Instance du service Django
  final int maxSizeBytes = 900000; // Taille max pour l'audio en Base64

  Future<void> enregistrerAppel({
    required String userId,
    required String numeroAppele,
    required DateTime heureDebut,
    required DateTime heureFin,
    required String filePath,
    required int dureeMs,
    required Qualification qualification,
  }) async {
    try {
      debugPrint('Starting to save call...');
      final appel = await _prepareAppel(
        userId: userId,
        numeroAppele: numeroAppele,
        heureDebut: heureDebut,
        heureFin: heureFin,
        filePath: filePath,
        dureeMs: dureeMs,
        qualification: qualification,
      );

      debugPrint('Inserting call to local DB...');
      final localId = await _localDb.insertAppel(appel);
      debugPrint('Call inserted with local ID: $localId');

      await _syncAppel(localId, appel);
    } catch (e) {
      debugPrint('Error saving call: $e');
      rethrow;
    }
  }

  Future<Appel> _prepareAppel({
    required String userId,
    required String numeroAppele,
    required DateTime heureDebut,
    required DateTime heureFin,
    required String filePath,
    required int dureeMs,
    required Qualification qualification,
  }) async {
    String? audioBase64;
    String? format;
    int? tailleOctets;
    String? erreur;

    final audioFile = File(filePath);
    final bool fileExists = await audioFile.exists();

    if (!fileExists) {
      debugPrint("Audio file not found: $filePath");
      erreur = 'audio_non_disponible';
    } else {
      final sizeInBytes = await audioFile.length();
      tailleOctets = sizeInBytes;

      if (sizeInBytes > maxSizeBytes) {
        debugPrint("File too large ($sizeInBytes bytes), saving without audio");
        erreur = 'fichier_trop_volumineux';
      } else {
        final bytes = await audioFile.readAsBytes();
        audioBase64 = base64Encode(bytes);

        // Compression si le fichier est grand mais pas trop volumineux
        if (sizeInBytes > 500000) {
          // Exemple de seuil pour la compression
          final compressedBase64 = await _compressAudio(bytes);
          if (compressedBase64 != null) {
            audioBase64 = compressedBase64;
            format = 'base64_gzip';
          } else {
            format = 'base64'; // Si la compression échoue ou n'est pas utile
          }
        } else {
          format = 'base64';
        }
      }
    }

    return Appel(
      userId: userId,
      numeroAppele: numeroAppele,
      heureDebut: heureDebut,
      heureFin: heureFin,
      dureeMs: dureeMs,
      dureeSec: (dureeMs / 1000).round(),
      date: heureDebut, // Date de l'appel
      audio: audioBase64,
      format: format,
      tailleOctets: tailleOctets,
      fileName: filePath.split('/').last,
      erreur: erreur,
      createdAt: DateTime.now(),
      qualification: qualification,
    );
  }

  // Synchronisation d'un appel individuel vers Django
  Future<void> _syncAppel(int localId, Appel appel) async {
    try {
      final connectivityResult = await Connectivity().checkConnectivity();
      if (connectivityResult == ConnectivityResult.none) {
        debugPrint('No connectivity, call saved locally only');
        return;
      }

      debugPrint('Syncing call to Django backend...');
      final callData =
          appel.toDjangoMap(); // Convertir l'objet Appel en Map pour Django
      final response = await _djangoApiService.createCall(callData);

      if (response['success'] == true) {
        debugPrint('Call synced to Django with response: ${response['data']}');
        await _localDb.markAsSynced(localId);
      } else {
        debugPrint('Failed to sync call to Django: ${response['message']}');
        // Ne pas marquer comme synchronisé si l'API a échoué
      }
    } catch (e) {
      debugPrint('Error syncing call: $e');
    }
  }

  // Synchronisation des appels en attente vers Django
  Future<void> syncPendingCalls() async {
    try {
      final connectivityResult = await Connectivity().checkConnectivity();
      if (connectivityResult == ConnectivityResult.none) return;

      final unsyncedCalls = await _localDb.getUnsyncedAppels();
      for (final call in unsyncedCalls) {
        try {
          final callData =
              call.toDjangoMap(); // Convertir l'objet Appel en Map pour Django
          final response = await _djangoApiService.createCall(callData);

          if (response['success'] == true) {
            await _localDb.markAsSynced(call.localId!);
            debugPrint(
              'Call ${call.localId} synced to Django as ${response['data']}',
            );
          } else {
            debugPrint(
              'Failed to sync call ${call.localId} to Django: ${response['message']}',
            );
          }
        } catch (e) {
          debugPrint('Error syncing call ${call.localId}: $e');
        }
      }
    } catch (e) {
      debugPrint('Error during pending calls sync: $e');
    }
  }

  Future<String?> _compressAudio(Uint8List bytes) async {
    try {
      final compressed = gzip.encode(bytes);
      return compressed.length < bytes.length ? base64Encode(compressed) : null;
    } catch (e) {
      debugPrint('Audio compression error: $e');
      return null;
    }
  }

  Future<List<Appel>> getAllCalls() async {
    return await _localDb.getAllAppels();
  }

  // Nouvelle méthode pour obtenir les appels depuis Django
  Future<List<Appel>> getCallsFromDjango(String userId) async {
    try {
      final List<dynamic> rawCalls = await _djangoApiService.getCallsForUser(
        userId,
      );
      return rawCalls.map((data) => Appel.fromDjangoMap(data)).toList();
    } catch (e) {
      debugPrint('Error getting calls from Django: $e');
      return []; // Retourne une liste vide en cas d'erreur
    }
  }

  Future<void> exportDatabase() async {
    await _localDb.exportDatabase();
  }
}
