import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:geolocator/geolocator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/rarity_badge.dart';
import '../../camera/providers/camera_providers.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  GoogleMapController? _mapController;
  Position? _currentPosition;
  final Set<Marker> _markers = {};

  static const _mapStyle = '''[
    {"elementType":"geometry","stylers":[{"color":"#0a0a0f"}]},
    {"elementType":"labels.text.fill","stylers":[{"color":"#8888aa"}]},
    {"elementType":"labels.text.stroke","stylers":[{"color":"#0a0a0f"}]},
    {"featureType":"administrative","elementType":"geometry","stylers":[{"color":"#1a1a2e"}]},
    {"featureType":"road","elementType":"geometry","stylers":[{"color":"#1f1f38"}]},
    {"featureType":"road.arterial","elementType":"geometry","stylers":[{"color":"#222240"}]},
    {"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#2a2a4a"}]},
    {"featureType":"water","elementType":"geometry","stylers":[{"color":"#060610"}]},
    {"featureType":"poi","stylers":[{"visibility":"off"}]},
    {"featureType":"transit","stylers":[{"visibility":"off"}]}
  ]''';

  @override
  void initState() {
    super.initState();
    _loadLocation();
    _loadNearbySpawns();
    // Pre-load all ML models in background so catch screen is instant
    ref.read(mlLoadedProvider);
  }

  Future<void> _loadLocation() async {
    final permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied) return;

    final pos = await Geolocator.getCurrentPosition();
    setState(() => _currentPosition = pos);

    _mapController?.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
          target: LatLng(pos.latitude, pos.longitude),
          zoom: 14,
        ),
      ),
    );
  }

  void _loadNearbySpawns() {
    // TODO: fetch from Convex backend
    // Mocked spawn markers
    final spawns = [
      _SpawnData(lat: 13.0827, lng: 80.2707, rarity: 'rare', breed: 'Bengal'),
      _SpawnData(lat: 13.0850, lng: 80.2750, rarity: 'legendary', breed: 'Maine Coon'),
      _SpawnData(lat: 13.0800, lng: 80.2680, rarity: 'common', breed: 'Street Cat'),
    ];

    setState(() {
      _markers.clear();
      for (final spawn in spawns) {
        _markers.add(
          Marker(
            markerId: MarkerId('${spawn.lat}_${spawn.lng}'),
            position: LatLng(spawn.lat, spawn.lng),
            infoWindow: InfoWindow(
              title: spawn.breed,
              snippet: spawn.rarity.toUpperCase(),
            ),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      extendBodyBehindAppBar: true,
      appBar: _buildAppBar(),
      body: Stack(
        children: [
          // Map
          _currentPosition != null
              ? GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: LatLng(
                      _currentPosition!.latitude,
                      _currentPosition!.longitude,
                    ),
                    zoom: 14,
                  ),
                  onMapCreated: (controller) {
                    _mapController = controller;
                    controller.setMapStyle(_mapStyle);
                  },
                  markers: _markers,
                  myLocationEnabled: true,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                  mapToolbarEnabled: false,
                )
              : Container(
                  color: AppColors.background,
                  child: const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                ),

          // Top gradient overlay
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 120,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.background,
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // Nearby cats panel
          Positioned(
            bottom: 100,
            left: 0,
            right: 0,
            child: _NearbyPanel(),
          ),

          // Locate me button
          Positioned(
            right: 16,
            bottom: 180,
            child: _LocateButton(onTap: _loadLocation),
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      title: Row(
        children: [
          const Icon(Icons.pets, color: AppColors.primary, size: 20),
          const SizedBox(width: 8),
          Text(
            'CATCHCAT',
            style: GoogleFonts.bebasNeue(
              fontSize: 24,
              color: AppColors.textPrimary,
              letterSpacing: 3,
            ),
          ),
        ],
      ),
      actions: [
        // Can counter
        Container(
          margin: const EdgeInsets.only(right: 16),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.divider),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lunch_dining, color: AppColors.primary, size: 16),
              const SizedBox(width: 4),
              Text(
                '8',
                style: GoogleFonts.bebasNeue(
                  fontSize: 18,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NearbyPanel extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 100,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'NEARBY CATS',
              style: GoogleFonts.shareTechMono(
                fontSize: 10,
                color: AppColors.textMuted,
                letterSpacing: 2,
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: 5,
              itemBuilder: (context, i) => _NearbyChip(
                rarity: i == 1 ? 'legendary' : i == 3 ? 'epic' : 'common',
                distance: '${(i + 1) * 120}m',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NearbyChip extends StatelessWidget {
  final String rarity;
  final String distance;

  const _NearbyChip({required this.rarity, required this.distance});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.rarityColor(rarity);
    return Container(
      margin: const EdgeInsets.only(right: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(color: color.withOpacity(0.15), blurRadius: 10),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
          const SizedBox(width: 8),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                rarity.toUpperCase(),
                style: GoogleFonts.bebasNeue(
                  fontSize: 14,
                  color: color,
                  letterSpacing: 1,
                ),
              ),
              Text(
                distance,
                style: GoogleFonts.shareTechMono(
                  fontSize: 10,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LocateButton extends StatelessWidget {
  final VoidCallback onTap;
  const _LocateButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.divider),
        ),
        child: const Icon(Icons.my_location, color: AppColors.primary, size: 22),
      ),
    );
  }
}

class _SpawnData {
  final double lat;
  final double lng;
  final String rarity;
  final String breed;
  const _SpawnData({
    required this.lat,
    required this.lng,
    required this.rarity,
    required this.breed,
  });
}
