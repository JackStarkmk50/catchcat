"""
Export trained Keras model → TFLite (int8 quantized for mobile).

Int8 quantization:
  - Model size: ~7MB (vs ~25MB float32)
  - Inference: 2-3x faster on mobile
  - Accuracy drop: <1%

Run:
    python export_tflite.py
    python export_tflite.py --model checkpoints/final_model.keras --no-quantize
"""

import argparse
import json
import shutil
from pathlib import Path

import numpy as np
import tensorflow as tf

CKPT_DIR   = Path(__file__).parent / 'checkpoints'
OUTPUT_DIR = Path(__file__).parent.parent / 'assets' / 'models'
DATA_DIR   = Path(__file__).parent / 'data'
IMG_SIZE   = 224


def representative_dataset():
    """Feed calibration images for int8 quantization."""
    val_dir = DATA_DIR / 'val'
    images = list(val_dir.rglob('*.jpg'))[:200]
    for img_path in images:
        img = tf.keras.utils.load_img(img_path, target_size=(IMG_SIZE, IMG_SIZE))
        arr = tf.keras.utils.img_to_array(img)
        arr = np.expand_dims(arr, axis=0).astype(np.float32)
        yield [arr]


def export(model_path: str, quantize: bool = True):
    print(f'Loading model from {model_path}...')
    model = tf.keras.models.load_model(model_path)

    converter = tf.lite.TFLiteConverter.from_keras_model(model)
    converter.target_spec.supported_ops = [
        tf.lite.OpsSet.TFLITE_BUILTINS,
        tf.lite.OpsSet.SELECT_TF_OPS,
    ]
    converter._experimental_lower_tensor_list_ops = False

    if quantize:
        print('Applying int8 quantization...')
        converter.optimizations = [tf.lite.Optimize.DEFAULT]
        converter.representative_dataset = representative_dataset
        suffix = 'int8'
    else:
        suffix = 'float32'

    print('Converting...')
    tflite_model = converter.convert()

    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    out_path = OUTPUT_DIR / 'breed_classifier.tflite'
    out_path.write_bytes(tflite_model)

    size_mb = len(tflite_model) / (1024 * 1024)
    print(f'\nExported: {out_path}')
    print(f'Size: {size_mb:.2f} MB ({suffix})')

    # Copy class names alongside model
    labels_src = CKPT_DIR / 'class_names.json'
    if labels_src.exists():
        shutil.copy2(labels_src, OUTPUT_DIR / 'breed_labels.json')
        print(f'Labels: {OUTPUT_DIR}/breed_labels.json')

    # Validate exported model
    _validate(out_path, quantize)


def _validate(tflite_path: Path, quantized: bool):
    print('\nValidating exported model...')
    interpreter = tf.lite.Interpreter(model_path=str(tflite_path))
    interpreter.allocate_tensors()

    inp  = interpreter.get_input_details()[0]
    out  = interpreter.get_output_details()[0]
    print(f'Input:  {inp["shape"]} dtype={inp["dtype"]}')
    print(f'Output: {out["shape"]} dtype={out["dtype"]}')

    # Run one dummy inference
    dummy = np.zeros(inp['shape'], dtype=inp['dtype'])
    interpreter.set_tensor(inp['index'], dummy)
    interpreter.invoke()
    result = interpreter.get_tensor(out['index'])
    print(f'Dummy inference output shape: {result.shape}  ✓')
    print('Validation passed.')


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--model', type=str,
                        default=str(CKPT_DIR / 'final_model.keras'))
    parser.add_argument('--no-quantize', action='store_true')
    args = parser.parse_args()

    export(args.model, quantize=not args.no_quantize)
