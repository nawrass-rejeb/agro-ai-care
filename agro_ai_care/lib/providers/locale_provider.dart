import 'package:flutter/material.dart';                        // Fournit Locale et ChangeNotifier
import 'package:shared_preferences/shared_preferences.dart';  // Stockage clé-valeur persistant sur l'appareil

class LocaleProvider extends ChangeNotifier {                  // Notifie les widgets abonnés à chaque changement de langue

  Locale _locale = const Locale('fr');                         // Langue par défaut : français (avant chargement depuis le disque)

  Locale get locale => _locale;                                // Expose la locale courante en lecture seule à l'UI

  LocaleProvider() {
    _loadLocale();                                             // Dès la création du provider, charge la langue sauvegardée
  }

  Future<void> _loadLocale() async {
    final prefs = await SharedPreferences.getInstance();       // Ouvre le stockage local de l'appareil
    final code = prefs.getString('locale') ?? 'fr';           // Lit la langue sauvegardée ; 'fr' si aucune n'existe encore
    _locale = Locale(code);                                    // Construit l'objet Locale à partir du code (ex: 'ar' → Locale('ar'))
    notifyListeners();                                         
  }

  Future<void> setLocale(String languageCode) async {
    _locale = Locale(languageCode);                            // Met à jour la langue en mémoire immédiatement
    final prefs = await SharedPreferences.getInstance();       // Ouvre le stockage local
    await prefs.setString('locale', languageCode);            // Sauvegarde le code langue pour le prochain démarrage
    notifyListeners();                                         
  }

  // ── Raccourcis pratiques pour l'UI ───────────────────────────────────────
  bool get isArabic  => _locale.languageCode == 'ar';         // Vrai si la langue active est l'arabe  (utile pour le RTL)
  bool get isFrench  => _locale.languageCode == 'fr';         // Vrai si la langue active est le français
  bool get isEnglish => _locale.languageCode == 'en';         // Vrai si la langue active est l'anglais
}