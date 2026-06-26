import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/models/cat_figurine.dart';
import '../../../shared/models/user_profile.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  UserProfile _getOrCreateProfile(Box<UserProfile> box) {
    if (box.isEmpty) {
      final profile = UserProfile(
        id: 'local',
        username: 'CatHunter',
        cans: 10,
      );
      box.add(profile);
      return profile;
    }
    return box.values.first;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ValueListenableBuilder(
          valueListenable: Hive.box<UserProfile>('profile').listenable(),
          builder: (context, profileBox, _) {
            return ValueListenableBuilder(
              valueListenable:
                  Hive.box<CatFigurine>('figurines').listenable(),
              builder: (context, figurineBox, _) {
                final profile =
                    _getOrCreateProfile(profileBox as Box<UserProfile>);
                final totalCaught =
                    (figurineBox as Box<CatFigurine>).length;

                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ProfileHeader(
                        profile: profile,
                        onSettings: () => _showSettings(context, profile),
                      ),
                      const SizedBox(height: 24),
                      _StatsRow(
                          profile: profile, totalCaught: totalCaught),
                      const SizedBox(height: 24),
                      _XPSection(profile: profile),
                      const SizedBox(height: 24),
                      _CanSection(profile: profile),
                      const SizedBox(height: 24),
                      _ShowcaseSection(),
                      const SizedBox(height: 24),
                      if (!profile.isPro) _ProBanner(),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  void _showSettings(BuildContext context, UserProfile profile) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      isScrollControlled: true,
      builder: (_) => _SettingsSheet(profile: profile),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  final UserProfile profile;
  final VoidCallback onSettings;
  const _ProfileHeader(
      {required this.profile, required this.onSettings});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.card,
            border: Border.all(color: AppColors.primary, width: 2),
            boxShadow: [
              BoxShadow(
                  color: AppColors.primary.withOpacity(0.3),
                  blurRadius: 16)
            ],
          ),
          child:
              const Icon(Icons.person, color: AppColors.primary, size: 36),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                profile.username.toUpperCase(),
                style: GoogleFonts.bebasNeue(
                  fontSize: 28,
                  color: AppColors.textPrimary,
                  letterSpacing: 2,
                ),
              ),
              Text(
                'Level ${profile.level} Hunter',
                style: GoogleFonts.nunito(
                    fontSize: 13, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
        IconButton(
          icon: const Icon(Icons.settings_outlined,
              color: AppColors.textMuted),
          onPressed: onSettings,
        ),
      ],
    ).animate().fadeIn(duration: 400.ms);
  }
}

class _StatsRow extends StatelessWidget {
  final UserProfile profile;
  final int totalCaught;
  const _StatsRow({required this.profile, required this.totalCaught});

  @override
  Widget build(BuildContext context) {
    final stats = [
      ('CAUGHT', totalCaught.toString()),
      ('LEVEL', profile.level.toString()),
      ('FRIENDS', profile.friendIds.length.toString()),
    ];
    return Row(
      children: stats.asMap().entries.map((entry) {
        final i = entry.key;
        final stat = entry.value;
        return Expanded(
          child: Container(
            margin: EdgeInsets.only(left: i == 0 ? 0 : 8),
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.divider),
            ),
            child: Column(
              children: [
                Text(
                  stat.$2,
                  style: GoogleFonts.bebasNeue(
                      fontSize: 32, color: AppColors.primary),
                ),
                Text(
                  stat.$1,
                  style: GoogleFonts.shareTechMono(
                      fontSize: 9,
                      color: AppColors.textMuted,
                      letterSpacing: 1),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    ).animate(delay: 100.ms).fadeIn(duration: 400.ms);
  }
}

class _XPSection extends StatelessWidget {
  final UserProfile profile;
  const _XPSection({required this.profile});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('EXPERIENCE',
                  style: GoogleFonts.shareTechMono(
                      fontSize: 10,
                      color: AppColors.textMuted,
                      letterSpacing: 2)),
              Text('${profile.xp} / ${profile.xpToNextLevel} XP',
                  style: GoogleFonts.shareTechMono(
                      fontSize: 10, color: AppColors.primary)),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: profile.xpProgress,
              backgroundColor: AppColors.divider,
              color: AppColors.primary,
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${((1 - profile.xpProgress) * profile.xpToNextLevel).round()} XP to Level ${profile.level + 1}',
            style: GoogleFonts.nunito(
                fontSize: 12, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _CanSection extends StatelessWidget {
  final UserProfile profile;
  const _CanSection({required this.profile});

  @override
  Widget build(BuildContext context) {
    final timeLeft = profile.timeUntilRefill;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border:
                  Border.all(color: AppColors.primary.withOpacity(0.3)),
            ),
            child: const Icon(Icons.lunch_dining,
                color: AppColors.primary, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('CAT FOOD CANS',
                        style: GoogleFonts.shareTechMono(
                            fontSize: 10,
                            color: AppColors.textMuted,
                            letterSpacing: 2)),
                    const Spacer(),
                    Text('${profile.cans} / 20',
                        style: GoogleFonts.bebasNeue(
                            fontSize: 20, color: AppColors.primary)),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  timeLeft != null
                      ? 'Refill in ${timeLeft.inHours}h ${timeLeft.inMinutes % 60}m'
                      : 'Full — catch some cats!',
                  style: GoogleFonts.nunito(
                      fontSize: 12,
                      color: timeLeft != null
                          ? AppColors.textMuted
                          : AppColors.success),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ShowcaseSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('SHOWCASE',
            style: GoogleFonts.shareTechMono(
                fontSize: 10,
                color: AppColors.textMuted,
                letterSpacing: 2)),
        const SizedBox(height: 12),
        Row(
          children: List.generate(
            3,
            (i) => Expanded(
              child: Container(
                margin: EdgeInsets.only(left: i == 0 ? 0 : 8),
                height: 100,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.divider),
                ),
                child: const Center(
                  child:
                      Icon(Icons.add, color: AppColors.textMuted, size: 28),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [
          AppColors.legendary.withOpacity(0.2),
          AppColors.epic.withOpacity(0.1),
        ]),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.legendary.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.star, color: AppColors.legendary, size: 20),
              const SizedBox(width: 8),
              Text('CATCHCAT PRO',
                  style: GoogleFonts.bebasNeue(
                      fontSize: 22,
                      color: AppColors.legendary,
                      letterSpacing: 2)),
            ],
          ),
          const SizedBox(height: 8),
          Text('Can recharge every 8h instead of 12h.',
              style: GoogleFonts.nunito(
                  fontSize: 13, color: AppColors.textSecondary)),
          const SizedBox(height: 16),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [AppColors.legendary, AppColors.epic]),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text('UPGRADE NOW',
                style: GoogleFonts.bebasNeue(
                    fontSize: 16,
                    color: Colors.white,
                    letterSpacing: 2)),
          ),
        ],
      ),
    );
  }
}

// ── Settings Sheet ───────────────────────────────────────────────────────────

class _SettingsSheet extends StatefulWidget {
  final UserProfile profile;
  const _SettingsSheet({required this.profile});

  @override
  State<_SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<_SettingsSheet> {
  late TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.profile.username);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _saveName() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    final box = Hive.box<UserProfile>('profile');
    final updated = widget.profile.copyWith(username: name);
    if (box.isEmpty) {
      await box.add(updated);
    } else {
      await box.putAt(0, updated);
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _clearData() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Clear all data?',
            style: GoogleFonts.bebasNeue(
                fontSize: 22, color: AppColors.textPrimary)),
        content: Text('This deletes all caught cats. Cannot be undone.',
            style: GoogleFonts.nunito(color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('CANCEL',
                style: GoogleFonts.bebasNeue(color: AppColors.textMuted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('DELETE',
                style: GoogleFonts.bebasNeue(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await Hive.box<CatFigurine>('figurines').clear();
      await Hive.box<UserProfile>('profile').clear();
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text('SETTINGS',
              style: GoogleFonts.bebasNeue(
                  fontSize: 28,
                  color: AppColors.textPrimary,
                  letterSpacing: 2)),
          const SizedBox(height: 20),

          // Username
          Text('USERNAME',
              style: GoogleFonts.shareTechMono(
                  fontSize: 10,
                  color: AppColors.textMuted,
                  letterSpacing: 2)),
          const SizedBox(height: 8),
          TextField(
            controller: _nameController,
            style: GoogleFonts.nunito(color: AppColors.textPrimary),
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.card,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.divider),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.divider),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.primary),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _saveName,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: Text('SAVE',
                  style: GoogleFonts.bebasNeue(
                      fontSize: 18, color: Colors.white, letterSpacing: 2)),
            ),
          ),
          const SizedBox(height: 24),
          const Divider(color: AppColors.divider),
          const SizedBox(height: 12),

          // Danger zone
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: _clearData,
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppColors.error),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: Text('CLEAR ALL DATA',
                  style: GoogleFonts.bebasNeue(
                      fontSize: 18,
                      color: AppColors.error,
                      letterSpacing: 2)),
            ),
          ),
        ],
      ),
    );
  }
}
