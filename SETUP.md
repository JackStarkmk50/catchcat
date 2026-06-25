# CatchCat — Flutter Setup

## 1. Install Flutter

Download from https://docs.flutter.dev/get-started/install/windows/mobile
Add `C:\flutter\bin` to your PATH.

Verify: `flutter doctor`

## 2. Initialize native project files

```bash
cd C:\Rajendran\catchcat
flutter create . --project-name catchcat --org xyz.catchcat --platforms android,ios
```
This adds android/ and ios/ folders (won't overwrite existing lib/ files).

## 3. Install dependencies

```bash
flutter pub get
```

## 4. Add ML models (required before running camera features)

Place these TFLite models in `assets/models/`:
- `cat_detector.tflite`   — YOLOv8n (cat class from COCO)
- `mobile_sam.tflite`     — MobileSAM lightweight segmenter
- `breed_classifier.tflite` — EfficientNet-Lite0 fine-tuned on Oxford-IIIT Pet

Download links / training:
- YOLOv8n: `pip install ultralytics && yolo export model=yolov8n.pt format=tflite`
- MobileSAM: https://github.com/ChaoningZhang/MobileSAM
- Breed classifier: train on https://www.robots.ox.ac.uk/~vgg/data/pets/

## 5. Configure APIs

Edit `lib/core/constants/app_constants.dart`:
- Replace `convexUrl` with your Convex deployment URL
- Set your Google Maps API key in android/app/src/main/AndroidManifest.xml

## 6. Run

```bash
flutter run
```

## Architecture

```
lib/
├── core/
│   ├── theme/          — AppColors, AppTheme (Bebas Neue + Nunito + Share Tech Mono)
│   ├── router/         — GoRouter with ShellRoute (bottom nav)
│   └── constants/      — App-wide constants, ML model paths, breeds list
├── features/
│   ├── splash/         — Animated splash with grid bg
│   ├── auth/           — Username-only auth (no email needed)
│   ├── home/           — GPS map with dark style + nearby cat spawns
│   ├── camera/         — YOLOv8n detection + throw minigame + ML pipeline
│   ├── collection/     — Grid + detail view with battle stats
│   ├── profile/        — Level, XP, cans, showcase, Pro upgrade
│   ├── social/         — Friends list
│   └── battle/         — Alley Clash preview (PvP coming soon)
├── shared/
│   ├── models/         — CatFigurine, UserProfile (Hive persistence)
│   └── widgets/        — RarityBadge, StatChip, AppShell (floating nav)
└── services/
    └── convex_service.dart — Convex HTTP API client
```

## ML Pipeline

1. **YOLOv8n** (640×640) — real-time cat detection in viewfinder → bounding box
2. **MobileSAM** (1024×1024) — segments cat from background → clean mask for figurine
3. **EfficientNet-Lite0** (224×224) — classifies breed from cropped cat image

All three run on-device (TFLite). No images sent to server.

## Rarity System

Roll on catch via weighted random (out of 1000):
- Legendary: 10/1000 (1%)
- Epic: 60/1000 (6%)
- Rare: 150/1000 (15%)
- Uncommon: 280/1000 (28%)
- Common: 500/1000 (50%)

Higher player level → better weights (TODO: implement level bonus).


Copy ***android/local.properties.example*** → ***android/local.properties*** and fill in your keys.
