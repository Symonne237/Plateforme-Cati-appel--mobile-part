// lib/services/database.dart

// import 'package:cloud_firestore/cloud_firestore.dart'; // À SUPPRIMER
import 'package:flutter/material.dart';
// import 'package:calling_app/models/call_model.dart'; // Assurez-vous que ce modèle est toujours pertinent si vous ne migrez pas les appels.

// Si FirebaseFirestore n'est plus utilisé du tout dans cette classe, supprimez l'import et l'instance 'db'
// class DatabaseMethods {
//   FirebaseFirestore db = FirebaseFirestore.instance;

//   Future addUser(String userId, Map<String, dynamic> userInfoMap) {
//     return FirebaseFirestore.instance
//         .collection("User")
//         .doc(userId)
//         .set(userInfoMap);
//   }

//   Future<void> mettreAJourUtilisateur(
//     String userId,
//     Map<String, dynamic> donneesUtilisateur,
//   ) async {
//     try {
//       await db.collection("utilisateurs").doc(userId).set({
//         ...donneesUtilisateur,
//         'updatedAt': FieldValue.serverTimestamp(),
//       }, SetOptions(merge: true));
//     } catch (e) {
//       debugPrint("Erreur mise à jour utilisateur Firestore: $e");
//       rethrow;
//     }
//   }

//   Future<Map<String, dynamic>> obtenirUtilisateur(String userId) async {
//     try {
//       DocumentSnapshot doc =
//           await db.collection("utilisateurs").doc(userId).get();
//       return doc.data() as Map<String, dynamic>;
//     } catch (e) {
//       debugPrint("Erreur récupération utilisateur Firestore: $e");
//       rethrow;
//     }
//   }

//   // Ces méthodes seront remplacées par AppelService et DjangoApiService
//   // Future<void> enregistrerAppel(...) { ... }
//   // Future<List<Map<String, dynamic>>> obtenirAppelsUtilisateur(...) { ... }

//   Future<void> mettreAJourNumerosUtilisateur(
//     String userId,
//     List<String> numeros,
//   ) async {
//     try {
//       await db.collection("utilisateurs").doc(userId).update({
//         'numeros': numeros,
//         'updatedAt': FieldValue.serverTimestamp(),
//       });
//     } catch (e) {
//       debugPrint("Erreur mise à jour numéros utilisateur Firestore: $e");
//       rethrow;
//     }
//   }

//   Stream<QuerySnapshot> getChats(String chatRoomId) {
//     return FirebaseFirestore.instance
//         .collection("chatrooms")
//         .doc(chatRoomId)
//         .collection("chats")
//         .orderBy("time")
//         .snapshots();
//   }

//   Stream<QuerySnapshot> getConversationMessages(String id) {
//     return FirebaseFirestore.instance
//         .collection("chatrooms")
//         .doc(id)
//         .collection("chats")
//         .orderBy("time", descending: true)
//         .snapshots();
//   }
// }

// Si cette classe ne sert plus à rien après la migration, vous pouvez la supprimer.
// Pour l'instant, je la commente entièrement si elle n'est plus utilisée pour les appels ou l'authentification.
// Si elle est utilisée pour d'autres données, vous devrez la réévaluer.
