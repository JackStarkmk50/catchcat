import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/models/cat_figurine.dart';
import '../widgets/figurine_card.dart';

class CollectionScreen extends StatefulWidget {
  const CollectionScreen({super.key});

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  String _filterRarity = 'all';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ValueListenableBuilder(
          valueListenable: Hive.box<CatFigurine>('figurines').listenable(),
          builder: (context, box, _) {
            final all = box.values.toList().cast<CatFigurine>()
              ..sort((a, b) => b.caughtAt.compareTo(a.caughtAt));

            final filtered = _filterRarity == 'all'
                ? all
                : all.where((f) => f.rarity == _filterRarity).toList();

            return Column(
              children: [
                _Header(total: all.length),
                _RarityFilter(
                  selected: _filterRarity,
                  onSelect: (r) => setState(() => _filterRarity = r),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: filtered.isEmpty
                      ? _EmptyState(hasAny: all.isNotEmpty)
                      : GridView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.75,
                          ),
                          itemCount: filtered.length,
                          itemBuilder: (context, i) => FigurineCard(
                            figurine: filtered[i],
                            index: i,
                            onTap: () =>
                                context.push('/collection/${filtered[i].id}'),
                          ),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final int total;
  const _Header({required this.total});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        children: [
          Text(
            'COLLECTION',
            style: GoogleFonts.bebasNeue(
              fontSize: 32,
              color: AppColors.textPrimary,
              letterSpacing: 2,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.divider),
            ),
            child: Text(
              '$total CATS',
              style: GoogleFonts.shareTechMono(
                fontSize: 12,
                color: AppColors.primary,
                letterSpacing: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RarityFilter extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelect;
  const _RarityFilter({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final options = ['all', 'legendary', 'epic', 'rare', 'uncommon', 'common'];
    return SizedBox(
      height: 36,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: options.length,
        itemBuilder: (context, i) {
          final opt = options[i];
          final isSelected = selected == opt;
          final color =
              opt == 'all' ? AppColors.primary : AppColors.rarityColor(opt);
          return GestureDetector(
            onTap: () => onSelect(opt),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8),
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color:
                    isSelected ? color.withOpacity(0.2) : AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                    color: isSelected ? color : AppColors.divider),
              ),
              child: Text(
                opt == 'all' ? 'ALL' : opt.toUpperCase(),
                style: GoogleFonts.bebasNeue(
                  fontSize: 14,
                  color: isSelected ? color : AppColors.textMuted,
                  letterSpacing: 1,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final bool hasAny;
  const _EmptyState({required this.hasAny});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.pets, color: AppColors.textMuted, size: 60),
          const SizedBox(height: 16),
          Text(
            hasAny ? 'NONE IN THIS RARITY' : 'NO CATS YET',
            style: GoogleFonts.bebasNeue(
              fontSize: 28,
              color: AppColors.textMuted,
              letterSpacing: 3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hasAny ? 'try a different filter' : 'go outside and catch some',
            style: GoogleFonts.nunito(
              fontSize: 14,
              color: AppColors.textMuted,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}
