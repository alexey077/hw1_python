if [ $# -eq 0 ]; then
  N=5
else
  if ! [[ $1 =~ ^[1-9][0-9]*$ ]]; then
    echo "Error: you should use a positive integer as an argument"
    exit 1
  fi
  N=$1
fi

factorial() {
  local n=$1
  local fact=1
  for ((i=2; i<=n; i++)); do
    fact=$((fact * i))
  done
  echo $fact
}

binomial() {
  local n=$1
  local k=$2
  local fn=$(factorial $n)
  local fk=$(factorial $k)
  local fnk=$(factorial $((n - k)))
  echo $((fn / (fk * fnk)))
}

for ((i=0; i<N; i++)); do
  for ((j=0; j<=i; j++)); do
    printf "%d" "$(binomial $i $j)"
    if [ $j -lt $i ]; then
      printf "    "  
    fi
  done
  echo
done
