if [ $# -ne 2 ]; then
  echo "ERROR: please enter numbers"
  exit 1
fi

re='^-?[0-9]+([.][0-9]+)?$'

if [[ $1 =~ $re && $2 =~ $re ]]; then
  sum=$(echo "$1 + $2" | bc)
  echo "The sum is: $sum"
else

  echo "ERROR: please enter numbers"
  exit 1
fi
