// lib/models/call_model.dart

import 'package:cloud_firestore/cloud_firestore.dart'; // Gardé pour Timestamp si besoin pour d'autres parties, mais pas pour la sérialisation Django directe
import 'package:sqflite/sqflite.dart'; // Gardé pour la base de données locale SQLite

enum Qualification { appelReussi, echecAppel, appelReporte, refusRepondant }

class Appel {
  final int? localId;
  final String?
  firestoreId; // Peut être supprimé si Firebase n'est plus utilisé du tout
  final String userId;
  final String numeroAppele;
  final DateTime heureDebut;
  final DateTime heureFin;
  final int dureeMs;
  final int dureeSec;
  final DateTime date;
  final String? audio;
  final String? format;
  final int? tailleOctets;
  final String? fileName;
  final String? erreur;
  final DateTime createdAt;
  final Qualification qualification;
  final bool isSynced;

  Appel({
    this.localId,
    this.firestoreId,
    required this.userId,
    required this.numeroAppele,
    required this.heureDebut,
    required this.heureFin,
    required this.dureeMs,
    required this.dureeSec,
    required this.date,
    this.audio,
    this.format,
    this.tailleOctets,
    this.fileName,
    this.erreur,
    required this.createdAt,
    required this.qualification,
    this.isSynced = false,
  });

  // Factory pour créer un Appel depuis une Map Firestore (peut être supprimé si Firebase n'est plus utilisé)
  factory Appel.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return Appel(
      firestoreId: doc.id,
      userId: data['userId'] ?? '',
      numeroAppele: data['numeroAppele'] ?? '',
      heureDebut: (data['heureDebut'] as Timestamp).toDate(),
      heureFin: (data['heureFin'] as Timestamp).toDate(),
      dureeMs: data['dureeMs'] ?? 0,
      dureeSec: data['dureeSec'] ?? 0,
      date: (data['date'] as Timestamp).toDate(),
      audio: data['audio'],
      format: data['format'],
      tailleOctets: data['tailleOctets'],
      fileName: data['fileName'],
      erreur: data['erreur'],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      qualification: _parseQualification(data['qualification'] as String),
      isSynced: true,
    );
  }

  // Factory pour créer un Appel depuis une Map de la base de données locale (SQLite)
  factory Appel.fromLocalMap(Map<String, dynamic> map) {
    return Appel(
      localId: map['id'] as int?,
      userId: map['userId'] as String,
      numeroAppele: map['numeroAppele'] as String,
      heureDebut: DateTime.fromMillisecondsSinceEpoch(map['heureDebut'] as int),
      heureFin: DateTime.fromMillisecondsSinceEpoch(map['heureFin'] as int),
      dureeMs: map['dureeMs'] as int,
      dureeSec: map['dureeSec'] as int,
      date: DateTime.fromMillisecondsSinceEpoch(map['date'] as int),
      audio: map['audio'] as String?,
      format: map['format'] as String?,
      tailleOctets: map['tailleOctets'] as int?,
      fileName: map['fileName'] as String?,
      erreur: map['erreur'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int),
      qualification: _parseQualification(map['qualification'] as String),
      isSynced: (map['isSynced'] as int) == 1,
    );
  }

  // Convertit l'objet Appel en Map pour la base de données locale (SQLite)
  Map<String, dynamic> toLocalMap() {
    return {
      'userId': userId,
      'numeroAppele': numeroAppele,
      'heureDebut': heureDebut.millisecondsSinceEpoch,
      'heureFin': heureFin.millisecondsSinceEpoch,
      'dureeMs': dureeMs,
      'dureeSec': dureeSec,
      'date': date.millisecondsSinceEpoch,
      'audio': audio,
      'format': format,
      'tailleOctets': tailleOctets,
      'fileName': fileName,
      'erreur': erreur,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'qualification': qualification.toString().split('.').last,
      'isSynced': isSynced ? 1 : 0,
    };
  }

  static Qualification _parseQualification(String value) {
    switch (value) {
      case 'appelReussi':
        return Qualification.appelReussi;
      case 'echecAppel':
        return Qualification.echecAppel;
      case 'appelReporte':
        return Qualification.appelReporte;
      case 'refusRepondant':
        return Qualification.refusRepondant;
      default:
        return Qualification.echecAppel;
    }
  }

  // Convertit l'objet Appel en Map pour l'API Django
  Map<String, dynamic> toDjangoMap() {
    return {
      'user': userId, // Django attendra l'ID de l'utilisateur
      'numero_appele': numeroAppele, // Nom de champ Django
      'heure_debut':
          heureDebut
              .toIso8601String(), // Format ISO 8601 pour Django DateTimeField
      'heure_fin': heureFin.toIso8601String(),
      'duree_ms': dureeMs,
      'duree_sec': dureeSec,
      'date_appel':
          date.toIso8601String().split(
            'T',
          )[0], // Juste la date pour un DateField
      'audio_base64': audio, // Le champ audio encodé
      'format_audio': format,
      'taille_octets': tailleOctets,
      'file_name': fileName,
      'erreur': erreur,
      'created_at': createdAt.toIso8601String(),
      'qualification':
          qualification
              .toString()
              .split('.')
              .last, // 'appelReussi', 'echecAppel' etc.
    };
  }

  // Factory pour créer un Appel depuis une Map reçue de l'API Django
  factory Appel.fromDjangoMap(Map<String, dynamic> map) {
    return Appel(
      // Django renverra probablement un ID pour l'appel créé, utilisez-le comme firestoreId ou un nouveau djangoId
      // firestoreId: map['id']?.toString(), // Si Django renvoie un 'id'
      userId: map['user'].toString(), // L'ID de l'utilisateur de Django
      numeroAppele: map['numero_appele'] ?? '',
      heureDebut: DateTime.parse(map['heure_debut']),
      heureFin: DateTime.parse(map['heure_fin']),
      dureeMs: map['duree_ms'] ?? 0,
      dureeSec: map['duree_sec'] ?? 0,
      date: DateTime.parse(map['date_appel']),
      audio: map['audio_base64'],
      format: map['format_audio'],
      tailleOctets: map['taille_octets'],
      fileName: map['file_name'],
      erreur: map['erreur'],
      createdAt: DateTime.parse(map['created_at']),
      qualification: _parseQualification(map['qualification'] as String),
      isSynced: true, // Si ça vient de Django, c'est synchronisé
    );
  }

  // Méthode pour Firebase (peut être supprimée si Firebase n'est plus utilisé)
  Map<String, dynamic> toFirestoreMap() {
    return {
      'userId': userId,
      'numeroAppele': numeroAppele,
      'heureDebut': Timestamp.fromDate(heureDebut),
      'heureFin': Timestamp.fromDate(heureFin),
      'dureeMs': dureeMs,
      'dureeSec': dureeSec,
      'date': Timestamp.fromDate(date),
      'audio': audio,
      'format': format,
      'tailleOctets': tailleOctets,
      'fileName': fileName,
      'erreur': erreur,
      'createdAt': Timestamp.fromDate(createdAt),
      'qualification': qualification.toString().split('.').last,
    };
  }
}
