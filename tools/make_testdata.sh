#!/bin/sh
# Makes the test files in tests/data with ffmpeg (the reference encoders:
# libFLAC-compatible flac, libvorbis, libopus, libmp3lame) and the matching
# reference decodes as raw float32 (*.f32) for comparison.
# Run from the repository root. Needs ffmpeg.
set -e
D=tests/data
mkdir -p $D/wav $D/flac $D/vorbis $D/opus $D/mp3
SRC="-f lavfi -i sine=frequency=440:sample_rate=44100:duration=1.5 -f lavfi -i anoisesrc=color=pink:amplitude=0.2:sample_rate=44100:duration=1.5:seed=7"
WSRC="-f lavfi -i sine=frequency=440:sample_rate=44100:duration=0.25 -f lavfi -i anoisesrc=color=pink:amplitude=0.2:sample_rate=44100:duration=0.25:seed=7"
MIX="-filter_complex [0][1]amerge=inputs=2,volume=0.8[a] -map [a]"
ff() { ffmpeg -hide_banner -loglevel error -y "$@"; }

# WAV: the sample formats and ADPCM
ff $WSRC $MIX -c:a pcm_u8 $D/wav/u8.wav
ff $WSRC $MIX -c:a pcm_s16le $D/wav/s16.wav
ff $WSRC $MIX -c:a pcm_s24le $D/wav/s24.wav
ff $WSRC $MIX -c:a pcm_s32le $D/wav/s32.wav
ff $WSRC $MIX -c:a pcm_f32le $D/wav/f32.wav
ff $WSRC $MIX -c:a pcm_f64le $D/wav/f64.wav
ff $WSRC $MIX -c:a pcm_alaw $D/wav/alaw.wav
ff $WSRC $MIX -c:a pcm_mulaw $D/wav/mulaw.wav
ff $WSRC $MIX -c:a adpcm_ima_wav $D/wav/ima.wav
ff $WSRC $MIX -c:a adpcm_ms $D/wav/msadpcm.wav
ff $WSRC $MIX -ac 6 -c:a pcm_s16le $D/wav/s16_6ch.wav
ff $WSRC $MIX -ac 1 -ar 22050 -c:a pcm_s16le $D/wav/s16_mono.wav
ff $WSRC $MIX -rf64 always -c:a pcm_s16le $D/wav/rf64.wav

# FLAC: block sizes, depths, channels, compression levels
ff $SRC $MIX -c:a flac -compression_level 0 $D/flac/l0.flac
ff $SRC $MIX -c:a flac -compression_level 5 $D/flac/l5.flac
ff $SRC $MIX -c:a flac -compression_level 8 $D/flac/l8.flac
ff $SRC $MIX -c:a flac -compression_level 12 -lpc_type cholesky $D/flac/l12.flac
ff $SRC $MIX -sample_fmt s32 -c:a flac -bits_per_raw_sample 24 $D/flac/s24.flac
ff $SRC $MIX -ac 1 -c:a flac $D/flac/mono.flac
ff $SRC $MIX -ac 6 -c:a flac $D/flac/6ch.flac
ff $SRC $MIX -ar 8000 -c:a flac -frame_size 4608 $D/flac/8k.flac
ff -f lavfi -i anullsrc=r=44100:cl=stereo -t 0.5 -c:a flac $D/flac/silence.flac

# Lossy
ff $SRC $MIX -c:a libvorbis -q:a 4 $D/vorbis/q4.ogg
ff $SRC $MIX -c:a libvorbis -q:a 0 $D/vorbis/q0.ogg
ff $SRC $MIX -c:a libvorbis -q:a 10 $D/vorbis/q10.ogg
ff $SRC $MIX -ac 1 -ar 22050 -c:a libvorbis $D/vorbis/mono22.ogg
ff $SRC $MIX -ac 6 -c:a libvorbis $D/vorbis/6ch.ogg
ff -f lavfi -i sine=frequency=330:sample_rate=48000:duration=8 -f lavfi -i anoisesrc=color=brown:amplitude=0.3:sample_rate=48000:duration=8:seed=3 -filter_complex "[0][1]amerge=inputs=2,volume=0.7[a]" -map "[a]" -c:a libvorbis -q:a 3 $D/vorbis/long48.ogg
ff -f lavfi -i anoisesrc=color=pink:amplitude=0.3:sample_rate=8000:duration=3:seed=5 -ac 1 -c:a libvorbis -q:a 2 $D/vorbis/mono8k.ogg
ff $SRC $MIX -c:a vorbis -strict -2 $D/vorbis/ffenc.ogg
ff $SRC $MIX -ar 48000 -c:a libopus -b:a 96k $D/opus/96k.opus
ff $SRC $MIX -ar 48000 -c:a libopus -b:a 16k -application voip $D/opus/16k_voip.opus
ff $SRC $MIX -ar 48000 -ac 1 -c:a libopus -b:a 8k $D/opus/8k_mono.opus
ff $SRC $MIX -ar 48000 -c:a libopus -b:a 256k -frame_duration 2.5 $D/opus/256k_2ms.opus
ff $SRC $MIX -ar 48000 -c:a libopus -b:a 64k -frame_duration 60 $D/opus/64k_60ms.opus
ff $SRC $MIX -ar 48000 -ac 6 -c:a libopus -b:a 256k $D/opus/6ch.opus
# Opus mode switches, SILK with in-band FEC, 60 ms hybrid, 10 ms SILK
ff -f lavfi -i "sine=f=220:r=48000:d=1" -f lavfi -i "anoisesrc=color=white:a=0.3:r=48000:d=1" -f lavfi -i "sine=f=300:r=48000:d=1" -f lavfi -i "anoisesrc=color=pink:a=0.4:r=48000:d=1" -filter_complex "[0][1][2][3]concat=n=4:v=0:a=1,pan=stereo|c0=c0|c1=c0[a]" -map "[a]" -c:a libopus -b:a 24k $D/opus/switch.opus
VSRC="-f lavfi -i sine=f=220:r=48000:d=3 -f lavfi -i anoisesrc=color=pink:a=0.2:r=48000:d=3"
ff $VSRC -filter_complex "[0][1]amerge=inputs=2[a]" -map "[a]" -c:a libopus -b:a 24k -application voip -packet_loss 20 -fec 1 $D/opus/silk_fec.opus
ff $VSRC -filter_complex "[0][1]amerge=inputs=2[a]" -map "[a]" -c:a libopus -b:a 20k -application voip -frame_duration 60 $D/opus/hybrid_60ms.opus
ff $VSRC -filter_complex "[0][1]amerge=inputs=2,pan=mono|c0=c0+c1[a]" -map "[a]" -c:a libopus -b:a 12k -application voip -cutoff 6000 -frame_duration 10 $D/opus/mb_10ms.opus
ff $SRC $MIX -c:a libmp3lame -b:a 128k $D/mp3/128k.mp3
ff $SRC $MIX -c:a libmp3lame -q:a 0 $D/mp3/vbr0.mp3
ff $SRC $MIX -c:a libmp3lame -b:a 320k $D/mp3/320k.mp3
ff $SRC $MIX -ac 1 -ar 22050 -c:a libmp3lame -b:a 32k $D/mp3/mpeg2_mono.mp3
ff $SRC $MIX -ac 1 -ar 8000 -c:a libmp3lame -b:a 8k $D/mp3/mpeg25.mp3
ff $SRC $MIX -c:a libmp3lame -b:a 128k -joint_stereo 0 $D/mp3/stereo.mp3

# Layer II, the shine encoder, and sharp clicks (short blocks)
ff $SRC $MIX -c:a mp2 -b:a 192k $D/mp3/l2.mp2
ff $SRC $MIX -ac 1 -ar 22050 -c:a mp2 -b:a 64k $D/mp3/l2_lsf.mp2
ff $SRC $MIX -c:a libshine -b:a 128k $D/mp3/shine.mp3
ff -f lavfi -i "aevalsrc=if(lt(mod(t\,0.25)\,0.004)\,0.9*sin(2*PI*3000*t)\,0.02*sin(2*PI*200*t))|0.5*sin(2*PI*300*t):s=44100:d=1.5" -c:a libmp3lame -b:a 96k $D/mp3/clicks.mp3

# Reference decodes as float32 (not kept in git; tests skip the
# comparison when they are missing), interleaved, at the file's own rate
for f in $D/vorbis/*.ogg $D/opus/*.opus $D/mp3/*.mp3; do
  ff -i $f -f f32le -c:a pcm_f32le ${f%.*}.f32
done
# Opus against libopus's float decoder (*.lib.f32)
for f in $D/opus/*.opus; do
  ff -request_sample_fmt flt -c:a libopus -i $f -f f32le -c:a pcm_f32le ${f%.opus}.lib.f32
done
# Layer II against ffmpeg's float decoder (its default one is fixed point)
for f in $D/mp3/*.mp2; do
  ff -c:a mp2float -i $f -f f32le -c:a pcm_f32le ${f%.*}.f32
done

# Reference decodes of the lossy WAV codings as s16 (small, kept in git)
for f in alaw mulaw ima msadpcm; do
  ff -i $D/wav/$f.wav -f s16le -c:a pcm_s16le $D/wav/$f.s16
done
