#!/usr/bin/env python3

# Removes "Scanner" text addded to various image metadata fields by kodak slide
# and negatvie scanner

import os
import sys
import subprocess
from pathlib import Path


def process_path(target_path):
    # Tags identified from the scanner metadata output
    tags_to_clear = [
        "Comment",
        "ImageDescription",
        "UserComment",
        "Notes",
        "Description",
        "Caption-Abstract",
    ]

    # First, query the metadata using exiftool in json mode to check values in Python
    probe_cmd = ["exiftool", "-json"]
    for tag in tags_to_clear:
        probe_cmd.append(f"-{tag}")
    probe_cmd.append(str(target_path))

    try:
        probe_result = subprocess.run(
            probe_cmd, capture_output=True, text=True, check=True
        )
        import json

        data = json.loads(probe_result.stdout)
        if not data:
            return

        file_meta = data[0]
        tags_to_actually_clear = []
        for tag in tags_to_clear:
            val = file_meta.get(tag)
            if val == "Scanner":
                tags_to_actually_clear.append(tag)

        if not tags_to_actually_clear:
            return

        # Build exiftool command to clear only the matched tags
        cmd = ["exiftool"]
        for tag in tags_to_actually_clear:
            cmd.append(f"-{tag}=")

        # Overwrite original, avoid creating _original backups
        cmd.extend(["-overwrite_original", str(target_path)])

        result = subprocess.run(cmd, capture_output=True, text=True, check=True)
        print(result.stdout.strip())
        print(f"Successfully removed scanner metadata from {target_path}")
    except (subprocess.CalledProcessError, json.JSONDecodeError) as e:
        stderr_msg = getattr(e, "stderr", str(e))
        print(f"Error running exiftool on {target_path}: {stderr_msg}", file=sys.stderr)


def main():
    target = sys.argv[1] if len(sys.argv) > 1 else "."
    target_path = Path(target)

    if not target_path.exists():
        print(f"Error: Path '{target}' does not exist.", file=sys.stderr)
        sys.exit(1)

    try:
        # Check if exiftool is available
        subprocess.run(["exiftool", "-ver"], capture_output=True, check=True)
    except (FileNotFoundError, subprocess.CalledProcessError):
        print(
            "Error: 'exiftool' is not installed or not found in PATH.", file=sys.stderr
        )
        sys.exit(1)

    if target_path.is_file():
        process_path(target_path)
    elif target_path.is_dir():
        # Define allowed image extensions
        image_extensions = {
            ".jpg",
            ".jpeg",
            ".png",
            ".tiff",
            ".tif",
            ".webp",
            ".heic",
            ".bmp",
        }
        # Iterating recursively over the directory
        for p in target_path.rglob("*"):
            if p.is_file() and p.suffix.lower() in image_extensions:
                process_path(p)
    else:
        print(
            f"Error: '{target}' is neither a valid file nor directory.", file=sys.stderr
        )
        sys.exit(1)


if __name__ == "__main__":
    main()
