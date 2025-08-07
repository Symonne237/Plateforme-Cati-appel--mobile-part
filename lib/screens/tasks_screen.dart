// lib/screens/tasks_screen.dart

import 'package:calling_app/screens/call_screen.dart';
import 'package:calling_app/screens/forms_screen.dart';
import 'package:flutter/material.dart';
// import 'package:firebase_auth/firebase_auth.dart'; // À SUPPRIMER
// import 'package:cloud_firestore/cloud_firestore.dart'; // À SUPPRIMER
import 'package:calling_app/services/django_api_service.dart'; // NOUVEL IMPORT
import 'package:calling_app/services/auth.dart'; // NOUVEL IMPORT

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  // Suppression de FirebaseAuth et FirebaseFirestore
  // final FirebaseAuth _auth = FirebaseAuth.instance;
  // final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final DjangoApiService _djangoApiService =
      DjangoApiService(); // Instance pour Django
  final AuthMethods _authMethods =
      AuthMethods(); // Instance pour la déconnexion

  String _userName = 'Enquêteur';
  bool _isLoadingUser = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    setState(() {
      _isLoadingUser = true;
    });
    try {
      // Récupérer le nom d'utilisateur depuis SharedPreferences (stocké lors de la connexion Django)
      String? username = await _djangoApiService.getUsername();
      if (username != null && username.isNotEmpty) {
        setState(() {
          _userName = username;
        });
      }
    } catch (e) {
      debugPrint("Error loading user data for tasks screen: $e");
      // Gérer l'erreur si nécessaire
    } finally {
      setState(() {
        _isLoadingUser = false;
      });
    }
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
              await _authMethods
                  .deconnecterUtilisateur(); // Utilise AuthMethods pour la déconnexion Django
              // Navigue vers l'écran d'inscription/connexion ou la route initiale
              // ignore: use_build_context_synchronously
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Sélectionnez une tâche :',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 40),
            Expanded(
              child: GridView.count(
                crossAxisCount: 1,
                childAspectRatio: 4,
                mainAxisSpacing: 20,
                crossAxisSpacing: 20,
                children: [
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const CallScreen(),
                        ),
                      );
                    },
                    child: Card(
                      elevation: 5,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      color: Colors.blueAccent,
                      child: const Center(
                        child: Text(
                          'NUMBERS',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const FormsScreen(),
                        ),
                      );
                    },
                    child: Card(
                      elevation: 5,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      color: Colors.green,
                      child: const Center(
                        child: Text(
                          'SURVEYS',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
