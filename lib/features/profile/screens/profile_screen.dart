import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/models/user_profile.dart';

final profileProvider = Provider<UserProfile>((ref) => UserProfile(
      id: 'local',
      username: 'CatHunter42',
      level: 7,
      xp: 340,
      cans: 8,
      totalCaught: 23,
      isPro: false,
    ));

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              _ProfileHeader(profile: profile),
              const SizedBox(height: 24),

              // Stats row
              _StatsRow(profile: profile),
              const SizedBox(height: 24),

              // XP progress
              _XPSection(profile: profile),
              const SizedBox(height: 24),

              // Can recharge
              _CanSection(profile: profile),
              const SizedBox(height: 24),

              // Showcase
              _ShowcaseSection(),
              const SizedBox(height: 24),

              // Pro upgrade
              if (!profile.isPro) _ProBanner(),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  final UserProfile profile;
  const _ProfileHeader({required this.profile});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Avatar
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
                blurRadius: 16,
              ),
            ],
          ),
          child: const Icon(Icons.person, color: AppColors.primary, size: 36),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                profile.username,
                style: GoogleFonts.bebasNeue(
                  fontSize: 28,
                  color: AppColors.textPrimary,
                  letterSpacing: 2,
                ),
              ),
              Text(
                'Level ${profile.level} Hunter',
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          icon: const Icon(Icons.settings_outlined, color: AppColors.textMuted),
          onPressed: () {},
        ),
      ],
    ).animate().fadeIn(duration: 400.ms);
  }
}

class _StatsRow extends StatelessWidget {
  final UserProfile profile;
  const _StatsRow({required this.profile});

  @override
  Widget build(BuildContext context) {
    final stats = [
      ('CAUGHT', profile.totalCaught.toString()),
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
                    fontSize: 32,
                    color: AppColors.primary,
                  ),
                ),
                Text(
                  stat.$1,
                  style: GoogleFonts.shareTechMono(
                    fontSize: 9,
                    color: AppColors.textMuted,
                    letterSpacing: 1,
                  ),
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
              Text(
                'EXPERIENCE',
                style: GoogleFonts.shareTechMono(
                  fontSize: 10,
                  color: AppColors.textMuted,
                  letterSpacing: 2,
                ),
              ),
              Text(
                '${profile.xp} / ${profile.xpToNextLevel} XP',
                style: GoogleFonts.shareTechMono(
                  fontSize: 10,
                  color: AppColors.primary,
                ),
              ),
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
              fontSize: 12,
              color: AppColors.textMuted,
            ),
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
              border: Border.all(color: AppColors.primary.withOpacity(0.3)),
            ),
            child: const Icon(Icons.lunch_dining, color: AppColors.primary, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'CAT FOOD CANS',
                      style: GoogleFonts.shareTechMono(
                        fontSize: 10,
                        color: AppColors.textMuted,
                        letterSpacing: 2,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${profile.cans} / 20',
                      style: GoogleFonts.bebasNeue(
                        fontSize: 20,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  timeLeft != null
                      ? 'Refill in ${timeLeft.inHours}h ${timeLeft.inMinutes % 60}m'
                      : 'Full — catch some cats!',
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    color: timeLeft != null ? AppColors.textMuted : AppColors.success,
                  ),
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
        Text(
          'SHOWCASE',
          style: GoogleFonts.shareTechMono(
            fontSize: 10,
            color: AppColors.textMuted,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: List.generate(3, (i) => Expanded(
            child: Container(
              margin: EdgeInsets.only(left: i == 0 ? 0 : 8),
              height: 100,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.divider,
                  style: BorderStyle.solid,
                ),
              ),
              child: const Center(
                child: Icon(Icons.add, color: AppColors.textMuted, size: 28),
              ),
            ),
          )),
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
        gradient: LinearGradient(
          colors: [
            AppColors.legendary.withOpacity(0.2),
            AppColors.epic.withOpacity(0.1),
          ],
        ),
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
              Text(
                'CATCHCAT PRO',
                style: GoogleFonts.bebasNeue(
                  fontSize: 22,
                  color: AppColors.legendary,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Can recharge every 8h instead of 12h. More catches, more cats.',
            style: GoogleFonts.nunito(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () {},
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.legendary, AppColors.epic],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'UPGRADE NOW',
                style: GoogleFonts.bebasNeue(
                  fontSize: 16,
                  color: Colors.white,
                  letterSpacing: 2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
