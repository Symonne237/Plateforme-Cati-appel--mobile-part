import 'package:cloud_firestore/cloud_firestore.dart';

class Utilisateur {
  final String id;
  final String nom;
  final String email;
  final List<String> numeros;
  final DateTime createdAt;
  final DateTime updatedAt;

  Utilisateur({
    required this.id,
    required this.nom,
    required this.email,
    required this.numeros,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Utilisateur.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map;
    return Utilisateur(
      id: doc.id,
      nom: data['nom'],
      email: data['email'],
      numeros: List<String>.from(data['numeros'] ?? []),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'nom': nom,
      'email': email,
      'numeros': numeros,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}
