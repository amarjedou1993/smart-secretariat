#!/usr/bin/env bash
# Cleans a raw voice recording into an app clip.
# Usage: tool/sound/process_voice.sh <raw audio> <ar|fr> <file name without extension>
set -euo pipefail
in="$1"; lang="$2"; name="$3"
out="$(dirname "$0")/../../assets/voice/$lang/$name.m4a"
ffmpeg -hide_banner -loglevel error -y -i "$in" -ac 1 -ar 44100 -af "\
highpass=f=80,lowpass=f=12000,afftdn=nf=-30,\
silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.05,\
areverse,silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.15,areverse,\
afade=t=in:d=0.02,loudnorm=I=-16:TP=-1.5:LRA=7" -c:a aac -b:a 128k "$out"
echo "$out"
