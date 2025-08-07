// lib/screens/forgot_password_screens.dart

import 'package:calling_app/screens/signup_screen.dart';
// import 'package:firebase_auth/firebase_auth.dart'; // À SUPPRIMER
import 'package:flutter/material.dart';

class ForgotPasswordScreens extends StatefulWidget {
  const ForgotPasswordScreens({super.key});

  @override
  State<ForgotPasswordScreens> createState() => _ForgotPasswordScreensState();
}

class _ForgotPasswordScreensState extends State<ForgotPasswordScreens> {
  String email = "";
  TextEditingController mailController = TextEditingController();

  final _formkey = GlobalKey<FormState>();

  // La fonction resetPassword() doit être adaptée ou supprimée
  // car elle utilise FirebaseAuth.
  resetPassword() async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          "La réinitialisation du mot de passe est gérée par le système d'administration web. Veuillez contacter le support.",
          style: TextStyle(fontSize: 16.0),
        ),
      ),
    );
    // Si vous implémentez une API Django pour cela, le code irait ici.
    // try {
    //   await FirebaseAuth.instance.sendPasswordResetEmail(email: email); // Ceci est Firebase spécifique
    //   // ... votre logique de réinitialisation Django ici
    // } on FirebaseAuthException catch (e) {
    //   // ... (gestion des erreurs Firebase)
    // }
  }

  @override
  void dispose() {
    mailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Background content (from CustomScaffold) - assuming CustomScaffold handles it
          // You might need to adjust this if CustomScaffold adds more than just child
          Container(
            height: double.infinity,
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color.fromARGB(255, 10, 80, 10), // Couleur de début du dégradé (vert foncé)
                  Color.fromARGB(255, 20, 160, 20), // Couleur de fin du dégradé (vert plus clair)
                ],
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 25.0),
                child: Form(
                  key: _formkey,
                  child: Column(
                    children: [
                      const SizedBox(height: 150.0), // Ajustez l'espacement si nécessaire

                      const Text(
                        "Mot de passe oublié",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 30.0,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 30.0),

                      const Text(
                        "Entrez votre email pour réinitialiser votre mot de passe.",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18.0,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20.0),

                      // Champ Email
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: TextFormField(
                          controller: mailController,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Veuillez entrer votre email';
                            }
                            if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value)) {
                              return 'Veuillez entrer un email valide';
                            }
                            return null;
                          },
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            hintText: 'Email',
                            contentPadding: EdgeInsets.all(15),
                          ),
                          style: const TextStyle(color: Colors.black),
                        ),
                      ),
                      const SizedBox(height: 20.0),

                      // Bouton Réinitialiser le mot de passe
                      GestureDetector(
                        onTap: () {
                          if (_formkey.currentState!.validate()) {
                            setState(() {
                              email = mailController.text;
                            });
                            resetPassword(); // Appelle la fonction modifiée
                          }
                        },
                        child: Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: const Color.fromARGB(255, 184, 166, 6), // Couleur similaire à votre design
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: const Text(
                            'Réinitialiser le mot de passe',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 25.0),

                      // Lien vers la page d'inscription
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            "Vous n'avez pas de compte ?",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18.0,
                            ),
                          ),
                          const SizedBox(width: 5.0), // Modifié de height à width
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const SignupScreen(),
                                ),
                              );
                            },
                            child: const Text(
                              "Créer",
                              style: TextStyle(
                                color: Color.fromARGB(255, 184, 166, 6),
                                fontSize: 20.0,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}