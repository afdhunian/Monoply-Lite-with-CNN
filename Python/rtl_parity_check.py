import numpy as np
from pathlib import Path

ROOT = Path("algorithm/exported_weight_ke2")


def read_mem(name, bits):
    values = np.array([int(value, 16) for value in (ROOT / name).read_text().split()], dtype=np.int64)
    if bits == 8:
        values = np.where(values >= 128, values - 256, values)
    else:
        values = np.where(values >= 2147483648, values - 4294967296, values)
    return values


def read_uint8(name):
    return np.array([int(value, 16) for value in (ROOT / name).read_text().split()], dtype=np.uint8)


def requantize(accumulator, multiplier, shift):
    rounded = (accumulator * multiplier + (1 << (shift - 1))) >> shift
    return np.clip(rounded, 0, 255).astype(np.uint8)


def conv2d(image, weights, biases, multiplier, shift, filters):
    input_height, input_width, input_channels = image.shape
    output_height = input_height - 2
    output_width = input_width - 2
    weight = weights.reshape(filters, 3, 3, input_channels)
    output = np.zeros((output_height, output_width, filters), dtype=np.uint8)

    for output_channel in range(filters):
        accumulator = np.zeros((output_height, output_width), dtype=np.int64)
        for row in range(output_height):
            for column in range(output_width):
                acc = int(biases[output_channel])
                for kernel_row in range(3):
                    for kernel_column in range(3):
                        for input_channel in range(input_channels):
                            acc += int(image[row + kernel_row, column + kernel_column, input_channel]) * int(
                                weight[output_channel, kernel_row, kernel_column, input_channel]
                            )
                accumulator[row, column] = acc
        output[:, :, output_channel] = requantize(accumulator, multiplier, shift)

    return output


def max_pool(image):
    output = np.zeros((image.shape[0] // 2, image.shape[1] // 2, image.shape[2]), dtype=np.uint8)
    for channel in range(image.shape[2]):
        for row in range(output.shape[0]):
            for column in range(output.shape[1]):
                output[row, column, channel] = max(
                    image[2 * row, 2 * column, channel],
                    image[2 * row, 2 * column + 1, channel],
                    image[2 * row + 1, 2 * column, channel],
                    image[2 * row + 1, 2 * column + 1, channel],
                )
    return output


def summarize(name, image):
    print(f"{name}: shape={image.shape} min={int(image.min())} max={int(image.max())} sum={int(image.sum())}")


image = read_uint8("test_images.mem")[:1024].reshape(32, 32, 1)

image = conv2d(image, read_mem("conv1_w.mem", 8), read_mem("conv1_b.mem", 32), 40577, 24, 8)
summarize("conv1", image)
print("conv1[0,0,0]:", int(image[0, 0, 0]))
weights1 = read_mem("conv1_w.mem", 8).reshape(8, 3, 3, 1)
biases1 = read_mem("conv1_b.mem", 32)
first_acc = int(biases1[0])
for kernel_row in range(3):
    for kernel_column in range(3):
        first_acc += int(read_uint8("test_images.mem")[:1024].reshape(32, 32, 1)[kernel_row, kernel_column, 0]) * int(weights1[0, kernel_row, kernel_column, 0])
print("conv1[0,0,0] raw_acc:", first_acc)
print("conv1[0,0,0] bias:", int(biases1[0]))
image = max_pool(image)
summarize("pool1", image)

image = conv2d(image, read_mem("conv2_w.mem", 8), read_mem("conv2_b.mem", 32), 51433, 23, 16)
summarize("conv2", image)
image = max_pool(image)
summarize("pool2", image)

image = conv2d(image, read_mem("conv3_w.mem", 8), read_mem("conv3_b.mem", 32), 51437, 25, 32)
summarize("conv3", image)

weights = read_mem("dense_w.mem", 8).reshape(6, 512)
biases = read_mem("dense_b.mem", 32)
flat = image.reshape(-1)
logits = weights.astype(np.int64) @ flat.astype(np.int64) + biases
print("dense logits:", logits.tolist())
print("dense class:", int(np.argmax(logits)))
