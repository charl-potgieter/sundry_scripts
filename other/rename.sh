# Adds underscore A to all files in current direcory

for file in *; do
  [ -f "$file" ] || continue
  name="${file%.*}"
  if [ "$name" = "$file" ]; then
    mv -- "$file" "${file}_A"
  else
    ext="${file##*.}"
    mv -- "$file" "${name}_A.${ext}"
  fi
done
