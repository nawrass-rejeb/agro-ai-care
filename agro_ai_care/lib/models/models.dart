import 'dart:convert';


//  HIÉRARCHIE UTILISATEURS
//  Utilisateur (base)
//    ├── Visiteur  (non connecté)
//    └── Agriculteur → AppUser (connecté, stocké en base)


/// Classe de base abstraite — représente tout utilisateur de l'app
abstract class Utilisateur {
  final String id;       // Identifiant unique (UUID v4)
  final String nom;      // Nom affiché dans l'interface
  final String email;    // Adresse email (unique en base)

  const Utilisateur({
    required this.id,
    required this.nom,
    required this.email,
  });

  /// Rôle de l'utilisateur — surchargé dans chaque sous-classe
  String get role;

  /// Indique si l'utilisateur est authentifié
  bool get estConnecte;
}

/// Visiteur — utilisateur non connecté, accès limité
class Visiteur extends Utilisateur {
  const Visiteur()
      : super(
          id:    'guest',
          nom:   'Invité',
          email: 'Mode invité',
        );

  @override
  String get role => 'visiteur';

  @override
  bool get estConnecte => false;

  /// Actions disponibles au visiteur
  void creerCompte() {}  // → navigue vers RegisterScreen
  void seConnecter() {}  // → navigue vers LoginScreen
}

/// Agriculteur — utilisateur connecté, accès complet
/// Hérite de Utilisateur et est représenté en base par AppUser
class Agriculteur extends Utilisateur {
  final String?  avatarPath; // Chemin vers la photo de profil (nullable)
  final DateTime createdAt;  // Date d'inscription
  final Langue   langue;     // Langue préférée de l'interface

  const Agriculteur({
    required super.id,
    required super.nom,
    required super.email,
    required this.createdAt,
    this.avatarPath,
    this.langue = Langue.francais,
  });

  @override
  String get role => 'agriculteur';

  @override
  bool get estConnecte => true;

  /// Convertit un AppUser (persisté en SQLite) en Agriculteur
  factory Agriculteur.fromAppUser(AppUser user) => Agriculteur(
    id:         user.id,
    nom:        user.name,
    email:      user.email,
    createdAt:  user.createdAt,
    avatarPath: user.avatarPath,
  );

  /// Convertit un Agriculteur en AppUser pour la persistance SQLite
  AppUser toAppUser() => AppUser(
    id:         id,
    name:       nom,
    email:      email,
    avatarPath: avatarPath,
    createdAt:  createdAt,
  );

  /// Actions disponibles à l'agriculteur connecté
  void seDeconnecter() {}  // → AuthProvider.logout()
  void voirProfil()    {}  // → ProfileScreen
  void modifierProfil(){}  // → édition du profil
  void changerLangue(Langue nouvelleLangue) {} // → LocaleProvider
}

/// Langue préférée de l'interface
enum Langue {
  francais,
  arabe,
  anglais;

  String get label {
    switch (this) {
      case Langue.francais: return 'Français';
      case Langue.arabe:    return 'العربية';
      case Langue.anglais:  return 'English';
    }
  }

  String get code {
    switch (this) {
      case Langue.francais: return 'fr';
      case Langue.arabe:    return 'ar';
      case Langue.anglais:  return 'en';
    }
  }
}


class AppUser {
  final String   id;
  final String   name;
  final String   email;
  final String?  avatarPath;
  final DateTime createdAt;

  AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.avatarPath,
    required this.createdAt,
  });

  factory AppUser.fromMap(Map<String, dynamic> map) => AppUser(
    id:         map['id'],
    name:       map['name'],
    email:      map['email'],
    avatarPath: map['avatar_path'],
    createdAt:  DateTime.parse(map['created_at']),
  );

  Map<String, dynamic> toMap() => {
    'id':          id,
    'name':        name,
    'email':       email,
    'avatar_path': avatarPath,
    'created_at':  createdAt.toIso8601String(),
  };

  /// Raccourci : obtenir l'Agriculteur correspondant à cet AppUser
  Agriculteur toAgriculteur() => Agriculteur.fromAppUser(this);
}


//  RÉSULTAT DE DIAGNOSTIC 


class DiagnosisResult {
  final String        plantName;
  final String        diseaseName;
  final double        confidence;
  final bool          isHealthy;
  final String        description;
  final List<String>  symptoms;
  final List<Treatment> treatments;
  final String        severity;
  final String        imagePath;
  final DateTime      analyzedAt;
  final String        source;

  DiagnosisResult({
    required this.plantName,
    required this.diseaseName,
    required this.confidence,
    required this.isHealthy,
    required this.description,
    required this.symptoms,
    required this.treatments,
    required this.severity,
    required this.imagePath,
    required this.analyzedAt,
    required this.source,
  });

  factory DiagnosisResult.fromJson(Map<String, dynamic> json) {
    return DiagnosisResult(
      plantName:   json['plant_name']   ?? 'Inconnue',
      diseaseName: json['disease_name'] ?? 'Inconnue',
      confidence:  (json['confidence']  as num).toDouble(),
      isHealthy:   json['is_healthy']   ?? false,
      description: json['description']  ?? '',
      symptoms:    List<String>.from(json['symptoms'] ?? []),
      treatments:  (json['treatments']  as List<dynamic>? ?? [])
                     .map((t) => Treatment.fromJson(t)).toList(),
      severity:    json['severity']     ?? 'low',
      imagePath:   json['image_path']   ?? '',
      analyzedAt:  json['analyzed_at']  != null
                     ? DateTime.parse(json['analyzed_at'])
                     : DateTime.now(),
      source:      json['source']       ?? 'local',
    );
  }

  Map<String, dynamic> toJson() => {
    'plant_name':   plantName,
    'disease_name': diseaseName,
    'confidence':   confidence,
    'is_healthy':   isHealthy,
    'description':  description,
    'symptoms':     symptoms,
    'treatments':   treatments.map((t) => t.toJson()).toList(),
    'severity':     severity,
    'image_path':   imagePath,
    'analyzed_at':  analyzedAt.toIso8601String(),
    'source':       source,
  };
}


//  TRAITEMENT 


class Treatment {
  final String  type;
  final String  title;
  final String  description;
  final String? product;
  final String? dosage;

  Treatment({
    required this.type,
    required this.title,
    required this.description,
    this.product,
    this.dosage,
  });

  factory Treatment.fromJson(Map<String, dynamic> json) => Treatment(
    type:        json['type']        ?? 'preventive',
    title:       json['title']       ?? '',
    description: json['description'] ?? '',
    product:     json['product'],
    dosage:      json['dosage'],
  );

  Map<String, dynamic> toJson() => {
    'type':        type,
    'title':       title,
    'description': description,
    'product':     product,
    'dosage':      dosage,
  };
}


//  HISTORIQUE 


class HistoryItem {
  final String          id;
  final DiagnosisResult result;
  final DateTime        createdAt;

  HistoryItem({
    required this.id,
    required this.result,
    required this.createdAt,
  });

  factory HistoryItem.fromMap(Map<String, dynamic> map) => HistoryItem(
    id:        map['id'],
    result:    DiagnosisResult.fromJson(jsonDecode(map['result_json'])),
    createdAt: DateTime.parse(map['created_at']),
  );

  Map<String, dynamic> toMap() => {
    'id':          id,
    'result_json': jsonEncode(result.toJson()),
    'created_at':  createdAt.toIso8601String(),
  };
}