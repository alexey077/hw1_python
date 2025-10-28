if [ $# -ne 1 ]; then
  echo "ERROR: please provide one integer argument"
  exit 1
fi

if ! [[ $1 =~ ^[1-9][0-9]*$ ]]; then
  echo "ERROR: please enter a positive integer"
  exit 1
fi

N=$1

for ((i=1; i<=N; i++)); do
  for ((j=1; j<=N; j++)); do
    if [ $i -eq $j ]; then
      printf "1"
    else
      printf "0"
    fi

    if [ $j -lt $N ]; then
      printf "    "
    fi
  done
  echo
done
