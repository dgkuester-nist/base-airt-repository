"""Open the AirT receiver through SoapySDR and read IQ samples."""

from __future__ import annotations

import numpy as np
import SoapySDR
from SoapySDR import SOAPY_SDR_CS16, SOAPY_SDR_RX

INT16_FULL_SCALE = 2.0**15


def open_radio() -> SoapySDR.Device:
    """Return a SoapySDR device object for the radio inside this AirT."""
    return SoapySDR.Device({'driver': 'SoapyAIRT'})


def capture(
    center_frequency: float,
    sample_count: int = 16384,
    sample_rate: float | None = None,
    channel: int = 0,
    radio: SoapySDR.Device | None = None,
) -> tuple[np.ndarray, float]:
    """Receive IQ samples from one channel of the AirT.

    Args:
        center_frequency: tuning frequency in Hz
        sample_count: number of complex samples to return
        sample_rate: sample rate in samples/s; if None, the highest rate the
            radio supports is used
        channel: receive channel index (0 or 1)
        radio: a device from `open_radio()`; if None, one is opened here

    Returns:
        (samples, sample_rate), where samples is a complex64 array scaled so
        that the ADC full scale is 1.0
    """
    if radio is None:
        radio = open_radio()

    if sample_rate is None:
        sample_rate = max(radio.listSampleRates(SOAPY_SDR_RX, channel))

    radio.setSampleRate(SOAPY_SDR_RX, channel, sample_rate)
    radio.setGainMode(SOAPY_SDR_RX, channel, True)  # automatic gain control
    radio.setFrequency(SOAPY_SDR_RX, channel, center_frequency)

    # The AirT delivers interleaved 16-bit I and Q values
    buffer = np.empty(2 * sample_count, dtype=np.int16)
    stream = radio.setupStream(SOAPY_SDR_RX, SOAPY_SDR_CS16, [channel])
    radio.activateStream(stream)

    try:
        received = 0
        while received < sample_count:
            result = radio.readStream(
                stream, [buffer[2 * received :]], sample_count - received
            )
            if result.ret < 0:
                raise RuntimeError(
                    f'the radio returned error code {result.ret} while reading'
                )
            received += result.ret
    finally:
        radio.deactivateStream(stream)
        radio.closeStream(stream)

    samples = buffer.astype(np.float32).view(np.complex64) / INT16_FULL_SCALE
    return samples, radio.getSampleRate(SOAPY_SDR_RX, channel)
