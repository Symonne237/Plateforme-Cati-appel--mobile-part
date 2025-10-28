// lib/services/audio_recorder_service.dart - VERSION CORRIGÉE
import 'dart:async'; // AJOUTEZ CETTE LIGNE
import 'package:flutter_sound/flutter_sound.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'dart:convert';

class AudioRecorderService {
  late FlutterSoundRecorder _audioRecorder;
  String? _currentRecordingPath;
  bool _isRecording = false;
  bool _isInitialized = false;

  // Pour la gestion de la durée avec stream
  StreamSubscription<RecordingDisposition>? _progressSubscription;
  int _currentDurationMs = 0;

  AudioRecorderService() {
    _audioRecorder = FlutterSoundRecorder();
  }

  // Initialiser l'enregistreur
  Future<bool> initialize() async {
    if (_isInitialized) return true;

    try {
      // Demander les permissions
      var status = await Permission.microphone.status;
      if (!status.isGranted) {
        status = await Permission.microphone.request();
      }

      if (!status.isGranted) {
        print("❌ Permission microphone refusée");
        return false;
      }

      await _audioRecorder.openRecorder();
      _isInitialized = true;
      print("✅ Enregistreur audio initialisé avec succès");
      return true;
    } catch (e) {
      print("❌ Erreur initialisation enregistreur: $e");
      return false;
    }
  }

  // Démarrer l'enregistrement
  Future<bool> startRecording() async {
    if (!await initialize()) {
      return false;
    }

    try {
      // Créer le chemin du fichier avec path_provider
      final directory = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      _currentRecordingPath = '${directory.path}/call_recording_$timestamp.m4a';

      // Configurer la fréquence des mises à jour de progression
      _audioRecorder.setSubscriptionDuration(const Duration(milliseconds: 100));

      // Démarrer l'enregistrement
      await _audioRecorder.startRecorder(
        toFile: _currentRecordingPath,
        codec: Codec.aacMP4,
      );

      // Démarrer l'écoute de la progression
      _startProgressListening();

      _isRecording = true;
      _currentDurationMs = 0;

      print("🎙️ Enregistrement démarré: $_currentRecordingPath");
      return true;
    } catch (e) {
      print("❌ Erreur démarrage enregistrement: $e");
      return false;
    }
  }

  // Démarrer l'écoute de la progression
  void _startProgressListening() {
    _progressSubscription = _audioRecorder.onProgress?.listen((disposition) {
      _currentDurationMs = disposition.duration.inMilliseconds;

      // Debug optionnel : afficher la progression
      if (_currentDurationMs % 5000 == 0) {
        // Toutes les 5 secondes
        print("⏱️ Durée enregistrement: ${_currentDurationMs ~/ 1000}s");
      }
    });
  }

  // Arrêter l'écoute de la progression
  void _stopProgressListening() {
    _progressSubscription?.cancel();
    _progressSubscription = null;
  }

  // Arrêter l'enregistrement et convertir en base64
  Future<String?> stopRecording() async {
    if (!_isRecording) {
      print("⚠️ Aucun enregistrement en cours à arrêter");
      return null;
    }

    try {
      // Arrêter l'écoute de la progression
      _stopProgressListening();

      // Arrêter l'enregistrement
      await _audioRecorder.stopRecorder();
      _isRecording = false;

      print(
        "✅ Enregistrement arrêté - Durée totale: ${_currentDurationMs ~/ 1000}s",
      );

      // Lire le fichier et convertir en base64
      if (_currentRecordingPath != null) {
        final file = File(_currentRecordingPath!);
        if (await file.exists()) {
          final bytes = await file.readAsBytes();
          final base64String = base64Encode(bytes);

          // Format pour le backend
          final audioBase64 = "data:audio/mp4;base64,$base64String";

          print("✅ Enregistrement converti en base64 - ${bytes.length} octets");

          // Nettoyer le fichier temporaire
          await file.delete();
          _currentRecordingPath = null;
          _currentDurationMs = 0;

          return audioBase64;
        } else {
          print("❌ Fichier d'enregistrement introuvable");
        }
      }
      return null;
    } catch (e) {
      print("❌ Erreur arrêt enregistrement: $e");
      return null;
    }
  }

  // Obtenir la durée actuelle de l'enregistrement (en secondes)
  int getCurrentDuration() {
    return _currentDurationMs ~/ 1000;
  }

  // Obtenir la durée actuelle de l'enregistrement (en millisecondes)
  int getCurrentDurationMs() {
    return _currentDurationMs;
  }

  // Formater la durée en string lisible (mm:ss)
  String getFormattedDuration() {
    final seconds = _currentDurationMs ~/ 1000;
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  // Annuler l'enregistrement (sans sauvegarder)
  Future<void> cancelRecording() async {
    if (!_isRecording) return;

    try {
      _stopProgressListening();
      await _audioRecorder.stopRecorder();
      _isRecording = false;

      // Supprimer le fichier temporaire
      if (_currentRecordingPath != null) {
        final file = File(_currentRecordingPath!);
        if (await file.exists()) {
          await file.delete();
        }
        _currentRecordingPath = null;
      }

      _currentDurationMs = 0;
      print("❌ Enregistrement annulé");
    } catch (e) {
      print("❌ Erreur lors de l'annulation: $e");
    }
  }

  // Vérifier si l'enregistrement est en cours
  bool get isRecording => _isRecording;

  // Obtenir le chemin du fichier en cours
  String? get currentRecordingPath => _currentRecordingPath;

  // Libérer les ressources
  void dispose() {
    _stopProgressListening();
    _audioRecorder.closeRecorder();
    _isInitialized = false;
    print("🔇 Enregistreur audio fermé");
  }
}
