"""
Download and export YOLOv8n (detection) + FastSAM (segmentation) to TFLite.

Run:
    pip install ultralytics
    python download_yolo_fastsam.py
"""

from pathlib import Path

OUTPUT_DIR = Path(__file__).parent.parent / 'assets' / 'models'
OUTPUT_DIR.mkdir(parents=True, exist_ok=True)


def export_yolov8n():
    print('=== YOLOv8n — Cat Detector ===')
    from ultralytics import YOLO

    model = YOLO('yolov8n.pt')   # auto-downloads COCO pretrained (~6MB)
    print('Exporting to TFLite float32 (no calibration data needed)...')

    model.export(
        format='tflite',
        imgsz=640,
        # int8=True requires COCO dataset (~20GB) for calibration — skip
    )

    # ultralytics exports to yolov8n_int8.tflite in current dir
    import glob, shutil
    tflite_files = glob.glob('yolov8n_saved_model/**/*.tflite', recursive=True) or glob.glob('yolov8n*.tflite')
    if tflite_files:
        dest = OUTPUT_DIR / 'cat_detector.tflite'
        shutil.copy2(tflite_files[0], dest)
        size = dest.stat().st_size / (1024 * 1024)
        print(f'Saved: {dest}  ({size:.1f} MB)')
    else:
        print('ERROR: TFLite file not found — check ultralytics output')


def export_fastsam():
    print('\n=== FastSAM — Cat Segmenter ===')
    from ultralytics import FastSAM

    # FastSAM-s (~23MB), FastSAM-x more accurate (~138MB)
    model = FastSAM('FastSAM-s.pt')   # auto-downloads
    print('Exporting FastSAM-s to TFLite float32...')

    model.export(
        format='tflite',
        imgsz=1024,   # higher = cleaner cat mask edges (runs once, not real-time)
        # no int8 — avoids COCO dataset download
    )

    import glob, shutil
    tflite_files = glob.glob('FastSAM-s_saved_model/**/*.tflite', recursive=True) or glob.glob('FastSAM*.tflite')
    if tflite_files:
        dest = OUTPUT_DIR / 'mobile_sam.tflite'
        shutil.copy2(tflite_files[0], dest)
        size = dest.stat().st_size / (1024 * 1024)
        print(f'Saved: {dest}  ({size:.1f} MB)')
    else:
        print('ERROR: TFLite file not found')


def check_output():
    print('\n=== Models in assets/models/ ===')
    for f in OUTPUT_DIR.glob('*.tflite'):
        size = f.stat().st_size / (1024 * 1024)
        print(f'  {f.name}: {size:.1f} MB')


if __name__ == '__main__':
    export_yolov8n()
    export_fastsam()
    check_output()
    print('\nDone! Place breed_classifier.tflite here after running train + export.')
