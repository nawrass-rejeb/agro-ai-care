import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:agro_ai_care/l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/analysis_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/locale_provider.dart';
import '../../utils/app_theme.dart';
import '../auth/login_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l        = AppLocalizations.of(context)!;
    final auth     = context.watch<AuthProvider>();
    final analysis = context.watch<AnalysisProvider>();
    final theme    = context.watch<ThemeProvider>();
    final locale   = context.watch<LocaleProvider>();

    return Scaffold(
      appBar: AppBar(title: Text(l.profile)),
      body: SingleChildScrollView(
        child: Column(children: [
          _ProfileHeader(
            name:       auth.isLoggedIn ? auth.user!.name  : 'Invité',
            email:      auth.isLoggedIn ? auth.user!.email : 'Mode invité',
            isLoggedIn: auth.isLoggedIn,
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              // ── Stats ──────────────────────────────────────────
              _StatsRow(
                analyses: analysis.history.length,
                diseases: analysis.history.where((h) => !h.result.isHealthy).length,
                healthy:  analysis.history.where((h) => h.result.isHealthy).length,
                l: l,
              ),

              const SizedBox(height: 20),

              // ── Préférences ────────────────────────────────────
              _SettingsSection(
                title: 'Préférences',
                tiles: [
                  _SettingTile(
                    icon:  Icons.dark_mode_outlined,
                    label: l.darkMode,
                    trailing: Switch(
                      value:    theme.isDark,
                      onChanged: (_) => theme.toggleTheme(),
                      activeThumbColor: AppTheme.primaryGreen,
                    ),
                  ),
                  _LanguageTile(localeProvider: locale, l: l),
                ],
              ),

              const SizedBox(height: 12),

              // ── À propos ───────────────────────────────────────
              _SettingsSection(
                title: l.about,
                tiles: [
                  _SettingTile(
                    icon:     Icons.info_outline,
                    label:    l.version,
                    trailing: Text('1.0.0',
                        style: TextStyle(color: Colors.grey.shade500)),
                  ),
                  _SettingTile(
                    icon:  Icons.description_outlined,
                    label: 'Mentions légales',
                    onTap: () => _showLegal(context),
                  ),
                  _SettingTile(
                    icon:  Icons.help_outline,
                    label: 'Aide & Support',
                    onTap: () {},
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // ── Compte ─────────────────────────────────────────
              if (auth.isLoggedIn)
                _SettingsSection(
                  title: 'Compte',
                  tiles: [
                    _SettingTile(
                      icon:  Icons.logout_rounded,
                      label: l.logout,
                      color: AppTheme.errorRed,
                      onTap: () => _confirmLogout(context, l),
                    ),
                  ],
                )
              else
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.login_rounded,
                        color: AppTheme.primaryGreen),
                    title: Text(l.login,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: const Text('Sauvegardez vos analyses'),
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const LoginScreen())),
                  ),
                ),

              const SizedBox(height: 32),
            ]),
          ),
        ]),
      ),
    );
  }
Future<void> _confirmLogout(BuildContext context, AppLocalizations l) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title:   Text(l.logoutConfirmTitle),
      content: Text(l.logoutConfirmMessage),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(l.cancel),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(l.logout),
        ),
      ],
    ),
  );
  if (confirmed == true && context.mounted) {
    // ✅ Vider la mémoire AVANT de déconnecter
    context.read<AnalysisProvider>().clearForLogout();
    await context.read<AuthProvider>().logout();
    if (context.mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }
}

  void _showLegal(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title:   const Text('Mentions légales'),
        content: const SingleChildScrollView(
          child: Text(
            'Agro AI Care est une application de diagnostic agricole '
            'basée sur l\'IA. Les résultats sont fournis à titre '
            'indicatif et ne remplacent pas l\'avis d\'un expert '
            'agricole certifié.\n\nLes images sont traitées '
            'localement sur votre appareil.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }
}

// ── Language Tile ──────────────────────────────────────────────────────────
class _LanguageTile extends StatelessWidget {
  final LocaleProvider  localeProvider;
  final AppLocalizations l;
  const _LanguageTile({required this.localeProvider, required this.l});

  static const _languages = [
    {'code': 'fr', 'label': 'Français',  'flag': '🇫🇷'},
    {'code': 'ar', 'label': 'العربية',   'flag': '🇹🇳'},
    {'code': 'en', 'label': 'English',   'flag': '🇬🇧'},
  ];

  String get _currentLabel {
    final match = _languages.firstWhere(
      (lang) => lang['code'] == localeProvider.locale.languageCode,
      orElse: () => _languages.first,
    );
    return '${match['flag']} ${match['label']}';
  }

  void _showDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l.language),
        children: _languages.map((lang) {
          final isSelected =
              localeProvider.locale.languageCode == lang['code'];
          return SimpleDialogOption(
            onPressed: () {
              localeProvider.setLocale(lang['code']!);
              Navigator.pop(ctx);
            },
            child: Row(children: [
              Text(lang['flag']!, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  lang['label']!,
                  style: TextStyle(
                    fontSize:   15,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    color:      isSelected ? AppTheme.primaryGreen : null,
                  ),
                ),
              ),
              if (isSelected)
                const Icon(Icons.check_rounded,
                    color: AppTheme.primaryGreen, size: 20),
            ]),
          );
        }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(Icons.language_outlined,
          color: Colors.grey.shade700, size: 22),
      title: Text(l.language,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(_currentLabel,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
        const SizedBox(width: 4),
        const Icon(Icons.arrow_forward_ios_rounded, size: 14),
      ]),
      onTap: () => _showDialog(context),
    );
  }
}

// ── Profile Header ─────────────────────────────────────────────────────────
class _ProfileHeader extends StatelessWidget {
  final String name, email;
  final bool   isLoggedIn;
  const _ProfileHeader({required this.name, required this.email,
      required this.isLoggedIn});

  @override
  Widget build(BuildContext context) {
    return Container(
      width:   double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 32, 20, 28),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.primaryGreen, AppTheme.lightGreen],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
      ),
      child: Column(children: [
        CircleAvatar(
          radius: 40,
          backgroundColor: Colors.white.withValues(alpha: 0.2),
          child: Text(
            name.isNotEmpty ? name[0].toUpperCase() : 'A',
            style: const TextStyle(
                fontSize: 30, fontWeight: FontWeight.bold, color: Colors.white),
          ),
        ),
        const SizedBox(height: 12),
        Text(name, style: const TextStyle(
            color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(email, style: TextStyle(
            color: Colors.white.withValues(alpha: 0.8), fontSize: 13)),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            isLoggedIn ? '✅ Connecté' : 'Mode invité',
            style: const TextStyle(color: Colors.white, fontSize: 12),
          ),
        ),
      ]),
    );
  }
}

// ── Stats Row ──────────────────────────────────────────────────────────────
class _StatsRow extends StatelessWidget {
  final int analyses, diseases, healthy;
  final AppLocalizations l;
  const _StatsRow({required this.analyses, required this.diseases,
      required this.healthy, required this.l});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      _StatItem(value: analyses.toString(), label: l.totalAnalyses,
          color: AppTheme.primaryGreen),
      const SizedBox(width: 12),
      _StatItem(value: diseases.toString(), label: l.diseased,
          color: AppTheme.warningOrange),
      const SizedBox(width: 12),
      _StatItem(value: healthy.toString(), label: l.healthy,
          color: AppTheme.successGreen),
    ]);
  }
}

class _StatItem extends StatelessWidget {
  final String value, label;
  final Color  color;
  const _StatItem({required this.value, required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Expanded(
    child: Card(child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(children: [
        Text(value, style: TextStyle(
            fontSize: 24, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
      ]),
    )),
  );
}

// ── Settings Section ───────────────────────────────────────────────────────
class _SettingsSection extends StatelessWidget {
  final String title;
  final List<Widget> tiles;
  const _SettingsSection({required this.title, required this.tiles});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Text(title, style: TextStyle(
            fontWeight: FontWeight.w600, color: Colors.grey.shade600,
            fontSize: 13, letterSpacing: 0.5)),
      ),
      Card(child: Column(children: tiles)),
    ],
  );
}

class _SettingTile extends StatelessWidget {
  final IconData      icon;
  final String        label;
  final Widget?       trailing;
  final VoidCallback? onTap;
  final Color?        color;
  const _SettingTile({required this.icon, required this.label,
      this.trailing, this.onTap, this.color});

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon, color: color ?? Colors.grey.shade700, size: 22),
    title: Text(label, style: TextStyle(
        fontSize: 14, color: color, fontWeight: FontWeight.w500)),
    trailing: trailing ??
        (onTap != null
            ? const Icon(Icons.arrow_forward_ios_rounded, size: 14)
            : null),
    onTap: onTap,
  );
}