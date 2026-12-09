#!/usr/bin/env bash
#bash ./pactest.sh

if [ -z "$BASH_VERSION" ]; then
    exec bash -c "$0" "$@"
fi

FILES=("./test.sh" "./pc.sh" "./autoinstall.sh" "./test_old.sh")
EXISTING_FILES_CNT=0

declare -A pkg_sources   # Каким файлам принадлежит пакет
declare -A pkg_file_cnt  # В скольких файлах встречается пакет
declare -A all_pkgs      # Уникальный список всех пакетов

# 1. Парсим massallprog=( ... ) из каждого файла
for f in "${FILES[@]}"; do
    if [[ ! -f "$f" ]]; then
        echo "[!] Файл не найден: $f" >&2
        continue
    fi
    ((EXISTING_FILES_CNT++))

    pkgs=$(awk '
        /massallprog=\(/ { flag=1; sub(/.*massallprog=\(/, "") }
        flag {
            if (/\)/) { sub(/\).*/, ""); print; flag=0 }
            else { print }
        }
    ' "$f" | sed 's/#.*//g; s/\\//g; s/["'\'']//g')

    declare -A seen_in_file=()
    for p in $pkgs; do
        [[ -z "$p" || -n "${seen_in_file[$p]}" ]] && continue
        seen_in_file["$p"]=1
        all_pkgs["$p"]=1
        pkg_sources["$p"]+="${f#./} "
        ((pkg_file_cnt["$p"]++))
    done
    unset seen_in_file
done

if [[ ${#all_pkgs[@]} -eq 0 ]]; then
    echo "Не найдено ни одного пакета в massallprog=(...)"
    exit 1
fi

echo "Проверка ${#all_pkgs[@]} уникальных пакетов..."

# 2. Загружаем список официальных пакетов
declare -A repo_pkgs
while IFS= read -r line; do
    repo_pkgs["$line"]=1
done < <(pacman -Ssq)

aur_list=()
notfound_list=()
declare -A pacman_diff_groups # Группировка разницы pacman по комбинациям файлов

# 3. Распределяем пакеты
for p in "${!all_pkgs[@]}"; do
    sources="${pkg_sources[$p]% }"

    if [[ -n "${repo_pkgs[$p]}" ]]; then
        # Показываем всё, что встречается НЕ во всех файлах (то есть 1 или 2 из 3)
        if [[ ${pkg_file_cnt[$p]} -lt $EXISTING_FILES_CNT ]]; then
            pacman_diff_groups["$sources"]+="$p "
        fi
    else
        if yay -Si "$p" &>/dev/null; then
            aur_list+=("$p  -->  [$sources]")
        else
            notfound_list+=("$p  -->  [$sources]")
        fi
        sleep 0.5
    fi
done

# 4. Вывод результатов в консоль
echo ""
echo "=========================================="
echo "1. БУДУТ СКАЧАНЫ ИЗ AUR (${#aur_list[@]} шт.):"
echo "=========================================="
if [[ ${#aur_list[@]} -eq 0 ]]; then
    echo "  (нет)"
else
    printf "  %s\n" "${aur_list[@]}" | sort
fi

echo ""
echo "=========================================="
echo "2. РАЗНИЦА В PACMAN (ОДИНОЧНЫЕ И ПАРНЫЕ):"
echo "=========================================="
if [[ ${#pacman_diff_groups[@]} -eq 0 ]]; then
    echo "  (все пакеты идентичны во всех файлах)"
else
    # Сортируем ключи групп (сначала одиночные, потом парные)
    while IFS= read -r group; do
        # Сортируем имена пакетов внутри группы по алфавиту
        sorted_pkgs=$(echo "${pacman_diff_groups[$group]}" | tr ' ' '\n' | sort | tr '\n' ' ')
        count=$(echo "$sorted_pkgs" | wc -w)
        echo "[$group] ($count шт.):"
        echo "  $sorted_pkgs"
        echo ""
    done < <(printf "%s\n" "${!pacman_diff_groups[@]}" | awk '{ print NF, $0 }' | sort -n | cut -d' ' -f2-)
fi

echo "=========================================="
echo "3. НЕ НАЙДЕНЫ НИГДЕ (${#notfound_list[@]} шт.):"
echo "=========================================="
if [[ ${#notfound_list[@]} -eq 0 ]]; then
    echo "  (нет)"
else
    printf "  %s\n" "${notfound_list[@]}" | sort
fi

