#!/bin/sh

BASE_URL="https://stardestart.github.io/arch/"

printf "Выберите скрипт для запуска:\n"
printf "1) test.sh\n"
printf "2) pc.sh\n"
printf "3) autoinstall.sh\n"
printf "4) pactest.sh\n"
printf "5) test_old.sh\n"
printf "Введите номер [1-5]: "

read -r choice </dev/tty

case "$choice" in
    1) SCRIPT="test.sh" ;;
    2) SCRIPT="pc.sh" ;;
    3) SCRIPT="autoinstall.sh" ;;
    4) SCRIPT="pactest.sh" ;;
    5) SCRIPT="test_old.sh" ;;
    *) printf "Неверный выбор.\n"; exit 1 ;;
esac

tmp_file=$(mktemp) || exit 1
trap 'rm -f "$tmp_file"' EXIT

if curl -fsSL "$BASE_URL/$SCRIPT" -o "$tmp_file"; then
    bash "$tmp_file" </dev/tty
else
    printf "Ошибка загрузки %s\n" "$SCRIPT"
    exit 1
fi

