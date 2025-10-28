if [ $# -eq 0 ]; then
  echo "ERROR: please provide at least one file path"
  exit 1
fi

temp_dir=$(mktemp -d)

for file in "$@"; do
  if [ -f "$file" ]; then
    cp "$file" "$temp_dir"
  else
    echo "WARNING: file '$file' does not exist, skipping."
  fi
done

if [ -z "$(ls -A "$temp_dir")" ]; then
  echo "ERROR: no valid files to archive"
  rm -r "$temp_dir"
  exit 1
fi

archive_path="$HOME/backup_$(date +%Y%m%d_%H%M%S).tar.gz"
tar -czf "$archive_path" -C "$temp_dir" .

rm -r "$temp_dir"

echo "Archive created successfully: $archive_path"
