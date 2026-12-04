#!/bin/bash
set -u

# Проверка наличия mpv
if ! command -v mpv >/dev/null 2>&1; then
    echo "Ошибка: mpv не установлен. Установите его (например: sudo apt install mpv)"
    exit 1
fi

# 1. Автоопределение лучшего доступного кодировщика
detect_encoder() {
    if command -v nvidia-smi >/dev/null 2>&1 && ffmpeg -hide_banner -encoders 2>/dev/null | grep -q "hevc_nvenc"; then
        echo "hevc_nvenc -preset p6 -rc vbr -cq 22 -b:v 0 -pix_fmt yuv420p -profile:v main -bf 0"
    elif [ -e /dev/dri/renderD128 ] && ffmpeg -hide_banner -encoders 2>/dev/null | grep -q "hevc_vaapi"; then
        echo "hevc_vaapi -qp 23"
    elif ffmpeg -hide_banner -encoders 2>/dev/null | grep -q "hevc_qsv"; then
        echo "hevc_qsv -global_quality 23 -pix_fmt yuv420p"
    else
        echo "libx265 -crf 22 -preset medium -pix_fmt yuv420p"
    fi
}

# Функция поиска черных полос (анализирует 5 точек и берет максимальную область, чтобы не срезать темные сцены)
detect_crop() {
    local file="$1"
    local duration
    duration=$(ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 "$file" 2>/dev/null | cut -d. -f1)
    [ -z "$duration" ] || [ "$duration" -lt 10 ] && duration=60

    local best_w=0 best_h=0 best_x=0 best_y=0
    for pct in 15 30 50 70 85; do
        local seek=$(( duration * pct / 100 ))
        local sample
        sample=$(ffmpeg -ss "$seek" -i "$file" -vframes 15 -vf "cropdetect=24:16:0" -f null - 2>&1 | grep -oE "crop=[0-9]+:[0-9]+:[0-9]+:[0-9]+" | tail -n 1)
        if [[ "$sample" =~ crop=([0-9]+):([0-9]+):([0-9]+):([0-9]+) ]]; then
            local w="${BASH_REMATCH[1]}"
            local h="${BASH_REMATCH[2]}"
            local x="${BASH_REMATCH[3]}"
            local y="${BASH_REMATCH[4]}"
            # Выбираем самый широкий и высокий кадр из 5 замеров (защита от темных сцен)
            if (( w * h > best_w * best_h )); then
                best_w=$w; best_h=$h; best_x=$x; best_y=$y
            fi
        fi
    done

    local orig_w orig_h
    orig_w=$(ffprobe -v error -select_streams V:0 -show_entries stream=width -of default=noprint_wrappers=1:nokey=1 "$file" 2>/dev/null)
    orig_h=$(ffprobe -v error -select_streams V:0 -show_entries stream=height -of default=noprint_wrappers=1:nokey=1 "$file" 2>/dev/null)

    if (( best_w > 0 && best_h > 0 )) && [[ "${best_w}x${best_h}" != "${orig_w}x${orig_h}" ]]; then
        echo "crop=${best_w}:${best_h}:${best_x}:${best_y}"
    else
        echo ""
    fi
}

VIDEO_OPTS=$(detect_encoder)
echo "=== Выбран кодировщик: $VIDEO_OPTS ==="

# Очередь заданий
declare -a Q_VIDEO=()
declare -a Q_AUDIO_FILE=()
declare -a Q_AUDIO_IDX=()
declare -a Q_CROP=()

# 2. Рекурсивный поиск видео
mapfile -d $'\0' VIDEO_FILES < <(find . -type f \( \
    -iname "*.mkv" -o -iname "*.mp4" -o -iname "*.m4v" -o \
    -iname "*.avi" -o -iname "*.mov" -o -iname "*.ts" -o -iname "*.wmv" \
\) -print0 | sort -z)

if [ ${#VIDEO_FILES[@]} -eq 0 ]; then
    echo "Видеофайлы не найдены."
    exit 0
fi

# 3. Этап интерактивного выбора (аудио + визуальная проверка кропа)
for file in "${VIDEO_FILES[@]}"; do
    dir=$(dirname "$file")
    base=$(basename "$file")
    ext="${base##*.}"
    ext_lower=$(echo "$ext" | tr '[:upper:]' '[:lower:]')

    v_codec=$(ffprobe -v error -select_streams v:0 -show_entries stream=codec_name -of default=noprint_wrappers=1:nokey=1 "$file" 2>/dev/null)
    v_count=$(ffprobe -v error -select_streams v -show_entries stream=index -of csv=p=0 "$file" 2>/dev/null | wc -l)
    s_count=$(ffprobe -v error -select_streams s -show_entries stream=index -of csv=p=0 "$file" 2>/dev/null | wc -l)

    mapfile -t INT_AUDIO < <(ffprobe -v error -select_streams a -show_entries stream=index,codec_name:stream_tags=language,title -of csv=p=0 "$file" 2>/dev/null)
    int_count=${#INT_AUDIO[@]}

    vid_in_dir=$(find "$dir" -maxdepth 1 -type f \( -iname "*.mkv" -o -iname "*.mp4" -o -iname "*.avi" -o -iname "*.m4v" \) | wc -l)
    name_no_ext="${base%.*}"

    declare -a EXT_AUDIO=()
    if [ "$vid_in_dir" -eq 1 ]; then
        mapfile -d $'\0' EXT_AUDIO < <(find "$dir" -type f \( -iname "*.mka" -o -iname "*.ac3" -o -iname "*.dts" -o -iname "*.aac" -o -iname "*.mp3" -o -iname "*.flac" -o -iname "*.ogg" \) -print0 | sort -z)
    else
        mapfile -d $'\0' EXT_AUDIO < <(find "$dir" -type f -iname "${name_no_ext}*" \( -iname "*.mka" -o -iname "*.ac3" -o -iname "*.dts" -o -iname "*.aac" -o -iname "*.mp3" -o -iname "*.flac" -o -iname "*.ogg" \) -print0 | sort -z)
    fi
    ext_count=${#EXT_AUDIO[@]}
    total_audio=$(( int_count + ext_count ))

    # Пропускаем, если файл уже чистый HEVC MP4
    if [[ "$ext_lower" == "mp4" && "$v_codec" == "hevc" && "$v_count" -eq 1 && "$total_audio" -eq 1 && "$s_count" -eq 0 ]]; then
        echo "[ПРОПУСК] Уже готовый чистый HEVC MP4: $file"
        continue
    fi

    if [ "$total_audio" -eq 0 ]; then
        echo "[ВНИМАНИЕ] Нет аудиодорожек, пропускаем: $file"
        continue
    fi

    echo "Анализ геометрии кадра: $base..."
    DETECTED_CROP=$(detect_crop "$file")

    # Если дорожка 1 и кроп не требуется — добавляем в очередь без открытия плеера
    if [ "$total_audio" -eq 1 ] && [ -z "$DETECTED_CROP" ]; then
        Q_VIDEO+=("$file")
        if [ "$int_count" -eq 1 ]; then
            Q_AUDIO_FILE+=("")
            Q_AUDIO_IDX+=("0")
        else
            Q_AUDIO_FILE+=("${EXT_AUDIO[0]}")
            Q_AUDIO_IDX+=("0")
        fi
        Q_CROP+=("")
        echo "[АВТО] $file -> 1 дорожка, без кропа"
        continue
    fi

    # Вывод информации и подсказок перед запуском mpv
    echo "=================================================================="
    echo "ФАЙЛ: $file"
    if [ -n "$DETECTED_CROP" ]; then
        echo "НАЙДЕНЫ ЧЕРНЫЕ ПОЛОСЫ: $DETECTED_CROP (включен предпросмотр в mpv)"
    else
        echo "ЧЕРНЫЕ ПОЛОСЫ: не обнаружены"
    fi
    echo "Доступные аудиодорожки:"
    idx=0
    for info in "${INT_AUDIO[@]}"; do
        echo "  [$idx] Встроенная: $info"
        ((idx++))
    done
    for ext_f in "${EXT_AUDIO[@]}"; do
        echo "  [$idx] Внешняя:    ${ext_f#"$dir/"}"
        ((idx++))
    done

    echo "------------------------------------------------------------------"
    echo "УПРАВЛЕНИЕ MPV:"
    echo "  [#] (Shift+3) - переключить аудиодорожку по кругу"
    echo "  [c]           - включить / выключить предпросмотр обрезки (Crop)"
    echo "  [Пробел]      - пауза | [←]/[→] - перемотка 5 сек | [↑]/[↓] - 1 мин"
    echo "  [q] или [Esc] - закрыть плеер и подтвердить выбор"
    echo "------------------------------------------------------------------"

    # Формируем аргументы запуска mpv
    MPV_ARGS=(
        --no-sub
        --title="$base"
        --osd-msg1="Дорожка: \${current-tracks/audio/id} (\${current-tracks/audio/title}) | Нажми [#] для смены аудио, [c] для проверки кропа"
    )
    for ext_f in "${EXT_AUDIO[@]}"; do
        MPV_ARGS+=(--audio-file="$ext_f")
    done

    # Если найден кроп — применяем его в mpv с меткой @autocrop и вешаем переключение на клавишу 'c'
    if [ -n "$DETECTED_CROP" ]; then
        # В mpv синтаксис фильтра crop совпадает с ffmpeg: crop=w:h:x:y
        MPV_ARGS+=(--vf="@autocrop:${DETECTED_CROP}")
        # Создаем временный конфиг клавиш для mpv, чтобы кнопка 'c' включала/выключала фильтр
        TMP_INPUT=$(mktemp)
        echo 'c vf toggle @autocrop ; show-text "Предпросмотр кропа: ${vf}"' > "$TMP_INPUT"
        MPV_ARGS+=(--input-conf="$TMP_INPUT")
    fi

    mpv "${MPV_ARGS[@]}" "$file" >/dev/null 2>&1
    [ -n "${TMP_INPUT:-}" ] && rm -f "$TMP_INPUT"

    # Выбор аудиодорожки (если их больше 1)
    if [ "$total_audio" -gt 1 ]; then
        while true; do
            read -rp "Введите номер нужной дорожки [0-$((total_audio - 1))] (по умолчанию 0): " choice </dev/tty
            choice=${choice:-0}
            if [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -lt "$total_audio" ]; then
                break
            fi
            echo "Неверный ввод. Введите число от 0 до $((total_audio - 1))."
        done
    else
        choice=0
    fi

    # Подтверждение кропа (если он был найден)
    FINAL_CROP=""
    if [ -n "$DETECTED_CROP" ]; then
        read -rp "Применить обрезку ($DETECTED_CROP)? [Y/n] (Enter = Да): " crop_ans </dev/tty
        crop_ans=${crop_ans:-y}
        if [[ "$crop_ans" =~ ^[YyДд]$ ]]; then
            FINAL_CROP="$DETECTED_CROP"
            echo "  -> Кроп подтвержден: $FINAL_CROP"
        else
            echo "  -> Кроп отклонен, оставляем исходный кадр."
        fi
    fi

    Q_VIDEO+=("$file")
    Q_CROP+=("$FINAL_CROP")
    if [ "$choice" -lt "$int_count" ]; then
        Q_AUDIO_FILE+=("")
        Q_AUDIO_IDX+=("$choice")
    else
        ext_selected_idx=$(( choice - int_count ))
        Q_AUDIO_FILE+=("${EXT_AUDIO[$ext_selected_idx]}")
        Q_AUDIO_IDX+=("0")
    fi
done

# 4. Этап пакетного кодирования
total_jobs=${#Q_VIDEO[@]}
if [ "$total_jobs" -eq 0 ]; then
    echo "Нет файлов для обработки."
    exit 0
fi

echo ""
echo "=================================================================="
echo "Сбор решений завершен! Запускаем обработку файлов: $total_jobs шт."
echo "=================================================================="

for (( i=0; i<total_jobs; i++ )); do
    file="${Q_VIDEO[$i]}"
    ext_audio="${Q_AUDIO_FILE[$i]}"
    a_idx="${Q_AUDIO_IDX[$i]}"
    crop_val="${Q_CROP[$i]}"

    dir=$(dirname "$file")
    base=$(basename "$file")
    name="${base%.*}"

    tmp_out="$dir/${name}.tmp_hevc.mp4"
    final_out="$dir/${name}.mp4"

    EXTRA_IN=""
    VF_CHAIN=""
    if [[ "$VIDEO_OPTS" == hevc_vaapi* ]]; then
        EXTRA_IN="-vaapi_device /dev/dri/renderD128"
        if [ -n "$crop_val" ]; then
            VF_CHAIN="-vf ${crop_val},format=nv12,hwupload"
        else
            VF_CHAIN="-vf format=nv12,hwupload"
        fi
    else
        if [ -n "$crop_val" ]; then
            VF_CHAIN="-vf $crop_val"
        fi
    fi

    if [ -z "$ext_audio" ]; then
    if [ -z "$ext_audio" ]; then
        INPUTS=(-err_detect ignore_err $EXTRA_IN -i "$file")
        MAPS=(-map 0:V:0 -map "0:a:${a_idx}")
    else
        INPUTS=(-err_detect ignore_err $EXTRA_IN -i "$file" -i "$ext_audio")
        MAPS=(-map 0:V:0 -map "1:a:0")
    fi

    echo ""
    echo "[$((i+1))/$total_jobs] Кодирование -> $final_out ${crop_val:+[$crop_val]}"
    ffmpeg -nostdin -hide_banner -loglevel error -stats \
        "${INPUTS[@]}" \
        "${MAPS[@]}" \
        -c:v $VIDEO_OPTS $VF_CHAIN \
        -c:a ac3 -b:a 384k \
        -sn -map_metadata -1 -map_chapters -1 \
        "$tmp_out"

    if [ $? -eq 0 ] && [ -s "$tmp_out" ]; then
        rm -f "$file"
        if [ -n "$ext_audio" ]; then
            rm -f "$ext_audio"
        fi
        mv "$tmp_out" "$final_out"
        echo "[$((i+1))/$total_jobs] ГОТОВО! Исходник удален."
    else
        echo "[$((i+1))/$total_jobs] ОШИБКА при кодировании $file. Исходник сохранен."
        rm -f "$tmp_out"
    fi
done

echo ""
echo "Все задачи выполнены!"

