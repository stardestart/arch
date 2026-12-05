#!/bin/bash

# 1. Переходим в репозиторий
cd "$HOME/Documents/github/arch" || { echo "Ошибка: директория не найдена"; exit 1; }

# 2. Сначала прячем локальные изменения и стягиваем обновления со второго ПК
echo "Синхронизация с сервером..."
git pull origin main --rebase --autostash || { echo "Ошибка при скачивании обновлений (возможно, конфликт)!"; exit 1; }

COMMIT_FILE="./commit.txt"

# Проверяем, существует ли файл, чтобы не получить ошибку при первом запуске
if [ ! -f "$COMMIT_FILE" ]; then
    echo "Rev_1" > "$COMMIT_FILE"
fi

# 3. Читаем имя текущего коммита и вычисляем следующее
comm1=$(tail -n 1 "$COMMIT_FILE")
current_num=$(echo "$comm1" | grep -oE '[0-9]+')
comm2=$((current_num + 1))

# 4. Проверяем, есть ли вообще что коммитить
if [ -n "$(git status --porcelain)" ]; then
    git add .
    git commit -m "$comm1"

    # 5. Обновляем счетчик и делаем второй коммит
    echo "Rev_$comm2" > "$COMMIT_FILE"
    git add "$COMMIT_FILE"
    git commit -m "Update counter to Rev_$comm2"

    # 6. Отправляем всё на сервер
    if git push origin main; then
        echo "Все изменения и счетчик Rev_$comm2 успешно отправлены!"
    else
        echo "Критическая ошибка: не удалось выполнить git push!"
        exit 1
    fi
else
    echo "Нет новых изменений для отправки."
fi

