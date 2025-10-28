# Папка, где будут лежать локальные бэкапы (создастся автоматически)
BACKUP_DIR="${HOME}/backups"

# Файл-реестр бэкапов (журнал)
LOG_FILE="${BACKUP_DIR}/backup.log"

# Необязательная настройка для копирования бэкапа на другой компьютер.
# Если задать переменную окружения REMOTE_TARGET, например:
#   export REMOTE_TARGET="user@remote-host:/path/to/remote/backups"
# то скрипт будет отправлять свежий архив на этот удалённый хост через scp.
REMOTE_TARGET="${REMOTE_TARGET:-}"


# Прерываем выполнение, если команда завершилась с ошибкой; включаем строгий режим.
set -euo pipefail

# Простая функция вывода сообщений со временем
msg() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"; }

# Проверяем, что передан ровно один аргумент — путь к директории для бэкапа
if [[ $# -ne 1 ]]; then
  echo "Использование: $0 /путь/к/директории"
  exit 1
fi

SRC_DIR="$1"

# Проверяем, что директория существует и это именно директория
if [[ ! -d "$SRC_DIR" ]]; then
  echo "Ошибка: '$SRC_DIR' не существует или это не директория"
  exit 1
fi

# Создаём папку для бэкапов и журнал, если их ещё нет
mkdir -p "$BACKUP_DIR"
touch "$LOG_FILE"

# Формируем имя архива вида backup_YYYY-MM-DD.tar.gz
DATE_STR="$(date +%F)" # формат YYYY-MM-DD
# Чтобы не перетирать архивы, если делаем несколько бэкапов за день, добавим время при коллизии
ARCHIVE_NAME="backup_${DATE_STR}.tar.gz"
ARCHIVE_PATH="${BACKUP_DIR}/${ARCHIVE_NAME}"
if [[ -e "$ARCHIVE_PATH" ]]; then
  ARCHIVE_NAME="backup_${DATE_STR}_$(date +%H%M%S).tar.gz"
  ARCHIVE_PATH="${BACKUP_DIR}/${ARCHIVE_NAME}"
fi

# Определяем, как хотим положить данные в архив:
# Используем -C, чтобы в архив попали файлы из исходной папки без лишних абсолютных путей
# Пример: если SRC_DIR=/var/www, в архив попадёт содержимое /var/www (а не /var/www целиком с абсолютным путём)
BASE_DIR="$(basename "$SRC_DIR")"
PARENT_DIR="$(dirname "$SRC_DIR")"

msg "Создаю архив: ${ARCHIVE_PATH}"
# Важно: упаковываем саму директорию целиком (удобнее восстанавливать),
# поэтому даём tar имя базовой папки.
tar -C "$PARENT_DIR" -czf "$ARCHIVE_PATH" "$BASE_DIR"

# Проверяем целостность архива: tar -tzf вернёт код ошибки, если архив повреждён
msg "Проверяю целостность архива"
if tar -tzf "$ARCHIVE_PATH" >/dev/null; then
  msg "Целостность архива подтверждена"
else
  msg "Целостность архива НЕ подтверждена — удаляю повреждённый файл"
  rm -f "$ARCHIVE_PATH"
  exit 1
fi

# Считаем контрольную сумму для журнала — пригодится при последующей проверке
CHECKSUM="$(sha256sum "$ARCHIVE_PATH" | awk '{print $1}')"
SIZE_BYTES="$(stat -c%s "$ARCHIVE_PATH" 2>/dev/null || stat -f%z "$ARCHIVE_PATH")"

# Пишем строку в журнал (формат: дата; архив; исходная_директория; размер; sha256)
echo "$(date '+%Y-%m-%d %H:%M:%S');${ARCHIVE_NAME};${SRC_DIR};${SIZE_BYTES};${CHECKSUM}" >> "$LOG_FILE"

# Если задан REMOTE_TARGET, отправляем архив на удалённый хост
if [[ -n "$REMOTE_TARGET" ]]; then
  msg "Отправляю архив на удалённый хост: ${REMOTE_TARGET}"
  # scp завершится с кодом ошибки, если что-то пойдёт не так (set -e остановит скрипт)
  scp -q "$ARCHIVE_PATH" "$REMOTE_TARGET"
  msg "Архив успешно отправлен на удалённый хост"
fi

# Удаляем локальные архивы старше 7 дней
msg "Удаляю локальные архивы старше 7 дней"
find "$BACKUP_DIR" -type f -name 'backup_*.tar.gz' -mtime +7 -print -delete | sed 's/^/Удалён: /' || true

msg "Бэкап завершён успешно"
msg "Архив: ${ARCHIVE_PATH}"
msg "SHA256: ${CHECKSUM}"

# Подсказка по восстановлению (просто выводим в терминал)
echo
echo "Как восстановить:"
echo "  tar -C /папка/куда/распаковать -xzf ${ARCHIVE_PATH}"
