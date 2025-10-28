if [ $# -ne 1 ]; then
  echo "ERROR: please provide a path to a text file"
  exit 1
fi

file="$1"

if [ ! -f "$file" ]; then
  echo "ERROR: file does not exist or is not a regular file"
  exit 1
fi

lines_count=$(wc -l < "$file")

words_count=$(wc -w < "$file")

longest_word=$(tr -s '[:space:]' '\n' < "$file" | tr -d '[:punct:]' | awk '{ if (length > max) { max = length; word = $0 } } END { print word }')

echo "Lines count: $lines_count"
echo "Words count: $words_count"
echo "Longest word: $longest_word"
echo "Word frequency (top to bottom):"

tr -s '[:space:]' '\n' < "$file" | \
tr -d '[:punct:]' | \
tr '[:upper:]' '[:lower:]' | \
grep -v '^$' | \
sort | uniq -c | sort -nr
