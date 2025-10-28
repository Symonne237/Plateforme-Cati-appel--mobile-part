// lib/screens/call_screen.dart - VERSION COMPLÈTE AVEC AudioRecorderService

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:calling_app/models/call_model.dart';
import 'package:calling_app/services/call_service.dart';
import 'package:calling_app/services/audio_recorder_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:calling_app/services/django_api_service.dart';
import 'package:calling_app/services/auth.dart';

import 'package:flutter_phone_direct_caller/flutter_phone_direct_caller.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:permission_handler/permission_handler.dart';

// IMPORTS POUR LES NOTIFICATIONS
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;

class CallScreen extends StatefulWidget {
  const CallScreen({super.key});

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class PhoneNumberData {
  final String number;
  final String name;
  final String gender;
  final String? cawiLink;

  PhoneNumberData({
    required this.number,
    required this.name,
    required this.gender,
    this.cawiLink,
  });
}

class _CallScreenState extends State<CallScreen> with WidgetsBindingObserver {
  List<PhoneNumberData> phoneNumbers = [];
  bool isLoading = false;

  final DjangoApiService _djangoApiService = DjangoApiService();
  final AuthMethods _authMethods = AuthMethods();
  final AudioRecorderService _audioRecorderService = AudioRecorderService();

  int? _currentCallRecordId;
  String _userID = '';
  String _userName = 'Enquêteur';
  String? _callingNumber;
  bool _permissionDenied = false;
  bool _isLoadingUser = true;
  bool _isLoadingNumbers = true;

  final AppelService _appelService = AppelService();
  DateTime? _callStartTime;
  StreamSubscription? _connectivitySubscription;

  // ÉTATS POUR GÉRER LE PROCESSUS
  bool _isInCallProcess = false;
  bool _isQuestionnaireOpen = false;
  Completer<void>? _callProcessCompleter;

  // TIMER POUR METTRE À JOUR L'AFFICHAGE DE LA DURÉE
  Timer? _durationUpdateTimer;

  // VARIABLE POUR LES NOTIFICATIONS
  late FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initNotifications();
    _loadUserDataAndNumbers();
    _initConnectivityListener();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _appelService.syncPendingCalls();
    });
  }

  // INITIALISATION DU SYSTÈME DE NOTIFICATIONS
  void _initNotifications() async {
    flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

    // CONFIGURATION ANDROID
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // CONFIGURATION iOS
    final DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        );

    final InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsIOS,
        );

    await flutterLocalNotificationsPlugin.initialize(initializationSettings);
    tz.initializeTimeZones();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connectivitySubscription?.cancel();
    _callProcessCompleter?.complete();
    _stopDurationTimer();
    _audioRecorderService.dispose();
    super.dispose();
  }

  void _stopDurationTimer() {
    _durationUpdateTimer?.cancel();
    _durationUpdateTimer = null;
  }

  void _startDurationTimer() {
    _stopDurationTimer();
    _durationUpdateTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted && _audioRecorderService.isRecording) {
        setState(() {
          // Force le rebuild pour mettre à jour l'affichage de la durée
        });
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint("AppLifecycleState changed: $state");

    if (state == AppLifecycleState.resumed) {
      _loadAssignedPhoneNumbers();
    } else if (state == AppLifecycleState.paused) {
      debugPrint("App en arrière-plan");
    }
  }

  void _initConnectivityListener() {
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((
      result,
    ) {
      if (result != ConnectivityResult.none) {
        _appelService.syncPendingCalls();
      }
    });
  }

  // MÉTHODE POUR DÉMARRER L'ENREGISTREMENT AUDIO
  Future<bool> _startAudioRecording() async {
    try {
      final bool started = await _audioRecorderService.startRecording();
      if (started) {
        _startDurationTimer();
      }
      return started;
    } catch (e) {
      debugPrint("❌ Erreur démarrage enregistrement audio: $e");
      return false;
    }
  }

  // MÉTHODE POUR ARRÊTER L'ENREGISTREMENT
  Future<String?> _stopAudioRecording() async {
    _stopDurationTimer();
    return await _audioRecorderService.stopRecording();
  }

  // OBTENIR LE TEXTE DE LA DURÉE FORMATÉE
  String _getRecordingDurationText() {
    return _audioRecorderService.getFormattedDuration();
  }

  // MÉTHODE DE TEST POUR LA CRÉATION D'APPEL
  Future<void> _testCallCreation() async {
    try {
      debugPrint("🧪 TEST: Création d'appel simple");
      
      final testData = {
        'sample_item_phone_number': '0102030405',
        'start_time': DateTime.now().toIso8601String(),
      };

      debugPrint("🔧 Données de test: $testData");
      
      final response = await _djangoApiService.createCall(testData);
      debugPrint("📥 Réponse complète: $response");

      if (response['success'] == true) {
        debugPrint("✅ TEST RÉUSSI - Appel créé avec ID: ${response['data']?['id']}");
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("✅ Test création appel réussi"),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 3),
            ),
          );
        }
      } else {
        debugPrint("❌ TEST ÉCHOUÉ: ${response['message']}");
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("❌ Test échoué: ${response['message']}"),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 5),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint("💥 EXCEPTION pendant le test: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("💥 Exception test: $e"),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  // MÉTHODE CORRIGÉE: Créer l'enregistrement d'appel avec les bons champs
  Future<int?> _createCallRecordOnDjango(PhoneNumberData numberData) async {
    try {
      setState(() {
        _callStartTime = DateTime.now();
        _currentCallRecordId = null;
      });

      if (_userID.isEmpty) {
        debugPrint("User ID is not set. Cannot create call record.");
        return null;
      }

      // CORRECTION: Structure simplifiée et robuste
      final callData = {
        'sample_item_phone_number': numberData.number,
        'start_time': _callStartTime!.toIso8601String(),
        'called_number': numberData.number, // Champ supplémentaire pour compatibilité
      };

      debugPrint("📞 Données envoyées pour création d'appel: $callData");

      final response = await _djangoApiService.createCall(callData);
      
      // DEBUG DÉTAILLÉ
      debugPrint("📥 Réponse création appel: ${response.toString()}");
      
      if (response['success'] == true && response['data'] != null && response['data']['id'] != null) {
        final int recordId = response['data']['id'] as int;
        setState(() {
          _currentCallRecordId = recordId;
        });
        debugPrint("✅ Enregistrement d'appel créé avec succès - ID: $recordId");
        return recordId;
      } else {
        debugPrint("❌ Échec création enregistrement: ${response['message']}");
        debugPrint("❌ Données reçues: ${response['data']}");
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Erreur création appel: ${response['message'] ?? 'Erreur serveur'}"),
              duration: const Duration(seconds: 5),
            ),
          );
        }
        return null;
      }
    } catch (e) {
      debugPrint("❌ Exception lors de la création d'appel: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Erreur création appel: $e"),
            duration: const Duration(seconds: 5),
          ),
        );
      }
      return null;
    }
  }

  // MÉTHODE PRINCIPALE AMÉLIORÉE: Gestion robuste de l'appel AVEC ENREGISTREMENT AUDIO
  void _onNumberTap(PhoneNumberData numberData) async {
    if (_isInCallProcess) {
      debugPrint("Processus d'appel déjà en cours, ignore le nouveau clic");
      return;
    }

    // 1. Vérification de la permission téléphone
    var status = await Permission.phone.status;
    if (status.isDenied) {
      status = await Permission.phone.request();
    }

    if (!status.isGranted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Permission de téléphone refusée."),
            duration: Duration(seconds: 3),
          ),
        );
      }
      return;
    }

    // 2. Début du processus d'appel
    setState(() {
      _isInCallProcess = true;
      _callingNumber = numberData.number;
    });

    _callProcessCompleter = Completer<void>();

    try {
      // 3. Créer l'enregistrement d'appel AVEC GESTION D'ERREUR AMÉLIORÉE
      debugPrint("📞 Création de l'enregistrement d'appel...");
      final int? callRecordId = await _createCallRecordOnDjango(numberData);

      if (callRecordId == null) {
        // ERREUR CRITIQUE - ARRÊTER LE PROCESSUS
        throw Exception("Impossible de créer l'enregistrement d'appel - Vérifiez la connexion et les logs serveur");
      }

      // 4. 🎙️ DÉMARRER L'ENREGISTREMENT AUDIO
      debugPrint("🎙️ Démarrage de l'enregistrement audio...");
      final recordingStarted = await _startAudioRecording();
      if (!recordingStarted) {
        debugPrint("⚠️ Impossible de démarrer l'enregistrement audio, continuation sans audio");
      }

      // 5. Lancer l'appel téléphonique
      debugPrint("📞 Lancement de l'appel vers ${numberData.number}...");
      bool? callResult = await FlutterPhoneDirectCaller.callNumber(
        numberData.number,
      );

      if (callResult != true) {
        throw Exception("Échec du lancement de l'appel - L'application téléphone n'a pas pu s'ouvrir");
      }

      debugPrint("✅ Appel lancé avec succès");

      // 6. Attendre que l'appel soit établi
      await Future.delayed(const Duration(seconds: 3));

      // 7. Ouvrir le questionnaire SI disponible
      if (numberData.cawiLink != null && numberData.cawiLink!.isNotEmpty) {
        debugPrint("📋 Ouverture du questionnaire CAWI...");
        setState(() {
          _isQuestionnaireOpen = true;
        });

        await _openQuestionnaire(numberData.cawiLink!);

        setState(() {
          _isQuestionnaireOpen = false;
        });
        debugPrint("✅ Questionnaire terminé");
      } else {
        debugPrint("ℹ️ Aucun questionnaire disponible, attente simulée...");
        await Future.delayed(const Duration(seconds: 5));
      }

      // 8. Afficher la qualification APRÈS fermeture du questionnaire
      debugPrint("🎯 Affichage du dialogue de qualification...");
      if (mounted) {
        await _showQualificationDialog();
      }
    } catch (e) {
      debugPrint("❌ Erreur critique lors du processus d'appel: $e");

      // Gestion d'erreur robuste
      await _handleCallFailure();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Erreur: ${e.toString()}"),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 6),
          ),
        );
      }
    } finally {
      // 9. NETTOYAGE FINAL AMÉLIORÉ
      debugPrint("🧹 Nettoyage du processus d'appel");
      
      // 🎙️ ARRÊTER L'ENREGISTREMENT AUDIO SI EN COURS
      if (_audioRecorderService.isRecording) {
        debugPrint("🎙️ Arrêt de l'enregistrement audio...");
        await _stopAudioRecording();
      }
      
      if (mounted) {
        setState(() {
          _isInCallProcess = false;
          _callingNumber = null;
          _currentCallRecordId = null;
          _callStartTime = null;
        });
      }
      _callProcessCompleter?.complete();
      _callProcessCompleter = null;
    }
  }

  // MÉTHODE AMÉLIORÉE: Gestion de la qualification avec données complètes ET AUDIO
  Future<void> _handleQualificationSelection(
    String qualification,
    int durationInSeconds,
    DateTime callEndTime,
  ) async {
    final int? currentRecordId = _currentCallRecordId;
    if (currentRecordId == null) {
      debugPrint("❌ ID d'appel manquant pour la qualification");
      return;
    }

    try {
      // 🎙️ ARRÊTER L'ENREGISTREMENT AUDIO ET RÉCUPÉRER LES DONNÉES
      String? audioBase64;
      if (_audioRecorderService.isRecording) {
        debugPrint("🎙️ Arrêt de l'enregistrement audio pour qualification...");
        audioBase64 = await _stopAudioRecording();
        if (audioBase64 != null) {
          debugPrint("✅ Audio récupéré - ${audioBase64.length} caractères");
        }
      }

      // PRÉPARATION DES DONNÉES DE FIN D'APPEL
      final Map<String, dynamic> updateData = {
        'heure_fin': callEndTime.toIso8601String(),
        'duree_sec': durationInSeconds,
        'duree_ms': durationInSeconds * 1000,
      };

      // 🌟 AJOUTER L'AUDIO SI DISPONIBLE
      if (audioBase64 != null) {
        updateData['audio_base64'] = audioBase64;
        debugPrint("🎵 Audio inclus dans la mise à jour");
      }

      // ⚠️ DÉBOGAGE CRITIQUE
      debugPrint('''
🎯 DONNÉES ENVOYÉES POUR FIN D'APPEL:
- Call ID: $currentRecordId
- Qualification: $qualification
- Heure fin: ${updateData['heure_fin']}
- Durée sec: ${updateData['duree_sec']}
- Durée ms: ${updateData['duree_ms']}
- Audio: ${audioBase64 != null ? 'OUI' : 'NON'}
''');

      if (qualification == 'appel_reporte') {
        await _handleCallRescheduling(currentRecordId, updateData);
      } else {
        // ENVOI DES DONNÉES AU BACKEND
        final response = await _djangoApiService.updateCallStatus(
          currentRecordId,
          qualification,
          extraData: updateData,
        );

        if (response['success'] == true) {
          debugPrint("✅ Statut d'appel mis à jour avec succès");
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text("Statut d'appel enregistré avec succès"),
                backgroundColor: Colors.green,
              ),
            );
          }
        } else {
          throw Exception("Échec mise à jour: ${response['message']}");
        }
      }
    } catch (e) {
      debugPrint("❌ Erreur lors de la mise à jour du statut: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Erreur enregistrement statut: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // MÉTHODE AMÉLIORÉE: Gestion du report avec données complètes
  Future<void> _handleCallRescheduling(
    int callRecordId,
    Map<String, dynamic> updateData,
  ) async {
    final DateTime now = DateTime.now();
    final DateTime todayDateOnly = DateTime(now.year, now.month, now.day);

    // Restriction de la sélection de date à AUJOURD'HUI
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: todayDateOnly,
      firstDate: todayDateOnly,
      lastDate: todayDateOnly,
    );

    if (picked != null) {
      final TimeOfDay? time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
      );

      if (time != null) {
        final DateTime scheduledTime = DateTime(
          picked.year,
          picked.month,
          picked.day,
          time.hour,
          time.minute,
        );

        // Vérification que l'heure n'est pas déjà passée
        if (scheduledTime.isBefore(now)) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'L\'heure de report doit être dans le futur aujourd\'hui.',
                ),
                duration: Duration(seconds: 3),
              ),
            );
          }
          return;
        }

        // AJOUT du temps de report aux données existantes
        updateData['scheduled_time'] = scheduledTime.toIso8601String();

        debugPrint("📅 Données de report: $updateData");

        // Mise à jour avec TOUTES les données
        final response = await _djangoApiService.updateCallStatus(
          callRecordId,
          'appel_reporte',
          extraData: updateData,
        );

        if (response['success'] == true) {
          // PLANIFIER LA NOTIFICATION LOCALE
          await _scheduleLocalReminder(
            scheduledTime,
            _callingNumber ?? 'Numéro inconnu',
          );

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Appel reporté à ${TimeOfDay.fromDateTime(scheduledTime).format(context)}',
                ),
                backgroundColor: Colors.orange,
                duration: const Duration(seconds: 3),
              ),
            );
          }
        } else {
          throw Exception("Échec du report: ${response['message']}");
        }
      }
    }
  }

  // MÉTHODE POUR GÉRER LES ÉCHECS D'APPEL
  Future<void> _handleCallFailure() async {
    if (_currentCallRecordId != null) {
      try {
        final DateTime callEndTime = DateTime.now();
        final int durationInSeconds = _callStartTime != null 
            ? callEndTime.difference(_callStartTime!).inSeconds 
            : 0;

        // 🎙️ ARRÊTER L'ENREGISTREMENT AUDIO SI EN COURS
        String? audioBase64;
        if (_audioRecorderService.isRecording) {
          audioBase64 = await _stopAudioRecording();
        }

        final updateData = {
          'heure_fin': callEndTime.toIso8601String(),
          'duree_sec': durationInSeconds,
          'duree_ms': durationInSeconds * 1000,
        };

        // 🌟 AJOUTER L'AUDIO SI DISPONIBLE
        if (audioBase64 != null) {
          updateData['audio_base64'] = audioBase64;
        }

        await _djangoApiService.updateCallStatus(
          _currentCallRecordId!,
          'interrompu',
          extraData: updateData,
        );
        
        debugPrint("✅ Échec d'appel enregistré avec données de fin");
      } catch (e) {
        debugPrint("❌ Erreur enregistrement échec d'appel: $e");
      }
    }
  }

  // MÉTHODE AMÉLIORÉE: Ouverture du questionnaire
  Future<void> _openQuestionnaire(String cawiLink) async {
    try {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder:
              (context) => _QuestionnaireScreen(
                cawiLink: cawiLink,
                onClose: () {
                  debugPrint("Questionnaire fermé par l'utilisateur");
                },
              ),
        ),
      );
    } catch (e) {
      debugPrint("Erreur lors de l'ouverture du questionnaire: $e");
    }
  }

  // MÉTHODE AMÉLIORÉE: Dialogue de qualification avec rechargement forcé
  Future<void> _showQualificationDialog() async {
    final DateTime callEndTime = DateTime.now();
    final int durationInSeconds =
        _callStartTime != null
            ? callEndTime.difference(_callStartTime!).inSeconds
            : 0;

    final int? currentRecordId = _currentCallRecordId;
    if (currentRecordId == null) {
      debugPrint(
        "❌ Impossible d'afficher la qualification: ID d'appel manquant",
      );
      return;
    }

    final String? qualification = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Statut de l\'appel', textAlign: TextAlign.center),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _buildQualificationButton('appel_reussi', '✅ Réussi', context),
                _buildQualificationButton(
                  'refus_repondant',
                  '❌ Refus',
                  context,
                ),
                _buildQualificationButton(
                  'appel_reporte',
                  '⏰ Reporté',
                  context,
                ),
                _buildQualificationButton(
                  'interrompu',
                  '🚫 Interrompu',
                  context,
                ),
                _buildQualificationButton(
                  'pas_de_reponse',
                  '📞 Pas de réponse',
                  context,
                ),
              ],
            ),
          ),
        );
      },
    );

    if (qualification != null && mounted) {
      await _handleQualificationSelection(
        qualification,
        durationInSeconds,
        callEndTime,
      );

      // FORCER le rechargement des numéros après qualification
      await _loadAssignedPhoneNumbers();
    }
  }

  Widget _buildQualificationButton(
    String value,
    String text,
    BuildContext context,
  ) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ElevatedButton(
        onPressed: () => Navigator.of(context).pop(value),
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 12),
        ),
        child: Text(text, style: const TextStyle(fontSize: 16)),
      ),
    );
  }

  // MÉTHODE CORRIGÉE: Planification des notifications locales
  Future<void> _scheduleLocalReminder(
    DateTime scheduledTime,
    String phoneNumber,
  ) async {
    try {
      debugPrint("🔔 Notification planifiée pour: $scheduledTime");

      // Convertir DateTime en TZDateTime
      final location = tz.getLocation('Europe/Paris');
      final tz.TZDateTime scheduledTZTime = tz.TZDateTime.from(
        scheduledTime,
        location,
      );

      // Configurer les détails de la notification Android
      const AndroidNotificationDetails androidPlatformChannelSpecifics =
          AndroidNotificationDetails(
            'call_reminder_channel',
            'Rappels d\'appels',
            channelDescription: 'Notifications pour les appels reportés',
            importance: Importance.high,
            priority: Priority.high,
            enableVibration: true,
          );

      // Configurer les détails de la notification iOS
      const DarwinNotificationDetails iOSPlatformChannelSpecifics =
          DarwinNotificationDetails(
            sound: 'default',
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          );

      // Combiner les détails
      const NotificationDetails platformChannelSpecifics = NotificationDetails(
        android: androidPlatformChannelSpecifics,
        iOS: iOSPlatformChannelSpecifics,
      );

      // PROGRAMMER LA NOTIFICATION
      await flutterLocalNotificationsPlugin.zonedSchedule(
        0,
        'Rappel d\'appel reporté',
        'Il est temps de rappeler le numéro $phoneNumber',
        scheduledTZTime,
        platformChannelSpecifics,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );

      debugPrint("✅ Notification programmée avec succès pour $scheduledTime");
    } catch (e) {
      debugPrint("❌ Erreur lors de la programmation de la notification: $e");
    }
  }

  // MÉTHODE: Chargement des données utilisateur et numéros
  Future<void> _loadUserDataAndNumbers() async {
    setState(() {
      _isLoadingUser = true;
      _isLoadingNumbers = true;
    });

    try {
      _userID = (await _djangoApiService.getUserId())?.toString() ?? '';
      _userName = await _djangoApiService.getUsername() ?? 'Enquêteur';

      await _loadAssignedPhoneNumbers();
    } catch (e) {
      debugPrint("Error loading user data or phone numbers: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Erreur de chargement des données: $e")),
        );
      }
    } finally {
      setState(() {
        _isLoadingUser = false;
        _isLoadingNumbers = false;
      });
    }
  }

  // MÉTHODE: Chargement des numéros assignés
  Future<void> _loadAssignedPhoneNumbers() async {
    setState(() {
      isLoading = true;
    });

    try {
      debugPrint(
        'Attempting to load assigned phone numbers in CallScreenState...',
      );
      final dynamic responseData =
          await _djangoApiService.getAssignedSampleItems();
      debugPrint('Raw items received from API: $responseData');

      if (responseData is List) {
        final List<dynamic> items = responseData;

        setState(() {
          phoneNumbers =
              items
                  .map((item) {
                    if (item is Map<String, dynamic>) {
                      final String phoneNumber =
                          item['phone_number']?.toString() ?? 'N/A';
                      final String name = item['name']?.toString() ?? 'Inconnu';
                      final String gender = item['gender']?.toString() ?? 'N/A';

                      final dynamic surveyData = item['survey'];
                      final String? cawiLink =
                          (surveyData is Map)
                              ? surveyData['cawi_link']?.toString()
                              : null;

                      return PhoneNumberData(
                        number: phoneNumber,
                        name: name,
                        gender: gender,
                        cawiLink: cawiLink,
                      );
                    } else {
                      debugPrint('Skipping invalid item (not a Map): $item');
                      return null;
                    }
                  })
                  .whereType<PhoneNumberData>()
                  .toList();

          isLoading = false;
        });

        debugPrint('Successfully loaded ${phoneNumbers.length} sample items.');
      } else {
        throw Exception(
          'Le serveur a renvoyé un format de données inattendu: ${responseData.runtimeType}',
        );
      }
    } catch (e) {
      debugPrint(
        "Error loading assigned phone numbers from Django in CallScreen: $e",
      );
      setState(() {
        phoneNumbers = [];
        isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load contacts: ${e.toString()}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:
            _isLoadingUser
                ? const Text("Chargement...")
                : Text("Bonjour $_userName!"),
        centerTitle: true,
        actions: [
          // BOUTON DE TEST CRÉATION D'APPEL
          IconButton(
            icon: const Icon(Icons.play_arrow, color: Colors.white),
            onPressed: _testCallCreation,
            tooltip: "Tester création d'appel",
          ),
          if (_isInCallProcess)
            Icon(Icons.phone_in_talk, color: Colors.green.shade700)
          else
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () async {
                await _authMethods.deconnecterUtilisateur();
                if (mounted) {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                }
              },
            ),
        ],
      ),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'Sélectionnez un numéro à appeler',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          
          // INDICATEUR D'ENREGISTREMENT AUDIO
          if (_audioRecorderService.isRecording)
            Container(
              padding: const EdgeInsets.all(12),
              color: Colors.red.withOpacity(0.1),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.mic, color: Colors.red),
                  const SizedBox(width: 8),
                  Text(
                    "Enregistrement audio: ${_getRecordingDurationText()}",
                    style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
            ),
          
          if (_isInCallProcess)
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.green.withOpacity(0.1),
              child: Row(
                children: [
                  Icon(Icons.phone_in_talk, color: Colors.green),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "Appel en cours vers $_callingNumber...",
                      style: TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const CircularProgressIndicator(
                    value: null,
                    color: Colors.green,
                  ),
                ],
              ),
            ),
          if (_isLoadingUser || _isLoadingNumbers)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else if (phoneNumbers.isEmpty)
            const Expanded(
              child: Center(child: Text("Aucun numéro disponible")),
            )
          else
            Expanded(
              child: ListView.builder(
                itemCount: phoneNumbers.length,
                itemBuilder: (context, index) {
                  final phoneNumberData = phoneNumbers[index];
                  final isCalling = _callingNumber == phoneNumberData.number;
                  final isDisabled = _isInCallProcess && !isCalling;

                  return Opacity(
                    opacity: isDisabled ? 0.5 : 1.0,
                    child: Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: ListTile(
                        title: Text(
                          '${phoneNumberData.name} (${phoneNumberData.gender})',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isDisabled ? Colors.grey : null,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(phoneNumberData.number),
                            if (phoneNumberData.cawiLink != null &&
                                phoneNumberData.cawiLink!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4.0),
                                child: Text(
                                  'Questionnaire CAWI disponible',
                                  style: TextStyle(
                                    color: Colors.blue,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        trailing: IconButton(
                          icon: Icon(
                            isCalling ? Icons.call_end : Icons.call,
                            color:
                                isCalling
                                    ? Colors.red
                                    : (isDisabled ? Colors.grey : Colors.green),
                          ),
                          onPressed:
                              isDisabled
                                  ? null
                                  : () => _onNumberTap(phoneNumberData),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
      // BOUTON FLOTTANT POUR LE TEST DE CRÉATION D'APPEL
      floatingActionButton: FloatingActionButton(
        onPressed: _testCallCreation,
        child: const Icon(Icons.bug_report),
        backgroundColor: Colors.blue,
        tooltip: "Tester la création d'appel",
      ),
    );
  }
}

// ÉCRAN DE QUESTIONNAIRE DÉDIÉ
class _QuestionnaireScreen extends StatefulWidget {
  final String cawiLink;
  final VoidCallback onClose;

  const _QuestionnaireScreen({required this.cawiLink, required this.onClose});

  @override
  State<_QuestionnaireScreen> createState() => _QuestionnaireScreenState();
}

class _QuestionnaireScreenState extends State<_QuestionnaireScreen> {
  late final WebViewController _webViewController;

  @override
  void initState() {
    super.initState();
    _webViewController =
        WebViewController()
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          ..loadRequest(Uri.parse(widget.cawiLink));
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        final bool shouldClose =
            await showDialog(
              context: context,
              builder:
                  (context) => AlertDialog(
                    title: const Text('Quitter le questionnaire?'),
                    content: const Text(
                      'Êtes-vous sûr de vouloir quitter le questionnaire?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: const Text('Continuer'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        child: const Text('Quitter'),
                      ),
                    ],
                  ),
            ) ??
            false;

        if (shouldClose) {
          widget.onClose();
        }
        return shouldClose;
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Questionnaire - Appel en cours'),
          backgroundColor: Colors.green,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () async {
              final shouldClose =
                  await showDialog(
                    context: context,
                    builder:
                        (context) => AlertDialog(
                          title: const Text('Quitter le questionnaire?'),
                          content: const Text(
                            'Êtes-vous sûr de vouloir quitter le questionnaire?',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(false),
                              child: const Text('Continuer'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(true),
                              child: const Text('Quitter'),
                            ),
                          ],
                        ),
                  ) ??
                  false;

              if (shouldClose && mounted) {
                widget.onClose();
                Navigator.of(context).pop();
              }
            },
          ),
        ),
        body: WebViewWidget(controller: _webViewController),
      ),
    );
  }
}