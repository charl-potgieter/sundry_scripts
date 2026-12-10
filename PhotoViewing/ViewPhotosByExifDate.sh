#!/bin/bash

################################################################################
#
# Description:
#   This script opens all images in the folder containing the image which is 
#   passed as parameter to this script, sorted by EXIF "DateTimeOriginal" metadata
#   (or file modification time if EXIF is missing), using the feh image viewer. 
#   It starts the viewer at the selected image (passed as the first argument).
#
# Features:
#   - Supports common image formats (JPG, PNG, GIF, etc.), case-insensitive.
#   - Falls back to file modification time if no EXIF date is available.
#   - Uses feh with zoom-to-fit, fullscreen, and holds on last slide.
#   - Safe handling of filenames with spaces or special characters.
#   - Can be set up to be called from file managers such as Thunar
#
# Requirements:
#   - exiftool
#   - feh
#
################################################################################

set -e

command -v exiftool >/dev/null || { echo "exiftool not found"; exit 1; }
command -v feh >/dev/null || { echo "feh not found"; exit 1; }

SELECTED_FILE="${1:-}"
if [ -z "$SELECTED_FILE" ]; then
  echo "Usage: $0 /full/path/to/clicked/image.jpg"
  exit 1
fi

FOLDER=$(dirname "$SELECTED_FILE")

if [ ! -d "$FOLDER" ]; then
  echo "Error: '$FOLDER' is not a valid directory."
  exit 1
fi

# Sort and feed images via pipe (null-safe)
find "$FOLDER" -maxdepth 1 -type f \( \
    -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o \
    -iname "*.gif" -o -iname "*.bmp" -o -iname "*.tiff" \
\) | while IFS= read -r img_file; do
  ts=$(exiftool -DateTimeOriginal -d "%Y:%m:%d %H:%M:%S" -s -s -s "$img_file")
  if [ -z "$ts" ]; then
    ts=$(stat -c "%y" "$img_file" | cut -d'.' -f1)
  fi
  printf "%s\t%s\n" "$ts" "$img_file"
done | sort | cut -f2 | tr '\n' '\0' | xargs -0 feh \
  --fullscreen \
  --auto-zoom \
  --hide-pointer \
  --on-last-slide hold \
  --start-at "$SELECTED_FILE" \
  --info 'exiftool -s -s -s -FileName -DateTimeOriginal -IPTC:Keywords -Caption-Abstract %F | sed "s/^/  /"'
