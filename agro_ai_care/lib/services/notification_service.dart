import 'package:firebase_core/firebase_core.dart';                    // Initialisation de Firebase
import 'package:firebase_messaging/firebase_messaging.dart';          // Notifications push FCM depuis le serveur
import 'package:flutter/material.dart';                               // Fournit Color et debugPrint
import 'package:flutter_local_notifications/flutter_local_notifications.dart'; // Notifications locales déclenchées par l'app
import 'package:shared_preferences/shared_preferences.dart';          // Stockage de la date du dernier scan

// ── Handler background (hors classe, obligatoire pour FCM) ───────────────────
@pragma('vm:entry-point')                          // Empêche le compilateur d'optimiser/supprimer cette fonction
                                                   // car elle est appelée par le système Android, pas par le code Dart
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();                  // Re-initialise Firebase (l'app est "froide" en background)
  await NotificationService.instance.showLocalNotification(
    title: message.notification?.title ?? 'Agro AI Care', // Titre du serveur ou valeur par défaut
    body:  message.notification?.body  ?? '',             // Corps du message ou chaîne vide
  );
}

class NotificationService {
  // ── Singleton ─────────────────────────────────────────────────────────────
  static final NotificationService instance = NotificationService._();
  NotificationService._();

  // ── Dépendances ───────────────────────────────────────────────────────────
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;           // Client FCM pour les push serveur
  final FlutterLocalNotificationsPlugin _localNotif =
      FlutterLocalNotificationsPlugin();                               // Plugin de notifications locales
  bool _initialized = false;                                           // Garde-fou : évite la double initialisation

  // ── Initialisation principale ─────────────────────────────────────────────
  Future<void> init() async {
    if (_initialized) return;                        // Idempotent : sans ce garde, init() appelé 2x planterait
    await _requestPermission();                      // 1. Demande l'autorisation à l'utilisateur
    await _initLocalNotifications();                 // 2. Configure le canal de notifications Android
    _setupFCMHandlers();                             // 3. Branche les écouteurs de messages FCM
    await _checkLastScan();                          // 4. Vérifie si un rappel de scan est nécessaire
    _initialized = true;
    debugPrint('NotificationService initialise');
  }

  // ── Demande de permission ( Android ) ─────────────────────────────
  Future<void> _requestPermission() async {
    await _fcm.requestPermission(
      alert: true,   // Autorise l'affichage de bannières
      badge: true,   // Autorise le badge numérique sur l'icône de l'app
      sound: true,   // Autorise le son de notification
    );
  }

  // ── Configuration du canal Android ────────────────────────────────────────
  Future<void> _initLocalNotifications() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher'); // Icône de l'app comme icône de notif
    const settings = InitializationSettings(android: android);
    await _localNotif.initialize(settings);          // Initialise le plugin avec les paramètres Android

    // Crée le canal de notification (obligatoire Android 8+)
    await _localNotif
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            'agro_ai_care_channel',                  // ID unique du canal (référencé dans chaque notification)
            'Agro AI Care',                          // Nom affiché dans les paramètres Android
            description: 'Notifications de detection de maladies des plantes',
            importance: Importance.high,             // Priorité haute → son + bannière en tête d'écran
          ),
        );
  }

  // ── Branchement des écouteurs FCM ─────────────────────────────────────────
  void _setupFCMHandlers() {
    FirebaseMessaging.onMessage.listen((message) {   // App au premier plan : FCM ne notifie pas automatiquement
      showLocalNotification(                         // → on affiche manuellement une notification locale
        title: message.notification?.title ?? 'Agro AI Care',
        body:  message.notification?.body  ?? '',
      );
    });
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler); // App en arrière-plan ou fermée
  }

  // ── Affichage d'une notification locale ───────────────────────────────────
  Future<void> showLocalNotification({
    required String title,
    required String body,
    String? payload,                                 // Données optionnelles transmises au tap (ex: ID de diagnostic)
  }) async {
    const AndroidNotificationDetails android = AndroidNotificationDetails(
      'agro_ai_care_channel',                        // Doit correspondre à l'ID du canal créé dans _initLocalNotifications
      'Agro AI Care',
      channelDescription: 'Notifications de detection de maladies',
      importance: Importance.high,                   // Priorité haute → bannière visible
      priority:   Priority.high,                     // Priorité haute → affiché en tête de file
      color: Color(0xFF2E7D32),                      // Couleur verte de l'app sur la bordure de notification
      icon: '@mipmap/ic_launcher',                   // Icône affichée dans la barre de statut
    );
    await _localNotif.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000, // ID unique basé sur timestamp (évite d'écraser une notif existante)
      title,
      body,
      const NotificationDetails(android: android),
      payload: payload,                              // Récupérable au tap pour naviguer vers le bon écran
    );
  }

  // ── Rappel automatique si inactivité > 7 jours ────────────────────────────
  Future<void> _checkLastScan() async {
    try {
      final prefs    = await SharedPreferences.getInstance();
      final lastScan = prefs.getString('last_scan_date');   // Lit la date du dernier scan sauvegardée
      if (lastScan != null) {
        final lastDate  = DateTime.parse(lastScan);
        final daysSince = DateTime.now().difference(lastDate).inDays; // Calcule l'écart en jours
        if (daysSince >= 7) {                               // Inactif depuis 7 jours ou plus → rappel
          await showLocalNotification(
            title: 'Agro AI Care',
            body: 'Vous n\'avez pas analyse vos plantes depuis $daysSince jours !',
          );
        }
      }
    } catch (e) {
      debugPrint('Erreur check last scan: $e');             // Échec silencieux : le rappel est secondaire
    }
  }

  // ── Notification après chaque analyse ─────────────────────────────────────
  Future<void> notifyAfterAnalysis({
    required String plant,
    required String disease,
    required bool   isHealthy,
  }) async {
    try {
      if (isHealthy) {
        await showLocalNotification(
          title: 'Plante Saine',
          body: 'Votre $plant est en bonne sante. Continuez l\'entretien !', // Message positif et encourageant
        );
      } else {
        await showLocalNotification(
          title: 'Maladie Detectee',
          body: '$plant : $disease detectee. Consultez les recommandations.', // Message d'alerte avec action suggérée
        );
      }
      // Met à jour la date du dernier scan après chaque analyse réussie
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('last_scan_date', DateTime.now().toIso8601String()); // Sauvegarde en ISO 8601
    } catch (e) {
      debugPrint('Erreur notification: $e');
    }
  }

  // ── Rappel de traitement en cours ─────────────────────────────────────────
  Future<void> notifyTreatmentReminder({
    required String plant,
    required String disease,
  }) async {
    await showLocalNotification(
      title: 'Rappel de Traitement',
      body: 'N\'oubliez pas de traiter votre $plant contre $disease.', // Rappel proactif pour ne pas oublier le traitement
    );
  }

  // ── Alerte météo agricole ─────────────────────────────────────────────────
  Future<void> notifyWeatherAlert({
    required String condition, // Ex: "Fortes pluies prévues"
    required String risk,      // Ex: "propagation du Mildiou"
  }) async {
    await showLocalNotification(
      title: 'Alerte Meteo Agricole',
      body: '$condition - Risque $risk pour vos cultures.',   // Alerte combinant météo et risque phytosanitaire
    );
  }

  // ── Alerte épidémie dans la région ────────────────────────────────────────
  Future<void> notifyEpidemicAlert({
    required String disease,  // Maladie détectée dans la zone
    required String region,   // Région concernée (ex: "votre région")
  }) async {
    await showLocalNotification(
      title: 'Alerte Epidemie',
      body: '$disease detecte dans votre region ($region). Verifiez vos cultures !', // Urgence → appel à l'action immédiat
    );
  }

  // ── Récupération du token FCM ─────────────────────────────────────────────
  Future<String?> getToken() async {
    try {
      final token = await _fcm.getToken();             // Token unique de l'appareil pour les push serveur
      debugPrint('FCM Token : $token');                // Affiché en console pour le debug backend
      return token;                                    // À envoyer au serveur pour cibler cet appareil
    } catch (e) {
      return null;                                     // Pas de réseau ou Firebase non configuré → null
    }
  }
}