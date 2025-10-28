# "Виселица"
# Формат словаря: обычный текстовый файл, по одному слову в строке.
# Регистр не важен. Пустые строки и строки с не-буквенными символами отбрасываются.
#
#   1) Обычный запуск:
#        ./assignment_13_hangman.sh words.txt
#   2) С указанием числа жизней:
#        ./assignment_13_hangman.sh words.txt -l 7
#
# Управление:
#   - Вводите одну букву за попытку (латиница или кириллица).
#   - Можно попробовать угадать всё слово целиком — просто введите его целиком.
#   - Для выхода из раунда введите: !
#   - После раунда можно сыграть снова.
#
# Счёт:
#   - Сохраняется внутри процесса: Победы / Поражения / Сыграно.

set -u

LIVES_DEFAULT=6

if [[ $# -lt 1 ]]; then
  echo "Использование: $0 <файл_со_словами> [-l ЖИЗНЕЙ]"
  exit 1
fi

DICT_FILE="$1"; shift || true
LIVES="$LIVES_DEFAULT"

while [[ $# -gt 0 ]]; do
  case "$1" in
    -l|--lives)
      if [[ -n "${2:-}" && "$2" =~ ^[1-9][0-9]*$ ]]; then
        LIVES="$2"; shift 2
      else
        echo "Ошибка: -l/--lives требует положительное целое число"; exit 1
      fi
      ;;
    *)
      echo "Неизвестный аргумент: $1"; exit 1
      ;;
  esac
done

# ---------- проверки словаря ----------
if [[ ! -f "$DICT_FILE" ]]; then
  echo "Ошибка: файл словаря не найден: $DICT_FILE"
  exit 1
fi

# Читаем слова, фильтруем пустые и содержащие не-буквы (оставляем только буквы - кириллицу)
# LC_ALL влияет на классы [:alpha:], поэтому пытаемся мягко нормализовать.
mapfile -t WORDS < <(awk '{
  # Убираем пробелы по краям
  gsub(/^[ \t\r\n]+|[ \t\r\n]+$/, "", $0)
  # Пропускаем пустые
  if ($0 == "") next
  # Разрешаем только буквы (латиница/кириллица)
  if ($0 ~ /^[[:alpha:]]+$/) print $0
}' "$DICT_FILE")

if [[ ${#WORDS[@]} -eq 0 ]]; then
  echo "Ошибка: в словаре нет пригодных слов (оставьте по одному слову в строке, только буквы)."
  exit 1
fi

WINS=0
LOSSES=0
ROUNDS=0

draw_gallows() {
  local wrong="$1"
  case "$wrong" in
    0)
      echo "+---+"
      echo "|   |"
      echo "|"
      echo "|"
      echo "|"
      echo "|____"
      ;;
    1)
      echo "+---+"
      echo "|   |"
      echo "|   O"
      echo "|"
      echo "|"
      echo "|____"
      ;;
    2)
      echo "+---+"
      echo "|   |"
      echo "|   O"
      echo "|   |"
      echo "|"
      echo "|____"
      ;;
    3)
      echo "+---+"
      echo "|   |"
      echo "|   O"
      echo "|  /|"
      echo "|"
      echo "|____"
      ;;
    4)
      echo "+---+"
      echo "|   |"
      echo "|   O"
      echo "|  /|\\"
      echo "|"
      echo "|____"
      ;;
    5)
      echo "+---+"
      echo "|   |"
      echo "|   O"
      echo "|  /|\\"
      echo "|  /"
      echo "|____"
      ;;
    *)
      echo "+---+"
      echo "|   |"
      echo "|   O"
      echo "|  /|\\"
      echo "|  / \\"
      echo "|____"
      ;;
  esac
}

to_lower() {
  # Переводим в нижний регистр; для кириллицы зависит от локали, но обычно работает в UTF-8 окружении
  printf "%s" "$1" | tr '[:upper:]' '[:lower:]'
}

reveal_mask() {
  # Печатаем слово с открытыми угаданными буквами и '_' для остальных
  local word="$1"
  local guessed="$2"
  local i ch
  local out=""
  local len="${#word}"
  for ((i=0; i<len; i++)); do
    ch="${word:i:1}"
    if [[ "$guessed" == *"$ch"* ]]; then
      out+="$ch"
    else
      out+="_"
    fi
  done
  printf "%s" "$out"
}

letter_in_word() {
  # Есть ли буква в слове
  local letter="$1" word="$2"
  [[ "$word" == *"$letter"* ]]
}

already_tried() {
  # Проверяем, вводилась ли буква ранее
  local letter="$1" tried="$2"
  [[ "$tried" == *"$letter"* ]]
}

play_round() {
  local secret="${WORDS[$((RANDOM % ${#WORDS[@]}))]}"
  secret="$(to_lower "$secret")"

  local lives="$LIVES"
  local wrong=0
  local guessed_letters=""
  local tried_letters=""
  local mask
  local input

  ((ROUNDS++))

  while :; do
    clear 2>/dev/null || true
    echo "ВИСЕЛИЦА  | Раунд: $ROUNDS  | Жизней: $((lives - wrong))/$lives  | Счёт: Победы $WINS / Поражения $LOSSES"
    echo

    draw_gallows "$wrong"
    echo

    mask="$(reveal_mask "$secret" "$guessed_letters")"
    echo "Слово: $mask"
    echo "Ошибки: $wrong"
    echo "Пробовали: ${tried_letters:-—}"
    echo
    echo "Введите букву (или слово целиком), '!' — сдаться:"

    # Читаем ввод
    read -r input || input="!"
    input="$(to_lower "$input")"

    # Сдаться / выход из раунда
    if [[ "$input" == "!" ]]; then
      echo
      echo "Вы сдались. Загаданное слово: $secret"
      ((LOSSES++))
      return 0
    fi

    # Угадать целиком
    if [[ "${#input}" -gt 1 ]]; then
      if [[ "$input" == "$secret" ]]; then
        echo
        echo "Верно! Слово: $secret"
        ((WINS++))
        return 0
      else
        echo "Неверная попытка угадать слово."
        ((wrong++))
      fi
    else
      # Ожидаем одну букву
      if [[ -z "$input" ]]; then
        echo "Пустой ввод. Попробуйте снова."
        sleep 1
        continue
      fi
      # Фильтруем небуквенные символы
      if ! [[ "$input" =~ ^[[:alpha:]]$ ]]; then
        echo "Нужно ввести одну букву."
        sleep 1
        continue
      fi
      # Проверка повтора
      if already_tried "$input" "$tried_letters"; then
        echo "Эту букву вы уже пробовали."
        sleep 1
        continue
      fi

      tried_letters+="$input"
      if letter_in_word "$input" "$secret"; then
        guessed_letters+="$input"
      else
        ((wrong++))
      fi
    fi

    # Победа: если маска совпала с секретом
    mask="$(reveal_mask "$secret" "$guessed_letters")"
    if [[ "$mask" == "$secret" ]]; then
      clear 2>/dev/null || true
      draw_gallows "$wrong"
      echo
      echo "Отлично! Вы угадали слово: $secret"
      ((WINS++))
      return 0
    fi

    # Поражение: жизни закончились
    if (( wrong >= lives )); then
      clear 2>/dev/null || true
      draw_gallows "$wrong"
      echo
      echo "Увы, попытки закончились. Слово было: $secret"
      ((LOSSES++))
      return 0
    fi
  done
}

echo "Добро пожаловать в игру 'Виселица'!"
echo "Словарь: $DICT_FILE | Жизней на раунд: $LIVES"
echo

while :; do
  play_round

  echo
  echo "Текущий счёт — Победы: $WINS | Поражения: $LOSSES | Сыграно: $ROUNDS"
  echo -n "Сыграть ещё раз? [y/N]: "
  read -r ans || break
  case "${ans,,}" in
    y|yes) continue ;;
    *)     break ;;
  esac
done

echo
echo "Спасибо за игру! Итоговый счёт — Победы: $WINS | Поражения: $LOSSES | Сыграно: $ROUNDS"
exit 0
