echo "Current PATH: $PATH"

OLD_PATH=$PATH

export PATH="$PATH:$HOME"
echo "Updated PATH: $PATH"

echo 'echo "Content of internal script"' > "$HOME/assignment_10_internal_script.sh"

chmod u+x "$HOME/assignment_10_internal_script.sh"

echo "Running internal script..."
assignment_10_internal_script.sh

export PATH=$OLD_PAT
echo "PATH restored: $PATH"

echo "Trying to run internal script again..."
assignment_10_internal_script.sh  # Эта команда теперь НЕ сработает

# Ответ: Нет, скрипт не запускается, потому что домашняя директория больше не входит в PATH.
# Когда PATH восстановлен, systemd/bash больше не ищет исполняемые файлы в $HOME, поэтому
# команда 'assignment_10_internal_script.sh' не находится.
# Чтобы запустить его снова, нужно указать полный путь, например:
# $HOME/assignment_10_internal_script.sh
