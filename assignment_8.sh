secret=$(( RANDOM % 101 ))
max_attempts=10
attempts=0


echo "I'm thinking of a number between 0 and 100."
echo "You have $max_attempts attempts to guess it."

while [ $attempts -lt $max_attempts ]; do
  read -p "Enter your guess: " guess

  if ! [[ $guess =~ ^[0-9]+$ ]]; then
    echo "Please enter a valid integer between 0 and 100."
    continue
  fi

  if [ $guess -lt 0 ] || [ $guess -gt 100 ]; then
    echo "Number must be between 0 and 100."
    continue
  fi

  ((attempts++))

  if [ $guess -eq $secret ]; then
    echo "Congratulations! You guessed the number $secret in $attempts attempts!"
    exit 0
  elif [ $guess -lt $secret ]; then
    echo "My number is higher."
  else
    echo "My number is lower."
  fi
done

echo "You've used all $max_attempts attempts. The correct number was $secret."
