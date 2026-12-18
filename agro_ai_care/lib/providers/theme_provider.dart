import 'package:flutter/material.dart';        // Fournit ThemeMode et ChangeNotifier

class ThemeProvider extends ChangeNotifier {   // Notifie les widgets abonnés à chaque changement de thème

  ThemeMode _themeMode = ThemeMode.system;     // Thème par défaut : suit les préférences système de l'appareil
                                               // (ThemeMode.light = forcé clair, ThemeMode.dark = forcé sombre)

  // ── Getters publics ──────────────────────────────────────────────────────
  ThemeMode get themeMode => _themeMode;       // Expose le mode actuel → utilisé par MaterialApp(themeMode: ...)
  bool      get isDark    => _themeMode == ThemeMode.dark; // Raccourci : vrai si le mode sombre est actif

  // ── Basculement rapide clair ↔ sombre ────────────────────────────────────
  void toggleTheme() {
    _themeMode = isDark ? ThemeMode.light : ThemeMode.dark; // Si sombre → passe au clair, et vice-versa
    notifyListeners();                         // Notifie l'UI → toute l'app change de thème instantanément
  }

  // ── Choix explicite d'un mode ─────────────────────────────────────────────
  void setTheme(ThemeMode mode) {
    _themeMode = mode;                         // Applique le mode choisi (light, dark ou system)
    notifyListeners();                         // Notifie l'UI → thème mis à jour dans toute l'app
  }
}