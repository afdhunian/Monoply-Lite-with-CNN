import argparse
import json
import random
import shutil
import sys
from datetime import datetime
from pathlib import Path

import numpy as np
import tensorflow as tf
from PIL import Image
from tensorflow import keras

from model import build_dice_model


def load_config(path):
    with Path(path).open("r", encoding="utf-8") as source:
        return json.load(source)


def set_seed(seed):
    random.seed(seed)
    np.random.seed(seed)
    tf.keras.utils.set_random_seed(seed)


def load_split(root, split, image_size):
    split_dir = root / split
    if not split_dir.is_dir():
        raise FileNotFoundError(f"Folder preprocessing tidak ditemukan: {split_dir}")

    images = []
    labels = []
    for class_index, label in enumerate(("1", "2", "3", "4", "5", "6")):
        class_dir = split_dir / label
        if not class_dir.is_dir():
            continue
        for image_path in sorted(class_dir.glob("*.png")):
            with Image.open(image_path) as image:
                array = np.asarray(image.convert("L"), dtype=np.uint8)
            if array.shape != (image_size, image_size):
                raise ValueError(f"Ukuran crop tidak valid: {image_path} -> {array.shape}")
            images.append(array[..., None])
            labels.append(class_index)

    if not images:
        raise RuntimeError(f"Tidak ada crop pada split {split}")
    return np.stack(images).astype(np.float32), np.asarray(labels, dtype=np.int64)


def backup_original_weights(config, run_dir):
    source = Path(config["original_weights_backup"])
    if not source.is_dir():
        return None

    timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    destination = Path(config["backup_root"]) / f"exported_weight_ke2_{timestamp}"
    destination.parent.mkdir(parents=True, exist_ok=True)
    shutil.copytree(source, destination)
    manifest_path = run_dir / "original_weights_backup.txt"
    manifest_path.write_text(str(destination.resolve()) + "\n", encoding="utf-8")
    return destination


def main():
    parser = argparse.ArgumentParser(description="Training CNN enam kelas dadu Monopoly Lite")
    parser.add_argument("--config", default="training_config.json")
    args = parser.parse_args()

    config = load_config(args.config)
    set_seed(config["seed"])

    preprocessed_root = Path(config["preprocessed_root"])
    output_root = Path(config["output_root"])
    run_name = datetime.now().strftime("dice_cnn_%Y%m%d_%H%M%S")
    run_dir = output_root / run_name
    run_dir.mkdir(parents=True, exist_ok=False)

    backup_original_weights(config, run_dir)

    x_train, y_train = load_split(preprocessed_root, "train", config["image_size"])
    x_valid, y_valid = load_split(preprocessed_root, "valid", config["image_size"])

    model = build_dice_model(config["image_size"])
    model.compile(
        optimizer=keras.optimizers.Adam(learning_rate=config["learning_rate"]),
        loss=keras.losses.SparseCategoricalCrossentropy(from_logits=True),
        metrics=["accuracy"],
    )

    checkpoint = run_dir / "best_model.keras"
    callbacks = [
        keras.callbacks.ModelCheckpoint(
            checkpoint, monitor="val_accuracy", mode="max", save_best_only=True, verbose=1
        ),
        keras.callbacks.EarlyStopping(
            monitor="val_accuracy", mode="max", patience=config["early_stopping_patience"], restore_best_weights=True
        ),
        keras.callbacks.ReduceLROnPlateau(
            monitor="val_loss", factor=config["reduce_lr_factor"], patience=config["reduce_lr_patience"], verbose=1
        ),
        keras.callbacks.CSVLogger(run_dir / "training_log.csv"),
    ]

    history = model.fit(
        x_train,
        y_train,
        validation_data=(x_valid, y_valid),
        batch_size=config["batch_size"],
        epochs=config["epochs"],
        callbacks=callbacks,
        shuffle=True,
        verbose=2,
    )

    model.save(run_dir / "final_model.keras")
    with (run_dir / "training_summary.json").open("w", encoding="utf-8") as output:
        json.dump({
            "run_name": run_name,
            "seed": config["seed"],
            "config": config,
            "train_samples": int(len(x_train)),
            "valid_samples": int(len(x_valid)),
            "best_val_accuracy": max(history.history["val_accuracy"]),
            "best_epoch": int(np.argmax(history.history["val_accuracy"]) + 1),
            "checkpoint": str(checkpoint),
        }, output, indent=2)

    print(f"Training selesai: {run_dir.resolve()}")
    print(f"Best validation accuracy: {max(history.history['val_accuracy']):.4f}")
    print(f"Checkpoint: {checkpoint.resolve()}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
