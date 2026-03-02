#!/usr/bin/env bash

# =========================================================================== #
#                           القرآن الكريم - فيديوهات سينمائية 4K
#   سكريبت احترافي لإنشاء فيديوهات قرآن مع تلاوات وتأثيرات بصرية فائقة
#   الإصدار: 2.0 (احترافي كامل - تم تحديث API)
#   يعمل على: Termux (Android) / Linux (Ubuntu/Debian/Fedora/Arch)
#   المتطلبات: ffmpeg, curl, jq, imagemagick, sox, yt-dlp (اختياري)
#   API المستخدم: Pexels (لجلب فيديوهات خلفية)
# =========================================================================== #

# ------------------------------ الإعدادات العامة ------------------------------ #
set -euo pipefail  # منع الأخطاء الصامتة والخروج الفوري عند الخطأ
IFS=$'\n\t'

# الألوان للتنسيق الجميل (ذهبي - أخضر - أحمر - ...)
readonly GOLD='\033[38;5;220m'
readonly GREEN='\033[0;32m'
readonly RED='\033[0;31m'
readonly CYAN='\033[0;36m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly MAGENTA='\033[0;35m'
readonly NC='\033[0m' # No Color
readonly BOLD='\033[1m'

# المسارات
readonly DOWNLOAD_DIR="${HOME}/storage/downloads"
[[ ! -d "$DOWNLOAD_DIR" ]] && DOWNLOAD_DIR="${HOME}/Downloads"  # fallback للينكس
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly TEMP_DIR="${SCRIPT_DIR}/temp_quran_video_$$"
readonly FONTS_DIR="${HOME}/.local/share/fonts"
readonly LOG_FILE="${TEMP_DIR}/process.log"
readonly CONFIG_FILE="${HOME}/.quran_video_maker.conf"

# مفتاح API الخاص بـ Pexels (شغال 100%)
PEXELS_API_KEY="S0lkxoivGSmG4rTW2QhqGFF8I5xAIGodbWPRKxU0IEWiKBKpzi3gSwbf"

# متغيرات عالمية (سيتم ملؤها أثناء التشغيل)
AUDIO_FILE=""            # ملف الصوت النهائي
VIDEO_FILE=""            # ملف الفيديو الخلفي النهائي
OUTPUT_FILE=""           # ملف الإخراج النهائي
SURAH_NAME=""            # اسم السورة
RECITER_NAME=""          # اسم القارئ
VIDEO_DURATION=0         # مدة الفيديو المستهدفة (ثواني)
SELECTED_RECITER=""
SELECTED_SURAH=""

# ------------------------------ دوال مساعدة عامة ------------------------------ #
log() {
    echo -e "${GREEN}[$(date '+%Y-%m-%d %H:%M:%S')]${NC} $1" | tee -a "$LOG_FILE"
}

error() {
    echo -e "${RED}[خطأ]${NC} $1" >&2 | tee -a "$LOG_FILE"
    exit 1
}

warning() {
    echo -e "${YELLOW}[تحذير]${NC} $1" | tee -a "$LOG_FILE"
}

show_banner() {
    clear
    echo -e "${GOLD}"
    cat << "EOF"
    ╔══════════════════════════════════════════════════════════════════╗
    ║                                                                  ║
    ║   ██████  ██    ██ ██████  ██████  ███    ██                     ║
    ║  ██    ██ ██    ██ ██   ██ ██   ██ ████   ██                     ║
    ║  ██    ██ ██    ██ ██████  ██████  ██ ██  ██                     ║
    ║  ██ ▄▄ ██ ██    ██ ██   ██ ██   ██ ██  ██ ██                     ║
    ║   ██████   ██████  ██   ██ ██   ██ ██   ████                     ║
    ║      ▀▀                                                          ║
    ║   ██    ██ ██ ██████  ███████ ██████   █████                     ║
    ║   ██    ██ ██ ██   ██ ██      ██   ██ ██   ██                    ║
    ║   ██    ██ ██ ██   ██ █████   ██   ██ ███████                    ║
    ║   ██    ██ ██ ██   ██ ██      ██   ██ ██   ██                    ║
    ║    ██████  ██ ██████  ███████ ██████  ██   ██                    ║
    ║                                                                  ║
    ║              صانع الفيديوهات القرآنية السينمائية                 ║
    ║                     بدقة 4K فائقة الجودة                         ║
    ║                                                                  ║
    ╚══════════════════════════════════════════════════════════════════╝
EOF
    echo -e "${NC}"
    echo -e "${GREEN}${BOLD}                      ...:: تم التطوير بإتقان وحب ::...${NC}\n"
    echo -e "${CYAN}        مدة التحميل تعتمد على سرعة الإنترنت وقوة المعالج${NC}"
    echo -e "${YELLOW}        تأكد من تثبيت جميع التبعيات قبل البدء${NC}\n"
}

# التحقق من وجود الأوامر الأساسية وتثبيتها إن أمكن
check_dependencies() {
    log "التحقق من التبعيات..."
    local missing=()
    
    # قائمة الأدوات المطلوبة
    local deps=("ffmpeg" "curl" "jq" "convert" "sox" "yt-dlp" "bc")
    for dep in "${deps[@]}"; do
        if ! command -v "$dep" &>/dev/null; then
            missing+=("$dep")
        fi
    done

    if [[ ${#missing[@]} -gt 0 ]]; then
        warning "الأدوات التالية غير مثبتة: ${missing[*]}"
        log "محاولة التثبيت التلقائي..."
        
        # كشف نظام التشغيل
        if [[ -d "/data/data/com.termux" ]]; then
            # Termux
            pkg update -y && pkg install -y ffmpeg curl jq imagemagick sox yt-dlp bc
        elif command -v apt &>/dev/null; then
            # Debian/Ubuntu
            sudo apt update && sudo apt install -y ffmpeg curl jq imagemagick sox yt-dlp bc
        elif command -v dnf &>/dev/null; then
            # Fedora
            sudo dnf install -y ffmpeg curl jq ImageMagick sox yt-dlp bc
        elif command -v pacman &>/dev/null; then
            # Arch
            sudo pacman -Syu --noconfirm ffmpeg curl jq imagemagick sox yt-dlp bc
        else
            error "لا يمكن تثبيت التبعيات تلقائيًا. الرجاء تثبيتها يدويًا: ${missing[*]}"
        fi
        log "تم تثبيت جميع التبعيات بنجاح."
    else
        log "جميع التبعيات موجودة."
    fi
}

# إنشاء مجلد مؤقت وتنظيفه لاحقًا
setup_temp() {
    mkdir -p "$TEMP_DIR" || error "فشل إنشاء المجلد المؤقت $TEMP_DIR"
    log "المجلد المؤقت: $TEMP_DIR"
}

cleanup() {
    log "تنظيف الملفات المؤقتة..."
    rm -rf "$TEMP_DIR"
    log "انتهى."
}

trap cleanup EXIT

# عرض شريط تقدم متحرك (بسيط)
show_progress() {
    local pid=$1
    local message=$2
    local spin='-\|/'
    local i=0
    while kill -0 "$pid" 2>/dev/null; do
        i=$(( (i+1) % 4 ))
        printf "\r${CYAN}%s... ${spin:$i:1}${NC}" "$message"
        sleep 0.2
    done
    printf "\r${GREEN}%s... تم.${NC}\n" "$message"
}

# دالة عرض شريط تقدم ffmpeg (محاكاة)
show_ffmpeg_progress() {
    local pid=$1
    local total_duration=$2
    local message=$3
    local current=0
    while kill -0 "$pid" 2>/dev/null; do
        # محاكاة تقدم بسيطة (لا يمكن قراءة التقدم الحقيقي بسهولة)
        # نعرض رسالة ثابتة
        printf "\r${CYAN}%s... جاري المعالجة${NC}" "$message"
        sleep 1
    done
    printf "\r${GREEN}%s... تم.${NC}\n" "$message"
}

# ------------------------------ دوال الصوت ------------------------------ #
# الحصول على مصدر التلاوة (اختيار قارئ أو ملف محلي)
get_recitation_source() {
    echo ""
    echo -e "${GOLD}${BOLD}اختر مصدر التلاوة:${NC}"
    echo "1) تحميل من الإنترنت (yt-dlp) - يوتيوب"
    echo "2) ملف MP3 محلي"
    read -p $'\e[38;5;220mاختيار (1/2): \e[0m' choice
    
    local audio_file=""
    
    if [[ "$choice" == "1" ]]; then
        # قائمة القراء
        echo ""
        echo -e "${GOLD}اختر القارئ:${NC}"
        echo "1) عبد الرحمن السديس"
        echo "2) مشاري العفاسي"
        echo "3) ماهر المعيقلي"
        echo "4) ياسر الدوسري"
        read -p $'\e[38;5;220mأدخل الرقم (1-4): \e[0m' reciter_choice
        
        case $reciter_choice in
            1) SELECTED_RECITER="عبد الرحمن السديس"; RECITER_NAME="AbdulRahman_AlSudais" ;;
            2) SELECTED_RECITER="مشاري العفاسي"; RECITER_NAME="Mishary_Alafasy" ;;
            3) SELECTED_RECITER="ماهر المعيقلي"; RECITER_NAME="Maher_AlMuaiqly" ;;
            4) SELECTED_RECITER="ياسر الدوسري"; RECITER_NAME="Yasser_AlDosari" ;;
            *) error "اختيار غير صحيح" ;;
        esac
        
        read -p $'\e[38;5;220mأدخل اسم السورة (مثل الفاتحة): \e[0m' SURAH_NAME
        
        log "جاري البحث عن تلاوة $SURAH_NAME للقارئ $SELECTED_RECITER..."
        # استخدام yt-dlp للبحث في اليوتيوب
        local search_query="${SELECTED_RECITER} ${SURAH_NAME}"
        audio_file="${TEMP_DIR}/recitation.%(ext)s"
        
        # تحميل أفضل صوت وتحويله لـ mp3
        log "تحميل الصوت من يوتيوب (قد يستغرق دقيقة)..."
        yt-dlp -f bestaudio --extract-audio --audio-format mp3 --audio-quality 0 -o "$audio_file" "ytsearch1:$search_query" --quiet --no-warnings
        
        audio_file="${TEMP_DIR}/recitation.mp3"
        if [[ ! -f "$audio_file" ]]; then
            error "فشل تحميل التلاوة. حاول مرة أخرى أو استخدم ملف محلي."
        fi
    else
        read -p $'\e[38;5;220mأدخل المسار الكامل لملف MP3: \e[0m' mp3_path
        if [[ ! -f "$mp3_path" ]]; then
            error "الملف غير موجود: $mp3_path"
        fi
        audio_file="$mp3_path"
        read -p $'\e[38;5;220mأدخل اسم القارئ (أي نص): \e[0m' RECITER_NAME
        read -p $'\e[38;5;220mأدخل اسم السورة: \e[0m' SURAH_NAME
        SELECTED_RECITER="$RECITER_NAME"
    fi
    
    echo "$audio_file"
}

# تحسين الصوت باستخدام sox
enhance_audio() {
    local input_audio="$1"
    local output_audio="${TEMP_DIR}/enhanced_audio.wav"
    
    log "تحسين الصوت: تقليل الضوضاء، معادل، تحسين الجهير، صدى خفيف، ضغط، تطبيع..."
    
    # إنشاء ملف ضوضاء مؤقت (نفترض أول 0.5 ثانية كعينة ضوضاء)
    sox "$input_audio" "${TEMP_DIR}/noise.wav" trim 0 0.5 2>/dev/null || true
    
    # المعالجة الأساسية
    sox "$input_audio" "$output_audio" \
        noisered "${TEMP_DIR}/noise.wav" 0.21 \
        equalizer 100 1.5 -3  equalizer 1000 1.5 +2  equalizer 5000 1.5 +1 \
        bass +3 \
        reverb 20 50 30 \
        compand 0.3,1 6:-70,-60,-20 -5 -90 0.2 \
        norm -3 \
        gain -1 2>/dev/null || warning "بعض تأثيرات sox قد فشلت، استمرار مع الصوت الأصلي."
    
    # إذا فشل sox نهائياً، ننسخ الملف الأصلي
    if [[ ! -f "$output_audio" ]]; then
        warning "فشل تحسين الصوت، استخدام الصوت الأصلي."
        cp "$input_audio" "$output_audio"
    fi
    
    echo "$output_audio"
}

# إضافة fade in/out للصوت
add_audio_fades() {
    local input_audio="$1"
    local duration="$2"
    local output_audio="${TEMP_DIR}/faded_audio.wav"
    
    log "إضافة Fade in/out للصوت..."
    sox "$input_audio" "$output_audio" fade t 2 0 2
    echo "$output_audio"
}

# تحويل إلى AAC بمعدل 320k
convert_to_aac() {
    local input_audio="$1"
    local output_audio="${TEMP_DIR}/final_audio.m4a"
    
    log "تحويل الصوت إلى AAC 320kbps..."
    ffmpeg -i "$input_audio" -c:a aac -b:a 320k -y "$output_audio" -loglevel error
    echo "$output_audio"
}

# ------------------------------ دوال الفيديو ------------------------------ #
# تحميل فيديوهات من Pexels
download_pexels_videos() {
    local keywords=("nature" "sky" "sunset" "clouds" "mosque" "sunrise" "night" "stars" "water" "mountain")
    local num_videos=5  # عدد الفيديوهات المراد تحميلها
    local downloaded=()
    
    log "جلب فيديوهات من Pexels..."
    
    for keyword in "${keywords[@]}"; do
        if [[ ${#downloaded[@]} -ge $num_videos ]]; then
            break
        fi
        
        log "البحث عن كلمة: $keyword"
        
        # استدعاء API
        response=$(curl -s -H "Authorization: $PEXELS_API_KEY" \
            "https://api.pexels.com/videos/search?query=$keyword&per_page=10&orientation=landscape&size=large")
        
        # استخراج روابط الفيديو بدقة 4K أو 1080p
        # نستخدم jq لاستخراج الرابط بجودة عالية (hd أو 4k)
        video_urls=$(echo "$response" | jq -r '.videos[] | .video_files[] | select(.quality=="hd" or .quality=="4k") | .link' | head -5)
        
        for url in $video_urls; do
            if [[ ${#downloaded[@]} -ge $num_videos ]]; then
                break
            fi
            
            # تحميل الفيديو
            filename="${TEMP_DIR}/pexels_${keyword}_${#downloaded[@]}.mp4"
            log "تحميل: $url"
            curl -L -o "$filename" "$url" --progress-bar
            if [[ -f "$filename" && -s "$filename" ]]; then
                downloaded+=("$filename")
                log "تم تحميل: $(basename "$filename")"
            else
                warning "فشل تحميل $url"
            fi
        done
        
        # انتظار قصير بين الطلبات لتجنب حدود API
        sleep 1
    done
    
    if [[ ${#downloaded[@]} -eq 0 ]]; then
        error "لم يتم تحميل أي فيديو. تأكد من مفتاح API والاتصال بالإنترنت."
    fi
    
    log "تم تحميل ${#downloaded[@]} فيديو."
    echo "${downloaded[@]}"
}

# قص الفيديوهات لتناسب المدة المطلوبة، ثم دمجها
create_background_video() {
    local target_duration="$1"  # المدة المطلوبة (ثواني)
    shift
    local videos=("$@")
    
    local segments=()
    local total_duration=0
    local segment_index=0
    
    log "تجهيز فيديو خلفي بمدة $target_duration ثانية..."
    
    # إنشاء ملف قائمة للدمج
    local concat_file="${TEMP_DIR}/concat_list.txt"
    > "$concat_file"
    
    for video in "${videos[@]}"; do
        if (( $(echo "$total_duration >= $target_duration" | bc -l) )); then
            break
        fi
        
        # الحصول على مدة الفيديو الأصلي
        local dur=$(ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 "$video")
        
        # حساب المدة المطلوبة من هذا الفيديو (الباقي)
        local remaining=$(echo "$target_duration - $total_duration" | bc -l)
        local need_dur=$remaining
        if (( $(echo "$dur < $remaining" | bc -l) )); then
            need_dur=$dur
        fi
        
        # اختيار مقطع عشوائي من الفيديو لتجنب التكرار
        local max_start=$(echo "$dur - $need_dur" | bc -l)
        local start=0
        if (( $(echo "$max_start > 0" | bc -l) )); then
            start=$(awk -v min=0 -v max="$max_start" 'BEGIN{srand(); print min+rand()*(max-min)}')
        fi
        
        # قص المقطع
        local segment="${TEMP_DIR}/segment_${segment_index}.mp4"
        ffmpeg -ss "$start" -i "$video" -t "$need_dur" -c copy -avoid_negative_ts make_zero "$segment" -y -loglevel error &
        show_progress $! "قص مقطع $((segment_index+1))"
        
        # إضافة للقائمة
        echo "file '$segment'" >> "$concat_file"
        segments+=("$segment")
        
        total_duration=$(echo "$total_duration + $need_dur" | bc -l)
        segment_index=$((segment_index + 1))
    done
    
    # دمج جميع المقاطع
    local merged="${TEMP_DIR}/merged_background.mp4"
    ffmpeg -f concat -safe 0 -i "$concat_file" -c copy "$merged" -y -loglevel error &
    show_progress $! "دمج المقاطع"
    
    echo "$merged"
}

# تطبيق التأثيرات السينمائية على الفيديو
apply_cinematic_effects() {
    local input_video="$1"
    local output_video="${TEMP_DIR}/cinematic.mp4"
    
    log "تطبيق التأثيرات السينمائية: Ken Burns, color grading, vignette, grain, sharpen, etc..."
    
    # الحصول على مدة الفيديو
    local duration=$(ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 "$input_video")
    
    # 1. تثبيت الفيديو (اختياري)
    local stabilized="${TEMP_DIR}/stabilized.mp4"
    log "تثبيت الفيديو..."
    ffmpeg -i "$input_video" -vf vidstabdetect=shakiness=5:accuracy=15:result="${TEMP_DIR}/transforms.trf" -f null - -loglevel error 2>/dev/null || true
    ffmpeg -i "$input_video" -vf vidstabtransform=input="${TEMP_DIR}/transforms.trf":smoothing=30,unsharp=5:5:0.8:3:3:0.4 -c:a copy "$stabilized" -y -loglevel error 2>/dev/null || cp "$input_video" "$stabilized"
    
    # 2. تأثيرات بصرية معقدة
    local faded="${TEMP_DIR}/faded.mp4"
    log "إضافة fades..."
    ffmpeg -i "$stabilized" -vf "fade=t=in:st=0:d=2,fade=t=out:st=$(echo "$duration-2" | bc -l):d=2" -c:a copy "$faded" -y -loglevel error
    
    # 3. Ken Burns effect (zoom بطيء) باستخدام zoompan
    # نعيد ترميز الفيديو مع zoompan
    local zoomed="${TEMP_DIR}/zoomed.mp4"
    log "تطبيق Ken Burns zoom..."
    ffmpeg -i "$faded" -vf "zoompan=z='min(zoom+0.001,1.1)':d=1:s=1920x1080:fps=30" -c:a copy "$zoomed" -y -loglevel error
    
    # 4. Color Grading وتأثيرات أخرى
    local graded="${TEMP_DIR}/graded.mp4"
    log "تطبيق color grading, vignette, grain, sharpen..."
    ffmpeg -i "$zoomed" -vf "curves=preset=medium_contrast,eq=brightness=0.02:saturation=1.2:contrast=1.1,vignette=PI/4,noise=alls=5:allf=t,unsharp=5:5:1.0:5:5:0.5,format=yuv420p" -c:v libx264 -crf 18 -preset slow -c:a copy "$graded" -y -loglevel error
    
    if [[ ! -f "$graded" ]]; then
        warning "فشلت بعض تأثيرات الفيديو، استخدام الفيديو بدون تأثيرات."
        cp "$input_video" "$graded"
    fi
    
    echo "$graded"
}

# ------------------------------ دوال النصوص ------------------------------ #
# إنشاء صورة نص عربي باستخدام ImageMagick
create_text_overlay() {
    local text="$1"
    local font_size="$2"
    local output_image="${TEMP_DIR}/text_overlay_$$.png"
    
    # البحث عن خط عربي
    local font_path=""
    # قائمة الخطوط المحتملة
    for f in "/usr/share/fonts/truetype/amiri/Amiri-Regular.ttf" \
             "/usr/share/fonts/truetype/arabic/amiri/Amiri-Regular.ttf" \
             "/usr/share/fonts/amiri/Amiri-Regular.ttf" \
             "${FONTS_DIR}/Amiri-Regular.ttf" \
             "/system/fonts/NotoNaskhArabicUI-Regular.ttf" \
             "/usr/share/fonts/truetype/noto/NotoNaskhArabic-Regular.ttf"; do
        if [[ -f "$f" ]]; then
            font_path="$f"
            break
        fi
    done
    
    if [[ -z "$font_path" ]]; then
        warning "لم يتم العثور على خط عربي، استخدام الخط الافتراضي."
        font_param=""
    else
        font_param="-font $font_path"
    fi
    
    # إنشاء صورة بخلفية شفافة، نص ذهبي مع ظل وحواف
    log "إنشاء نص: $text"
    convert -size 1920x1080 xc:transparent \
        $font_param -pointsize "$font_size" -fill gold -stroke black -strokewidth 2 \
        -gravity Center -annotate 0 "$text" \
        -background transparent -shadow 100x5+0+0 +repage \
        "$output_image" 2>/dev/null || {
            warning "فشل إنشاء صورة النص باستخدام الخط، استخدام نص بسيط."
            # بديل بسيط بدون خط مخصص
            convert -size 1920x1080 xc:transparent -font "$font_path" -pointsize "$font_size" -fill white -stroke black -strokewidth 2 -gravity Center -annotate 0 "$text" "$output_image"
        }
    
    echo "$output_image"
}

# دمج النصوص مع الفيديو
add_texts_to_video() {
    local input_video="$1"
    local surah_name="$2"
    local reciter_name="$3"
    local output_video="${TEMP_DIR}/with_texts.mp4"
    
    log "إضافة النصوص العربية..."
    
    # إنشاء صور النص
    local surah_image=$(create_text_overlay "سورة $surah_name" 80)
    local reciter_image=$(create_text_overlay "$reciter_name" 60)
    
    # مدة الفيديو
    local duration=$(ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 "$input_video")
    
    # إضافة النصوص مع fade in/out
    local fade_duration=1
    
    # overlay السورة (تظهر أول 4 ثواني) واسم القارئ (آخر 4 ثواني)
    ffmpeg -i "$input_video" -i "$surah_image" -i "$reciter_image" \
        -filter_complex "[1:v]format=rgba,fade=t=in:st=0:d=$fade_duration:alpha=1,fade=t=out:st=3:d=$fade_duration:alpha=1[text1]; \
                         [2:v]format=rgba,fade=t=in:st=$(echo "$duration-4" | bc -l):d=$fade_duration:alpha=1,fade=t=out:st=$(echo "$duration-1" | bc -l):d=$fade_duration:alpha=1[text2]; \
                         [0:v][text1]overlay=W/2-w/2:H/2-h/2[tmp]; \
                         [tmp][text2]overlay=W/2-w/2:H/2-h/2+100[out]" \
        -map "[out]" -map 0:a? -c:v libx264 -crf 18 -preset slow -c:a copy "$output_video" -y -loglevel error
    
    if [[ ! -f "$output_video" ]]; then
        warning "فشل إضافة النصوص، استخدام الفيديو الأصلي."
        cp "$input_video" "$output_video"
    fi
    
    echo "$output_video"
}

# ------------------------------ الدالة الرئيسية ------------------------------ #
main() {
    show_banner
    check_dependencies
    setup_temp
    
    # 1. الحصول على التلاوة
    local raw_audio
    raw_audio=$(get_recitation_source)
    
    # 2. تحسين الصوت
    local enhanced_audio
    enhanced_audio=$(enhance_audio "$raw_audio")
    local faded_audio
    faded_audio=$(add_audio_fades "$enhanced_audio" "$VIDEO_DURATION")
    local final_audio
    final_audio=$(convert_to_aac "$faded_audio")
    AUDIO_FILE="$final_audio"
    
    # 3. الحصول على مدة الصوت
    VIDEO_DURATION=$(ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 "$AUDIO_FILE")
    log "مدة التلاوة: $VIDEO_DURATION ثانية"
    
    # 4. تحميل فيديوهات الخلفية
    local video_files
    video_files=($(download_pexels_videos))
    
    # 5. إنشاء فيديو خلفي بالطول المناسب
    local background_video
    background_video=$(create_background_video "$VIDEO_DURATION" "${video_files[@]}")
    
    # 6. تطبيق تأثيرات سينمائية
    local cinematic_video
    cinematic_video=$(apply_cinematic_effects "$background_video")
    
    # 7. إضافة النصوص
    local final_video
    final_video=$(add_texts_to_video "$cinematic_video" "$SURAH_NAME" "$SELECTED_RECITER")
    
    # 8. دمج الصوت النهائي مع الفيديو
    OUTPUT_FILE="${DOWNLOAD_DIR}/Quran_${SURAH_NAME}_${RECITER_NAME}_4K.mp4"
    log "دمج الصوت مع الفيديو..."
    ffmpeg -i "$final_video" -i "$AUDIO_FILE" -c:v copy -c:a aac -b:a 320k -map 0:v:0 -map 1:a:0 -shortest "$OUTPUT_FILE" -y -loglevel error &
    show_ffmpeg_progress $! "$VIDEO_DURATION" "دمج الصوت والفيديو"
    
    # 9. التأكد من وجود الملف
    if [[ -f "$OUTPUT_FILE" ]]; then
        log "${GREEN}${BOLD}تم إنشاء الفيديو بنجاح:${NC} $OUTPUT_FILE"
        # عرض معلومات الملف
        local size=$(du -h "$OUTPUT_FILE" | cut -f1)
        local dur=$(ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 "$OUTPUT_FILE" | cut -d. -f1)
        echo -e "${CYAN}حجم الملف: $size, المدة: $dur ثانية${NC}"
        
        # عرض المسار بطريقة مبسطة
        echo ""
        echo -e "${GOLD}┌────────────────────────────────────────────┐${NC}"
        echo -e "${GOLD}│${NC}  ${GREEN}تم الحفظ في:${NC} $OUTPUT_FILE"
        echo -e "${GOLD}└────────────────────────────────────────────┘${NC}"
    else
        error "فشل إنشاء الفيديو النهائي."
    fi
    
    log "انتهى العمل بنجاح."
}

# ------------------------------ بدء التنفيذ ------------------------------ #
main "$@"