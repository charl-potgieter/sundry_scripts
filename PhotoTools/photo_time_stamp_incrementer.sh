#!/usr/bin/env bash
set -euo pipefail

# Time stamps files in default 1 hour increments based on file name
# Requires exiftool installation

# Usage: ./stamp_dir_order.sh "2026:12:02 10:00:00" [directory] [step_seconds]
#   - directory: optional path to folder (defaults to current directory ".")
#   - step_seconds: optional interval between photos (defaults to 3600 = 1 hour)


# Background: photos can be named in order using Digikam:
#  - Set View / Sort items by "manual and date"
#  - drag thumbnails into desired order
#  - select all images, then then select Item > Rename... (or press F2) to open 
#  the rename dialog. Add a padded sequence token such as ###_[file] 
#  (for example 001_IMG_1042.JPG, 002_IMG_1039.JPG) so alphabetical sorting 
#  matches your visual order.

START_DATE="${1:?Usage: photo_time_stamp_incrementer.sh \"YYYY-MM-DD HH:MM:SS\" [directory] [step_seconds]}"
TARGET_DIR="${2:-.}"
TARGET_DIR="${2:-.}"
STEP_SECONDS="${3:-3600}"

if [[ ! -d "$TARGET_DIR" ]]; then
  echo "Error: '$TARGET_DIR' is not a valid directory." >&2
  exit 1
fi

# Convert EXIF-style "YYYY:MM:DD HH:MM:SS" to epoch seconds (GNU date)
START_EPOCH=$(date -d "${START_DATE:0:10} ${START_DATE:11}" +%s)

if ! START_EPOCH=$(date -d "$START_DATE" +%s 2>/dev/null); then
  echo "Error: Invalid start date '$START_DATE'. Use a format accepted by 'date -d', e.g. '1999-09-01 00:00:00'." >&2
  exit 1
fi

# Gather matching image files in TARGET_DIR sorted by filename order (case-insensitive)
mapfile -d '' -t FILES < <(
  find "$TARGET_DIR" -maxdepth 1 -type f \
    \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.tif' -o -iname '*.tiff' \) \
    -print0 | LC_ALL=C sort -z
)

if [[ ${#FILES[@]} -eq 0 ]]; then
  echo "No matching image files found in '$TARGET_DIR'."
  exit 0
fi

idx=0
for file in "${FILES[@]}"; do
  current_epoch=$((START_EPOCH + idx * STEP_SECONDS))
  exif_ts=$(date -d "@$current_epoch" +"%Y:%m:%d %H:%M:%S")

  echo "[$idx] $file -> $exif_ts"
  exiftool -overwrite_original \
    "-DateTimeOriginal=$exif_ts" \
    "-CreateDate=$exif_ts" \
    "-ModifyDate=$exif_ts" \
    "$file"

  idx=$((idx + 1))
done
