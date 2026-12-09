// Capture IQ samples from the AirT through SoapySDR and print their mean power.
//
// Build and run from the repository folder:
//     pixi run cpp-run
//
// Optional arguments: center frequency in Hz, then number of samples
//     build/capture 915e6 65536

#include <SoapySDR/Device.hpp>
#include <SoapySDR/Formats.hpp>

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdlib>
#include <iostream>
#include <stdexcept>
#include <vector>

int main(int argc, char **argv)
{
    const double centerFrequency = (argc > 1) ? std::atof(argv[1]) : 2.4e9;
    const size_t sampleCount = (argc > 2) ? std::strtoul(argv[2], nullptr, 10) : 16384;
    const size_t channel = 0;

    SoapySDR::Device *radio = nullptr;
    int status = EXIT_SUCCESS;

    try
    {
        radio = SoapySDR::Device::make("driver=SoapyAIRT");

        // use the highest sample rate the radio supports
        const std::vector<double> rates = radio->listSampleRates(SOAPY_SDR_RX, channel);
        if (rates.empty())
            throw std::runtime_error("the radio reported no sample rates");
        const double sampleRate = *std::max_element(rates.begin(), rates.end());

        radio->setSampleRate(SOAPY_SDR_RX, channel, sampleRate);
        radio->setGainMode(SOAPY_SDR_RX, channel, true); // automatic gain control
        radio->setFrequency(SOAPY_SDR_RX, channel, centerFrequency);

        // the AirT delivers interleaved 16-bit I and Q values: I0, Q0, I1, Q1, ...
        std::vector<int16_t> samples(2 * sampleCount);
        SoapySDR::Stream *stream = radio->setupStream(SOAPY_SDR_RX, SOAPY_SDR_CS16, {channel});
        radio->activateStream(stream);

        size_t received = 0;
        while (received < sampleCount)
        {
            void *buffers[] = {samples.data() + 2 * received};
            int flags = 0;
            long long timeNs = 0;
            const int ret = radio->readStream(stream, buffers, sampleCount - received, flags, timeNs);
            if (ret < 0)
            {
                radio->deactivateStream(stream);
                radio->closeStream(stream);
                throw std::runtime_error("the radio returned error code " + std::to_string(ret));
            }
            received += static_cast<size_t>(ret);
        }

        radio->deactivateStream(stream);
        radio->closeStream(stream);

        double power = 0;
        for (size_t n = 0; n < sampleCount; n++)
        {
            const double i = samples[2 * n] / 32768.0;
            const double q = samples[2 * n + 1] / 32768.0;
            power += i * i + q * q;
        }
        power /= static_cast<double>(sampleCount);

        std::cout << "captured " << sampleCount << " samples at " << sampleRate / 1e6 << " MS/s\n"
                  << "mean power: " << 10 * std::log10(power + 1e-20) << " dBFS" << std::endl;
    }
    catch (const std::exception &error)
    {
        std::cerr << "error: " << error.what() << std::endl;
        status = EXIT_FAILURE;
    }

    if (radio != nullptr)
        SoapySDR::Device::unmake(radio);

    return status;
}
