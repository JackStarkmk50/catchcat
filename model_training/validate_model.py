"""
Validate all three TFLite models before putting into the app.

Run:
    python validate_model.py
"""

from pathlib import Path
import numpy as np

MODELS_DIR = Path(__file__).parent.parent / 'assets' / 'models'

def validate_tflite(path: Path, input_shape, input_dtype=np.float32, label=''):
    try:
        import tensorflow as tf
    except ImportError:
        print('tensorflow not installed — run: pip install tensorflow')
        return

    if not path.exists():
        print(f'  MISSING: {path.name}')
        return

    interp = tf.lite.Interpreter(model_path=str(path))
    interp.allocate_tensors()
    inp = interp.get_input_details()[0]
    out = interp.get_output_details()[0]

    dummy = np.zeros(input_shape, dtype=input_dtype)
    interp.set_tensor(inp['index'], dummy)
    interp.invoke()
    result = interp.get_tensor(out['index'])

    size_mb = path.stat().st_size / (1024 * 1024)
    print(f'  ✓ {path.name} ({size_mb:.1f} MB)')
    print(f'    Input:  {inp["shape"]} {inp["dtype"]}')
    print(f'    Output: {out["shape"]} {out["dtype"]}')
    if label:
        print(f'    {label}')


if __name__ == '__main__':
    print('=== Validating TFLite Models ===\n')

    validate_tflite(
        MODELS_DIR / 'cat_detector.tflite',
        input_shape=(1, 640, 640, 3),
        input_dtype=np.uint8,
        label='YOLOv8n — expect output shape (1, 84, 8400)',
    )

    validate_tflite(
        MODELS_DIR / 'mobile_sam.tflite',
        input_shape=(1, 640, 640, 3),
        input_dtype=np.uint8,
        label='FastSAM — segmentation mask output',
    )

    validate_tflite(
        MODELS_DIR / 'breed_classifier.tflite',
        input_shape=(1, 224, 224, 3),
        input_dtype=np.uint8,
        label='EfficientNetV2-B0 — breed probabilities',
    )

    print('\nAll checks done.')
