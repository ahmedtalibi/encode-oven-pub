#!/bin/bash
# Generic episode build runner (GitHub oven). $1 = job dir (episode root).
set -x
JOB="$1"
cd "$JOB" || exit 1
export JOBDIR="$PWD"
# Fonts: make the repo-bundled Kufi TTFs visible inside the job dir so PIL
# can open them by relative path (the ~/.fonts copy in the workflow is unreliable).
mkdir -p fonts
cp ../fonts/*.ttf fonts/ 2>/dev/null || true
mkdir -p output
# Stage 1: clips + audio (build.py) if present
if [ -f work/build.py ]; then python3 work/build.py || exit 1; fi
# Stage 2: assembly (assemble.py) if present
if [ -f work/assemble.py ]; then python3 work/assemble.py || exit 1; fi
# Stage 3: chunked encode -> episode_small.mp4
if [ -f work/encode_chunks.sh ]; then bash work/encode_chunks.sh || exit 1; fi
# Stage 4: Short
if [ -f work/make_shorts.py ]; then python3 work/make_shorts.py || true; fi
# Stage 5: upload-size gate — if the CRF encode exceeds ~95MB, ABR finish to episode_720.mp4
if [ -f episode_small.mp4 ]; then
  SZ=$(stat -c%s episode_small.mp4)
  if [ "$SZ" -gt 99614720 ]; then
    ffmpeg -y -v error -i episode_small.mp4 -c:v libx264 -b:v 1400k -maxrate 1800k -bufsize 3600k -preset veryfast -c:a copy -movflags +faststart episode_720.mp4 \
      && rm -f episode_small.mp4 \
      && echo "ABR_FINISH dur=$(ffprobe -v error -show_entries format=duration -of csv=p=0 episode_720.mp4) size=$(stat -c%s episode_720.mp4)"
  fi
fi
# Collect outputs
for f in episode_small.mp4 episode_720.mp4 episode.mp4; do
  [ -f "$f" ] && cp "$f" output/
done
[ -d shorts ] && cp shorts/*.mp4 output/ 2>/dev/null || true
ls -la output/
for f in output/*.mp4; do
  echo "OUT $f dur=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$f" 2>/dev/null) size=$(stat -c%s "$f")"
done
