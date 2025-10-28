// lib/screens/signup_screen.dart

import 'package:calling_app/screens/signin_screen.dart';
import 'package:calling_app/screens/tasks_screen.dart'; // Supposons que c'est votre écran principal après connexion
import 'package:calling_app/services/auth.dart'; // Votre service d'authentification modifié
import 'package:calling_app/theme/theme.dart';
import 'package:calling_app/widgets/custom_scafold.dart';
import 'package:flutter/material.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formSignupKey = GlobalKey<FormState>();
  bool agreePersonalData = true;

  TextEditingController nameController =
      TextEditingController(); // Pour le username
  TextEditingController mailController =
      TextEditingController(); // Pour l'email
  TextEditingController pwdController =
      TextEditingController(); // Pour le premier mot de passe
  TextEditingController pwd2Controller =
      TextEditingController(); // Pour la confirmation du mot de passe

  AuthMethods authMethods = AuthMethods(); //

  registration() async {
    if (_formSignupKey.currentState!.validate()) {
      //
      if (!agreePersonalData) {
        //
        ScaffoldMessenger.of(context).showSnackBar(
          //
          const SnackBar(
            //
            content: Text(
              //
              "Please accept the terms and conditions.", //
              style: TextStyle(fontSize: 20.0), //
            ),
          ),
        );
        return;
      }

      try {
        final response = await authMethods.inscrireUtilisateur(
          //
          username: nameController.text, //
          email: mailController.text, //
          motDePasse: pwdController.text, //
          motDePasse2: pwd2Controller.text, //
        );

        if (response['success'] == true) {
          //
          ScaffoldMessenger.of(context).showSnackBar(
            //
            SnackBar(
              //
              content: Text(
                //
                response['message'] ?? //
                    "Registered successfully! Please log in now.", //
                style: const TextStyle(fontSize: 20.0), //
              ),
            ),
          );
          Navigator.pushReplacement(
            //
            context,
            MaterialPageRoute(builder: (e) => const SigninScreen()), //
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            //
            SnackBar(
              //
              content: Text(
                //
                response['message'] ?? //
                    "An error occurred during registration.", //
                style: const TextStyle(fontSize: 20.0), //
              ),
            ),
          );
        }
      } catch (e) {
        debugPrint(
          //
          "Unexpected error while registering (global catch): $e", //
        );
        ScaffoldMessenger.of(context).showSnackBar(
          //
          SnackBar(
            //
            content: Text(
              //
              "Something went wrong: ${e.toString()}", //
              style: const TextStyle(fontSize: 20.0), //
            ),
          ),
        );
      } finally {
        // Optionnel: Cacher l'indicateur de chargement
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      //
      child: Column(
        //
        children: [
          const Expanded(flex: 1, child: SizedBox(height: 10)), //
          Expanded(
            //
            flex: 7, //
            child: Container(
              //
              padding: const EdgeInsets.fromLTRB(25.0, 50.0, 25.0, 20.0), //
              decoration: const BoxDecoration(
                //
                color: Colors.white, //
                borderRadius: BorderRadius.only(
                  //
                  topLeft: Radius.circular(40.0), //
                  topRight: Radius.circular(40.0), //
                ),
              ),
              // DÉBUT DE LA CORRECTION : Ajout de SingleChildScrollView
              child: SingleChildScrollView(
                //
                child: Form(
                  //
                  key: _formSignupKey, //
                  child: Column(
                    //
                    crossAxisAlignment: CrossAxisAlignment.center, //
                    children: [
                      Text(
                        //
                        'Create an account', //
                        style: TextStyle(
                          //
                          fontSize: 30.0, //
                          fontWeight: FontWeight.w900, //
                          color: lightColorScheme.primary, //
                        ),
                      ),
                      const SizedBox(height: 40.0), //
                      // Nom d'utilisateur (Username)
                      TextFormField(
                        //
                        controller: nameController, //
                        validator: (text) {
                          //
                          if (text == null || text.isEmpty) {
                            //
                            return 'Username cannot be empty'; //
                          }
                          return null; //
                        },
                        decoration: InputDecoration(
                          //
                          label: const Text('Username'), //
                          hintText: 'Enter your username', //
                          hintStyle: const TextStyle(color: Colors.black26), //
                          border: OutlineInputBorder(
                            //
                            borderSide: const BorderSide(
                              color: Colors.black12,
                            ), //
                            borderRadius: BorderRadius.circular(10), //
                          ),
                          enabledBorder: OutlineInputBorder(
                            //
                            borderSide: const BorderSide(
                              color: Colors.black12,
                            ), //
                            borderRadius: BorderRadius.circular(10), //
                          ),
                        ),
                      ),
                      const SizedBox(height: 25.0), //
                      // Email
                      TextFormField(
                        //
                        controller: mailController, //
                        validator: (text) {
                          //
                          if (text == null || text.isEmpty) {
                            //
                            return 'Email cannot be empty'; //
                          }
                          if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(text)) {
                            //
                            return 'Please enter a valid email address'; //
                          }
                          return null; //
                        },
                        decoration: InputDecoration(
                          //
                          label: const Text('Email'), //
                          hintText: 'Enter your email', //
                          hintStyle: const TextStyle(color: Colors.black26), //
                          border: OutlineInputBorder(
                            //
                            borderSide: const BorderSide(
                              color: Colors.black12,
                            ), //
                            borderRadius: BorderRadius.circular(10), //
                          ),
                          enabledBorder: OutlineInputBorder(
                            //
                            borderSide: const BorderSide(
                              color: Colors.black12,
                            ), //
                            borderRadius: BorderRadius.circular(10), //
                          ),
                        ),
                      ),
                      const SizedBox(height: 25.0), //
                      // Mot de passe
                      TextFormField(
                        //
                        controller: pwdController, //
                        obscureText: true, //
                        validator: (text) {
                          //
                          if (text == null || text.isEmpty) {
                            //
                            return 'Password cannot be empty'; //
                          }
                          if (text.length < 6) {
                            //
                            return 'Password must contain at least 6 characters'; //
                          }
                          return null; //
                        },
                        decoration: InputDecoration(
                          //
                          label: const Text('Password'), //
                          hintText: 'Enter your password', //
                          hintStyle: const TextStyle(color: Colors.black26), //
                          border: OutlineInputBorder(
                            //
                            borderSide: const BorderSide(
                              color: Colors.black12,
                            ), //
                            borderRadius: BorderRadius.circular(10), //
                          ),
                          enabledBorder: OutlineInputBorder(
                            //
                            borderSide: const BorderSide(
                              color: Colors.black12,
                            ), //
                            borderRadius: BorderRadius.circular(10), //
                          ),
                        ),
                      ),
                      const SizedBox(height: 25.0), //
                      // NOUVEAU CHAMP : Confirmation du mot de passe
                      TextFormField(
                        //
                        controller: pwd2Controller, //
                        obscureText: true, //
                        validator: (text) {
                          //
                          if (text == null || text.isEmpty) {
                            //
                            return 'Please confirm your password'; //
                          }
                          if (text != pwdController.text) {
                            //
                            return 'Passwords do not match'; //
                          }
                          return null; //
                        },
                        decoration: InputDecoration(
                          //
                          label: const Text('Confirm password'), //
                          hintText: 'Retype your password', //
                          hintStyle: const TextStyle(color: Colors.black26), //
                          border: OutlineInputBorder(
                            //
                            borderSide: const BorderSide(
                              color: Colors.black12,
                            ), //
                            borderRadius: BorderRadius.circular(10), //
                          ),
                          enabledBorder: OutlineInputBorder(
                            //
                            borderSide: const BorderSide(
                              color: Colors.black12,
                            ), //
                            borderRadius: BorderRadius.circular(10), //
                          ),
                        ),
                      ),
                      const SizedBox(height: 25.0), //

                      Row(
                        //
                        children: [
                          Checkbox(
                            //
                            value: agreePersonalData, //
                            onChanged: (bool? value) {
                              //
                              setState(() {
                                //
                                agreePersonalData = value!; //
                              });
                            },
                            activeColor: lightColorScheme.primary, //
                          ),
                          const Expanded(
                            //
                            child: Text(
                              //
                              'I accept the terms and conditions', //
                              style: TextStyle(color: Colors.black45), //
                              overflow: TextOverflow.ellipsis, //
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 25.0), //

                      SizedBox(
                        //
                        width: double.infinity, //
                        child: ElevatedButton(
                          //
                          onPressed: registration, //
                          child: const Text('Sign up'), //
                        ),
                      ),
                      const SizedBox(height: 25.0), //
                      // Déjà un compte
                      Row(
                        //
                        mainAxisAlignment: MainAxisAlignment.center, //
                        children: [
                          const Text(
                            //
                            'You already have an account ? ', //
                            style: TextStyle(color: Colors.black45), //
                          ),
                          GestureDetector(
                            //
                            onTap: () {
                              //
                              Navigator.pushReplacement(
                                //
                                context,
                                MaterialPageRoute(
                                  //
                                  builder:
                                      (e) =>
                                          const SigninScreen(), // Modification ici pour aller vers SigninScreen
                                ),
                              );
                            },
                            child: Text(
                              //
                              'Sign in', //
                              style: TextStyle(
                                //
                                fontWeight: FontWeight.bold, //
                                color: lightColorScheme.primary, //
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20.0), //
                    ],
                  ),
                ),
              ), // FIN DE LA CORRECTION
            ),
          ),
        ],
      ),
    );
  }
}
