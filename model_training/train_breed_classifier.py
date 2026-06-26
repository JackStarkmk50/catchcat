"""
CatchCat Cat Breed Classifier
Model: EfficientNetV2-B0 fine-tuned (ImageNet pretrained)
Target: 90-95% top-1 accuracy on 50+ cat breeds

Training strategy (3 stages):
  Stage 1 — Freeze base, train head only        (10 epochs, LR=1e-3)
  Stage 2 — Unfreeze top 30 layers, fine-tune   (20 epochs, LR=1e-4)
  Stage 3 — Full fine-tune with cosine decay    (10 epochs, LR=1e-5)

Run:
    python train_breed_classifier.py
    python train_breed_classifier.py --resume checkpoints/stage2_best.keras
"""

import os
import argparse
from pathlib import Path

import numpy as np
import tensorflow as tf
from tensorflow.keras import layers, callbacks, optimizers
from sklearn.metrics import classification_report

# ── Config ──────────────────────────────────────────────────────────────────

DATA_DIR   = Path(__file__).parent / 'data'
CKPT_DIR   = Path(__file__).parent / 'checkpoints'
CKPT_DIR.mkdir(exist_ok=True)

IMG_SIZE   = 224        # EfficientNetV2-B0 native input
BATCH_SIZE = 32
AUTOTUNE   = tf.data.AUTOTUNE

# ── Data pipeline ────────────────────────────────────────────────────────────

def get_datasets():
    train_ds = tf.keras.utils.image_dataset_from_directory(
        DATA_DIR / 'train',
        image_size=(IMG_SIZE, IMG_SIZE),
        batch_size=BATCH_SIZE,
        label_mode='int',
        shuffle=True,
        seed=42,
    )
    val_ds = tf.keras.utils.image_dataset_from_directory(
        DATA_DIR / 'val',
        image_size=(IMG_SIZE, IMG_SIZE),
        batch_size=BATCH_SIZE,
        label_mode='int',
        shuffle=False,
    )
    class_names = train_ds.class_names
    num_classes = len(class_names)
    print(f'Classes: {num_classes} breeds')
    print(f'Train batches: {len(train_ds)}, Val batches: {len(val_ds)}')
    return train_ds, val_ds, class_names, num_classes


def augment(image, label):
    image = tf.image.random_flip_left_right(image)
    image = tf.image.random_brightness(image, 0.2)
    image = tf.image.random_contrast(image, 0.8, 1.2)
    image = tf.image.random_saturation(image, 0.8, 1.2)
    image = tf.image.random_hue(image, 0.05)
    # Random rotation ±15° using tfa-free approach
    image = tf.image.rot90(image, k=tf.random.uniform([], 0, 4, dtype=tf.int32))
    return image, label


def prepare(ds, augment_data=False, cache=True):
    # Keep uint8 — EfficientNetV2 include_preprocessing=True handles normalization
    ds = ds.map(lambda x, y: (tf.cast(x, tf.float32) / 255.0, y), num_parallel_calls=AUTOTUNE)
    if cache:
        ds = ds.cache()
    if augment_data:
        ds = ds.map(augment, num_parallel_calls=AUTOTUNE)
    return ds.prefetch(AUTOTUNE)


# ── Model ────────────────────────────────────────────────────────────────────

def build_model(num_classes: int, freeze_base: bool = True) -> tf.keras.Model:
    inputs = tf.keras.Input(shape=(IMG_SIZE, IMG_SIZE, 3))

    # EfficientNetV2-B0 with built-in preprocessing
    base = tf.keras.applications.EfficientNetV2B0(
        include_top=False,
        weights='imagenet',
        input_tensor=inputs,
        include_preprocessing=False,   # we normalize to [0,1] in pipeline
    )
    base.trainable = not freeze_base

    x = base.output
    x = layers.GlobalAveragePooling2D()(x)
    x = layers.BatchNormalization()(x)
    x = layers.Dropout(0.3)(x)
    x = layers.Dense(256, activation='swish')(x)
    x = layers.Dropout(0.2)(x)
    outputs = layers.Dense(num_classes, activation='softmax', dtype='float32')(x)

    return tf.keras.Model(inputs, outputs)


def unfreeze_top_layers(model: tf.keras.Model, n_layers: int = 30):
    # Head = GAP, BN, Dropout, Dense(256), Dropout, Dense(out) — 6 layers
    base_layers = model.layers[:-6]
    for layer in base_layers:
        layer.trainable = False
    for layer in base_layers[-n_layers:]:
        layer.trainable = True
    print(f'  Unfrozen top {n_layers} of {len(base_layers)} base layers')


# ── Callbacks ────────────────────────────────────────────────────────────────

def get_callbacks(stage: int, monitor: str = 'val_accuracy'):
    ckpt_path = CKPT_DIR / f'stage{stage}_best.keras'
    return [
        callbacks.ModelCheckpoint(
            str(ckpt_path),
            monitor=monitor,
            save_best_only=True,
            verbose=1,
        ),
        callbacks.EarlyStopping(
            monitor=monitor,
            patience=5,
            restore_best_weights=True,
            verbose=1,
        ),
        callbacks.ReduceLROnPlateau(
            monitor=monitor,
            factor=0.5,
            patience=3,
            min_lr=1e-7,
            verbose=1,
        ),
        callbacks.TensorBoard(
            log_dir=str(CKPT_DIR / f'logs/stage{stage}'),
            histogram_freq=1,
        ),
    ]


# ── Training ─────────────────────────────────────────────────────────────────

def train(resume_from: str = None):
    # Mixed precision for faster training on GPU
    tf.keras.mixed_precision.set_global_policy('mixed_float16')

    train_ds, val_ds, class_names, num_classes = get_datasets()
    train_ds = prepare(train_ds, augment_data=True, cache=False)
    val_ds   = prepare(val_ds, augment_data=False, cache=False)

    # ── Stage 1: Frozen base, train head ────────────────────────────────────
    print('\n=== Stage 1: Training head (base frozen) ===')
    if resume_from and Path(resume_from).exists():
        print(f'  Resuming from {resume_from}')
        model = tf.keras.models.load_model(resume_from)
    else:
        model = build_model(num_classes, freeze_base=True)

    model.compile(
        optimizer=optimizers.Adam(1e-3),
        loss='sparse_categorical_crossentropy',
        metrics=['accuracy', tf.keras.metrics.SparseTopKCategoricalAccuracy(k=3, name='top3_acc')],
    )
    model.summary()

    hist1 = model.fit(
        train_ds,
        validation_data=val_ds,
        epochs=10,
        callbacks=get_callbacks(stage=1),
        verbose=1,
    )

    # ── Stage 2: Unfreeze top 30 layers ─────────────────────────────────────
    print('\n=== Stage 2: Fine-tuning top 30 layers ===')
    unfreeze_top_layers(model, n_layers=30)

    model.compile(
        optimizer=optimizers.Adam(1e-4),
        loss='sparse_categorical_crossentropy',
        metrics=['accuracy', tf.keras.metrics.SparseTopKCategoricalAccuracy(k=3, name='top3_acc')],
    )

    hist2 = model.fit(
        train_ds,
        validation_data=val_ds,
        epochs=20,
        callbacks=get_callbacks(stage=2),
        verbose=1,
    )

    # ── Stage 3: Full fine-tune with cosine decay ────────────────────────────
    print('\n=== Stage 3: Full fine-tune ===')
    for layer in model.layers:
        layer.trainable = True

    lr_schedule = optimizers.schedules.CosineDecay(
        initial_learning_rate=1e-5,
        decay_steps=len(train_ds) * 10,
    )
    model.compile(
        optimizer=optimizers.Adam(lr_schedule),
        loss='sparse_categorical_crossentropy',
        metrics=['accuracy', tf.keras.metrics.SparseTopKCategoricalAccuracy(k=3, name='top3_acc')],
    )

    hist3 = model.fit(
        train_ds,
        validation_data=val_ds,
        epochs=10,
        callbacks=get_callbacks(stage=3),
        verbose=1,
    )

    # ── Save class names ─────────────────────────────────────────────────────
    import json
    labels_path = CKPT_DIR / 'class_names.json'
    with open(labels_path, 'w') as f:
        json.dump(class_names, f, indent=2)
    print(f'\nClass names saved to {labels_path}')

    # ── Final evaluation ─────────────────────────────────────────────────────
    print('\n=== Final Evaluation ===')
    loss, acc, top3 = model.evaluate(val_ds, verbose=0)
    print(f'Val accuracy:  {acc:.4f} ({acc*100:.1f}%)')
    print(f'Val top-3 acc: {top3:.4f} ({top3*100:.1f}%)')

    model.save(str(CKPT_DIR / 'final_model.keras'))
    print(f'Model saved to {CKPT_DIR}/final_model.keras')

    return model, class_names


# ── Entry ────────────────────────────────────────────────────────────────────

if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--resume', type=str, default=None,
                        help='Path to checkpoint to resume from')
    args = parser.parse_args()

    # GPU memory growth (prevents OOM on smaller GPUs)
    for gpu in tf.config.list_physical_devices('GPU'):
        tf.config.experimental.set_memory_growth(gpu, True)

    train(resume_from=args.resume)
