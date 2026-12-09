"""Capture IQ samples from the AirT and plot their power spectrum.

In Spyder, run one cell at a time with Shift+Enter, or the whole file with F5.
"""

# %% Settings
import matplotlib.pyplot as plt
import numpy as np

import airt_base

center_frequency = 2.4e9  # Hz
sample_count = 16384

# %% Capture
samples, sample_rate = airt_base.capture(center_frequency, sample_count)

print(f'captured {samples.size} samples at {sample_rate / 1e6:.2f} MS/s')
print(f'mean power: {10 * np.log10(np.mean(np.abs(samples) ** 2)):.1f} dBFS')

# %% Plot the power spectrum
window = np.hanning(samples.size)
spectrum = np.fft.fftshift(np.fft.fft(samples * window)) / window.sum()
frequency = np.fft.fftshift(np.fft.fftfreq(samples.size, 1 / sample_rate))

fig, ax = plt.subplots()
ax.plot(
    (center_frequency + frequency) / 1e6,
    20 * np.log10(np.abs(spectrum) + 1e-12),
)
ax.set_xlabel('Frequency (MHz)')
ax.set_ylabel('Power (dBFS)')
ax.set_title('AirT receive channel 0')
ax.grid(True)
plt.show()
