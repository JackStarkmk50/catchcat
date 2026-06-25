import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/models/cat_figurine.dart';
import '../widgets/figurine_card.dart';

// Mock provider — replace with real Hive/Riverpod
final collectionProvider = Provider<List<CatFigurine>>((ref) => _mockCollection);

final _mockCollection = [
  CatFigurine(
    id: '1', breed: 'Bengal', rarity: 'epic', element: 'Fire', catClass: 'Hunter',
    hp: 210, atk: 180, def: 130, spd: 160,
    photoPath: '', lat: 13.08, lng: 80.27, caughtAt: DateTime.now(), level: 5,
  ),
  CatFigurine(
    id: '2', breed: 'Maine Coon', rarity: 'legendary', element: 'Ice', catClass: 'Guardian',
    hp: 320, atk: 200, def: 280, spd: 100,
    photoPath: '', lat: 13.09, lng: 80.28, caughtAt: DateTime.now(), level: 8,
  ),
  CatFigurine(
    id: '3', breed: 'Siamese', rarity: 'rare', element: 'Lightning', catClass: 'Trickster',
    hp: 140, atk: 160, def: 90, spd: 220,
    photoPath: '', lat: 13.07, lng: 80.26, caughtAt: DateTime.now(), level: 3,
  ),
  CatFigurine(
    id: '4', breed: 'Persian', rarity: 'uncommon', element: 'Earth', catClass: 'Sage',
    hp: 180, atk: 100, def: 200, spd: 80,
    photoPath: '', lat: 13.08, lng: 80.27, caughtAt: DateTime.now(), level: 2,
  ),
  CatFigurine(
    id: '5', breed: 'Street Cat', rarity: 'common', element: 'Wind', catClass: 'Phantom',
    hp: 100, atk: 90, def: 80, spd: 130,
    photoPath: '', lat: 13.08, lng: 80.27, caughtAt: DateTime.now(), level: 1,
  ),
];

class CollectionScreen extends ConsumerStatefulWidget {
  const CollectionScreen({super.key});

  @override
  ConsumerState<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends ConsumerState<CollectionScreen> {
  String _filterRarity = 'all';
  String _sortBy = 'caught';

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(collectionProvider);
    final filtered = _filterRarity == 'all'
        ? all
        : all.where((f) => f.rarity == _filterRarity).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _Header(total: all.length),
            _RarityFilter(
              selected: _filterRarity,
              onSelect: (r) => setState(() => _filterRarity = r),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: filtered.isEmpty
                  ? _EmptyState()
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.75,
                      ),
                      itemCount: filtered.length,
                      itemBuilder: (context, i) => FigurineCard(
                        figurine: filtered[i],
                        index: i,
                        onTap: () => context.push('/collection/${filtered[i].id}'),
                      ),
                    ),
            ),
          ],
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
          final color = opt == 'all' ? AppColors.primary : AppColors.rarityColor(opt);

          return GestureDetector(
            onTap: () => onSelect(opt),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected ? color.withOpacity(0.2) : AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isSelected ? color : AppColors.divider,
                ),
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
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.pets, color: AppColors.textMuted, size: 60),
          const SizedBox(height: 16),
          Text(
            'NO CATS YET',
            style: GoogleFonts.bebasNeue(
              fontSize: 28,
              color: AppColors.textMuted,
              letterSpacing: 3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'go outside and catch some',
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
