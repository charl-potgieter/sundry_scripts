#!/bin/bash

###############################################################################
# Description:
#   Recursively scans a directory for:
#     - Google Pixel Motion Photos (MotionPhoto: 1), OR
#     - Images taken with a camera model that contains "Pixel"
#
#   - For Motion Photos:
#       - Creates cleaned version with "_ExMotion" suffix
#       - Moves original file into "MotionImages/" subfolder
#
#   - For Pixel (non-motion) photos:
#       - Cleans metadata
#       - Overwrites original in place (no suffix, no backup)
#
# Usage:
#   ./StripMotionPixelPhotos.sh [-n|--dry-run] [optional_directory]
#
# Dependencies:
#   exiftool
###############################################################################

LOG_FOLDER="/EnterDirectoryHere"
mkdir -p "$LOG_FOLDER"
timestamp=$(date +"%Y%m%d_%H%M%S")
LOG_FILE="$LOG_FOLDER/${timestamp}_StripMotion.log"

# Parse options
DRY_RUN=0
START_DIR="."

for arg in "$@"; do
    case "$arg" in
        -n|--dry-run)
            DRY_RUN=1
            ;;
        *)
            START_DIR="$arg"
            ;;
    esac
done

# Start logging and processing
{
echo "Strip Motion and Pixel Photo Script Started at $(date)"
echo "Target Directory: $START_DIR"
echo "Dry Run Mode: $DRY_RUN"
echo "Log File: $LOG_FILE"
echo "----------------------------------------"

# Recursively find JPEG files
find "$START_DIR" -type f \( -iname "*.jpg" -o -iname "*.jpeg" \) | while read -r file; do
    is_motion_photo=0
    is_pixel_camera=0

    # Check for MotionPhoto tag
    if exiftool -s -s -s -MotionPhoto "$file" 2>/dev/null | grep -q '^1$'; then
        is_motion_photo=1
    fi

    # Check for Camera Model containing "Pixel"
    if exiftool -s -s -s -Model "$file" 2>/dev/null | grep -qi 'Pixel'; then
        is_pixel_camera=1
    fi

    # Skip if neither condition matches
    if [[ "$is_motion_photo" -eq 0 && "$is_pixel_camera" -eq 0 ]]; then
        continue
    fi

    filename=$(basename "$file")
    dir=$(dirname "$file")
    ext="${filename##*.}"
    name="${filename%.*}"

    if [[ "$name" =~ \.([Mm][Pp])$ ]]; then
        clean_base="${name%.[Mm][Pp]}"
    else
        clean_base="$name"
    fi

    if [[ "$is_motion_photo" -eq 1 ]]; then
        output_name="${clean_base}_ExMotion.${ext}"
        output_path="${dir}/${output_name}"
        motion_dir="${dir}/MotionImages"
    else
        output_path="$file"  # Overwrite original for Pixel (non-motion)
    fi

    echo "Processing: $file"
    [[ "$is_motion_photo" -eq 1 ]] && echo "→ Detected as Motion Photo"
    [[ "$is_pixel_camera" -eq 1 && "$is_motion_photo" -eq 0 ]] && echo "→ Detected as Pixel Camera (non-motion)"
    echo "→ Output: $output_path"

    if [[ "$DRY_RUN" -eq 0 ]]; then
        exiftool -q -q -o "$output_path" -all= -tagsfromfile "$file" -exif:all -gps:all "$file"

        if [[ "$is_motion_photo" -eq 1 ]]; then
            mkdir -p "$motion_dir"
            mv "$file" "$motion_dir/"
            echo "→ Original moved to: $motion_dir/"
        else
            echo "→ Original overwritten with cleaned version."
        fi
    else
        echo "→ [Dry Run] Would create cleaned file at: $output_path"
        [[ "$is_motion_photo" -eq 1 ]] && echo "→ [Dry Run] Would move original to: $motion_dir/"
        [[ "$is_pixel_camera" -eq 1 && "$is_motion_photo" -eq 0 ]] && echo "→ [Dry Run] Would overwrite original file."
    fi
    echo
done

echo "Script completed at $(date)"
} | tee "$LOG_FILE"

# Retain only the 10 most recent log files
find "$LOG_FOLDER" -type f -name "*StripMotion.log" | sort | head -n -10 | xargs -r rm -f
