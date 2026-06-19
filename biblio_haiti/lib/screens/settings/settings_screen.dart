import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notifications = true;
  bool _darkMode = true;
  bool _autoDownload = false;
  bool _syncReading = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/home'),
        ),
        title: const Text('Paramètres'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildSectionTitle(context, 'Général'),
          _buildToggleTile(
            context,
            'Notifications',
            'Recevoir des alertes et rappels',
            Icons.notifications_outlined,
            _notifications,
            (value) => setState(() => _notifications = value),
          ),
          _buildToggleTile(
            context,
            'Mode sombre',
            'Thème sombre pour l\'application',
            Icons.dark_mode_outlined,
            _darkMode,
            (value) => setState(() => _darkMode = value),
          ),
          const SizedBox(height: 24),
          _buildSectionTitle(context, 'Lecture'),
          _buildToggleTile(
            context,
            'Téléchargement auto',
            'Télécharger les livres automatiquement',
            Icons.download_outlined,
            _autoDownload,
            (value) => setState(() => _autoDownload = value),
          ),
          _buildToggleTile(
            context,
            'Sync progression',
            'Synchroniser la progression de lecture',
            Icons.sync_outlined,
            _syncReading,
            (value) => setState(() => _syncReading = value),
          ),
          const SizedBox(height: 24),
          _buildSectionTitle(context, 'Compte'),
          _buildActionTile(
            context,
            'Modifier le profil',
            Icons.person_outline,
            () {},
          ),
          _buildActionTile(
            context,
            'Changer le mot de passe',
            Icons.lock_outline,
            () {},
          ),
          _buildActionTile(
            context,
            'Langue',
            Icons.language_outlined,
            () {},
            trailing: 'Français',
          ),
          const SizedBox(height: 24),
          _buildSectionTitle(context, 'Administration'),
          _buildActionTile(
            context,
            'Gérer les livres et quiz',
            Icons.admin_panel_settings_outlined,
            () => context.go('/admin'),
          ),
          const SizedBox(height: 24),
          _buildSectionTitle(context, 'À propos'),
          _buildActionTile(
            context,
            'Version de l\'application',
            Icons.info_outline,
            null,
            trailing: '1.0.0',
          ),
          _buildActionTile(
            context,
            'Conditions d\'utilisation',
            Icons.description_outlined,
            () {},
          ),
          _buildActionTile(
            context,
            'Politique de confidentialité',
            Icons.privacy_tip_outlined,
            () {},
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton(
              onPressed: () {
                HapticFeedback.heavyImpact();
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    backgroundColor: AppColors.bgSurface,
                    title: const Text('Supprimer le compte'),
                    content: const Text(
                      'Cette action est irréversible. Toutes vos données seront supprimées.',
                    ),
                    actions: [
                      TextButton(
          onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Annuler'),
                      ),
                      ElevatedButton(
                        onPressed: () {},
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.error,
                        ),
                        child: const Text('Supprimer'),
                      ),
                    ],
                  ),
                );
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: const BorderSide(color: AppColors.error),
              ),
              child: const Text('Supprimer mon compte'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: AppColors.gold,
            ),
      ),
    );
  }

  Widget _buildToggleTile(
    BuildContext context,
    String title,
    String subtitle,
    IconData icon,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.bgBase,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.textSecondary, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: AppColors.gold,
            activeTrackColor: AppColors.gold.withOpacity(0.3),
            inactiveTrackColor: AppColors.bgSurfaceLight,
          ),
        ],
      ),
    );
  }

  Widget _buildActionTile(
    BuildContext context,
    String title,
    IconData icon,
    VoidCallback? onTap, {
    String? trailing,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.bgSurface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.bgBase,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: AppColors.textSecondary, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
            if (trailing != null)
              Text(
                trailing,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            if (onTap != null)
              const Icon(
                Icons.chevron_right,
                color: AppColors.textSecondary,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }
}
