// lib/screens/call_screen.dart

import 'dart:async';
import 'dart:convert';
import 'package:calling_app/models/call_model.dart';
import 'package:calling_app/services/call_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:calling_app/services/django_api_service.dart';
import 'package:calling_app/services/auth.dart';
import 'package:url_launcher/url_launcher.dart'; // NOUVEL IMPORT pour url_launcher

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

  String _userID = '';
  String _userName = 'Enquêteur';
  String? _callingNumber;
  bool _permissionDenied = false;
  bool _isLoadingUser = true;
  bool _isLoadingNumbers = true;

  final AppelService _appelService = AppelService();
  final MethodChannel _channel = const MethodChannel('com.example.app/phone');
  String? _currentAudioPath;
  DateTime? _callStartTime;
  StreamSubscription? _connectivitySubscription;
  Timer? _callTimer;
  bool _callEnded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadUserDataAndNumbers();
    _checkPermissions();
    _initConnectivityListener();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _appelService.syncPendingCalls();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connectivitySubscription?.cancel();
    _callTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermissions();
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

  Future<void> _checkPermissions() async {
    try {
      final bool hasPermission = await _channel.invokeMethod(
        'checkPermissions',
      );
      setState(() {
        _permissionDenied = !hasPermission;
      });
    } on PlatformException {
      setState(() {
        _permissionDenied = true;
      });
    }
  }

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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur de chargement des données: $e")),
      );
    } finally {
      setState(() {
        _isLoadingUser = false;
        _isLoadingNumbers = false;
      });
    }
  }

  Future<void> _loadAssignedPhoneNumbers() async {
    setState(() {
      isLoading = true;
    });
    try {
      debugPrint(
        'Attempting to load assigned phone numbers in CallScreenState...',
      );
      final List<dynamic> items =
          await _djangoApiService.getAssignedSampleItems();
      debugPrint('Raw items received from API: $items');

      if (items.isEmpty) {
        debugPrint('No sample items received or list is empty.');
      }

      setState(() {
        phoneNumbers =
            items.map((item) {
              debugPrint('Mapping item: $item');
              final String phoneNumber =
                  item['phone_number']?.toString() ?? 'N/A';
              final String name = item['name']?.toString() ?? 'Inconnu';
              final String gender = item['gender']?.toString() ?? 'N/A';
              final String? cawiLink = item['survey']?['cawi_link']?.toString();

              debugPrint(
                'Mapped PhoneNumberData: Number: $phoneNumber, Name: $name, Gender: $gender, CAWI: $cawiLink',
              );

              return PhoneNumberData(
                number: phoneNumber,
                name: name,
                gender: gender,
                cawiLink: cawiLink,
              );
            }).toList();
        isLoading = false;
      });
      debugPrint('Successfully loaded ${phoneNumbers.length} sample items.');
    } catch (e) {
      debugPrint(
        "Error loading assigned phone numbers from Django in CallScreen: $e",
      );
      setState(() {
        phoneNumbers = [];
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load contacts: ${e.toString()}')),
      );
    }
  }

  Future<void> makeCall(String phoneNumber) async {
    try {
      setState(() {
        _callingNumber = phoneNumber;
        _callStartTime = DateTime.now();
        _callEnded = false;
      });

      _currentAudioPath = await _channel.invokeMethod('startCall', {
        'phoneNumber': phoneNumber,
        'userID': _userID,
        'userName': _userName,
      });

      _callTimer?.cancel();

      _callTimer = Timer(const Duration(seconds: 10), () async {
        if (!_callEnded) {
          await _endCall(phoneNumber);
        }
      });
    } on PlatformException catch (e) {
      _resetCallState();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Erreur: ${e.message}")));
    }
  }

  Future<void> _endCall(String phoneNumber) async {
    if (_callEnded || !mounted) {
      return;
    }

    setState(() => _callEnded = true);

    try {
      final stopResult = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'stopRecording',
      );
      final duration = stopResult?['duration'] as int? ?? 0;

      final Qualification? qualification = await _showQualificationDialog();

      if (qualification != null) {
        await _appelService.enregistrerAppel(
          userId: _userID,
          numeroAppele: phoneNumber,
          heureDebut: _callStartTime!,
          heureFin: DateTime.now(),
          filePath: _currentAudioPath ?? '',
          dureeMs: duration,
          qualification: qualification,
        );
      }
    } catch (e) {
      debugPrint('Erreur fin appel: $e');
    } finally {
      _resetCallState();
    }
  }

  void _resetCallState() {
    if (mounted) {
      setState(() {
        _callingNumber = null;
        _callEnded = false;
      });
    }
  }

  Future<Qualification?> _showQualificationDialog() async {
    return await showDialog<Qualification>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Quelle est la raison de l'arrêt de l'appel ?"),
          actions: <Widget>[
            TextButton(
              onPressed:
                  () => Navigator.pop(context, Qualification.appelReussi),
              child: const Text('Appel réussi'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, Qualification.echecAppel),
              child: const Text('Échec de l\'appel'),
            ),
            TextButton(
              onPressed:
                  () => Navigator.pop(context, Qualification.appelReporte),
              child: const Text('Appel reporté'),
            ),
            TextButton(
              onPressed:
                  () => Navigator.pop(context, Qualification.refusRepondant),
              child: const Text('Refus du répondant'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:
            _isLoadingUser
                ? const Text("Bonjour...")
                : Text("Bonjour $_userName!"),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await _authMethods.deconnecterUtilisateur();
              // ignore: use_build_context_synchronously
              Navigator.of(context).popUntil((route) => route.isFirst);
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
          if (_isLoadingUser || _isLoadingNumbers)
            const Center(child: CircularProgressIndicator())
          else
            Expanded(
              child:
                  phoneNumbers.isEmpty
                      ? const Center(child: Text("Aucun numéro disponible"))
                      : ListView.builder(
                        itemCount: phoneNumbers.length,
                        itemBuilder: (context, index) {
                          final phoneNumberData = phoneNumbers[index];
                          final isCalling =
                              _callingNumber == phoneNumberData.number;

                          return Card(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            child: ListTile(
                              title: Text(
                                '${phoneNumberData.name} (${phoneNumberData.gender})',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    phoneNumberData.number,
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                  if (phoneNumberData.cawiLink != null &&
                                      phoneNumberData.cawiLink!.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 4.0),
                                      child: GestureDetector(
                                        onTap: () async {
                                          // Marqué comme async car launchUrl est asynchrone
                                          debugPrint(
                                            'Tentative de lancement de l\'URL : ${phoneNumberData.cawiLink}',
                                          );
                                          final Uri url = Uri.parse(
                                            phoneNumberData.cawiLink!,
                                          ); // Crée un objet Uri
                                          if (await canLaunchUrl(url)) {
                                            // Vérifie si l'URL peut être lancée
                                            await launchUrl(
                                              url,
                                              mode:
                                                  LaunchMode
                                                      .externalApplication,
                                            ); // Lance l'URL dans un navigateur externe
                                          } else {
                                            // Affiche un message d'erreur si l'URL ne peut pas être ouverte
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  'Impossible d\'ouvrir le lien: ${phoneNumberData.cawiLink}',
                                                ),
                                              ),
                                            );
                                          }
                                        },
                                        child: const Text(
                                          'Lien Enquête CAWI',
                                          style: TextStyle(
                                            color: Colors.blue,
                                            decoration:
                                                TextDecoration.underline,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              trailing: IconButton(
                                icon: Icon(
                                  isCalling ? Icons.call_end : Icons.call,
                                  color: isCalling ? Colors.red : Colors.green,
                                ),
                                onPressed:
                                    isCalling
                                        ? null
                                        : () =>
                                            makeCall(phoneNumberData.number),
                              ),
                            ),
                          );
                        },
                      ),
            ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            onPressed: () async {
              final localCalls = await _appelService.getAllCalls();
              final djangoCalls = await _appelService.getCallsFromDjango(
                _userID,
              );

              showDialog(
                context: context,
                builder:
                    (context) => AlertDialog(
                      title: const Text('Statut des Appels'),
                      content: Text(
                        '${localCalls.length} appels enregistrés localement.\n'
                        '${djangoCalls.length} appels récupérés de Django.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('OK'),
                        ),
                      ],
                    ),
              );
            },
            heroTag: null,
            child: const Icon(Icons.storage),
          ),
          const SizedBox(height: 10),
          FloatingActionButton(
            onPressed: () async {
              await _appelService.exportDatabase();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Base de données exportée dans Téléchargements',
                  ),
                ),
              );
            },
            heroTag: null,
            child: const Icon(Icons.import_export),
          ),
        ],
      ),
    );
  }
}
