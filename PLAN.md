# audio plan

Prefix: `audio_` (types `Audio`, constants `AUDIO_`). Pure Mettle. The only
C is the OS sound APIs (ALSA, PulseAudio/PipeWire, WASAPI), after Overlord says yes.

## Modules

    src/audio.mettle        facade, re-exports everything
    src/core/
      status                status codes, never crash on bad input
      buf                   sample buffers (s16, s32, f32), interleaved and planar
      format                sample formats, channel layouts, conversion
      io                    byte reader/writer over memory and files
      bits                  bit readers (MSB and LSB first), CRC8/16/32
    src/codec/
      wav                   RIFF/RF64/WAVE_FORMAT_EXTENSIBLE decode + encode (ref: dr_wav)
      flac                  decode + encode, native and in Ogg (ref: libFLAC, dr_flac)
      ogg                   Ogg page/packet layer, shared by Vorbis, Opus, FLAC
      vorbis                decode (ref: libvorbis, stb_vorbis)
      opus                  decode: SILK, CELT, hybrid (ref: libopus, RFC 6716/7845)
      mp3                   MPEG-1/2/2.5 layer III decode (ref: minimp3)
      probe                 detect format from bytes, load by name
      stream                one pull-based decoder API over all codecs
    src/dsp/
      convert               format conversion with dither
      resample              linear and windowed-sinc resampler (ref: miniaudio, speexdsp)
      channels              up/down mix with standard matrices
    src/mix/
      mixer                 lock-free low-latency mixer: voices, gain, pan, fades
      ring                  single-producer/single-consumer ring buffer
    src/dev/
      device                device list, open, start/stop, callback API
      alsa                  Linux ALSA backend
      pulse                 PulseAudio backend (also used on PipeWire)
      pipewire              native PipeWire backend
      wasapi                Windows WASAPI backend
    tests/                  official conformance files and fuzz per decoder
    examples/               play, record, convert, info
    bench/                  speed against dr_libs, libFLAC, stb_vorbis, libopus, minimp3

## Build order

1. core: status, buf, format, io, bits
2. WAV decode + encode (simplest, gives a test harness)
3. dsp: convert, channels, resample
4. FLAC decode, then encode (check with the FLAC test suite)
5. Ogg layer, then Vorbis decode
6. MP3 decode (check with ISO compliance streams)
7. Opus decode (check with RFC 8251 test vectors)
8. mix: ring buffer, mixer
9. dev: ALSA, then PulseAudio/PipeWire, then WASAPI (needs C API approval)
10. examples, bench, docs, long fuzz runs, release
