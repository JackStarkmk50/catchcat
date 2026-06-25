import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConstants {
  AppConstants._();

  // Convex backend — loaded from .env
  static String get convexUrl =>
      dotenv.env['CONVEX_URL'] ?? 'https://your-project.convex.cloud';
  static String get googleMapsKey =>
      dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '';

  // Game
  static const initialCans = 10;
  static const maxCans = 20;
  static const canRefillHours = 12;
  static const canRefillHoursPro = 8;

  // Rarity weights (out of 1000)
  static const rarityWeights = {
    'common': 500,
    'uncommon': 280,
    'rare': 150,
    'epic': 60,
    'legendary': 10,
  };

  // XP to level up (level * this value)
  static const xpPerLevel = 100;

  // ML model filenames in assets/models/
  static const detectorModel = 'assets/models/cat_detector.tflite';
  static const segmenterModel = 'assets/models/mobile_sam.tflite';
  static const classifierModel = 'assets/models/breed_classifier.tflite';

  // Detection
  static const detectionConfidenceThreshold = 0.5;
  static const detectionInputSize = 640; // YOLOv8n input
  static const classifierInputSize = 224; // EfficientNet input

  // Map
  static const defaultZoom = 14.0;
  static const spawnRadiusMeters = 500.0;

  // Hive box names
  static const figurinesBox = 'figurines';
  static const profileBox = 'profile';
  static const settingsBox = 'settings';

  // Breeds
  static const breeds = [
    'Abyssinian', 'American Shorthair', 'Bengal', 'Birman', 'British Shorthair',
    'Burmese', 'Devon Rex', 'Egyptian Mau', 'Exotic Shorthair', 'Himalayan',
    'Maine Coon', 'Manx', 'Norwegian Forest', 'Persian', 'Ragdoll',
    'Russian Blue', 'Scottish Fold', 'Siamese', 'Siberian', 'Sphynx',
    'Tonkinese', 'Turkish Angora', 'Turkish Van', 'Mixed / Street Cat',
  ];
}
