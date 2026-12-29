import tensorflow as tf
from tensorflow import keras
from tensorflow.keras import layers


def build_dice_model(input_size=32, num_classes=6):
    inputs = keras.Input(shape=(input_size, input_size, 1), name="pixels")
    x = layers.Rescaling(1.0 / 255.0, name="rescale")(inputs)
    x = layers.Conv2D(8, 3, activation="relu", padding="valid", name="conv1")(x)
    x = layers.MaxPooling2D(2, name="pool1")(x)
    x = layers.Conv2D(16, 3, activation="relu", padding="valid", name="conv2")(x)
    x = layers.MaxPooling2D(2, name="pool2")(x)
    x = layers.Conv2D(32, 3, activation="relu", padding="valid", name="conv3")(x)
    x = layers.Flatten(name="flatten")(x)
    outputs = layers.Dense(num_classes, name="dense")(x)
    return keras.Model(inputs, outputs, name="monopoly_lite_dice_cnn")
