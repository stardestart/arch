#!/bin/bash

set -u

# Глобальные массивы очереди
declare -a Q_VIDEO=()
declare -a Q_AUDIO_FILE=()
declare -a Q_AUDIO_IDX=()
declare -a Q_CROP=()

# 1. Проверка зависимостей
check_deps() {
    if ! command -v mpv >/dev/null 2>&1; then
        echo "Ошибка: mpv не установлен. Установите его (например: sudo apt install mpv)"
        exit 1
    fi
}

# 2. Автоопределение лучшего доступного кодировщика (с реальным 1-кадровым тестом)
detect_encoder() {
    # Тест NVIDIA NVENC
    if ffmpeg -hide_banner -loglevel error -f lavfi -i color=black:s=256x256:d=0.1 -vframes 1 \
        -c:v hevc_nvenc -preset p6 -rc vbr -cq 22 -b:v 0 -pix_fmt yuv420p -profile:v main -bf 0 -f null - 2>/dev/null; then
        echo "hevc_nvenc -preset p6 -rc vbr -cq 22 -b:v 0 -pix_fmt yuv420p -profile:v main -bf 0"
        return
    fi

    # Тест VAAPI (Intel / AMD на Linux)
    if [ -e /dev/dri/renderD128 ] && ffmpeg -hide_banner -loglevel error -vaapi_device /dev/dri/renderD128 \
        -f lavfi -i color=black:s=256x256:d=0.1 -vframes 1 -vf "format=nv12,hwupload" \
        -c:v hevc_vaapi -qp 23 -f null - 2>/dev/null; then
        echo "hevc_vaapi -qp 23"
        return
    fi

    # Тест Intel QSV
    if ffmpeg -hide_banner -loglevel error -f lavfi -i color=black:s=256x256:d=0.1 -vframes 1 \
        -c:v hevc_qsv -global_quality 23 -pix_fmt yuv420p -f null - 2>/dev/null; then
        echo "hevc_qsv -global_quality 23 -pix_fmt yuv420p"
        return
    fi

    # Запасной вариант: процессор (CPU)
    echo "libx265 -crf 22 -preset medium -pix_fmt yuv420p"
}

# 3. Поиск черных полос
detect_crop() {
    local file="$1"
    local duration
    duration=$(ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 "$file" 2>/dev/null | cut -d. -f1)
    [ -z "$duration" ] || [ "$duration" -lt 10 ] && duration=60

    local best_w=0 best_h=0 best_x=0 best_y=0
    for pct in 15 30 50 70 85; do
        local seek=$(( duration * pct / 100 ))
        local sample
        sample=$(ffmpeg -ss "$seek" -i "$file" -vframes 15 -vf "cropdetect=24:2:0" -f null - 2>&1 | grep -oE "crop=[0-9]+:[0-9]+:[0-9]+:[0-9]+" | tail -n 1)
        if [[ "$sample" =~ crop=([0-9]+):([0-9]+):([0-9]+):([0-9]+) ]]; then
            local w="${BASH_REMATCH[1]}"
            local h="${BASH_REMATCH[2]}"
            local x="${BASH_REMATCH[3]}"
            local y="${BASH_REMATCH[4]}"
            if (( w * h > best_w * best_h )); then
                best_w=$w; best_h=$h; best_x=$x; best_y=$y
            fi
        fi
    done

    local orig_w orig_h
    orig_w=$(ffprobe -v error -select_streams V:0 -show_entries stream=width -of default=noprint_wrappers=1:nokey=1 "$file" 2>/dev/null)
    orig_h=$(ffprobe -v error -select_streams V:0 -show_entries stream=height -of default=noprint_wrappers=1:nokey=1 "$file" 2>/dev/null)

    if (( best_w > 0 && best_h > 0 && orig_w > 0 && orig_h > 0 )); then
        local diff_w=$(( orig_w - best_w ))
        local diff_h=$(( orig_h - best_h ))
        # Предлагаем кроп ТОЛЬКО если реальные черные полосы больше 20 пикселей
        if (( diff_w > 20 || diff_h > 20 )); then
            echo "crop=${best_w}:${best_h}:${best_x}:${best_y}"
            return
        fi
    fi
    echo ""
}

# 4. Поиск внешних аудиодорожек рядом с видео или в подпапках
find_external_audio() {
    local file="$1"
    local dir base name_no_ext vid_in_dir
    dir=$(dirname "$file")
    base=$(basename "$file")
    name_no_ext="${base%.*}"
    vid_in_dir=$(find "$dir" -maxdepth 1 -type f \( -iname "*.mkv" -o -iname "*.mp4" -o -iname "*.avi" -o -iname "*.m4v" \) | wc -l)

    if [ "$vid_in_dir" -eq 1 ]; then
        find "$dir" -type f \( -iname "*.mka" -o -iname "*.ac3" -o -iname "*.dts" -o -iname "*.aac" -o -iname "*.mp3" -o -iname "*.flac" -o -iname "*.ogg" \) -print0 | sort -z
    else
        find "$dir" -type f -iname "${name_no_ext}*" \( -iname "*.mka" -o -iname "*.ac3" -o -iname "*.dts" -o -iname "*.aac" -o -iname "*.mp3" -o -iname "*.flac" -o -iname "*.ogg" \) -print0 | sort -z
    fi
}

# 5. Предпросмотр в mpv (в фоне) + автозакрытие плеера при вводе ответа в терминале
ask_user_choices() {
    local file="$1"
    local detected_crop="$2"
    local -n _int_audio=$3
    local -n _ext_audio=$4

    local dir base int_count ext_count total_audio
    dir=$(dirname "$file")
    base=$(basename "$file")
    int_count=${#_int_audio[@]}
    ext_count=${#_ext_audio[@]}
    total_audio=$(( int_count + ext_count ))

    echo "=================================================================="
    echo "ФАЙЛ: $file"
    [ -n "$detected_crop" ] && echo "КРОП: $detected_crop (клавиша [c] в плеере включает/выключает)"
    echo "Дорожки:"
    local idx=0
    for info in "${_int_audio[@]}"; do
        echo "  [$idx] Встроенная: $info"
        ((idx++))
    done
    for ext_f in "${_ext_audio[@]}"; do
        echo "  [$idx] Внешняя:    ${ext_f#"$dir/"}"
        ((idx++))
    done

    local mpv_args=(
        --no-terminal
        --no-config
        --keep-open=no
        --ao=pulse,alsa,auto
        --vo=gpu,x11,auto
        --no-sub
        --title="$base"
        --osd-msg1="Дорожка: \${current-tracks/audio/id} (\${current-tracks/audio/title})"
    )
    for ext_f in "${_ext_audio[@]}"; do
        mpv_args+=(--audio-file="$ext_f")
    done

    local tmp_input=""
    if [ -n "$detected_crop" ]; then
        mpv_args+=(--vf="@autocrop:${detected_crop}")
        tmp_input=$(mktemp)
        echo 'c vf toggle @autocrop ; show-text "Кроп: ${vf}"' > "$tmp_input"
        mpv_args+=(--input-conf="$tmp_input")
    fi

    # Запускаем mpv в фоне, чтобы терминал сразу был готов к вводу
    mpv "${mpv_args[@]}" "$file" </dev/null >/dev/null 2>&1 &
    local mpv_pid=$!

    # Страховка: если нажать Ctrl+C, плеер тоже закроется
    trap 'kill "$mpv_pid" 2>/dev/null; [ -n "$tmp_input" ] && rm -f "$tmp_input"' INT TERM

    # Выбор аудиодорожки (ввод цифры сразу закроет mpv)
    local choice=0
    if [ "$total_audio" -gt 1 ]; then
        while true; do
            read -rp "Дорожка [0-$((total_audio - 1))] (Enter = 0, s = пропустить): " choice </dev/tty
            case "$choice" in
                "")
                    choice=0
                    break
                    ;;
                [Ss])
                    kill "$mpv_pid" 2>/dev/null
                    wait "$mpv_pid" 2>/dev/null
                    [ -n "$tmp_input" ] && rm -f "$tmp_input"
                    trap - INT TERM
                    echo "  -> Файл пропущен."
                    return
                    ;;
                *[!0-9]*)
                    echo "Неверный ввод. Введите число от 0 до $((total_audio - 1)) или 's'."
                    ;;
                *)
                    if [ "$choice" -lt "$total_audio" ]; then
                        break
                    else
                        echo "Число вне диапазона [0-$((total_audio - 1))]."
                    fi
                    ;;
            esac
        done
    else
        # Если дорожка 1, но открыт плеер для проверки кропа — сразу спрашиваем про кроп
        choice=0
    fi

    # Подтверждение кропа цифрами: 1 = Да, 0 = Нет (если кроп не нужен — mpv закроется сразу после выбора дорожки)
    local final_crop=""
    if [ -n "$detected_crop" ]; then
        while true; do
            read -rp "Применить обрезку ($detected_crop)? [1 = Да (Enter), 0 = Нет]: " crop_ans </dev/tty
            case "$crop_ans" in
                ""|1)
                    final_crop="$detected_crop"
                    echo "  -> Кроп подтвержден: $final_crop"
                    break
                    ;;
                0)
                    echo "  -> Кроп отклонен."
                    break
                    ;;
                *)
                    echo "Введите 1 (да) или 0 (нет)."
                    ;;
            esac
        done
    fi

    # Закрываем mpv, как только все ответы в терминале получены
    kill "$mpv_pid" 2>/dev/null
    wait "$mpv_pid" 2>/dev/null
    [ -n "$tmp_input" ] && rm -f "$tmp_input"
    trap - INT TERM

    # Добавление в глобальную очередь
    Q_VIDEO+=("$file")
    Q_CROP+=("$final_crop")
    if [ "$choice" -lt "$int_count" ]; then
        Q_AUDIO_FILE+=("")
        Q_AUDIO_IDX+=("$choice")
    else
        local ext_selected_idx=$(( choice - int_count ))
        Q_AUDIO_FILE+=("${_ext_audio[$ext_selected_idx]}")
        Q_AUDIO_IDX+=("0")
    fi
}

# 6. Сканирование папки и сбор очереди заданий
collect_queue() {
    local -a video_files=()
    mapfile -d $'\0' video_files < <(find . -type f \( \
        -iname "*.mkv" -o -iname "*.mp4" -o -iname "*.m4v" -o \
        -iname "*.avi" -o -iname "*.mov" -o -iname "*.ts" -o -iname "*.wmv" \
    \) -print0 | sort -z)

    if [ ${#video_files[@]} -eq 0 ]; then
        echo "Видеофайлы не найдены."
        exit 0
    fi

    for file in "${video_files[@]}"; do
        local base ext ext_lower v_codec v_count s_count
        base=$(basename "$file")
        ext="${base##*.}"
        ext_lower=$(echo "$ext" | tr '[:upper:]' '[:lower:]')

        v_codec=$(ffprobe -v error -select_streams v:0 -show_entries stream=codec_name -of default=noprint_wrappers=1:nokey=1 "$file" 2>/dev/null)
        v_count=$(ffprobe -v error -select_streams v -show_entries stream=index -of csv=p=0 "$file" 2>/dev/null | wc -l)
        s_count=$(ffprobe -v error -select_streams s -show_entries stream=index -of csv=p=0 "$file" 2>/dev/null | wc -l)

        local -a int_audio=()
        mapfile -t int_audio < <(ffprobe -v error -select_streams a -show_entries stream=index,codec_name:stream_tags=language,title -of csv=p=0 "$file" 2>/dev/null)
        
        local -a ext_audio=()
        mapfile -d $'\0' ext_audio < <(find_external_audio "$file")

        local total_audio=$(( ${#int_audio[@]} + ${#ext_audio[@]} ))
        if [ "$total_audio" -eq 0 ]; then
            echo "[ВНИМАНИЕ] Нет аудиодорожек, пропускаем: $file"
            continue
        fi

        echo "Анализ геометрии кадра: $base..."
        local detected_crop
        detected_crop=$(detect_crop "$file")

        if [[ "$ext_lower" == "mp4" && "$v_codec" == "hevc" && "$v_count" -eq 1 && "$total_audio" -eq 1 && "$s_count" -eq 0 && -z "$detected_crop" ]]; then
            echo "[ПРОПУСК] Уже готовый чистый HEVC MP4 без рамок: $file"
            continue
        fi

        if [ "$total_audio" -eq 1 ] && [ -z "$detected_crop" ]; then
            Q_VIDEO+=("$file")
            Q_CROP+=("")
            Q_AUDIO_IDX+=("0")
            if [ ${#int_audio[@]} -eq 1 ]; then
                Q_AUDIO_FILE+=("")
            else
                Q_AUDIO_FILE+=("${ext_audio[0]}")
            fi
            echo "[АВТО] $file -> 1 дорожка, без кропа"
            continue
        fi

        ask_user_choices "$file" "$detected_crop" int_audio ext_audio
    done
}

# 7. Пакетное кодирование собранной очереди
process_queue() {
    local video_opts="$1"
    local total_jobs=${#Q_VIDEO[@]}

    if [ "$total_jobs" -eq 0 ]; then
        echo "Нет файлов для обработки."
        return
    fi

    echo ""
    echo "=================================================================="
    echo "Сбор решений завершен! Запускаем обработку файлов: $total_jobs шт."
    echo "=================================================================="

    for (( i=0; i<total_jobs; i++ )); do
        local file="${Q_VIDEO[$i]}"
        local ext_audio="${Q_AUDIO_FILE[$i]}"
        local a_idx="${Q_AUDIO_IDX[$i]}"
        local crop_val="${Q_CROP[$i]}"

        local dir base name tmp_out final_out
        dir=$(dirname "$file")
        base=$(basename "$file")
        name="${base%.*}"
        tmp_out="$dir/${name}.tmp_hevc.mp4"
        final_out="$dir/${name}.mp4"
        local extra_in="" vf_chain=""
        if [[ "$video_opts" == hevc_vaapi* ]]; then
            extra_in="-vaapi_device /dev/dri/renderD128"
            vf_chain=${crop_val:+"-vf ${crop_val},format=nv12,hwupload"}
            vf_chain=${vf_chain:-"-vf format=nv12,hwupload"}
        elif [ -n "$crop_val" ]; then
            vf_chain="-vf $crop_val"
        fi

        local -a inputs maps
        if [ -z "$ext_audio" ]; then
            inputs=(-err_detect ignore_err $extra_in -i "$file")
            maps=(-map 0:V:0 -map "0:a:${a_idx}")
        else
            inputs=(-err_detect ignore_err $extra_in -i "$file" -i "$ext_audio")
            maps=(-map 0:V:0 -map "1:a:0")
        fi

        echo ""
        echo "[$((i+1))/$total_jobs] Кодирование -> $final_out ${crop_val:+[$crop_val]}"
        ffmpeg -nostdin -hide_banner -loglevel error -stats \
            "${inputs[@]}" \
            "${maps[@]}" \
            -c:v $video_opts $vf_chain \
            -c:a ac3 -b:a 384k \
            -sn -map_metadata -1 -map_chapters -1 \
            "$tmp_out"

        if [ $? -eq 0 ] && [ -s "$tmp_out" ]; then
            rm -f "$file"
            [ -n "$ext_audio" ] && rm -f "$ext_audio"
            mv "$tmp_out" "$final_out"
            echo "[$((i+1))/$total_jobs] ГОТОВО! Исходник удален."
        else
            echo "[$((i+1))/$total_jobs] ОШИБКА при кодировании $file. Исходник сохранен."
            rm -f "$tmp_out"
        fi
    done

    echo ""
    echo "Все задачи выполнены!"
}

# Точка входа
main() {
    check_deps
    local video_opts
    video_opts=$(detect_encoder)
    echo "=== Выбран кодировщик: $video_opts ==="
    collect_queue
    process_queue "$video_opts"
}

main "$@"



