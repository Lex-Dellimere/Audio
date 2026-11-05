# audio

Sound for Mettle, written in pure Mettle.

- Decode: WAV, FLAC, Ogg Vorbis, Opus, MP3
- Encode: WAV, FLAC
- Resampling, channel mixing and a low-latency mixer
- Playback and capture: ALSA, PulseAudio and PipeWire on Linux; WASAPI on Windows

Status: early setup. See PLAN.md.

## Build

    mbuild build
    mbuild test

## License

Apache-2.0
