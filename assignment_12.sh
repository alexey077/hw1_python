# Камень-Ножницы-Бумага
# Возможности:
#  - Многократные раунды
#  - Счёт игрока и компьютера
#  - Режим "до N побед" (match point)
#  - Простейшая "стратегия" компьютера: если игрок два раза подряд выбрал один и тот же ход,
#    компьютер на третий раз сыграет ход, который его побеждает.
#
#  1) Обычный режим (бесконечные раунды, пока не нажмёте q):
#     ./assignment_12_rps.sh
#  2) Игра до 5 побед:
#     ./assignment_12_rps.sh -t 5
#  3) Справка:
#     ./assignment_12_rps.sh -h
#
# Управление в игре:
#  - Вводите один из вариантов: rock (r), paper (p), scissors (s)
#  - Для выхода нажмите: q или Ctrl+C

set -u

TARGET_WINS=0   # 0 означает «без лимита», играем до выхода
PLAYER_WINS=0
CPU_WINS=0
DRAWS=0
ROUND=0

# История ходов игрока для "стратегии"
LAST1=""
LAST2=""

usage() {
  cat <<EOF
Usage: $0 [-t N] [-h]
  -t N   играть до N побед (match point)
  -h     показать справку
EOF
  exit 0
}

# Разбор аргументов командной строки
while getopts ":t:h" opt; do
  case "$opt" in
    t)
      # Проверяем, что t – положительное целое
      if [[ "${OPTARG}" =~ ^[1-9][0-9]*$ ]]; then
        TARGET_WINS=${OPTARG}
      else
        echo "Error: -t требует положительное целое число" >&2
        exit 1
      fi
      ;;
    h) usage ;;
    \?)
      echo "Неизвестная опция: -$OPTARG" >&2
      usage
      ;;
    :)
      echo "Опция -$OPTARG требует аргумент" >&2
      exit 1
      ;;
  esac
done

# Нормализуем ввод пользователя к одному из: rock|paper|scissors; q для выхода
normalize_move() {
  local m="${1,,}" # в нижний регистр
  case "$m" in
    r|rock) echo "rock" ;;
    p|paper) echo "paper" ;;
    s|scissors|scissor) echo "scissors" ;;
    q|quit|exit) echo "q" ;;
    *) echo "" ;;
  esac
}

# Возвращает ход, который побеждает данный
# beat_of(rock) -> paper; beat_of(paper) -> scissors; beat_of(scissors) -> rock
beat_of() {
  case "$1" in
    rock) echo "paper" ;;
    paper) echo "scissors" ;;
    scissors) echo "rock" ;;
  esac
}

# Случайный ход компьютера
random_move() {
  case $((RANDOM % 3)) in
    0) echo "rock" ;;
    1) echo "paper" ;;
    2) echo "scissors" ;;
  esac
}

# Простейшая "стратегия":
# если игрок два раза подряд выбрал один и тот же ход, компьютер сыграет ход, который его бьёт;
# иначе — случайный ход
computer_move() {
  if [[ -n "$LAST1" && -n "$LAST2" && "$LAST1" == "$LAST2" ]]; then
    beat_of "$LAST1"
  else
    random_move
  fi
}

# Определение результата раунда: echo "win"|"lose"|"draw"
judge() {
  local you="$1"
  local cpu="$2"
  if [[ "$you" == "$cpu" ]]; then
    echo "draw"
    return
  fi
  case "$you" in
    rock)
      [[ "$cpu" == "scissors" ]] && echo "win" || echo "lose"
      ;;
    paper)
      [[ "$cpu" == "rock" ]] && echo "win" || echo "lose"
      ;;
    scissors)
      [[ "$cpu" == "paper" ]] && echo "win" || echo "lose"
      ;;
  esac
}

# Красивый вывод счёта
print_score() {
  echo "----------------------------------------"
  echo "Раунд: $ROUND"
  echo "Счёт: Вы $PLAYER_WINS — $CPU_WINS Компьютер | Ничьи: $DRAWS"
  if (( TARGET_WINS > 0 )); then
    echo "Цель: до $TARGET_WINS побед"
  else
    echo "Режим: свободная игра (без лимита побед)"
  fi
  echo "----------------------------------------"
}

# Ловим Ctrl+C, печатаем финальный счёт
trap 'echo; echo "Игра прервана."; print_score; exit 0' INT

echo "Добро пожаловать в Камень-Ножницы-Бумага!"
if (( TARGET_WINS > 0 )); then
  echo "Играем до $TARGET_WINS побед."
else
  echo "Игра без лимита по победам. Для выхода нажмите q."
fi
echo

# Основной цикл
while :; do
  # Проверка условий завершения "до N побед"
  if (( TARGET_WINS > 0 )); then
    if (( PLAYER_WINS >= TARGET_WINS )); then
      echo "Поздравляем! Вы выиграли матч со счётом $PLAYER_WINS:$CPU_WINS (ничьи: $DRAWS)."
      break
    elif (( CPU_WINS >= TARGET_WINS )); then
      echo "Компьютер выиграл матч со счётом $CPU_WINS:$PLAYER_WINS (ничьи: $DRAWS). Удачи в следующий раз!"
      break
    fi
  fi

  print_score
  read -rp "Ваш ход [rock(r)/paper(p)/scissors(s), q — выход]: " user_raw
  user_move="$(normalize_move "$user_raw")"

  if [[ "$user_move" == "q" ]]; then
    echo "Выход из игры."
    print_score
    break
  fi

  if [[ -z "$user_move" ]]; then
    echo "Неверный ввод. Попробуйте ещё раз."
    continue
  fi

  cpu_move="$(computer_move)"
  ((ROUND++))

  result="$(judge "$user_move" "$cpu_move")"
  case "$result" in
    win)   ((PLAYER_WINS++)); echo "Вы выбрали: $user_move | Компьютер: $cpu_move  -> Вы выиграли раунд!" ;;
    lose)  ((CPU_WINS++));   echo "Вы выбрали: $user_move | Компьютер: $cpu_move  -> Вы проиграли раунд." ;;
    draw)  ((DRAWS++));      echo "Вы выбрали: $user_move | Компьютер: $cpu_move  -> Ничья." ;;
  esac

  # Обновляем историю ходов игрока
  LAST2="$LAST1"
  LAST1="$user_move"

  # Небольшая подсказка про стратегию (показываем только при срабатывании)
  if [[ "$LAST1" == "$LAST2" && -n "$LAST1" ]]; then
    echo "(Подсказка: вы дважды подряд сыграли '$LAST1', компьютер может адаптироваться!)"
  fi

  echo
done

# Конец игры: финальный счёт уже выводится при выходе/победе/поражении
