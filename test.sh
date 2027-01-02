#!/bin/bash
#
#Установим язык и шрифт консоли.
loadkeys ru
setfont ter-v18n
#
#Сброс переменных и размонтирование разделов, на случай повторного запуска скрипта.
echo -e "\033[36mСброс переменных и размонтирование разделов, на случай повторного запуска скрипта.\033[0m"
#Размонтирование swap раздела.
swapoff -a
#Размонтирование дисков.
umount -R /mnt
#Удаление ключей pacman.
pacman -Scc --noconfirm
gpg-connect-agent reloadagent /bye
rm /var/lib/pacman/db.lck
rm -R /root/.gnupg/
rm -R /etc/pacman.d/gnupg/
#Переменная назначит образ микрокода ЦП для UEFI загрузчика.
microcode=""
#Переменная сохранит имя сетевого устройства для дальнейшей установки/настройки/расчета.
netdev="$(ip -br link show | grep -vEi "unknown|down" | awk '{print $1}' | xargs)"
#Массив хранит имена обнаруженных дисков.
massdisks=()
#Переменная сохранит имя диска на который будет установлена ОС для дальнейшей установки/настройки/расчета.
sysdisk=""
#Массив хранит имена обнаруженных дисков с разделителями для передачи в grep фильтрацию.
grepmassdisks=()
#Массив хранит имена обнаруженных разделов дисков.
massparts=()
#Массив хранит метки обнаруженных разделов дисков, если такие имеются.
masslabel=()
#Переменные сохранят нумерацию системных разделов для дальнейшей установки/настройки/расчета (это необходимо в связи с тем что принцип нумерации nvme дисков отличается от остальных дисков).
p1=""
p2=""
p3=""
p4=""
p5=""
p6=""
#Переменная сохранит имя ПК для дальнейшей установки/настройки/расчета.
hostname=""
#Переменная сохранит имя пользователя для дальнейшей установки/настройки/расчета.
username=""
#Переменная сохранит пароль пользователя для дальнейшей установки/настройки/расчета.
passuser=""
#Переменная сохранит root пароль для дальнейшей установки/настройки/расчета.
passroot=""
#Переменная сохранит размер шрифта ОС для дальнейшей установки/настройки/расчета.
font=0
#Переменная сохранит размер окна терминала для дальнейшей установки/настройки/расчета.
xterm=""
#Переменная сохранит ширину экрана.
w=0
#Переменная сохранит диагональ экрана.
d=0
#Переменная сохранит соотношение ширины и диагонали экрана.
px=0
#Переменная сохранит количество ОЗУ для дальнейшей установки/настройки/расчета.
ram=0
#Переменная сохранит размер swap раздела для дальнейшей установки/настройки/расчета.
swap=0
#Массив сохранит количество ядер ЦП для дальнейшей установки/настройки/расчета.
coremass=()
#Массив формирует данные для передачи их в конфиг приложения отслеживающему температуру ядер ЦП.
coremassconf=()
#Переменная сохранит наличие видеокарты nvidia для дальнейшей установки/настройки/расчета.
nvidiac=""
#Обратный отсчет.
tic=3
#Массив хранит наличие ssd, если такие имеются.
massd=()
#Переменная сохранит размер шрифта firefox.
fox=""
#Переменная сохранит шифр авторизации grub.
grubsha=""
#Переменная сохранит размер root-раздела.
rootsize=""
#Переменная сохранит размер var-раздела.
varsize=""
#Переменная сохранит кулеры.
fanconky=""
#Массив, хранит шрифты.
massfont=(30144_PostIndex.ttf https://ttfonts.net/ru/download/31252.htm $(curl https://fonts.google.com/download/list?family=Stalinist+One \
                 https://fonts.google.com/download/list?family=Noto%20Emoji \
                 https://fonts.google.com/download/list?family=Noto%20Sans%20Symbols \
                 https://fonts.google.com/download/list?family=Noto%20Sans%20Symbols%202 \
                 https://fonts.google.com/download/list?family=Noto%20Sans%20Duployan \
                 https://fonts.google.com/download/list?family=Noto%20Music \
                 https://fonts.google.com/download/list?family=Noto%20Sans%20Math \
                 https://fonts.google.com/download/list?family=Noto%20Sans \
                 https://fonts.google.com/download/list?family=Noto%20Sans%20Arabic \
                 https://fonts.google.com/download/list?family=Noto%20Serif \
                 https://fonts.google.com/download/list?family=Noto%20Serif%20TC \
                 https://fonts.google.com/download/list?family=Noto%20Serif%20Armenian \
                 https://fonts.google.com/download/list?family=Noto%20Serif%20Gurmukhi \
                 https://fonts.google.com/download/list?family=Noto%20Serif%20Gujarati \
                 https://fonts.google.com/download/list?family=Noto%20Serif%20Tamil \
                 https://fonts.google.com/download/list?family=Noto%20Serif%20Hebrew \
                 https://fonts.google.com/download/list?family=Noto%20Serif%20JP \
                 https://fonts.google.com/download/list?family=Noto%20Serif%20KR \
                 https://fonts.google.com/download/list?family=Noto%20Serif%20Khmer \
                 https://fonts.google.com/download/list?family=Noto%20Serif%20Georgian \
                 https://fonts.google.com/download/list?family=Noto%20Serif%20Kannada \
                 https://fonts.google.com/download/list?family=Noto%20Serif%20Thai \
                 https://fonts.google.com/download/list?family=Noto%20Serif%20Devanagari \
                 https://fonts.google.com/download/list?family=Noto%20Serif%20Bengali \
                 https://fonts.google.com/download/list?family=Noto%20Serif%20SC \
                 | grep --color=never '.ttf"' | awk '{print $2}' | sed 's/[,"]//g' | sed 's/static\///'))
massallprog=( wayland \
xorg-xwayland \
libinput \
libinput-tools \
foot \
foot-terminfo \
swayidle \
cmatrix \
sway \
waybar \
wofi \
xfce4-appfinder \
jq \
wmenu \
gtklock \
ly \
terminus-font \
lynis \
firefox \
firefox-i18n-ru \
firefox-spell-ru \
firefox-ublock-origin \
firefox-dark-reader \
links \
rkhunter \
thunderbird \
thunderbird-i18n-ru \
xdg-desktop-portal-gtk \
xdg-desktop-portal-kde \
xdg-desktop-portal-wlr \
xdg-desktop-portal \
lynx \
grim \
slurp \
swappy \
wl-clipboard \
qt5-wayland \
qt6-wayland \
network-manager-applet \
networkmanager-strongswan \
krdc \
blueman \
bluez \
bluez-utils \
bluez-qt \
git \
mc \
htop \
nano \
nano-syntax-highlighting \
dhcpcd \
imagemagick \
acpid \
power-profiles-daemon \
ydotool \
clinfo \
avahi \
reflector \
go \
libnotify \
openssh \
dbus-broker \
kmsvnc \
polkit \
gnome-keyring \
lxqt-policykit \
gcr \
gparted \
gpart \
exfatprogs \
archlinux-xdg-menu \
iio-sensor-proxy \
7zip \
dosfstools \
unzip \
smartmontools \
ifuse \
usbmuxd \
libplist \
libimobiledevice \
curlftpfs \
samba \
smbclient \
wsdd \
ffmpegthumbnailer \
nemo \
cinnamon-translations \
file-roller \
nemo-fileroller \
gvfs \
gvfs-mtp \
gvfs-afc \
gvfs-smb \
gvfs-dnssd \
gigolo \
kclock \
calindori \
papirus-icon-theme \
wlsunset \
grc \
swaync \
archlinux-wallpaper \
cosmic-wallpapers \
elementary-wallpapers \
awww \
conky \
freetype2 \
ttf-fantasque-sans-mono \
gnome-font-viewer \
fastfetch \
alsa-utils \
alsa-plugins \
lib32-alsa-plugins \
alsa-firmware \
alsa-card-profiles \
pipewire \
pipewire-alsa \
pipewire-pulse \
pipewire-jack \
wireplumber \
sof-firmware \
pavucontrol-qt \
sound-theme-freedesktop \
aspell \
nuspell \
xed \
kamoso \
aspell-en \
aspell-ru \
wvkbd \
ethtool \
kolourpaint \
catimg \
vlc \
vlc-plugin-ffmpeg \
libreoffice-still-ru \
glow \
hunspell \
hunspell-en_us \
hyphen \
hyphen-en \
libmythes \
mythes-en \
gimagereader-gtk \
tesseract-data-rus \
tesseract-data-eng \
kalgebra \
bc \
copyq \
kamera \
geeqie \
xreader \
audacious \
sane \
skanlite \
nss-mdns \
cups-pk-helper \
cups \
cups-pdf \
system-config-printer \
steam \
wine \
winetricks \
wine-mono \
wine-gecko \
gamemode \
lib32-gamemode \
mpg123 \
openal \
ocl-icd \
lib32-ocl-icd \
gstreamer \
vkd3d \
lib32-vkd3d \
vulkan-icd-loader \
lib32-vulkan-icd-loader \
lib32-vulkan-validation-layers \
vulkan-utility-libraries \
vulkan-tools \
vulkan-extra-tools \
vulkan-extra-layers \
mesa \
lib32-mesa \
usbguard \
libpwquality \
xdg-user-dirs \
geoclue \
rng-tools \
cpu-x \
hunspell-ru-aot \
hyphen-ru \
ananicy-cpp \
kde-cdemu-manager \
usbguard-qt \
kmscon \
breeze \
breeze-gtk \
breeze-icons \
plasma-integration \
gsettings-desktop-schemas \
discord \
meld \
kcolorchooser \
kontrast \
telegram-desktop \
#cups-xerox-b2xx \
)
massprog=()
massallaurprog=()
massaurprog=()
#
#Определяем процессор.
echo -e "\033[36mОпределяем процессор.\033[0m"
if [ -n "$(lscpu | grep -i amd)" ]; then microcode="\ninitrd /amd-ucode.img"
elif [ -n "$(lscpu | grep -i intel)" ]; then microcode="\ninitrd /intel-ucode.img"
fi
echo -e "\033[36mПроцессор:"$(lscpu | grep -i "model name")"\033[0m"
#
#Определяем часовой пояс.
echo -e "\033[36mОпределяем часовой пояс.\033[0m"
timedatectl set-timezone "$(curl -f https://ipapi.co/timezone)"
echo -e "\033[36mЧасовой пояс:"$(curl -f https://ipapi.co/timezone)"\033[0m"
#
#Определяем физический диск на который будет установлена ОС.
echo -e "\033[36mОпределяем физический диск на который будет установлена ОС.\033[32m"
massdisks=($(lsblk -fno +tran,type | grep -ivE "├─|└─|rom|usb|/|SWAP|part" | awk '{print $1}'))
if [ "${#massdisks[*]}" = 1 ]; then sysdisk="${massdisks[0]}"
elif [ "${#massdisks[*]}" = 0 ];
    then
        echo -e "\033[41m\033[30mДоступных дисков не обнаружено!\033[0m"
        exit 0
    else
        PS3="$(echo -e "\033[47m\033[30mПункт №:\033[0m\n\033[32m>")"
        menu_from_array () {
            select item; do
                if [ 1 -le "$REPLY" ] && [ "$REPLY" -le $# ]; then
                    echo -e "\033[36mДиск на который будет установлена ОС:\n\033[32m$item\033[0m"
                    sysdisk="${massdisks[$(($REPLY - 1))]}"
                    break;
                else
                    echo -e "\033[41m\033[30mЧто значит - "$REPLY"? До $# посчитать не можешь и Arch Linux ставишь?\033[0m\033[32m"
                fi
        done }
        for (( j=0, i=1; i<="${#massdisks[*]}"; i++, j++ ))
            do
                grepmassdisks+=("$(lsscsi -st | grep -i "${massdisks[$j]}")")
            done
        menu_from_array "${grepmassdisks[@]}"
        massdisks=( ${massdisks[@]/$sysdisk} )
        for (( j=0, i=1; i<="${#massdisks[*]}"; i++, j++ ))
            do
                if [ -z "$(fdisk -l /dev/"${massdisks[$j]}" | awk '/^\/dev\//' | awk '{print $1}' | cut -b6-15)" ];
                    then
                        massparts+=("${massdisks[$j]}")
                    else
                        massparts+=($(fdisk -l /dev/"${massdisks[$j]}" | awk '/^\/dev\//' | awk '{print $1}' | cut -b6-15))
                fi
            done
fi
echo -e "\033[36mФизический диск на который будет установлена ОС:"$sysdisk"\033[0m"
#
#Определяем есть ли nvme контролер системного диска.
echo -e "\033[36mОпределяем, есть ли nvme контролер системного диска.\033[0m"
if [ -z "$(echo "$sysdisk" | grep -i "nvme")" ];
    then
        p1="1"
        p2="2"
        p3="3"
        p4="4"
        p5="5"
        p6="6"
    else
        p1="p1"
        p2="p2"
        p3="p3"
        p4="p4"
        p5="p5"
        p6="p6"
fi
#
#Создание пользователя.
echo -e "\033[36mСоздание пользователя.\033[0m"
echo -e "\033[47m\033[30mВведите имя компьютера:\033[0m\033[32m";read -p ">" hostname
echo -e "\033[47m\033[30mВведите имя пользователя:\033[0m\033[32m";read -p ">" username
echo -e "\033[47m\033[30mВведите пароль для "$username":\033[0m\033[32m";read -p ">" passuser
echo -e "\033[47m\033[30mВведите пароль для root:\033[0m\033[32m";read -p ">" passroot
echo -e "\033[36mРасчет размера шрифта и окон.\033[0m"
echo -e "\033[47m\033[30mВыберите диапазон разрешения монитора:\033[0m\033[32m"
PS3="$(echo -e ">")"
select menuscreen in "~480p." "~720p-1080p." "~4K."
do
    case "$menuscreen" in
        "~480p.")
            w=100
            xterm="500 350"
            fox=0.0
            break
            ;;
        "~720p-1080p.")
            w=200
            xterm="1000 500"
            fox=1.0
            break
            ;;
        "~4K.")
            w=400
            xterm="2000 1000"
            fox=1.5
            break
            ;;
        *) echo -e "\033[41m\033[30mЧто значит - "$REPLY"? До трёх посчитать не можешь и Arch Linux ставишь?\033[0m\033[32m";;
    esac
done
echo -e "\033[47m\033[30mДиагональ экрана в дюймах, только натуральное число:\033[0m\033[32m";read -p ">" d
while true
    do
        if [[ "$d" =~ ^[0-9]+$ ]];
            then
                break
            else
                echo -e "\033[41m\033[30mЧто значит - "$d"? Только НАТУРАЛЬНОЕ число\033[0m\033[32m"
                read d
        fi
    done
px=$(echo "3^($w/$d)" | bc)
while true
    do
        if [[ $(echo "$px>0" | bc) == 0 ]];
            then
                break
            else
                px=$(echo "$px/3" | bc)
                (( font++ ))
            fi
    done
#
#Вычисление swap.
echo -e "\033[36mВычисление swap.\033[0m"
ram="$(free -g | grep -i mem | awk '{print $2}')"
if [ "$ram" -ge 120 ]; then swap="11G"
elif [ "$ram" -ge 60 ]; then swap="8G"
elif [ "$ram" -ge 30 ]; then swap="6G"
elif [ "$ram" -ge 20 ]; then swap="5G"
elif [ "$ram" -ge 10 ]; then swap="4G"
elif [ "$ram" -ge 8 ]; then swap="3G"
elif [ "$ram" -ge 4 ]; then swap="2G"
elif [ "$ram" -lt 4 ]; then swap="1G"
fi
echo -e "\033[36mРазмер SWAP раздела: $swap\033[0m"
#
#Вычисление var и root разделов.
echo -e "\033[36mВычисление var и root разделов.\033[0m"
rootsize="$(fdisk -l /dev/"$sysdisk" | head -n1 | awk '{print $3}')"
rootsize=$(echo "$rootsize/5*2" | bc)
varsize=$(echo "$rootsize/2" | bc)
if [ $rootsize -lt 20 ]; then rootsize=20; fi
varsize="$varsize"G
echo -e "\033[36mРазмер var-раздела: $varsize\033[0m"
rootsize="$rootsize"G
echo -e "\033[36mРазмер root-раздела: $rootsize\033[0m"
#
#Разметка системного диска.
echo -e "\033[36mРазметка системного диска.\033[0m"
if [ -z "$(efibootmgr | grep Boot)" ];
    then
        echo -e "\033[36mLegacy boot.\033[0m"
fdisk /dev/"$sysdisk"<<EOF
g
n
1
2048
+1G
n
2

+1M
t
2
4
n
3

+$swap
n
4

+$rootsize
n
5

+$varsize
n
6


w
EOF
mkfs.ext2 /dev/"$sysdisk""$p1" -L boot<<EOF
y
EOF
mkswap /dev/"$sysdisk""$p3" -L swap
mkfs.ext4 /dev/"$sysdisk""$p4" -L root<<EOF
y
EOF
mkfs.ext4 /dev/"$sysdisk""$p5" -L var<<EOF
y
EOF
mkfs.ext4 /dev/"$sysdisk""$p6" -L home<<EOF
y
EOF
mount /dev/"$sysdisk""$p4" /mnt
mount -o nodev,noexec,nosuid --mkdir /dev/"$sysdisk""$p1" /mnt/boot
mount -o nodev,nosuid --mkdir /dev/"$sysdisk""$p5" /mnt/var
mount -o nodev,nosuid --mkdir /dev/"$sysdisk""$p6" /mnt/home
swapon /dev/"$sysdisk""$p3"
    else
        echo -e "\033[36mУдаление EFI записей сирот.\033[0m"
        massefi=($(efibootmgr | grep -v "\.EFI" | awk '{print $1}' | grep "*" | cut -c 5-8 | xargs))
for (( j=0, i=1; i<="${#massefi[*]}"; i++, j++ ))
            do
                efibootmgr -b "${massefi[$j]}" -B
            done
        echo -e "\033[36mUEFI boot.\033[0m"
fdisk /dev/"$sysdisk"<<EOF
g
n
1
2048
+1G
t
1
n
2

+$swap
n
3

+$rootsize
n
4

+$varsize
n
5


w
EOF
mkfs.fat -F32 /dev/"$sysdisk""$p1" -n boot<<EOF
y
EOF
mkswap /dev/"$sysdisk""$p2" -L swap
mkfs.ext4 /dev/"$sysdisk""$p3" -L root<<EOF
y
EOF
mkfs.ext4 /dev/"$sysdisk""$p4" -L var<<EOF
y
EOF
mkfs.ext4 /dev/"$sysdisk""$p5" -L home<<EOF
y
EOF
mount /dev/"$sysdisk""$p3" /mnt
mount -o nodev,noexec,nosuid --mkdir /dev/"$sysdisk""$p1" /mnt/boot
mount -o nodev,nosuid --mkdir /dev/"$sysdisk""$p4" /mnt/var
mount -o nodev,nosuid --mkdir /dev/"$sysdisk""$p5" /mnt/home
swapon /dev/"$sysdisk""$p2"
fi
#
#Установка и настройка программы для фильтрования зеркал и обновление ключей.
echo -e "\033[36mУстановка и настройка программы для фильтрования зеркал и обновление ключей.\033[0m"
sed -i '/= Required DatabaseOptional/c\SigLevel = Required DatabaseOptional TrustAll' /etc/pacman.conf
sed -i "s/#Color/Color/" /etc/pacman.conf
pacman-key --init
pacman-key --populate archlinux
pacman -Sy reflector --noconfirm
pacman -Sy glibc --noconfirm
pacman -Sy lib32-glibc --noconfirm
pacman -Sy sad --noconfirm
pacman -Sy coreutils --noconfirm
pacman -Sy usbguard --noconfirm
echo -e "Старый список зеркал."
cat /etc/pacman.d/mirrorlist
reflector --latest 20 --protocol https --sort rate --download-timeout 2 --save /etc/pacman.d/mirrorlist
echo -e "Новый список зеркал."
cat /etc/pacman.d/mirrorlist
#
#Установка ОС.
echo -e "\033[36mУстановка ОС.\033[0m"
pacstrap -K /mnt base base-devel linux-zen linux-zen-headers linux-firmware
#
#Добавление модулей.
echo -e "\033[36mДобавление модулей.\033[0m"
sed -i 's/HOOKS=(base udev/HOOKS=(base udev resume/' /mnt/etc/mkinitcpio.conf
echo 'btusb' > /mnt/etc/modules-load.d/modules.conf
#
#Установка часового пояса.
echo -e "\033[36mУстановка часового пояса.\033[0m"
arch-chroot /mnt ln -sf /usr/share/zoneinfo/"$(curl https://ipapi.co/timezone)" /etc/localtime
arch-chroot /mnt hwclock --systohc
#
#Настройка локали.
echo -e "\033[36mНастройка локали.\033[0m"
sed -i 's/#en_US.UTF-8/en_US.UTF-8/' /mnt/etc/locale.gen
sed -i 's/#ru_RU.UTF-8/ru_RU.UTF-8/' /mnt/etc/locale.gen
echo -e "LANG=\"ru_RU.UTF-8\"" > /mnt/etc/locale.conf
echo -e "KEYMAP=ru\nFONT=ter-v18n\nUSECOLOR=yes" > /mnt/etc/vconsole.conf
arch-chroot /mnt locale-gen
#
#Имя ПК.
echo "$hostname" > /mnt/etc/hostname
echo -e "127.0.0.1 localhost\n::1 localhost\n127.0.1.1 "$hostname".localdomain "$hostname"" > /mnt/etc/hosts
#
#ROOT пароль.
arch-chroot /mnt passwd<<EOF
$passroot
$passroot
EOF
#
#Создание пользователя.
echo -e "\033[36mСоздание пользователя.\033[0m"
arch-chroot /mnt useradd -m -g users -G wheel -s /bin/bash "$username"
#
#Установим дополнительное количество итераций для хеширование паролей.
sed -i 's/nullok/nullok rounds=500000/' /mnt/etc/pam.d/passwd
echo "SHA_CRYPT_MIN_ROUNDS 500000" >> /mnt/etc/login.defs
sed -i "s/UMASK$PARTITION_COLUMN.*/UMASK   027/" /mnt/etc/login.defs
#
#Пароль пользователя.
arch-chroot /mnt passwd "$username"<<EOF
$passuser
$passuser
EOF
#
#Убираем sudo пароль для пользователя.
echo ""$username" ALL=(ALL:ALL) NOPASSWD: ALL" >> /mnt/etc/sudoers
#
#Установка загрузчика.
echo -e "\033[36mУстановка загрузчика.\033[0m"
if [ -z "$(efibootmgr | grep Boot)" ];
    then
        arch-chroot /mnt pacman -Sy grub --noconfirm
        arch-chroot /mnt grub-install /dev/"$sysdisk"
        sed -i 's/GRUB_TIMEOUT=5/GRUB_TIMEOUT=2/' /mnt/etc/default/grub
        sed -i 's/#GRUB_DISABLE_RECOVERY=true/GRUB_DISABLE_RECOVERY=true/' /mnt/etc/default/grub
        sed -i 's/GRUB_DISABLE_LINUX_UUID=true/#GRUB_DISABLE_LINUX_UUID=true/' /mnt/etc/default/grub
        sed -i 's/GRUB_CMDLINE_LINUX="/GRUB_CMDLINE_LINUX="resume=\/dev\/'"$sysdisk"''"$p3"' /' /mnt/etc/default/grub
        grubsha=$(grub-mkpasswd-pbkdf2 << EOF
$passuser
$passuser
EOF
)
        grubsha="$(echo $grubsha | awk '{print $NF}')"
        sed -i 's/CLASS="--class gnu-linux --class gnu --class os"/CLASS="--class gnu-linux --class gnu --class os --unrestricted"/' /mnt/etc/grub.d/10_linux
        echo 'cat << EOF
set superusers='"$username"'
password_pbkdf2 '"$username"' '"$grubsha"'
EOF' >> /mnt/etc/grub.d/00_header
        arch-chroot /mnt grub-mkconfig -o /boot/grub/grub.cfg
    else
        arch-chroot /mnt pacman -Sy efibootmgr --noconfirm
        arch-chroot /mnt bootctl install
        echo -e "default arch\ntimeout 2\neditor yes\nconsole-mode max" > /mnt/boot/loader/loader.conf
        echo -e "title Arch Linux\nlinux /vmlinuz-linux-zen"$microcode"\ninitrd /initramfs-linux-zen.img\noptions root=/dev/"$sysdisk""$p3" rw resume=/dev/"$sysdisk""$p2"" > /mnt/boot/loader/entries/arch.conf
fi
#
#Установка микроинструкции для процессора.
echo -e "\033[36mУстановка микроинструкций для процессора.\033[0m"
if [ "$microcode" = "\ninitrd /amd-ucode.img" ]; then arch-chroot /mnt pacman -Sy amd-ucode --noconfirm
elif [ "$microcode" = "\ninitrd /intel-ucode.img" ]; then arch-chroot /mnt pacman -Sy intel-ucode iucode-tool --noconfirm
fi
#
#Настройка установщика pacman.
echo -e "\033[36mНастройка установщика pacman.\033[0m"
sed -i "s/#Color/Color/" /mnt/etc/pacman.conf
echo -e "[multilib]\nInclude = /etc/pacman.d/mirrorlist\n[kde-unstable]\nInclude = /etc/pacman.d/mirrorlist" >> /mnt/etc/pacman.conf
#
#Настройка sysctl (Параметры ядра).
echo -e "\033[36mНастройка sysctl (Параметры ядра).\033[0m"
echo "kernel.sysrq=1
dev.tty.ldisc_autoload=0
fs.protected_fifos=2
fs.protected_hardlinks=1
fs.protected_regular=2
fs.protected_symlinks=1
fs.suid_dumpable=0
kernel.core_uses_pid=1
kernel.ctrl_alt_del=0
kernel.dmesg_restrict=1
kernel.kexec_load_disabled=1
kernel.kptr_restrict=2
kernel.perf_event_paranoid=3
kernel.randomize_va_space=2
kernel.unprivileged_bpf_disabled=1
net.core.bpf_jit_harden=2
net.core.netdev_max_backlog=16384
net.core.somaxconn=8192
net.ipv4.conf.all.accept_redirects=0
net.ipv4.conf.all.log_martians=1
net.ipv4.conf.all.rp_filter=1
net.ipv4.conf.all.secure_redirects=0
net.ipv6.conf.all.accept_redirects=0
net.ipv6.conf.all.accept_source_route=0
net.ipv4.conf.all.accept_source_route=0
net.ipv4.conf.all.bootp_relay=0
net.ipv4.conf.all.mc_forwarding=0
net.ipv4.conf.all.proxy_arp=0
net.ipv4.conf.all.send_redirects=0
net.ipv4.conf.default.accept_redirects=0
net.ipv6.conf.default.accept_redirects=0
net.ipv4.conf.default.accept_source_route=0
net.ipv6.conf.default.accept_source_route=0
net.ipv4.conf.default.rp_filter=1
net.ipv4.conf.default.secure_redirects=0
net.ipv4.conf.default.send_redirects=0
net.ipv4.conf.default.log_martians=1
net.ipv4.icmp_echo_ignore_all=0
net.ipv6.icmp.echo_ignore_all=0
net.ipv4.icmp_echo_ignore_broadcasts=1
net.ipv4.icmp_ignore_bogus_error_responses=1
net.ipv4.tcp_fastopen=3
net.ipv4.tcp_fin_timeout=10
net.ipv4.tcp_keepalive_time=60
net.ipv4.tcp_keepalive_intvl=10
net.ipv4.tcp_keepalive_probes=6
net.ipv4.tcp_max_syn_backlog=8192
net.ipv4.tcp_max_tw_buckets=2000000
net.ipv4.tcp_rfc1337=1
net.ipv4.tcp_slow_start_after_idle=0
net.ipv4.tcp_syncookies=1
net.ipv4.tcp_timestamps=1
net.ipv4.tcp_tw_reuse=1
vm.dirty_ratio=10
vm.dirty_background_ratio=5
vm.vfs_cache_pressure=50
net.ipv4.ip_forward=1
net.ipv6.conf.default.forwarding=1
net.ipv6.conf.all.forwarding=1" > /mnt/etc/sysctl.d/99-sysctl.conf
#
#Установка видеодрайвера.
GPU_INFO=$(lspci | grep -iE 'vga|3d')
if echo "$GPU_INFO" | grep -iq "nvidia"; then
    if echo "$GPU_INFO" | grep -iE -q 'TU1|GA1|GV1|GP10|GM20|GM10|AD1|GB1'; then
        arch-chroot /mnt pacman -Sy nvidia-open-dkms nvidia-utils lib32-nvidia-utils opencl-nvidia lib32-opencl-nvidia opencv-cuda nvtop cuda --noconfirm
        sed -i 's/MODULES=()/MODULES=(nvidia nvidia_modeset nvidia_uvm nvidia_drm)/' /mnt/etc/mkinitcpio.conf
        echo "options nvidia_drm modeset=1 fbdev=1" > /mnt/etc/modprobe.d/nvidia.conf
    else
        sed -i 's/MODULES=()/MODULES=(nouveau)/' /mnt/etc/mkinitcpio.conf
    fi
elif echo "$GPU_INFO" | grep -iE -q 'vmware svga|virtualbox'; then
    arch-chroot /mnt pacman -Sy virtualbox-guest-utils --noconfirm
    sed -i 's/MODULES=()/MODULES=(vmwgfx vboxvideo vboxguest)/' /mnt/etc/mkinitcpio.conf
elif echo "$GPU_INFO" | grep -iq "AMD"; then
    arch-chroot /mnt pacman -Sy vulkan-radeon lib32-vulkan-radeon --noconfirm
    sed -i 's/MODULES=()/MODULES=(amdgpu)/' /mnt/etc/mkinitcpio.conf
elif echo "$GPU_INFO" | grep -iq "intel"; then
    arch-chroot /mnt pacman -Sy vulkan-intel intel-media-driver libva-intel-driver --noconfirm
    sed -i 's/MODULES=()/MODULES=(i915)/' /mnt/etc/mkinitcpio.conf
fi
#Установка компонентов и программ ОС.
echo -e "\033[36mУстановка компонентов и программ ОС.\033[0m"
for (( i=0; i<"${#massallprog[*]}"; i++ ))
            do
                if [ -n "$(pacman -Ssq "${massallprog[$i]}" | grep --color=never ^"${massallprog[$i]}" | head -n 1)" ];
                    then massprog+=( "$(pacman -Ssq "${massallprog[$i]}" | grep --color=never ^"${massallprog[$i]}" | head -n 1)" )
                    else massallaurprog+=( "${massallprog[$i]}" )
                fi
            done
arch-chroot /mnt pacman -Sy "${massprog[@]}" --noconfirm
#
#Поиск не смонтированных разделов, проверка наличия у них метки.
echo -e "\033[36mПоиск не смонтированных разделов, проверка наличия у них метки.\033[0m"
masslabel+='
#Блок "Диски и разделы".'
for (( j=0, i=1; i<="${#massparts[*]}"; i++, j++ ))
    do
        if [ -z "$(lsblk -no LABEL /dev/"${massparts[$j]}")" ];
            then
                if [ "$(lsblk -fn /dev/"${massparts[$j]}" | awk '{print $2}')" = "vfat" ];
                    then mount -o nodev,nosuid -i -t vfat -oumask=0000,iocharset=utf8 "$@" --mkdir /dev/"${massparts[$j]}" /mnt/home/"$username"/Documents/Devices/"${massparts[$j]}"
                    else mount -o nodev,nosuid --mkdir /dev/"${massparts[$j]}" /mnt/home/"$username"/Documents/Devices/"${massparts[$j]}"
                fi
masslabel+='
${execi 10 sudo smartctl -A /dev/'"${massparts[$j]}"' | grep -i temperature_celsius | awk -F \047-\047 \047{print $NF}\047 | awk \047{print $1}\047}${execi 10 sudo smartctl -A /dev/'"${massparts[$j]}"' | grep -i temperature: | awk \047{print $2}\047}°C ${color #f92b2b}~/Documents/Devices/'"${massparts[$j]}"'${hr 1}$color
(${fs_type /home/'"$username"'/Documents/Devices/'"${massparts[$j]}"'})${fs_bar '"$font"','"$(($font*6))"' /home/'"$username"'/Documents/Devices/'"${massparts[$j]}"'} $alignr${color #f92b2b}${fs_used /home/'"$username"'/Documents/Devices/'"${massparts[$j]}"'} / $color${fs_free /home/'"$username"'/Documents/Devices/'"${massparts[$j]}"'} / ${color #b2b2b2}${fs_size /home/'"$username"'/Documents/Devices/'"${massparts[$j]}"'}'
            else
                if [ "$(lsblk -fn /dev/"${massparts[$j]}" | awk '{print $2}')" = "vfat" ];
                    then mount -o nodev,nosuid -i -t vfat -oumask=0000,iocharset=utf8 "$@" --mkdir /dev/"${massparts[$j]}" /mnt/home/"$username"/Documents/Devices/"$(lsblk -no LABEL /dev/"${massparts[$j]}")"
                    else mount -o nodev,nosuid --mkdir /dev/"${massparts[$j]}" /mnt/home/"$username"/Documents/Devices/"$(lsblk -no LABEL /dev/"${massparts[$j]}")"
                fi
masslabel+='
${execi 10 sudo smartctl -A /dev/'"${massparts[$j]}"' | grep -i temperature_celsius | awk -F \047-\047 \047{print $NF}\047 | awk \047{print $1}\047}${execi 10 sudo smartctl -A /dev/'"${massparts[$j]}"' | grep -i temperature: | awk \047{print $2}\047}°C ${color #f92b2b}~/Documents/Devices/'"$(lsblk -no LABEL /dev/"${massparts[$j]}")"'${hr 1}$color
(${fs_type /home/'"$username"'/Documents/Devices/'"$(lsblk -no LABEL /dev/"${massparts[$j]}")"'})${fs_bar '"$font"','"$(($font*6))"' /home/'"$username"'/Documents/Devices/'"$(lsblk -no LABEL /dev/"${massparts[$j]}")"'}$alignr${fs_used /home/'"$username"'/Documents/Devices/'"$(lsblk -no LABEL /dev/"${massparts[$j]}")"'} / ${color #f92b2b}${fs_free /home/'"$username"'/Documents/Devices/'"$(lsblk -no LABEL /dev/"${massparts[$j]}")"'} / ${color #b2b2b2}${fs_size /home/'"$username"'/Documents/Devices/'"$(lsblk -no LABEL /dev/"${massparts[$j]}")"'}'
        fi
    done
#
#Копирование файла автоматического монтирования разделов.
echo -e "\033[36mКопирование файла автоматического монтирования разделов.\033[0m"
genfstab -L /mnt >> /mnt/etc/fstab
#
#Правка fstab для ntfs.
echo -e "\033[36mПравка fstab для ntfs.\033[0m"
sed -i "s/ntfs $PARTITION_COLUMN.*/ntfs3       iocharset=utf8,showexec,umask=000,dmask=0027,fmask=0137,uid=1000,gid=1000       0 0/" /mnt/etc/fstab
#
#Настройка usbguard (Помогает защитить ваш компьютер от мошеннических USB-устройств).
echo -e "\033[36mНастройка usbguard (Помогает защитить ваш компьютер от мошеннических USB-устройств).\033[0m"
ln -sf /mnt/usr/lib32/libstdc++.so.6 /usr/lib32/libstdc++.so.6
ln -sf /mnt/usr/lib/libstdc++.so.6 /usr/lib/libstdc++.so.6
ln -sf /mnt/usr/lib32/libstdc++.so /usr/lib32/libstdc++.so
ln -sf /mnt/usr/lib/libstdc++.so /usr/lib/libstdc++.so
usbguard generate-policy > /mnt/etc/usbguard/rules.conf
#
#Установка переменных окружения.
echo -e "\\033[36mУстановка переменных окружения.\\033[0m"
echo -e 'GTK_USE_PORTAL=1
TERMINAL=foot
QT_QPA_PLATFORM=wayland
QT_QPA_PLATFORMTHEME=gtk3
GDK_BACKEND=wayland,x11
MOZ_ENABLE_WAYLAND=
XDG_MENU_PREFIX=arch-' >> /mnt/etc/environment
#
#Создание общего конфига сканера.
echo -e "\033[36mСоздание общего конфига сканера.\033[0m"
mkdir -p /mnt/etc/sane.d
echo -e "localhost\n192.168.0.0/24" >> /mnt/etc/sane.d/net.conf
echo -e "\033[36mДобавление пользователя в группу scanner...\033[0m"
arch-chroot /mnt gpasswd scanner -a "$username"
#
#Формируется конфиг conky (Системный монитор).
#Температура ядер процессора.
echo -e "\033[36mФормируется конфиг conky (Системный монитор): Температура ядер процессора.\033[0m"
if [ -n "$(arch-chroot /mnt sensors | grep Core | awk '{print $1}' | xargs)" ]; then
coremass=($(arch-chroot /mnt sensors | grep Core | awk '{print $1}' | xargs))
coremassconf+='
#Температура ядер ЦП.'
for (( i=0, j=1; j<="${#coremass[*]}"; i++, j++ ))
    do
        coremassconf+='
${color #b2b2b2}${execi 10 sensors | grep "Core '$i':" | awk \047{print $1, $2}\047}$color$alignr${execi 10 sensors | grep "Core '$i':" | awk \047{print $3}\047}'
    done
fi
#
#Cкорость вращения кулеров
echo -e "\033[36mФормируется конфиг conky (Системный монитор): Cкорость вращения кулеров.\033[0m"
if [ -n "$(arch-chroot /mnt sensors | grep -i fan)" ]; then
fanconky='
#Блок "Cкорость вращения кулеров".
${color #f92b2b}FAN${hr 3}
$color${execi 10 sensors | grep -i fan}'
fi
#
#Параметры для видеокарт nvidia.
echo -e "\033[36mФормируется конфиг conky (Системный монитор): Параметры для видеокарт nvidia.\033[0m"
if [ -n "$(lspci | grep -i vga | grep -i nvidia)" ]; then
    nvidiac='
#Блок "Видеокарта Nvidia".
${color #f92b2b}GPU${hr 3}
${color #b2b2b2}Частота ГП:$color$alignr${nvidia gpufreq} Mhz
${color #b2b2b2}Видео ОЗУ:$color$alignr${nvidia mem} / ${nvidia memmax} MiB
${color #b2b2b2}Температура ГП:$color$alignr${nvidia temp} °C / ${nvidia fanspeed} RPM'
fi
#
#Создание пользовательских директорий.
echo -e "\033[36mСоздание пользовательских директорий.\033[0m"
mkdir -p /mnt/{home/"$username",root}/.config/{swaync,foot,sway,waybar,wofi,copyq,conky,gigolo,audacious,gtklock,scripts}
mkdir -p /mnt/{home/"$username",root}/Documents/{Desktop,Downloads,Music,Pictures,Projects,Public,Templates,Videos} /mnt/root/Documents/{Desktop,Downloads,Music,Pictures,Projects,Public,Templates,Videos}
#
#Создание конфига conky (Системный монитор).
echo -e "\033[36mСоздание конфига conky (Системный монитор).\033[0m"
echo -e 'conky.config = { --Внешний вид.
output_backend = "wayland",
alignment = "top_right", --Располжение виджета.
border_inner_margin = '"$(($font/2))"', --Отступ от внутренних границ.
border_outer_margin = '"$(($font/2))"', --Отступ от края окна.
cpu_avg_samples = 2, --Усреднение значений нагрузки.
default_color = "#2bf92b", --Цвет по умолчанию.
double_buffer = true, --Включение двойной буферизации.
draw_shades = false, --Оттенки.
font = "Fantasque Sans Mono:size='"$(($font-2))"'", --Шрифт и размер шрифта.
gap_y = '"$(($font*5))"', --Отступ сверху.
gap_x = '"$(($font*2))"', --Отступ от края.
own_window = true, --Собственное окно.
own_window_class = "Conky", --Класс окна.
own_window_type = "override", --Тип окна.
--own_window_hints = "undecorated,above,sticky,skip_taskbar,skip_pager",
own_window_color = "#962b2b2b", --Прозрачность окна.
use_xft = true } --Использование шрифтов X сервера.
conky.text = [[ #Наполнение виджета.
#Блок "Часы".
${font Fantasque Sans Mono:size='"$(($font*2))"'}$alignc${color #f92b2b}$alignc${time %H:%M}$font$color
#Блок "Дата".
${font Fantasque Sans Mono:size='"$(($font+2))"'}$alignc${color #b2b2b2}${time %d %b %Y} (${time %a})$color$font
#Блок "Погода".
$alignc${execi 3600 curl wttr.in/?format=\047%l,+%t+(%f)\047}$font
#Блок "Система".
${color #f92b2b}SYS${hr 3}
${color #b2b2b2}Kernel:$color$alignr$kernel
${color #b2b2b2}PC works:$color$alignr$uptime
#Блок "ЦП".
${color #f92b2b}CPU${hr 3}
${color #b2b2b2}$cpu%$color$alignc${cpugraph '"$font"','"$(($font*6))"' b2b2b2 f92b2b -t}$alignr$freq MHz'"${coremassconf[@]}"'
${color #b2b2b2}${hr 2}
${color #b2b2b2}Process ${color #f92b2b}$alignc PID $color$alignr Used
$color${hr 1}
${color #b2b2b2}${top name 1} ${color #f92b2b}$alignc ${top pid 1} $color$alignr ${top cpu 1}
${color #b2b2b2}${top name 2} ${color #f92b2b}$alignc ${top pid 2}$color$alignr ${top cpu 2}
${color #b2b2b2}${top name 3} ${color #f92b2b}$alignc ${top pid 3}$color$alignr ${top cpu 3}
${color #b2b2b2}${top name 4} ${color #f92b2b}$alignc ${top pid 4}$color$alignr ${top cpu 4}
${color #b2b2b2}${top name 5} ${color #f92b2b}$alignc ${top pid 5}$color$alignr ${top cpu 5}'"$fanconky"''"$nvidiac"'
#Блок "ОЗУ".
${color #f92b2b}RAM${hr 3}$color
$memperc% ${memgraph '"$font"','"$(($font*6))"' b2b2b2 f92b2b -t} $alignr${color #f92b2b}$mem / $color$memeasyfree / ${color #b2b2b2}$memmax
${color #b2b2b2}${hr 2}
${color #b2b2b2}Process ${color #f92b2b}$alignc PID $color$alignr Used
$color${hr 1}
${color #b2b2b2}${top_mem name 1} ${color #f92b2b}$alignc ${top_mem pid 1} $color$alignr ${top_mem mem 1}
${color #b2b2b2}${top_mem name 2} ${color #f92b2b}$alignc ${top_mem pid 2}$color$alignr ${top_mem mem 2}
${color #b2b2b2}${top_mem name 3} ${color #f92b2b}$alignc ${top_mem pid 3}$color$alignr ${top_mem mem 3}
${color #b2b2b2}${top_mem name 4} ${color #f92b2b}$alignc ${top_mem pid 4}$color$alignr ${top_mem mem 4}
${color #b2b2b2}${top_mem name 5} ${color #f92b2b}$alignc ${top_mem pid 5}$color$alignr ${top_mem mem 5}
#Блок "Раздел подкачки".
${color #f92b2b}SWAP${hr 3}$color
$swapperc% ${swapbar '"$font"','"$(($font*6))"'} $alignr${color #f92b2b}$swap / $color$swapfree / ${color #b2b2b2}$swapmax
#Блок "Сеть".
${color #f92b2b}NET${hr 3}$color
${color #b2b2b2}IP:$alignr${curl eth0.me}$color↑${upspeedf '"$netdev"'} \\
${upspeedgraph '"$netdev"' '"$font"','"$(($font*6))"' b2b2b2 f92b2b -t} \\
$alignr↓${downspeedf '"$netdev"'} \\
${downspeedgraph '"$netdev"' '"$font"','"$(($font*6))"' b2b2b2 f92b2b -t}
#Блок "Системный диск".
${color #f92b2b}HDD/SSD${hr 3}$color
${color #b2b2b2}\\
${execi 10 sudo smartctl -A /dev/'"$sysdisk"' | grep -i temperature_celsius | awk -F \047-\047 \047{print $NF}\047 | awk \047{print $1}\047}\\
${execi 10 sudo smartctl -A /dev/'"$sysdisk"' | grep -i temperature: | awk \047{print $2}\047}°C \\
${color #f92b2b}/root${hr 1}$color
(${fs_type /root})${fs_bar '"$font"','"$(($font*6))"' /root} \\
$alignr${color #f92b2b}${fs_used /root} / $color${fs_free /root} / ${color #b2b2b2}\\
${fs_size /root}
${execi 10 sudo smartctl -A /dev/'"$sysdisk"' | grep -i temperature_celsius | awk -F \047-\047 \047{print $NF}\047 | awk \047{print $1}\047}\\
${execi 10 sudo smartctl -A /dev/'"$sysdisk"' | grep -i temperature: | awk \047{print $2}\047}°C \\
${color #f92b2b}/var${hr 1}$color
(${fs_type /var})${fs_bar '"$font"','"$(($font*6))"' /var} \\
$alignr${color #f92b2b}${fs_used /var} / $color${fs_free /var} / ${color #b2b2b2}\\
${fs_size /var}
${execi 10 sudo smartctl -A /dev/'"$sysdisk"' | grep -i temperature_celsius | awk -F \047-\047 \047{print $NF}\047 | awk \047{print $1}\047}\\
${execi 10 sudo smartctl -A /dev/'"$sysdisk"' | grep -i temperature: | awk \047{print $2}\047}°C \\
${color #f92b2b}/home${hr 1}$color
(${fs_type /home})${fs_bar '"$font"','"$(($font*6))"' /home} \\
$alignr${color #f92b2b}${fs_used /home} / $color${fs_free /home} / ${color #b2b2b2}${fs_size /home}'"${masslabel[@]}"'
]]' | tee /mnt/home/"$username"/.config/conky/conky.conf /mnt/root/.config/conky/conky.conf
#
# Заставляем программы на Qt5 и Qt6 использовать темную тему
cp /mnt/usr/share/color-schemes/BreezeDark.colors /mnt/home/"$username"/.config/kdeglobals
cp /mnt/usr/share/color-schemes/BreezeDark.colors /mnt/root/.config/kdeglobals
echo -e "\n[Icons]\nTheme=Papirus-Dark" | tee -a /mnt/home/"$username"/.config/kdeglobals /mnt/root/.config/kdeglobals
#
#Создание конфига bash_profile (Настройка Xorg).
echo -e "\033[36mСоздание конфига bash_profile.\033[0m"
echo '[[ -f ~/.profile ]] && . ~/.profile' | tee /mnt/home/"$username"/.bash_profile /mnt/root/.bash_profile
#
#Создание конфига xdg-desktop-portal (Настройка Xdg).
echo -e "\033[36mСоздание конфига xdg-desktop-portal (Настройка Xdg).\033[0m"
echo -e "[preferred]
default=wlr;gtk;
org.freedesktop.impl.portal.Screenshot=wlr
org.freedesktop.impl.portal.ScreenCast=wlr" > /mnt/etc/xdg/xdg-desktop-portal/portals.conf
#
#Создание конфига bashrc.
echo -e "\033[36mСоздание конфига bashrc.\033[0m"
echo '[[ $- != *i* ]] && return #Определяем интерактивность шелла.
# Алиасы для раскрашивания вывода
alias grep="grep --color=auto"
alias diff="diff --color=auto"
alias ls="ls --color=auto"
alias df="grc df -h"
export GRC_ALIASES=true
# Подключение утилиты Generic Colouriser (grc)
[[ -s "/etc/profile.d/grc.sh" ]] && source /etc/profile.d/grc.sh
#Изменяем вид приглашения командной строки (Powerline стиль)
PS1="\[\e[48;2;249;43;43m\]\[\e[38;2;43;249;43m\] \$\[\e[48;2;249;249;43m\]\[\e[38;2;249;43;43m\]\[\e[48;2;249;249;43m\]\[\e[38;2;43;43;249m\]\A\[\e[48;2;43;43;249m\]\[\e[38;2;249;249;43m\] \u@\h\[\e[48;2;43;249;43m\]\[\e[38;2;43;43;249m\]\[\e[48;2;43;249;43m\]\[\e[38;2;43;43;43m\]\W\[\e[48;2;43;43;43m\]\[\e[0m\]\[\e[38;2;43;249;43m\] \[\e[0m\]"
# Настройки истории команд и цветопередачи
export HISTCONTROL="ignoreboth"
export COLORTERM=truecolor' | tee /mnt/home/"$username"/.bashrc /mnt/root/.bashrc
#
#Создание конфига profile.
echo -e "\033[36mСоздание конфига profile.\033[0m"
echo '[[ -f ~/.bashrc ]] && . ~/.bashrc #Указание на bashrc.
export QT_QPA_PLATFORM="wayland;xcb"
export GDK_BACKEND="wayland,x11"
export MOZ_ENABLE_WAYLAND=1
export XDG_CURRENT_DESKTOP=sway
export XDG_SESSION_DESKTOP=sway
export XDG_SESSION_TYPE=wayland
export QT_QPA_PLATFORMTHEME=gtk3
export XCURSOR_THEME=breeze_cursors
export XCURSOR_SIZE='"$(($font*2))"'
export SSH_AUTH_SOCK=$XDG_RUNTIME_DIR/gcr/ssh' | tee /mnt/home/"$username"/.profile /mnt/root/.profile
#
#Редактирование конфига сервера уведомлений.
echo -e "\033[36mРедактирование конфига сервера уведомлений.\033[0m"
echo '{
  "$schema": "/etc/xdg/swaync/configSchema.json",
  "positionX": "right",
  "positionY": "top",
  "layer": "overlay",
  "control-center-margin-top": '"$font"',
  "control-center-margin-right": '"$font"',
  "notification-icon-size": '"$(($font*6))"',
  "notification-body-image-height": 100,
  "notification-body-image-width": 200,
  "timeout": 5,
  "timeout-low": 2,
  "timeout-critical": 0,
  "fit-to-screen": true,
  "image-visibility": "when-available",
  "transition-time": 200,
  "hide-on-clear": false,
  "hide-on-action": true,
  "script-fail-notify": true,
  "scripts": {
    "sound-script": {
      "exec": "~/.config/scripts/notify_sound.sh"
    }
  },
  "notification-visibility": {},
  "widgets": [
    "title",
    "dnd",
    "notifications"
  ]
}' | tee /mnt/home/"$username"/.config/swaync/config.json /mnt/root/.config/swaync/config.json
#
echo '#!/bin/bash
URGENCY="${SWAYNC_URGENCY,,}"
if [ "$(swaync-client -D)" = "true" ] && [ "$URGENCY" != "critical" ]; then
    exit 0
fi
killall -q pw-play 2>/dev/null
if [ "$URGENCY" = "critical" ]; then
    pw-play /usr/share/sounds/freedesktop/stereo/dialog-error.oga &
    exit 0
fi
APP="${SWAYNC_APP_NAME:-$SWAYNC_DESKTOP_ENTRY}"
case "$APP" in
    "pa-notify" | "volume-change" | "swayosd" | "avizo")
        pw-play /usr/share/sounds/freedesktop/stereo/audio-volume-change.oga &
        ;;
    "nm-no-connection")
        pw-play /usr/share/sounds/freedesktop/stereo/network-connectivity-lost.oga &
        ;;
    "nm-device" | "network" | "NetworkManager" | "nm-applet")
        if [[ "$SWAYNC_SUMMARY" == *"отключ"* || "$SWAYNC_SUMMARY" == *"Disconnected"* || "$SWAYNC_BODY" == *"разорвано"* ]]; then
            pw-play /usr/share/sounds/freedesktop/stereo/network-connectivity-lost.oga &
        else
            pw-play /usr/share/sounds/freedesktop/stereo/network-connectivity-established.oga &
        fi
        ;;
    "udiskie" | "device-notifier")
        pw-play /usr/share/sounds/freedesktop/stereo/device-added.oga &
        ;;
    "flameshot" | "spectacle" | "screenshot" | "grim" | "grimblast" | "swappy")
        pw-play /usr/share/sounds/freedesktop/stereo/screen-capture.oga &
        ;;
    "TelegramDesktop" | "Telegram Desktop" | "org.telegram.desktop" | "telegram" | "discord" | "vesktop" | "element")
        pw-play /usr/share/sounds/freedesktop/stereo/message-new-instant.oga &
        ;;
    *)
        pw-play /usr/share/sounds/freedesktop/stereo/message.oga &
        ;;
esac' | tee /mnt/home/"$username"/.config/scripts/notify_sound.sh /mnt/root/.config/scripts/notify_sound.sh
#
#Настройки терминала Foot.
echo -e "\033[36mНастройки терминала Foot.\033[0m"
echo 'font=Fantasque Sans Mono:size='$font'
term=foot
[environment]
TERMINAL_EMULATOR=foot
[scrollback]
lines=10000
indicator-format=none
[cursor]
blink=yes
style=block
[colors-dark]
background=2b2b2b
foreground=2bf92b
cursor=2b2b2b f92b2b
alpha=0.8' | tee /mnt/home/"$username"/.config/foot/foot.ini /mnt/root/.config/foot/foot.ini
#
#Создание директории и конфига sway (Тайловый оконный менеджер).
mkdir /mnt/{home/"$username",root}/.config/waybar/scripts
echo -e "\033[36mСоздание конфига sway (Тайловый оконный менеджер).\033[0m"
echo -e '# ==============================================================================
# 1. ПЕРЕМЕННЫЕ И БАЗОВЫЕ НАСТРОЙКИ
# ==============================================================================
set $mod Mod4
set $ws1 "1"
set $ws2 "2"
set $ws3 "3"
set $ws4 "4"
set $ws5 "5"
set $ws6 "6"
set $ws7 "7"
set $ws8 "8"
set $ws9 "9"
set $ws10 "10"
# Подключение внешних конфигов (поворот экрана и др.)
include ~/.config/sway/rotation.conf
# ==============================================================================
# 2. УСТРОЙСТВА ВВОДА (КЛАВИАТУРА И ТАЧПАД)
# ==============================================================================
# Включаем NumLock по умолчанию
input * xkb_numlock enabled
# Раскладка клавиатуры (ENG/RUS по Alt+Shift, сброс иксов/сессии Ctrl+Alt+Backspace)
input "type:keyboard" {
    xkb_layout us,ru
    xkb_options grp:alt_shift_toggle,terminate:ctrl_alt_bksp
}
# Настройка тачпада
input "type:touchpad" {
    tap enabled                  # Клик по касанию
    natural_scroll enabled       # Естественная прокрутка (инверсия скролла)
    dwt enabled                  # Отключение тачпада во время печати
    scroll_factor 0.5            # Скорость прокрутки
}
# ==============================================================================
# 3. ВНЕШНИЙ ВИД, ШРИФТЫ, РАМКИ И ПРОЗРАЧНОСТЬ
# ==============================================================================
# Шрифт заголовков и отступы между окнами
font pango:Fantasque Sans Mono Bold '$font'
gaps inner '$font'
default_border normal 1
# Цвета рамок (Граница, ФонТекста, Текст, Индикатор, ДочерняяГраница)
client.focused          #2b2b2b #2b2b2b #2bf92b #2b2b2b #2b2b2b
client.unfocused        #000000 #000000 #b2b2b2 #000000 #000000
client.focused_inactive #000000 #000000 #b2b2b2 #000000 #000000
client.urgent           #000000 #000000 #b2b2b2 #000000 #000000
client.placeholder      #000000 #000000 #b2b2b2 #000000 #000000
# Режим настройки прозрачности окон ($mod+t и колесо мыши)
exec_always ~/.config/sway/scripts/wheel_opacity.sh daemon
mode "opacity_mode" {
    bindsym --whole-window button4 exec ~/.config/sway/scripts/wheel_opacity.sh up
    bindsym --whole-window button5 exec ~/.config/sway/scripts/wheel_opacity.sh down
    bindsym 0 exec ~/.config/sway/scripts/wheel_opacity.sh reset
    bindsym --whole-window button2 exec ~/.config/sway/scripts/wheel_opacity.sh reset
    bindsym Escape [con_mark="_opacity_target"] unmark _opacity_target, border normal, mode "default"
    bindsym Return [con_mark="_opacity_target"] unmark _opacity_target, border normal, mode "default"
    bindsym --whole-window button1 [con_mark="_opacity_target"] unmark _opacity_target, border normal, mode "default"
}
bindsym --to-code $mod+t exec ~/.config/sway/scripts/wheel_opacity.sh
# ==============================================================================
# 4. ПРАВИЛА ПОВЕДЕНИЯ ОКОН (FOR_WINDOW И ASSIGN)
# ==============================================================================
# Привязка приложений к рабочим столам
assign [app_id="firefox"] workspace number $ws2
assign [class="Steam"] workspace number $ws3
# Терминал и заставка
for_window [app_id="^foot$"] floating enable, sticky enable, resize set '$xterm'
for_window [app_id="screensaver"] fullscreen enable
# Плавающие окна утилит
for_window [app_id="audacious"] floating enable
for_window [app_id="org.kde.calindori"] floating enable
for_window [app_id="org.kde.kclock"] floating enable
for_window [app_id="swappy"] floating enable, border normal
for_window [app_id="^org\.gnome\..*"] border normal
# Меню приложений xfce4-appfinder
for_window [app_id="xfce4-appfinder"] {
    floating enable
    border pixel 1
    resize set '"$(($font*50))"' '"$(($font*60))"'
    move position -'$font' -'$font'
}
# ==============================================================================
# 5. УПРАВЛЕНИЕ ОКНАМИ, РЕЖИМАМИ И МЫШЬЮ
# ==============================================================================
# Основные действия с окнами
bindsym --to-code $mod+Shift+q kill
bindsym --to-code $mod+f fullscreen toggle
bindsym --to-code $mod+h split h
bindsym --to-code $mod+v split v
# Стили расположения (Layout)
bindsym --to-code $mod+s layout stacking
bindsym --to-code $mod+w layout tabbed
bindsym --to-code $mod+e layout toggle split
# Фокус и перемещение окон стрелками
bindsym $mod+Left focus left
bindsym $mod+Down focus down
bindsym $mod+Up focus up
bindsym $mod+Right focus right
bindsym $mod+Shift+Left move left
bindsym $mod+Shift+Down move down
bindsym $mod+Shift+Up move up
bindsym $mod+Shift+Right move right
# Scratchpad (черновик/скрытый карман)
bindsym $mod+Shift+minus move scratchpad
bindsym $mod+minus scratchpad show
# Действия на кнопки мыши
bindsym button2 move scratchpad
bindsym button3 floating toggle
bindsym button4 fullscreen toggle
bindsym button5 kill
# Режим изменения размеров окон ($mod+r)
bindsym --to-code $mod+r mode "resize"
mode "resize" {
    bindsym Left resize shrink width 10 px or 5 ppt
    bindsym Down resize grow height 10 px or 5 ppt
    bindsym Up resize shrink height 10 px or 5 ppt
    bindsym Right resize grow width 10 px or 5 ppt
    bindsym Return mode "default"
    bindsym Escape mode "default"
    bindsym --to-code $mod+r mode "default"
}
# ==============================================================================
# 6. РАБОЧИЕ СТОЛЫ (ПЕРЕКЛЮЧЕНИЕ И ПЕРЕНОС)
# ==============================================================================
# Переключиться на рабочий стол
bindsym $mod+1 workspace number $ws1
bindsym $mod+2 workspace number $ws2
bindsym $mod+3 workspace number $ws3
bindsym $mod+4 workspace number $ws4
bindsym $mod+5 workspace number $ws5
bindsym $mod+6 workspace number $ws6
bindsym $mod+7 workspace number $ws7
bindsym $mod+8 workspace number $ws8
bindsym $mod+9 workspace number $ws9
bindsym $mod+0 workspace number $ws10
# Переместить активное окно на рабочий стол
bindsym $mod+Shift+1 move container to workspace number $ws1
bindsym $mod+Shift+2 move container to workspace number $ws2
bindsym $mod+Shift+3 move container to workspace number $ws3
bindsym $mod+Shift+4 move container to workspace number $ws4
bindsym $mod+Shift+5 move container to workspace number $ws5
bindsym $mod+Shift+6 move container to workspace number $ws6
bindsym $mod+Shift+7 move container to workspace number $ws7
bindsym $mod+Shift+8 move container to workspace number $ws8
bindsym $mod+Shift+9 move container to workspace number $ws9
bindsym $mod+Shift+0 move container to workspace number $ws10
# ==============================================================================
# 7. ГОРЯЧИЕ КЛАВИШИ: ПРОГРАММЫ, СКРИНШОТЫ, МУЛЬТИМЕДИА И СИСТЕМА
# ==============================================================================
# Запуск приложений и меню
bindsym $mod+Return exec foot
bindsym $mod+F1 exec firefox
bindsym --to-code $mod+d exec wmenu-run -i -f "Fantasque Sans Mono Bold '"$(($font/2+$font))"'" -p "Поиск программы:" -N 2b2b2b -n 2bf92b -M 2b2b2b -m 2bf92b -S f92b2b -s 2b2bf9
bindsym --to-code $mod+m exec pkill -x xfce4-appfinder || xfce4-appfinder --disable-server
bindsym $mod+mod1+1 exec ~/.config/sway/scripts/layout_ws1.sh $ws1
bindsym --to-code $mod+i exec ~/.config/sway/scripts/window_info.sh
# Скриншоты (область и весь экран)
bindsym Print exec grim -g "$(slurp)" - | swappy -f - && canberra-gtk-play -i screen-capture
bindsym $mod+Print exec grim - | swappy -f - && canberra-gtk-play -i screen-capture
# Мультимедийные и функциональные клавиши
bindsym XF86AudioRaiseVolume exec wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+ && canberra-gtk-play -i audio-volume-change
bindsym XF86AudioLowerVolume exec wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%- && canberra-gtk-play -i audio-volume-change
bindsym XF86AudioMute exec wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle && canberra-gtk-play -i audio-volume-change
bindsym XF86AudioMicMute exec wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle
bindsym XF86Calculator exec kalgebra
bindsym XF86Mail exec thunderbird
# Управление сессией Sway (перезагрузка конфига и выход)
bindsym --to-code $mod+Shift+c reload
bindsym --to-code $mod+Shift+e exec swaynag -t warning \\
  -m \047Вы действительно хотите выйти из Sway? Это завершит вашу графическую сессию.\047 \\
  -B \047Да, выйти из Sway\047 \047pw-play /usr/share/sounds/freedesktop/stereo/service-logout.oga && swaymsg exit\047
# ==============================================================================
# 8. АВТОЗАПУСК (EXEC И EXEC_ALWAYS)
# ==============================================================================
# Окружение, ключи и агенты безопасности
exec systemctl --user import-environment DISPLAY WAYLAND_DISPLAY SWAYSOCK XDG_CURRENT_DESKTOP SSH_AUTH_SOCK
exec gnome-keyring-daemon --start --components=pkcs11,secrets
exec /usr/bin/lxqt-policykit-agent
exec /usr/lib/geoclue-2.0/demos/agent
exec usbguard-qt
# Панель, уведомления и обои (перезапускаются при reload)
exec swaync
exec_always sh -c \047pkill -x waybar; waybar\047
exec_always sh -c \047[ -f /tmp/wall_cycle.pid ] && kill $(cat /tmp/wall_cycle.pid) 2>/dev/null; echo $$ > /tmp/wall_cycle.pid; pgrep -x awww-daemon >/dev/null || (awww-daemon --format xrgb & sleep 1); while :; do IMG=$(find /usr/share/backgrounds/ -type f | shuf -n 1); [ -n "$IMG" ] && awww img "$IMG" --transition-type random; sleep 300; done\047
# Блокировка экрана, заставка cmatrix и гибернация
exec swayidle -w \0134
     timeout 300 \047grim /tmp/lock_bg.png && foot -a screensaver sh -c "sleep 0.3 && exec cmatrix -sba" & sleep 0.1 && swaymsg "[app_id=\0134"screensaver\0134"] fullscreen enable"\047 \0134
     resume \047killall cmatrix 2>/dev/null\047 \0134
     timeout 1800 \047grim /tmp/lock_mat.png && magick /tmp/lock_bg.png -blur 0x5 \0134( /tmp/lock_mat.png -alpha set -channel A -evaluate set 25% \0134) -compose over -composite /tmp/lock_final.png && gtklock -d -b /tmp/lock_final.png\047 \0134
     timeout 3000 \047systemctl hibernate\047 \0134
     before-sleep \047grim /tmp/lock_bg.png && magick /tmp/lock_bg.png -blur 0x6 /tmp/lock_final.png && gtklock -d -b /tmp/lock_final.png\047
# Системные апплеты и службы в трей
exec nm-applet --indicator
exec blueman-applet
exec systemctl restart kmsvnc.service
exec copyq
exec conky
exec wlsunset -T 4500 -t 3500 -g 1
# Фоновые пользовательские приложения
exec audacious -H
exec kclockd
exec calindac
exec telegram-desktop -startintray
# Приветствие, звук входа и проверка уязвимостей
exec pw-play /usr/share/sounds/freedesktop/stereo/service-login.oga
exec notify-send -t 10000 -i user-red-home "☭ Доброго времени суток ☭" "В меню 🛈 -- Шпаргалка по SwayWM."
# Стартовая раскладка рабочего стола и сценарии в терминале
exec ~/.config/sway/scripts/layout_ws1.sh $ws1
#TechnicalSymbolexec bash -c \047while true; do FOOT_PID=$(pgrep -of "^foot.*foot_ws1_1"); SHELL_PID=$(pgrep -P "$FOOT_PID" 2>/dev/null); TTY="/dev/$(ps -o tty= -p "$SHELL_PID" 2>/dev/null | tr -d " ")"; [ -c "$TTY" ] && break; sleep 0.2; done; fastfetch > "$TTY" 2>&1\047
#TechnicalSymbolexec bash -c \047while true; do FOOT_PID=$(pgrep -of "^foot.*foot_ws1_1"); SHELL_PID=$(pgrep -P "$FOOT_PID" 2>/dev/null); TTY="/dev/$(ps -o tty= -p "$SHELL_PID" 2>/dev/null | tr -d " ")"; [ -c "$TTY" ] && break; sleep 0.2; done; ~/.config/sway/scripts/autostart_update.sh > "$TTY" 2>&1; ~/.config/scripts/security-check.sh &\047
exec firefox; #TechnicalString
exec bash -c \047while true; do FOOT_PID=$(pgrep -of "^foot.*foot_ws1_1"); SHELL_PID=$(pgrep -P "$FOOT_PID" 2>/dev/null); TTY="/dev/$(ps -o tty= -p "$SHELL_PID" 2>/dev/null | tr -d " ")"; [ -c "$TTY" ] && break; sleep 0.2; done; fastfetch > "$TTY" 2>&1; ~/archinstall.sh > "$TTY" 2>&1; ~/.config/sway/scripts/autostart_update.sh > "$TTY" 2>&1\047; #TechnicalString' | tee /mnt/home/"$username"/.config/sway/config /mnt/root/.config/sway/config
#
#Создание конфига рабочего стола №1.
mkdir -p /mnt/{home/"$username",root}/.config/sway/scripts
echo -e "\033[36mСоздание конфига рабочего стола №1.\033[0m"
echo -e '#!/bin/bash
# Функция ожидания появления окна по его app_id или class
wait_window() {
    local pattern="$1"
    for _ in {1..50}; do
        if swaymsg -t get_tree | grep -qE "\0134"(app_id|class)\0134": \0134"$pattern\0134""; then
            return 0
        fi
        sleep 0.1
    done
}
# 1. Переключаемся на 1-й воркспейс и задаём горизонтальное разделение
swaymsg "workspace number $1; layout splith"
# 2. Запускаем Xed
#xed &
#wait_window "[Xx]ed"
#swaymsg \047[app_id="[Xx]ed"] mark ws1_xed; [class="[Xx]ed"] mark ws1_xed\047
# 3. Запускаем Nemo
#nemo &
#wait_window "[Nn]emo"
#swaymsg \047[app_id="[Nn]emo"] mark ws1_nemo; [class="[Nn]emo"] mark ws1_nemo\047
# 4. Делим правую половину (Nemo) по вертикали (splitv)
#swaymsg "[con_mark=ws1_nemo] focus; splitv"
# 5. Запускаем первый foot
#foot -a foot_ws1_1 &
#wait_window "foot_ws1_1"
#swaymsg \047[app_id="foot_ws1_1"] mark ws1_foot1\047
# 6. Задаём Nemo высоту 60%
#swaymsg "[con_mark=ws1_nemo] resize set height 60 ppt"
# 7. Делим нижний блок по горизонтали (splith) и запускаем второй foot
#swaymsg "[con_mark=ws1_foot1] focus; splith"
#foot -a foot_ws1_2 &
#wait_window "foot_ws1_2"
# 8. Убираем временные метки и возвращаем фокус на редактор
#swaymsg "unmark ws1_xed; unmark ws1_nemo; unmark ws1_foot1"
#swaymsg \047[app_id="[Xx]ed"] focus; [class="[Xx]ed"] focus\047
# 2. Запускаем Nemo (встанет слева, 50% ширины) и ждём его появления
nemo &
wait_window "[Nn]emo"
# 3. Запускаем foot_tiled (встанет справа, 50% ширины)
foot -a foot_ws1_1 &
wait_window "foot_ws1_1"' | tee /mnt/home/"$username"/.config/sway/scripts/layout_ws1.sh /mnt/root/.config/sway/scripts/layout_ws1.sh
#
#Создание скрипта авто-обновления.
echo -e "\033[36mСоздание скрипта авто-обновления.\033[0m"
echo -e '#!/bin/bash
LOG="/tmp/yay_update.log"
# 1. Ждем интернет
for i in {1..15}; do ping -c1 -W1 archlinux.org &>/dev/null && break; sleep 1; done
# 2. Функция пересборки yay (если отвалился из-за новой libalpm)
rebuild_yay() {
    echo -e "\0134033[1;33m>>> Обнаружена поломка yay (вероятно, обновился pacman/libalpm). Пересобираю yay...\0134033[0m"
    sudo pacman -Syu --noconfirm --needed git base-devel
    rm -rf /tmp/yay-bin
    git clone https://aur.archlinux.org/yay.git /tmp/yay-bin && \0134
    (cd /tmp/yay-bin && makepkg -si --noconfirm) && \0134
    rm -rf /tmp/yay-bin
}
# Проверяем, жив ли yay перед стартом
if ! yay --version &>/dev/null; then
    rebuild_yay
fi
# 3. Функция штатного обновления с записью лога
run_update() {
    LC_ALL=C yay -Syu --noconfirm 2>&1 | tee "$LOG"
    return "${PIPESTATUS[0]}"
}
# 4. Запуск обновления + лечение зависшего db.lck и библиотек yay
run_update
STATUS=$?
if [ "$STATUS" -ne 0 ]; then
    # Если упало из-за зависшего лока (и сам процесс pacman/yay не запущен)
    if [ -f /var/lib/pacman/db.lck ] && ! pgrep -x "pacman|yay" >/dev/null; then
        echo -e "\0134033[1;33m>>> Удаляю зависший db.lck и повторяю...\0134033[0m"
        sudo rm -f /var/lib/pacman/db.lck
        run_update
        STATUS=$?
    fi
    # Если упало из-за поломки библиотек yay прямо в процессе
    if grep -q "error while loading shared libraries: libalpm" "$LOG"; then
        rebuild_yay
        run_update
        STATUS=$?
    fi
fi
# 5. Перехват конфликтов пакетов и интерактивное «лечение» (Enter / Esc)
if [ "$STATUS" -ne 0 ]; then
    echo -e "\0134n\0134033[1;31m[!] ОБНОВЛЕНИЕ ПРЕРВАНО:\0134033[0m"
    grep -E "conflict|breaks dependency|exists in filesystem|error:" "$LOG"
    # Пытаемся вытащить имя виновного пакета
    BAD_PKG=$(grep -oP "(?<=breaks dependency \047required by |are in conflict \0134().*?(?=\0134)|\047)" "$LOG" | head -n1 | awk \047{print $1}\047)
    [ -z "$BAD_PKG" ] && BAD_PKG=$(grep -oP "^:: \0134K\0134S+(?= and \0134S+ are in conflict)" "$LOG" | head -n1)
    notify-send -u critical "Конфликт обновления Arch" "Требуется подтверждение в терминале!"
    if [ -n "$BAD_PKG" ]; then
        CMD="sudo pacman -Rdd $BAD_PKG && yay -Syu --noconfirm"
        foot -e bash -c "
            echo -e \047\0134033[1;31mОбнаружен конфликтующий пакет:\0134033[0m $BAD_PKG\047;
            echo -e \047\0134033[1;33mКоманда лечения:\0134033[0m $CMD\0134n\047;
            echo -e \047Нажмите \0134033[1;32m[Enter]\0134033[0m для лечения или \0134033[1;31m[Esc]\0134033[0m для отмены...\047;
            read -rsn1 key;
            if [[ -z \0134"\0134$key\0134" ]]; then
                echo -e \047\0134nВыполняю...\047;
                $CMD;
                echo -e \047\0134nГотово! Нажмите любую клавишу для закрытия...\047;
                read -rsn1;
            fi
        "
    else
        foot -e bash -c "
            echo -e \047\0134033[1;33mНе удалось автоматически определить пакет.\0134033[0m\0134n\047;
            echo -e \047Нажмите \0134033[1;32m[Enter]\0134033[0m для запуска ручного yay -Syu или \0134033[1;31m[Esc]\0134033[0m для отмены...\047;
            read -rsn1 key;
            if [[ -z \0134"\0134$key\0134" ]]; then
                yay -Syu;
                echo -e \047\0134nГотово! Нажмите любую клавишу для закрытия...\047;
                read -rsn1;
            fi
        "
    fi
else
    # 6. Штатная очистка при полном успехе
    yay -Sc --noconfirm
    pacman -Qdtq | sudo xargs -r pacman -Rsn --noconfirm
    echo -e "\0134n\0134033[1;32m✔ Система и AUR успешно обновлены!\0134033[0m"
fi' | tee /mnt/home/"$username"/.config/sway/scripts/autostart_update.sh /mnt/root/.config/sway/scripts/autostart_update.sh
#
#Создание скрипта меняющего прозрачность окон.
echo -e "\033[36mСоздание скрипта меняющего прозрачность окон.\033[0m"
echo -e '#!/usr/bin/env bash
DIR="$HOME/.config/sway/scripts"
mkdir -p "$DIR"
DB_FILE="$DIR/opacity_rules.db"
ACTIVE_FILE="$DIR/opacity_active"
LOCK_SELECT="$DIR/opacity_select.lock"
LOCK_WHEEL="$DIR/opacity_wheel.lock"
DAEMON_PID_FILE="$DIR/daemon.pid"
touch "$DB_FILE"
pct_to_float() {
    LC_ALL=C awk "BEGIN {printf \0134"%.2f\0134", $1 / 100}"
}
sanitize_db() {
    [ ! -f "$DB_FILE" ] && return
    awk \047
        /^[0-9]+[[:space:]]+[^[:space:]].*$/ {
            pct = $1 + 0
            line = $0
            sub(/^[0-9]+[[:space:]]+/, "", line)
            sub(/[[:space:]]+$/, "", line)
            if (pct >= 10 && pct <= 99 && line != "" && line != "unknown") {
                if (!(line in seen)) {
                    order[++n] = line
                    seen[line] = 1
                }
                rules[line] = pct
            }
        }
        END {
            for (i = 1; i <= n; i++) {
                app = order[i]
                print rules[app] " " app
            }
        }
    \047 "$DB_FILE" > "${DB_FILE}.clean.$$" && mv "${DB_FILE}.clean.$$" "$DB_FILE"
}
get_saved_pct() {
    local target_app="$1"
    awk -v app="$target_app" \047
        /^[0-9]+[[:space:]]+.+/ {
            pct = $1
            sub(/^[0-9]+[[:space:]]+/, "", $0)
            if ($0 == app) val = pct
        }
        END { if (val != "") print val }
    \047 "$DB_FILE"
}
change_opacity() {
    exec 8>"$LOCK_WHEEL"
    flock 8
    [ ! -f "$ACTIVE_FILE" ] && exit 0
    read -r CON_ID PCT APP_NAME < "$ACTIVE_FILE"
    if ! [[ "$CON_ID" =~ ^[0-9]+$ ]] || ! [[ "$PCT" =~ ^[0-9]+$ ]] || [ -z "$APP_NAME" ]; then
        exit 0
    fi
    case "$1" in
        up)    PCT=$((PCT + 1)) ;;
        down)  PCT=$((PCT - 1)) ;;
        reset) PCT=100 ;;
    esac
    [ "$PCT" -gt 100 ] && PCT=100
    [ "$PCT" -lt 10 ] && PCT=10
    echo "$CON_ID $PCT $APP_NAME" > "${ACTIVE_FILE}.$$"
    mv "${ACTIVE_FILE}.$$" "$ACTIVE_FILE"
    awk -v app="$APP_NAME" \047
        /^[0-9]+[[:space:]]+[^[:space:]].*$/ {
            pct = $1 + 0
            line = $0
            sub(/^[0-9]+[[:space:]]+/, "", line)
            sub(/[[:space:]]+$/, "", line)
            if (pct >= 10 && pct <= 99 && line != "" && line != "unknown" && line != app) {
                print pct " " line
            }
        }
    \047 "$DB_FILE" > "${DB_FILE}.$$"
    if [ "$PCT" -ne 100 ] && [ "$APP_NAME" != "unknown" ]; then
        echo "$PCT $APP_NAME" >> "${DB_FILE}.$$"
    fi
    mv "${DB_FILE}.$$" "$DB_FILE"
    OPACITY=$(pct_to_float "$PCT")
    if [ "$APP_NAME" != "unknown" ]; then
        SAFE_APP=$(printf \047%s\047 "$APP_NAME" | sed \047s/[.[\0134*^$()+?{|]/\0134\0134&/g\047)
        if [ -n "$SAFE_APP" ]; then
            swaymsg -q "[app_id=\0134"^${SAFE_APP}$\0134"] opacity set $OPACITY" 2>/dev/null
            swaymsg -q "[class=\0134"^${SAFE_APP}$\0134"] opacity set $OPACITY" 2>/dev/null
        fi
    fi
    swaymsg -q "[con_id=$CON_ID] opacity set $OPACITY"
    notify-send -a "Sway" -t 1500 \0134
        -h string:synchronous:sway_opacity \0134
        -h string:x-canonical-private-synchronous:sway_opacity \0134
        -h int:value:"$PCT" \0134
        "Прозрачность ($APP_NAME): ${PCT}%"
}
run_daemon() {
    if [ -f "$DAEMON_PID_FILE" ]; then
        OLD_PID=$(cat "$DAEMON_PID_FILE")
        [ -n "$OLD_PID" ] && kill "$OLD_PID" 2>/dev/null
    fi
    echo $$ > "$DAEMON_PID_FILE"
    sanitize_db
    sleep 0.5
    while read -r pct app; do
        if ! [[ "$pct" =~ ^[0-9]+$ ]] || [ -z "$app" ] || [ "$app" = "unknown" ]; then
            continue
        fi
        op=$(pct_to_float "$pct")
        SAFE_APP=$(printf \047%s\047 "$app" | sed \047s/[.[\0134*^$()+?{|]/\0134\0134&/g\047)
        [ -z "$SAFE_APP" ] && continue
        swaymsg -q "[app_id=\0134"^${SAFE_APP}$\0134"] opacity set $op" 2>/dev/null
        swaymsg -q "[class=\0134"^${SAFE_APP}$\0134"] opacity set $op" 2>/dev/null
    done < "$DB_FILE"
    swaymsg -t subscribe -m \047["window"]\047 | jq --unbuffered -r \047
        select(.change == "new") | 
        "\0134(.container.id) \0134(.container.app_id // .container.window_properties.class // "unknown")"
    \047 | while read -r con_id app_name; do
        [ -z "$app_name" ] || [ "$app_name" = "unknown" ] && continue
        saved_pct=$(get_saved_pct "$app_name")

        if [[ "$saved_pct" =~ ^[0-9]+$ ]]; then
            op=$(pct_to_float "$saved_pct")
            swaymsg -q "[con_id=$con_id] opacity set $op"
        fi
    done
}
case "$1" in
    up|down|reset)
        change_opacity "$1"
        exit 0
        ;;
    daemon)
        run_daemon
        exit 0
        ;;
    clean)
        sanitize_db
        exit 0
        ;;
esac
exec 9>"$LOCK_SELECT"
if ! flock -n 9; then
    exit 0
fi
sanitize_db
swaymsg -q \047[con_mark="_opacity_target"] unmark _opacity_target, border normal\047
WINDOWS=$(swaymsg -t get_tree | jq -r \047
    .. | select(.pid? and .visible?) | 
    "\0134(.rect.x),\0134(.rect.y) \0134(.rect.width)x\0134(.rect.height) \0134(.id) \0134(.app_id // .window_properties.class // "unknown")"
\047)
SELECTED=$(echo "$WINDOWS" | awk \047{print $1, $2}\047 | slurp -r -b \047#00000088\047 -c \047#ff5555ff\047 -w 3)
[ -z "$SELECTED" ] && exit 0
MATCH=$(echo "$WINDOWS" | grep -F "$SELECTED" | head -n1)
CON_ID=$(echo "$MATCH" | awk \047{print $3}\047)
APP_NAME=$(echo "$MATCH" | cut -d\047 \047 -f4-)
[ -z "$CON_ID" ] && exit 0
[ -z "$APP_NAME" ] && APP_NAME="unknown"
CUR_PCT=$(get_saved_pct "$APP_NAME")
[ -z "$CUR_PCT" ] && CUR_PCT=100
echo "$CON_ID $CUR_PCT $APP_NAME" > "${ACTIVE_FILE}.$$"
mv "${ACTIVE_FILE}.$$" "$ACTIVE_FILE"
swaymsg -q "[con_id=$CON_ID] mark --add _opacity_target, border pixel 4"
swaymsg -q mode "opacity_mode"
notify-send -a "Sway" -t 2000 \0134
    -h string:synchronous:sway_opacity \0134
    -h string:x-canonical-private-synchronous:sway_opacity \0134
    -h int:value:"$CUR_PCT" \0134
    "Прозрачность ($APP_NAME): ${CUR_PCT}%" "Крутите колесо мыши (ЛКМ / Esc — выход)"' | tee /mnt/home/"$username"/.config/sway/scripts/wheel_opacity.sh /mnt/root/.config/sway/scripts/wheel_opacity.sh
#
#Создание скрипта выводящего информацию об окне.
echo -e "\033[36mСоздание скрипта выводящего информацию об окне.\033[0m"
echo -e '#!/usr/bin/env bash
LOCK_FILE="$HOME/.config/sway/scripts/win_info.lock"
exec 9>"$LOCK_FILE"
if ! flock -n 9; then
    exit 0
fi
# 1. Выбор окна через slurp с темным фоном и яркой рамкой
TREE=$(swaymsg -t get_tree)
RECT=$(echo "$TREE" | jq -r \047
    .. | select(.pid? and .visible?) | 
    "\0134(.rect.x),\0134(.rect.y) \0134(.rect.width)x\0134(.rect.height)"
\047 | slurp -r -b \047#00000088\047 -c \047#00e5ffff\047 -w 3)
[ -z "$RECT" ] && exit 0
# 2. Извлечение данных об окне
WIN_JSON=$(echo "$TREE" | jq -c --arg rect "$RECT" \047
    .. | select(.pid? and .visible? and "\0134(.rect.x),\0134(.rect.y) \0134(.rect.width)x\0134(.rect.height)" == $rect)
\047 | head -n1)
[ -z "$WIN_JSON" ] && exit 0
CON_ID=$(echo "$WIN_JSON" | jq -r \047.id\047)
PID=$(echo "$WIN_JSON" | jq -r \047.pid\047)
NAME=$(echo "$WIN_JSON" | jq -r \047.name // "—"\047)
APP_ID=$(echo "$WIN_JSON" | jq -r \047.app_id // empty\047)
X_CLASS=$(echo "$WIN_JSON" | jq -r \047.window_properties.class // empty\047)
X_INST=$(echo "$WIN_JSON" | jq -r \047.window_properties.instance // empty\047)
TYPE=$([ -n "$APP_ID" ] && echo "Wayland (нативный)" || echo "XWayland")
ID_LABEL=${APP_ID:-$X_CLASS}
FLOATING=$(echo "$WIN_JSON" | jq -r \047if .type == "floating_con" then "да" else "нет" end\047)
FOCUSED=$(echo "$WIN_JSON" | jq -r \047if .focused then "да" else "нет" end\047)
OPACITY=$(echo "$WIN_JSON" | jq -r \047((.opacity // 1) * 100 | round)\047)
MARKS=$(echo "$WIN_JSON" | jq -r \047.marks | if length > 0 then join(", ") else "нет" end\047)
# 3. Информация о процессе и содержимом окна
EXE_PATH=$(readlink -f "/proc/$PID/exe" 2>/dev/null || echo "недоступно")
CMDLINE=$(tr \047\01340\047 \047 \047 < "/proc/$PID/cmdline" 2>/dev/null | sed \047s/ $//\047)
CHILDREN=$(pgrep -P "$PID" -a 2>/dev/null | awk \047{$1=""; sub(/^ /, ""); print "  └─ " $0}\047)
# 4. Карточка вывода
INFO=$(cat <<EOF
════════════════════════════════════════════════════════
  ИНФОРМАЦИЯ ОБ ОКНЕ (Sway Inspector)
════════════════════════════════════════════════════════
  Заголовок:      $NAME
  Приложение:     ${ID_LABEL:-unknown}${X_INST:+ ($X_INST)}
  Протокол:       $TYPE
  Container ID:   $CON_ID
  Геометрия:      $RECT
  Плавающее:      $FLOATING  |  В фокусе: $FOCUSED
  Прозрачность:   ${OPACITY}%  |  Метки: $MARKS
────────────────────────────────────────────────────────
  ПРОЦЕСС И СОДЕРЖИМОЕ ОКНА
────────────────────────────────────────────────────────
  PID:            $PID
  Бинарник:       $EXE_PATH
  Команда:        ${CMDLINE:-—}
${CHILDREN:+  Внутри окна:\0134n$CHILDREN}
════════════════════════════════════════════════════════
  (Отчёт скопирован в буфер обмена)
EOF
)
# Снимаем блокировку перед запуском фонового wl-copy и терминала
exec 9>&-
command -v wl-copy >/dev/null && printf \047%b\0134n\047 "$INFO" | wl-copy
# Обычный запуск foot, закрытие строго по Enter
foot --title="Window Inspector" -e bash -c "
    printf \047%b\0134n\0134n\047 $(printf \047%q\047 "$INFO")
    read -r -p \047  Нажмите Enter для закрытия...\047
"' | tee /mnt/home/"$username"/.config/sway/scripts/window_info.sh /mnt/root/.config/sway/scripts/window_info.sh
#
#Создание конфига Polybar (Панель рабочего стола).
echo -e "\033[36mСоздание конфига Polybar (Панель рабочего стола).\033[0m"
echo -e '[
    // ==========================================
    //   ВЕРХНЯЯ ПАНЕЛЬ (UPBAR)
    // ==========================================
    {
        "layer": "top",
        "position": "top",
        "height": '$((font*3))',
        "spacing": 2,
        "modules-left": [
            "custom/jgmenu",
            "custom/inetbrowser",
            "custom/filebrowser",
            "custom/libreoffice",
            "custom/xed",
            "custom/calculator",
            "custom/kolourpaint",
            "custom/kamoso",
            "custom/skanlite"
        ],
        "modules-center": [ "sway/window" ],
        "modules-right": [
            "custom/time",
            "custom/date",
            "custom/sep#1",
            "custom/volume",
            "custom/sep#1",
            "custom/printscreen",
            "custom/rotate",
            "custom/help",
            "custom/poweroff"
        ],
        "custom/sep#1": { "format": "<span foreground=\0134"#f92b2b\0134"> ☭ </span>", "tooltip": false, "tooltip-format": "" },
        "custom/sep#2": { "format": "<span foreground=\0134"#f92b2b\0134"> ☭ </span>", "tooltip": false, "tooltip-format": "" },
        "custom/jgmenu": {
            "exec": "~/.config/waybar/scripts/loop.sh jgmenu 3600 sh -c \047[ -f /tmp/wb_flash_jgmenu ] && cls=\0134"[\0134\0134\0134"flash\0134\0134\0134"]\0134" || cls=\0134"[]\0134"; printf \0134"{\0134\0134\0134"text\0134\0134\0134": \0134\0134\0134"<span font_family=\0134\0134x27Stalinist One\0134\0134x27> Arch Linux ☭ </span>\0134\0134\0134", \0134\0134\0134"class\0134\0134\0134": %s}\0134\0134n\0134" \0134"$cls\0134"\047",
            "return-type": "json",
            "tooltip": true,
            "tooltip-format": "ЛКМ: меню приложений (xfce4-appfinder)\0134nПКМ: о системе (Arch Linux)",
            "on-click": "~/.config/waybar/scripts/click.sh jgmenu bash -c \047if pgrep -x xfce4-appfinder >/dev/null; then pkill -x xfce4-appfinder; exit 0; fi; swaymsg -q focus_follows_mouse no; (sleep 0.25; swaymsg -t subscribe \0134"[\0134\0134\0134"window\0134\0134\0134", \0134\0134\0134"workspace\0134\0134\0134"]\0134" | while read -r e; do echo \0134"$e\0134" | grep -qE \0134"\0134\0134\0134"change\0134\0134\0134":\0134\0134s*\0134\0134\0134"(focus|init)\0134\0134\0134"\0134" && pkill -x xfce4-appfinder && break; done) & W=$!; xfce4-appfinder --disable-server; swaymsg -q focus_follows_mouse yes; kill $W 2>/dev/null\047",
            "on-click-right": "~/.config/waybar/scripts/click.sh jgmenu ${TERMINAL:-foot} -e sh -c \047command -v fastfetch >/dev/null && fastfetch; printf \0134"=== Дополнительно ===\0134\0134n\0134"; sway -v; waybar -v; printf \0134"Пакетов pacman: %s (внешних/AUR: %s)\0134\0134n\0134" \0134"$(pacman -Qq | wc -l)\0134" \0134"$(pacman -Qmq | wc -l)\0134"; df -h / | awk \0134"NR==2{printf \0134\0134\0134"Корень (/): %s / %s (%s)\0134\0134n\0134\0134\0134", \0134\0134$3, \0134\0134$2, \0134\0134$5}\0134"; printf \0134"\0134\0134nНажмите Enter для выхода...\0134"; read _\047"
        },
        "custom/inetbrowser": {
            "exec": "~/.config/waybar/scripts/loop.sh inet 3600 sh -c \047[ -f /tmp/wb_flash_inet ] && cls=\0134"[\0134\0134\0134"flash\0134\0134\0134"]\0134" || cls=\0134"[]\0134"; printf \0134"{\0134\0134\0134"text\0134\0134\0134": \0134\0134\0134"🌐\0134\0134\0134", \0134\0134\0134"class\0134\0134\0134": %s}\0134\0134n\0134" \0134"$cls\0134"\047",
            "return-type": "json",
            "tooltip": true,
            "tooltip-format": "ЛКМ: браузер (или URL/HTML из буфера)\0134nПКМ: lynx (или URL/HTML из буфера)",
            "on-click": "~/.config/waybar/scripts/click.sh inet sh -c \047t=$(~/.config/waybar/scripts/clip_path.sh web); xdg-open \0134"${t:-about:blank}\0134"\047",
            "on-click-right": "~/.config/waybar/scripts/click.sh inet sh -c \047t=$(~/.config/waybar/scripts/clip_path.sh web); ${TERMINAL:-foot} -e lynx ${t:+\0134"$t\0134"}\047"
        },
        "custom/filebrowser": {
            "exec": "~/.config/waybar/scripts/loop.sh fm 3600 sh -c \047[ -f /tmp/wb_flash_fm ] && cls=\0134"[\0134\0134\0134"flash\0134\0134\0134"]\0134" || cls=\0134"[]\0134"; printf \0134"{\0134\0134\0134"text\0134\0134\0134": \0134\0134\0134"🗂\0134\0134\0134", \0134\0134\0134"class\0134\0134\0134": %s}\0134\0134n\0134" \0134"$cls\0134"\047",
            "return-type": "json",
            "tooltip": true,
            "tooltip-format": "ЛКМ: nemo (или путь из буфера)\0134nПКМ: mc (или путь из буфера)",
            "on-click": "~/.config/waybar/scripts/click.sh fm sh -c \047p=$(~/.config/waybar/scripts/clip_path.sh); nemo ${p:+\0134"$p\0134"}\047",
            "on-click-right": "~/.config/waybar/scripts/click.sh fm sh -c \047p=$(~/.config/waybar/scripts/clip_path.sh); [ -f \0134"$p\0134" ] && p=$(dirname \0134"$p\0134"); ${TERMINAL:-foot} -e mc ${p:+\0134"$p\0134"}\047"
        },
        "custom/libreoffice": {
            "exec": "~/.config/waybar/scripts/loop.sh lo 3600 sh -c \047[ -f /tmp/wb_flash_lo ] && cls=\0134"[\0134\0134\0134"flash\0134\0134\0134"]\0134" || cls=\0134"[]\0134"; printf \0134"{\0134\0134\0134"text\0134\0134\0134": \0134\0134\0134"🗋\0134\0134\0134", \0134\0134\0134"class\0134\0134\0134": %s}\0134\0134n\0134" \0134"$cls\0134"\047",
            "return-type": "json",
            "tooltip": true,
            "tooltip-format": "ЛКМ: LibreOffice (или документ из буфера)\0134nПКМ: glow (или документ из буфера)",
            "on-click": "~/.config/waybar/scripts/click.sh lo sh -c \047p=$(~/.config/waybar/scripts/clip_path.sh doc); libreoffice ${p:+\0134"$p\0134"}\047",
            "on-click-right": "~/.config/waybar/scripts/click.sh lo sh -c \047p=$(~/.config/waybar/scripts/clip_path.sh doc); ${TERMINAL:-foot} -e glow -p ${p:+\0134"$p\0134"}\047"
        },
        "custom/xed": {
            "exec": "~/.config/waybar/scripts/loop.sh xed 3600 sh -c \047[ -f /tmp/wb_flash_xed ] && cls=\0134"[\0134\0134\0134"flash\0134\0134\0134"]\0134" || cls=\0134"[]\0134"; printf \0134"{\0134\0134\0134"text\0134\0134\0134": \0134\0134\0134"📃\0134\0134\0134", \0134\0134\0134"class\0134\0134\0134": %s}\0134\0134n\0134" \0134"$cls\0134"\047",
            "return-type": "json",
            "tooltip": true,
            "tooltip-format": "ЛКМ: xed (или текстовый файл из буфера)\0134nПКМ: nano (или текстовый файл из буфера)",
            "on-click": "~/.config/waybar/scripts/click.sh xed sh -c \047p=$(~/.config/waybar/scripts/clip_path.sh text); xed ${p:+\0134"$p\0134"}\047",
            "on-click-right": "~/.config/waybar/scripts/click.sh xed sh -c \047p=$(~/.config/waybar/scripts/clip_path.sh text); ${TERMINAL:-foot} -e nano ${p:+\0134"$p\0134"}\047"
        },
        "custom/calculator": {
            "exec": "~/.config/waybar/scripts/loop.sh calc 3600 sh -c \047[ -f /tmp/wb_flash_calc ] && cls=\0134"[\0134\0134\0134"flash\0134\0134\0134"]\0134" || cls=\0134"[]\0134"; printf \0134"{\0134\0134\0134"text\0134\0134\0134": \0134\0134\0134"🖩\0134\0134\0134", \0134\0134\0134"class\0134\0134\0134": %s}\0134\0134n\0134" \0134"$cls\0134"\047",
            "return-type": "json",
            "tooltip": true,
            "tooltip-format": "ЛКМ: калькулятор (kalgebra)\0134nПКМ: консольный калькулятор (bc)",
            "on-click": "~/.config/waybar/scripts/click.sh calc kalgebra",
            "on-click-right": "~/.config/waybar/scripts/click.sh calc ${TERMINAL:-foot} -e bc -lq"
        },
        "custom/kolourpaint": {
            "exec": "~/.config/waybar/scripts/loop.sh paint 3600 sh -c \047[ -f /tmp/wb_flash_paint ] && cls=\0134"[\0134\0134\0134"flash\0134\0134\0134"]\0134" || cls=\0134"[]\0134"; printf \0134"{\0134\0134\0134"text\0134\0134\0134": \0134\0134\0134"🎨\0134\0134\0134", \0134\0134\0134"class\0134\0134\0134": %s}\0134\0134n\0134" \0134"$cls\0134"\047",
            "return-type": "json",
            "tooltip": true,
            "tooltip-format": "ЛКМ: kolourpaint (или картинка из буфера)\0134nПКМ: просмотр картинки в терминале (catimg)",
            "on-click": "~/.config/waybar/scripts/click.sh paint sh -c \047p=$(~/.config/waybar/scripts/clip_path.sh image); kolourpaint ${p:+\0134"$p\0134"}\047",
            "on-click-right": "~/.config/waybar/scripts/click.sh paint sh -c \047p=$(~/.config/waybar/scripts/clip_path.sh image); [ -n \0134"$p\0134" ] && ${TERMINAL:-foot} -e sh -c \0134"catimg \0134\0134\0134"\0134\0134$1\0134\0134\0134"; printf \0134\0134\0134"\0134\0134\0134\0134nНажмите Enter для выхода...\0134\0134\0134"; read _\0134" _ \0134"$p\0134" || notify-send \0134"KolourPaint\0134" \0134"Скопируйте файл изображения в Nemo\0134"\047"
        },
        "custom/kamoso": {
            "exec": "~/.config/waybar/scripts/loop.sh cam 3600 sh -c \047[ -f /tmp/wb_flash_cam ] && cls=\0134"[\0134\0134\0134"flash\0134\0134\0134"]\0134" || cls=\0134"[]\0134"; printf \0134"{\0134\0134\0134"text\0134\0134\0134": \0134\0134\0134"📸\0134\0134\0134", \0134\0134\0134"class\0134\0134\0134": %s}\0134\0134n\0134" \0134"$cls\0134"\047",
            "return-type": "json",
            "tooltip": true,
            "tooltip-format": "ЛКМ: веб-камера (kamoso)\0134nПКМ: камера в терминале (mpv)",
            "on-click": "~/.config/waybar/scripts/click.sh cam kamoso",
            "on-click-right": "~/.config/waybar/scripts/click.sh cam ${TERMINAL:-foot} -e mpv --vo=tct av://v4l2:/dev/video0"
        },
        "custom/skanlite": {
            "exec": "~/.config/waybar/scripts/loop.sh scan 3600 sh -c \047[ -f /tmp/wb_flash_scan ] && cls=\0134"[\0134\0134\0134"flash\0134\0134\0134"]\0134" || cls=\0134"[]\0134"; printf \0134"{\0134\0134\0134"text\0134\0134\0134": \0134\0134\0134"🖨️\0134\0134\0134", \0134\0134\0134"class\0134\0134\0134": %s}\0134\0134n\0134" \0134"$cls\0134"\047",
            "return-type": "json",
            "tooltip": true,
            "tooltip-format": "ЛКМ: сканер (skanlite)\0134nПКМ: быстрый скан (scanimage)",
            "on-click": "~/.config/waybar/scripts/click.sh scan skanlite",
            "on-click-right": "~/.config/waybar/scripts/click.sh scan sh -c \047out=~/Pictures/scan_$(date +%Y%m%d_%H%M%S).png; scanimage --format=png > \0134"$out\0134" && notify-send \0134"Сканер\0134" \0134"Сохранено: $out\0134" || notify-send \0134"Сканер\0134" \0134"Сканер не найден\0134"\047"
        },
        "sway/window": {
            "format": "<span foreground=\0134"#f92b2b\0134">☭</span> {app_id} <span foreground=\0134"#f92b2b\0134">➤</span> {title} <span foreground=\0134"#f92b2b\0134">☭</span>",
            "max-length": '$((font*8))',
            "rewrite": {
                "^<span[^>]*>☭</span>  <span[^>]*>➤</span>  <span[^>]*>☭</span>$": "",
                "(.*) — Mozilla Firefox": "$1",
                "(.*) - Chromium": "$1"
            }
        },
        "custom/time": {
            "exec": "~/.config/waybar/scripts/loop.sh time 1 sh -c \047[ -f /tmp/wb_flash_time ] && cls=\0134"[\0134\0134\0134"flash\0134\0134\0134"]\0134" || cls=\0134"[]\0134"; printf \0134"{\0134\0134\0134"text\0134\0134\0134": \0134\0134\0134"%s\0134\0134\0134", \0134\0134\0134"class\0134\0134\0134": %s}\0134\0134n\0134" \0134"$(date +%X)\0134" \0134"$cls\0134"\047",
            "return-type": "json",
            "tooltip": true,
            "tooltip-format": "ЛКМ: часы (kclock)\0134nПКМ: скопировать дату и время",
            "on-click": "~/.config/waybar/scripts/click.sh time kclock",
            "on-click-right": "~/.config/waybar/scripts/click.sh time sh -c \047ts=$(date \0134"+%x %X\0134"); printf \0134"%s\0134" \0134"$ts\0134" | wl-copy && notify-send \0134"Время\0134" \0134"Скопировано: $ts\0134"\047"
        },
        "custom/date": {
            "exec": "~/.config/waybar/scripts/loop.sh date 60 sh -c \047[ -f /tmp/wb_flash_date ] && cls=\0134"[\0134\0134\0134"flash\0134\0134\0134"]\0134" || cls=\0134"[]\0134"; txt=$(date \0134"+%A, %d %B %Y (%V)\0134" | awk \0134"{print toupper(substr(\0134\0134$0,1,1)) substr(\0134\0134$0,2)}\0134"); printf \0134"{\0134\0134\0134"text\0134\0134\0134": \0134\0134\0134"%s\0134\0134\0134", \0134\0134\0134"class\0134\0134\0134": %s}\0134\0134n\0134" \0134"$txt\0134" \0134"$cls\0134"\047",
            "return-type": "json",
            "tooltip": true,
            "tooltip-format": "ЛКМ: календарь (calindori)\0134nПКМ: календарь на 3 месяца (cal)",
            "on-click": "~/.config/waybar/scripts/click.sh date calindori",
            "on-click-right": "~/.config/waybar/scripts/click.sh date ${TERMINAL:-foot} -e sh -c \047cal -3 -m; printf \0134"\0134\0134nНажмите Enter для выхода...\0134"; read _\047"
        },
        "custom/volume": {
            "exec": "~/.config/waybar/scripts/loop.sh vol 1 ~/.config/waybar/scripts/volume.sh",
            "return-type": "json",
            "tooltip": true,
            "tooltip-format": "ЛКМ: выкл/вкл звук\0134nПКМ: микшер (pavucontrol-qt)\0134nКолесо: громкость ±5%",
            "on-click": "~/.config/waybar/scripts/click.sh vol ~/.config/waybar/scripts/volume.sh toggle",
            "on-click-right": "~/.config/waybar/scripts/click.sh vol pavucontrol-qt",
            "on-scroll-up": "~/.config/waybar/scripts/volume.sh up",
            "on-scroll-down": "~/.config/waybar/scripts/volume.sh down"
        },
        "custom/rotate": {
            "exec": "~/.config/waybar/scripts/loop.sh rot 3600 ~/.config/waybar/scripts/monitor-sensor.sh status",
            "return-type": "json",
            "tooltip": true,
            "on-click": "~/.config/waybar/scripts/click.sh rot ~/.config/waybar/scripts/monitor-sensor.sh cw",
            "on-click-right": "~/.config/waybar/scripts/click.sh rot ~/.config/waybar/scripts/monitor-sensor.sh toggle-lock"
        },
        "custom/printscreen": {
            "exec": "~/.config/waybar/scripts/loop.sh prt 3600 sh -c \047[ -f /tmp/wb_flash_prt ] && cls=\0134"[\0134\0134\0134"flash\0134\0134\0134"]\0134" || cls=\0134"[]\0134"; printf \0134"{\0134\0134\0134"text\0134\0134\0134": \0134\0134\0134"⎙\0134\0134\0134", \0134\0134\0134"class\0134\0134\0134": %s}\0134\0134n\0134" \0134"$cls\0134"\047",
            "return-type": "json",
            "tooltip": true,
            "tooltip-format": "ЛКМ: снимок области (grim + swappy)\0134nПКМ: снимок всего экрана",
            "on-click": "~/.config/waybar/scripts/click.sh prt sh -c \047g=$(slurp) && grim -g \0134"$g\0134" - | swappy -f - && canberra-gtk-play -i screen-capture\047",
            "on-click-right": "~/.config/waybar/scripts/click.sh prt sh -c \047grim - | swappy -f - && canberra-gtk-play -i screen-capture\047"
        },
        "custom/help": {
            "exec": "~/.config/waybar/scripts/loop.sh help 3600 sh -c \047[ -f /tmp/wb_flash_help ] && cls=\0134"[\0134\0134\0134"flash\0134\0134\0134"]\0134" || cls=\0134"[]\0134"; printf \0134"{\0134\0134\0134"text\0134\0134\0134": \0134\0134\0134"🛈\0134\0134\0134", \0134\0134\0134"class\0134\0134\0134": %s}\0134\0134n\0134" \0134"$cls\0134"\047",
            "return-type": "json",
            "tooltip": true,
            "tooltip-format": "ЛКМ: справка по SwayWM\0134nПКМ: man-страницы по локали",
            "on-click": "~/.config/waybar/scripts/click.sh help bash ~/.config/wofi/scripts/menu_help.sh",
            "on-click-right": "~/.config/waybar/scripts/click.sh help ~/.config/waybar/scripts/man_help.sh"
        },
        "custom/poweroff": {
            "exec": "~/.config/waybar/scripts/loop.sh pwr 3600 sh -c \047[ -f /tmp/wb_flash_pwr ] && cls=\0134"[\0134\0134\0134"flash\0134\0134\0134"]\0134" || cls=\0134"[]\0134"; printf \0134"{\0134\0134\0134"text\0134\0134\0134": \0134\0134\0134"⏻\0134\0134\0134", \0134\0134\0134"class\0134\0134\0134": %s}\0134\0134n\0134" \0134"$cls\0134"\047",
            "return-type": "json",
            "tooltip": true,
            "tooltip-format": "ЛКМ: выход / перезагрузка / выключение\0134nПКМ: перезагрузить Sway и Waybar",
            "on-click": "~/.config/waybar/scripts/click.sh pwr bash ~/.config/wofi/scripts/menu_power.sh",
            "on-click-right": "~/.config/waybar/scripts/click.sh pwr sh -c \047swaymsg reload && notify-send \0134"Sway / Waybar\0134" \0134"Конфигурация перезагружена\0134"\047"
        }
    },
    // ==========================================
    //   НИЖНЯЯ ПАНЕЛЬ (DOWNBAR)
    // ==========================================
    {
        "layer": "top",
        "position": "bottom",
        "height": '$((font*3))',
        "spacing": 0,
        "modules-left": [
            "sway/workspaces"
        ],
        "modules-right": [
            "custom/cpu",
            "custom/sep#3",
            "custom/memory",
            "custom/sep#4",
            "custom/netline",
            "custom/sep#5",
            "custom/lang",
            "custom/kbd",
            "custom/sep#6",
            "tray",
            "custom/sep#7",
            "custom/battery"
        ],
        "custom/sep#3": { "format": "<span foreground=\0134"#f92b2b\0134"> ☭ </span>", "tooltip": false, "tooltip-format": "" },
        "custom/sep#4": { "format": "<span foreground=\0134"#f92b2b\0134"> ☭ </span>", "tooltip": false, "tooltip-format": "" },
        "custom/sep#5": { "format": "<span foreground=\0134"#f92b2b\0134"> ☭ </span>", "tooltip": false, "tooltip-format": "" },
        "custom/sep#6": { "format": "<span foreground=\0134"#f92b2b\0134"> ☭ </span>", "tooltip": false, "tooltip-format": "" },
        "custom/sep#7": { "format": "<span foreground=\0134"#f92b2b\0134"> ☭ </span>", "tooltip": false, "tooltip-format": "" },
        "sway/workspaces": {
            "disable-scroll": false,
            "all-outputs": true,
            "format": "{icon}",
            "format-icons": {
                "1": "🏠",
                "2": "🌍",
                "3": "🎮"
            },
            "persistent-workspaces": {
                "1": [],
                "2": [],
                "3": []
            }
        },
        "custom/cpu": {
            "exec": "~/.config/waybar/scripts/loop.sh cpu 2 ~/.config/waybar/scripts/cpu.sh",
            "return-type": "json",
            "tooltip": true,
            "on-click": "~/.config/waybar/scripts/click.sh cpu ${TERMINAL:-foot} -e htop -s PERCENT_CPU",
            "on-click-right": "~/.config/waybar/scripts/click.sh cpu ${TERMINAL:-foot} -e sh -c \047ps -eo pid,pcpu,time,comm --sort=-pcpu | awk \0134"NR==1{printf \0134\0134\0134"%-7s %-6s %-10s %s\0134\0134\0134\0134n--------------------------------------\0134\0134\0134\0134n\0134\0134\0134", \0134\0134\0134"PID\0134\0134\0134", \0134\0134\0134"%CPU\0134\0134\0134", \0134\0134\0134"TIME\0134\0134\0134", \0134\0134\0134"PROCESS\0134\0134\0134"; next} NR<=11{printf \0134\0134\0134"%-7s %-6s %-10s %s\0134\0134\0134\0134n\0134\0134\0134", \0134\0134$1, \0134\0134$2\0134\0134\0134"%\0134\0134\0134", \0134\0134$3, \0134\0134$4}\0134"; printf \0134"\0134\0134nНажмите Enter для выхода...\0134"; read _\047"
        },
        "custom/memory": {
            "exec": "~/.config/waybar/scripts/loop.sh mem 3 ~/.config/waybar/scripts/memory.sh",
            "return-type": "json",
            "tooltip": true,
            "on-click": "~/.config/waybar/scripts/click.sh mem ${TERMINAL:-foot} -e htop -s PERCENT_MEM",
            "on-click-right": "~/.config/waybar/scripts/click.sh mem ${TERMINAL:-foot} -e sh -c \047ps -eo pid,pmem,rss,comm --sort=-rss | awk \0134"NR==1{printf \0134\0134\0134"%-7s %-6s %-10s %s\0134\0134\0134\0134n--------------------------------------\0134\0134\0134\0134n\0134\0134\0134", \0134\0134\0134"PID\0134\0134\0134", \0134\0134\0134"%MEM\0134\0134\0134", \0134\0134\0134"RAM\0134\0134\0134", \0134\0134\0134"PROCESS\0134\0134\0134"; next} NR<=11{printf \0134\0134\0134"%-7s %-6s %7.1f MiB %s\0134\0134\0134\0134n\0134\0134\0134", \0134\0134$1, \0134\0134$2\0134\0134\0134"%\0134\0134\0134", \0134\0134$3/1024, \0134\0134$4}\0134"; printf \0134"\0134\0134nНажмите Enter для выхода...\0134"; read _\047"
        },
        "custom/netline": {
            "exec": "~/.config/waybar/scripts/loop.sh net 3 ~/.config/waybar/scripts/netline.sh",
            "return-type": "json",
            "tooltip": true,
            "tooltip-format": "ЛКМ: скопировать IP и сменить LAN/WAN\0134nПКМ: слушающие порты (ss)",
            "on-click": "~/.config/waybar/scripts/click.sh net ~/.config/waybar/scripts/netline.sh toggle",
            "on-click-right": "~/.config/waybar/scripts/click.sh net ${TERMINAL:-foot} -e sh -c \047ss -tulnp | awk \0134"NR==1{printf \0134\0134\0134"%-6s %-24s %s\0134\0134\0134\0134n--------------------------------------------------\0134\0134\0134\0134n\0134\0134\0134", \0134\0134\0134"PROTO\0134\0134\0134", \0134\0134\0134"LOCAL ADDRESS:PORT\0134\0134\0134", \0134\0134\0134"PROCESS\0134\0134\0134"; next} {proc=\0134\0134$7; gsub(/users:\0134\0134(\0134\0134(|\0134\0134)\0134\0134)/, \0134\0134\0134"\0134\0134\0134", proc); printf \0134\0134\0134"%-6s %-24s %s\0134\0134\0134\0134n\0134\0134\0134", \0134\0134$1, \0134\0134$5, (proc?proc:\0134\0134\0134"-\0134\0134\0134")}\0134"; printf \0134"\0134\0134nНажмите Enter для выхода...\0134"; read _\047"
        },
        "custom/lang": {
            "exec": "~/.config/waybar/scripts/loop.sh lang 1 ~/.config/waybar/scripts/lang.sh",
            "return-type": "json",
            "tooltip": true,
            "tooltip-format": "ЛКМ: переключить раскладку\0134nПКМ: экранная клавиатура",
            "on-click": "~/.config/waybar/scripts/click.sh lang swaymsg input type:keyboard xkb_switch_layout next",
            "on-click-right": "~/.config/waybar/scripts/click.sh lang ~/.config/waybar/scripts/toggle_osk.sh"
        },
        "custom/kbd": {
            "exec": "~/.config/waybar/scripts/loop.sh kbd 1 ~/.config/waybar/scripts/kbd.sh",
            "return-type": "json",
            "tooltip": true,
            "tooltip-format": "ЛКМ: Caps Lock\0134nПКМ: Num Lock",
            "on-click": "~/.config/waybar/scripts/click.sh kbd ydotool key 58:1 58:0",
            "on-click-right": "~/.config/waybar/scripts/click.sh kbd ydotool key 69:1 69:0"
        },
        "tray": {
            "icon-size": '$((font*3/2))',
            "spacing": '$((font/2))'
        },
        "custom/battery": {
            "exec": "~/.config/waybar/scripts/loop.sh bat 5 ~/.config/waybar/scripts/battery.sh",
            "return-type": "json",
            "tooltip": true,
            "on-click": "~/.config/waybar/scripts/click.sh bat ${TERMINAL:-foot} -e sh -c \047if [ -d /sys/class/power_supply/BAT0 ] || [ -d /sys/class/power_supply/BAT1 ]; then upower -i $(upower -e | grep battery | head -n1); else printf \0134"=== Питание и система ===\0134\0134n\0134"; uptime -p; printf \0134"\0134\0134n=== Профили питания ===\0134\0134n\0134"; powerprofilesctl list 2>/dev/null || echo \0134"powerprofilesctl не установлен\0134"; printf \0134"\0134\0134n=== Устройства UPower ===\0134\0134n\0134"; upower -d | grep -E \0134"Device:|state:|online:\0134" -A1 2>/dev/null; fi; printf \0134"\0134\0134nНажмите Enter для выхода...\0134"; read _\047",
            "on-click-right": "~/.config/waybar/scripts/click.sh bat ~/.config/waybar/scripts/battery.sh --toggle"
        }
    }
]' | tee /mnt/home/"$username"/.config/waybar/config.jsonc /mnt/root/.config/waybar/config.jsonc
#
#ГЕНЕРАЦИЯ СТИЛЕЙ ОФОРМЛЕНИЯ И ПОДВЕТОК (CSS)
echo -e '/* ================= БАЗОВЫЕ НАСТРОЙКИ ================= */
* {
    border: none;
    border-radius: 0;
    font-family: "Fantasque Sans Mono", "Noto Sans Symbols", "Noto Sans Symbols2", "Noto Emoji";
    font-size: '${font}'px;
    min-height: 0;
}
window#waybar {
    background-color: #2b2b2b;
    color: #b2b2b2;
}
/* Единые отступы и прозрачная нижняя рамка для модулей */
window#waybar .module {
    padding: 0 6px;
    border-bottom: 3px solid transparent;
}
/* ================= ЗАГОЛОВОК ОКНА И АКЦЕНТЫ ================= */
window#waybar #window {
    color: #ffa500;
    font-weight: bold;
}
window#waybar #custom-jgmenu {
    color: #f92b2b;
    font-weight: bold;
}
/* Разделители */
window#waybar #custom-sep {
    padding: 0;
}
/* Единая плашка раскладки и kbd без зазоров между буквами */
window#waybar #custom-lang {
    background-color: #283544;
    color: #ffffff;
    padding: 0 4px 0 6px;
}
window#waybar #custom-kbd {
    background-color: #283544;
    padding: 0 6px 0 0;
    letter-spacing: 0;
}
/* ================= РАБОЧИЕ СТОЛЫ (ОРИГИНАЛЬНАЯ АНИМАЦИЯ) ================= */
window#waybar #workspaces {
    padding: 0;
}
#workspaces button {
    padding: 0 10px;
    background-color: transparent;
    color: #b2b2b2;
    border-right: 1px solid #f92b2b;
    border-bottom: 3px solid transparent;
}
#workspaces button.focused {
    background-color: #283544;
    color: #2bf92b;
    border-bottom: 3px solid #f92b2b;
}
#workspaces button.urgent {
    background-color: #f92b2b;
    color: #2b2b2b;
}
window#waybar #workspaces button:hover {
    color: #2bf92b;
    background-color: #283544;
    border-bottom: 3px solid #2bf92b;
}
window#waybar #workspaces button.focused:hover {
    border-bottom: 3px solid #f92b2b;
}
window#waybar #workspaces button:active {
    color: #f92b2b;
    background-color: #283544;
    border-bottom: 3px solid #f92b2b;
}
/* ================= СОСТОЯНИЯ НАГРУЗКИ И БАТАРЕИ ================= */
window#waybar #custom-cpu.warning,
window#waybar #custom-memory.warning,
window#waybar #custom-battery.warning {
    color: #ffa500;
}
window#waybar #custom-cpu.critical,
window#waybar #custom-memory.critical {
    color: #f92b2b;
    font-weight: bold;
}
window#waybar #custom-battery.charging {
    color: #2bf92b;
}
window#waybar #custom-battery.ac {
    color: #888888;
}
@keyframes blink-critical {
    to {
        background-color: #ffffff;
        color: #000000;
    }
}
window#waybar #custom-battery.critical:not(.charging) {
    background-color: #f92b2b;
    color: #ffffff;
    animation-name: blink-critical;
    animation-duration: 0.5s;
    animation-timing-function: steps(12);
    animation-iteration-count: infinite;
    animation-direction: alternate;
}
/* ================= УНИВЕРСАЛЬНАЯ КРАСНАЯ ВСПЫШКА ПО КЛИКУ ================= */
window#waybar .module.flash {
    color: #f92b2b;
    background-color: #283544;
    border-bottom: 3px solid #f92b2b;
}' | tee /mnt/home/"$username"/.config/waybar/style.css /mnt/root/.config/waybar/style.css
#
echo -e '#!/usr/bin/env bash
MOD="$1"
SEC="$2"
shift 2
PIPE="/tmp/wb_pipe_${MOD}"
rm -f "$PIPE"
mkfifo "$PIPE"
trap \047rm -f "$PIPE"\047 EXIT
exec 3<>"$PIPE"
while true; do
    "$@"
    while read -r -t 0 <&3; do read -r -t 0.01 <&3; done
    read -r -t "$SEC" <&3 || true
done' | tee /mnt/home/"$username"/.config/waybar/scripts/loop.sh /mnt/root/.config/waybar/scripts/loop.sh
#
echo -e '#!/usr/bin/env bash
MOD="$1"
shift
FLAG="/tmp/wb_flash_${MOD}"
PIPE="/tmp/wb_pipe_${MOD}"
echo "$$" > "$FLAG"
trap \047[ "$(cat "$FLAG" 2>/dev/null)" = "$$" ] && rm -f "$FLAG"\047 EXIT
[ -p "$PIPE" ] && printf \047\n\047 > "$PIPE"
sleep 0.12
if [ "$(cat "$FLAG" 2>/dev/null)" = "$$" ]; then
    rm -f "$FLAG"
    [ -p "$PIPE" ] && printf \047\0134n\047 > "$PIPE"
fi
if [ "$#" -gt 0 ]; then
    "$@"
    [ -p "$PIPE" ] && printf \047\0134n\047 > "$PIPE"
fi' | tee /mnt/home/"$username"/.config/waybar/scripts/click.sh /mnt/root/.config/waybar/scripts/click.sh
#
echo -e '#!/usr/bin/env bash
read -r _ u n s i io irq sirq _ < /proc/stat
t2=$((u+n+s+i+io+irq+sirq))
id2=$((i+io))
read -r t1 id1 < /tmp/wb_cpu_prev 2>/dev/null || { t1=$((t2-1)); id1=$id2; }
echo "$t2 $id2" > /tmp/wb_cpu_prev
dt=$((t2-t1))
[ "$dt" -gt 0 ] && pct=$(( (dt - (id2 - id1)) * 100 / dt )) || pct=0
[ "$pct" -lt 0 ] && pct=0
[ "$pct" -gt 100 ] && pct=100
la=$(awk \047{printf "%s %s %s", $1, $2, $3}\047 /proc/loadavg)
mhz=$(awk -F: \047/cpu MHz/{s+=$2; c++} END{if(c) printf "%.2f ГГц", s/c/1000; else print "—"}\047 /proc/cpuinfo)
temp=$(awk \047{printf "%.0f°C", $1/1000; exit}\047 /sys/class/hwmon/hwmon*/temp1_input 2>/dev/null || echo \047—\047)
cls=\047\047
[ "$pct" -ge 95 ] && cls=\047critical\047 || { [ "$pct" -ge 80 ] && cls=\047warning\047; }
[ -f /tmp/wb_flash_cpu ] && cls="${cls:+$cls }flash"
tip=$(printf \047Нагрузка: %s%%\0134\0134nLoad Avg: %s\0134\0134nЧастота: %s | Темп.: %s\0134\0134nЛКМ: htop (сортировка по CPU)\0134\0134nПКМ: топ-10 процессов по CPU\047 "$pct" "$la" "$mhz" "$temp")
printf \047{"text": "%d%% CPU", "tooltip": "%s", "class": "%s"}\0134n\047 "$pct" "$tip" "$cls"' | tee /mnt/home/"$username"/.config/waybar/scripts/cpu.sh /mnt/root/.config/waybar/scripts/cpu.sh
#
echo -e '#!/usr/bin/env bash
if [ "$1" = "--toggle" ]; then
    if ! pgrep -x swayidle >/dev/null; then
        cur="caffeine"
    else
        cur=$(powerprofilesctl get 2>/dev/null)
    fi
    list=$(printf "%s\0134ncaffeine" "$(powerprofilesctl list 2>/dev/null | awk -F: \047/^[* ]*[a-z-]+:/{gsub(/[* ]/,"",$1); print $1}\047)" | sed \047/^$/d\047)
    next=$(echo "$list" | awk -v c="$cur" \047found{print; exit} $0==c{found=1}\047)
    [ -z "$next" ] && next=$(echo "$list" | head -n1)
    if [ "$next" = "caffeine" ]; then
        pkill -x swayidle
        powerprofilesctl set performance 2>/dev/null
        notify-send "Профиль питания" "Активен: caffeine (без сна и блока)"
    else
        if ! pgrep -x swayidle >/dev/null; then
            swayidle -w \0134
                timeout 300 \047grim /tmp/lock_bg.png && foot -a screensaver sh -c "sleep 0.3 && exec cmatrix -sba" & sleep 0.1 && swaymsg "[app_id=\0134"screensaver\0134"] fullscreen enable"\047 \0134
                resume \047killall cmatrix 2>/dev/null\047 \0134
                timeout 1800 \047grim /tmp/lock_mat.png && magick /tmp/lock_bg.png -blur 0x5 \0134( /tmp/lock_mat.png -alpha set -channel A -evaluate set 25% \0134) -compose over -composite /tmp/lock_final.png && gtklock -d -b /tmp/lock_final.png\047 \0134
                timeout 3000 \047systemctl hibernate\047 \0134
                before-sleep \047grim /tmp/lock_bg.png && magick /tmp/lock_bg.png -blur 0x6 /tmp/lock_final.png && gtklock -d -b /tmp/lock_final.png\047 >/dev/null 2>&1 &
            disown
        fi
        powerprofilesctl set "$next" 2>/dev/null
        notify-send "Профиль питания" "Активен: $next"
    fi
    exit 0
fi
if [ -f /tmp/wb_flash_bat ]; then
    last_txt=$(cat /tmp/wb_last_bat 2>/dev/null || echo "☒☒☒☒☒")
    printf \047{"text": "%s", "class": ["flash"]}\0134n\047 "$last_txt"
    exit 0
fi
if pgrep -x swayidle >/dev/null; then
    caff_ico=""
    prof_str=$(powerprofilesctl get 2>/dev/null || echo \047—\047)
else
    caff_ico="☕ "
    prof_str="caffeine (без сна и блока)"
fi
bat=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -n1)
if [ -z "$bat" ]; then
    tip=$(printf \047Питание: от сети (без батареи)\0134\0134nПрофиль: %s\0134\0134nЛКМ: сводка питания и системы\0134\0134nПКМ: профиль питания\047 "$prof_str")
    txt="${caff_ico}☒☒☒☒☒"
    echo "$txt" > /tmp/wb_last_bat
    printf \047{"text": "%s", "tooltip": "%s", "class": ["ac"]}\0134n\047 "$txt" "$tip"
    exit 0
fi
cap=$(cat "$bat/capacity")
st=$(cat "$bat/status")
cyc=$(cat "$bat/cycle_count" 2>/dev/null || echo \047—\047)
pwr=$(awk \047{printf "%.1f", $1/1000000}\047 "$bat/power_now" 2>/dev/null || echo \047—\047)
ico=$(awk -v c="$cap" \047BEGIN{
    f = int((c + 10) / 20)
    if (f > 5) f = 5
    if (f < 0) f = 0
    s = ""
    for (i = 1; i <= 5; i++) s = s (i <= f ? "▮" : "▯")
    print s
}\047)
cls=\047\047
if [ "$st" = "Charging" ]; then
    txt="${caff_ico}⚡ $ico ${cap}%"
    cls=\047charging\047
elif [ "$st" = "Full" ] || [ "$cap" -ge 99 ]; then
    txt="${caff_ico}▮▮▮▮▮ ${cap}%"
elif [ "$cap" -le 5 ]; then
    txt="${caff_ico}! $ico ${cap}%"
    cls=\047critical\047
elif [ "$cap" -le 15 ]; then
    txt="${caff_ico}$ico ${cap}%"
    cls=\047warning\047
else
    txt="${caff_ico}$ico ${cap}%"
fi
echo "$txt" > /tmp/wb_last_bat
cls_json=\047[]\047
[ -n "$cls" ] && cls_json="[\0134"$cls\0134"]"
tip=$(printf \047Статус: %s\0134\0134nПотребление: %s Вт\0134\0134nЦиклов: %s\0134\0134nПрофиль: %s\0134\0134nЛКМ: сводка upower\0134\0134nПКМ: профиль питания\047 "$st" "$pwr" "$cyc" "$prof_str")
printf \047{"text": "%s", "tooltip": "%s", "class": %s}\0134n\047 "$txt" "$tip" "$cls_json"' | tee /mnt/home/"$username"/.config/waybar/scripts/battery.sh /mnt/root/.config/waybar/scripts/battery.sh
#
echo -e '#!/usr/bin/env bash
grep -q 1 /sys/class/leds/*::capslock/brightness 2>/dev/null && c=\047<b>C</b>\047 || c=\047c\047
grep -q 1 /sys/class/leds/*::numlock/brightness 2>/dev/null && n=\047<b>N</b>\047 || n=\047n\047
grep -q 1 /sys/class/leds/*::scrolllock/brightness 2>/dev/null && s=\047<b>S</b>\047 || s=\047s\047
cls_json=\047[]\047
[ -f /tmp/wb_flash_kbd ] && cls_json=\047["flash"]\047
printf \047{"text": "%s%s%s", "class": %s}\0134n\047 "$c" "$n" "$s" "$cls_json"' | tee /mnt/home/"$username"/.config/waybar/scripts/kbd.sh /mnt/root/.config/waybar/scripts/kbd.sh
#
echo -e '#!/usr/bin/env bash
if pkill -x wvkbd-mobintl; then
    exit 0
fi
layouts=$(swaymsg -t get_inputs | jq -r \047([.[] | .xkb_active_layout_name // empty] + [.[] | .xkb_layout_names[]?]) | .[]\047 | awk \047!u[$0]++\047 | while IFS= read -r d; do
    code=$(awk -v d="$d" \047
        /<layout>/ { in_l=1; c="" }
        /<\0134/layout>/ { in_l=0 }
        in_l && /<name>/ { gsub(/<[^>]+>/, ""); gsub(/^ +| +$/, ""); if (!c) c=$0 }
        in_l && /<description>/ { gsub(/<[^>]+>/, ""); gsub(/^ +| +$/, ""); if ($0==d) { print c; exit } }
    \047 /usr/share/X11/xkb/rules/base.xml)
    case "$code" in
        us|gb|au|ca) echo simple ;;
        ru|by|kz|ua|bg|rs|mk|mn) echo cyrillic ;;
        ?*) echo "$code" ;;
    esac
done | awk \047!u[$0]++\047 | paste -sd, -)
l="${layouts:-simple},special,nav,emoji"
wvkbd-mobintl -l "$l" --landscape-layers "$l" &' | tee /mnt/home/"$username"/.config/waybar/scripts/toggle_osk.sh /mnt/root/.config/waybar/scripts/toggle_osk.sh
#
echo -e '#!/usr/bin/env bash
if [ -f /tmp/wb_flash_lang ]; then
    last_txt=$(cat /tmp/wb_last_lang 2>/dev/null || echo "EN")
    printf \047{"text": "%s", "class": ["flash"]}\0134n\047 "$last_txt"
    exit 0
fi
lay=$(swaymsg -t get_inputs | awk -F\047"\047 \047/xkb_active_layout_name/{print $4; exit}\047)
echo "$lay" | grep -qi rus && txt=RU || txt=EN
echo "$txt" > /tmp/wb_last_lang
printf \047{"text": "%s", "class": []}\0134n\047 "$txt"' | tee /mnt/home/"$username"/.config/waybar/scripts/lang.sh /mnt/root/.config/waybar/scripts/lang.sh
#
echo -e '#!/usr/bin/env bash
if [ "$1" = "toggle" ]; then
    if [ -f /tmp/wb_net_ext ]; then
        ip=$(awk \047{print $1}\047 /tmp/wb_net_ext)
        rm -f /tmp/wb_net_ext
        if [ -n "$ip" ] && [ "$ip" != "offline" ]; then
            printf \047%s\047 "$ip" | wl-copy
            notify-send "Сеть" "Скопирован внешний IP: $ip"
        fi
    else
        ip=$(ip -4 -o addr show scope global | awk \047NR==1{sub(/\0134/.*/,"",$4); print $4}\047)
        : > /tmp/wb_net_ext
        if [ -n "$ip" ]; then
            printf \047%s\047 "$ip" | wl-copy
            notify-send "Сеть" "Скопирован локальный IP: $ip"
        fi
    fi
    exit 0
fi
if [ -f /tmp/wb_flash_net ]; then
    last_txt=$(cat /tmp/wb_last_net 2>/dev/null || echo "offline")
    printf \047{"text": "%s", "class": ["flash"]}\0134n\047 "$last_txt"
    exit 0
fi
if [ -f /tmp/wb_net_ext ]; then
    ext=$(cat /tmp/wb_net_ext 2>/dev/null)
    if [ -z "$ext" ]; then
        host="1.1.1.1"
        ip=$(curl -s --max-time 2 ifconfig.me)
        ms=$(ping -c1 -W1 "$host" 2>/dev/null | awk -F\047time=\047 -v h="$host" \047NF>1{split($2,a," "); printf " (%s: %s ms)", h, a[1]}\047)
        ext="${ip:-offline}${ip:+$ms}"
        echo "$ext" > /tmp/wb_net_ext
    fi
    text="WAN: $ext"
else
    out=$(ip -4 -o addr show scope global | awk \047{sub(/\0134/.*/, "", $4); printf "%s%s: %s", (NR>1?", ":""), $2, $4}\047)
    text="${out:-offline}"
fi
echo "$text" > /tmp/wb_last_net
printf \047{"text": "%s", "class": []}\0134n\047 "$text"' | tee /mnt/home/"$username"/.config/waybar/scripts/netline.sh /mnt/root/.config/waybar/scripts/netline.sh
#
echo -e '#!/usr/bin/env bash
fl=0
[ -f /tmp/wb_flash_mem ] && fl=1
awk -v fl="$fl" \047
    /^MemTotal:/     { t=$2 }
    /^MemAvailable:/ { a=$2 }
    /^SwapTotal:/    { st=$2 }
    /^SwapFree:/     { sf=$2 }
    END {
        u = t - a
        su = st - sf
        pct = (t > 0) ? int(u * 100 / t) : 0
        cls = ""
        if (pct >= 95) cls = "critical"
        else if (pct >= 80) cls = "warning"
        if (cls != "" && fl == 1) cls_json = "[\0134"" cls "\0134", \0134"flash\0134"]"
        else if (cls != "") cls_json = "[\0134"" cls "\0134"]"
        else if (fl == 1) cls_json = "[\0134"flash\0134"]"
        else cls_json = "[]"
        tip = sprintf("Занято: %.2f / %.2f GiB (%d%%)\0134\0134nДоступно: %.2f GiB\0134\0134nSwap: %.2f / %.2f GiB\0134\0134nЛКМ: htop (сортировка по ОЗУ)\0134\0134nПКМ: топ-10 процессов по ОЗУ",
                      u/1048576, t/1048576, pct, a/1048576, su/1048576, st/1048576)
        printf "{\0134"text\0134": \0134"💾 %.1f/%.1f GiB\0134", \0134"tooltip\0134": \0134"%s\0134", \0134"class\0134": %s}\0134n",
               u/1048576, t/1048576, tip, cls_json
    }
\047 /proc/meminfo' | tee /mnt/home/"$username"/.config/waybar/scripts/memory.sh /mnt/root/.config/waybar/scripts/memory.sh
#
echo -e '#!/usr/bin/env bash
# Подключаем библиотеку wofi
WOFI_LIB="$HOME/.config/wofi/scripts/wofi-lib.sh"
if [ -f "$WOFI_LIB" ]; then
    source "$WOFI_LIB"
else
    run_wofi() { wofi "$@"; }
fi
# Определяем локаль
loc="${LC_ALL:-${LC_MESSAGES:-${LANG:-en_US.UTF-8}}}"
lang="${loc%%_*}"
lang="${lang%%.*}"
[ -z "$lang" ] && lang="en"
term="${TERMINAL:-foot}"

pkgs="man-db man-pages"
if [ "$lang" != "en" ] && pacman -Si "man-pages-$lang" >/dev/null 2>&1; then
    pkgs="$pkgs man-pages-$lang"
fi

if ! pacman -Q $pkgs >/dev/null 2>&1; then
    "$term" -e sh -c "printf \047Отсутствуют пакеты справки (%s).\0134nЗапускаю установку...\0134n\0134n\047 \047$pkgs\047; sudo pacman -S --noconfirm --needed $pkgs; printf \047\0134nНажмите Enter для выхода...\047; read _"
    exit 0
fi
# Собираем список установленных команд и сортируем: сначала локальные, затем английские
page=$(
    {
        # 1. Имена всех исполняемых файлов из PATH и системных sbin
        IFS=: read -ra dirs <<< "$PATH:/sbin:/usr/sbin:/usr/local/sbin"
        for d in "${dirs[@]}"; do
            [ -d "$d" ] && find "$d" -maxdepth 1 \0134( -type f -o -type l \0134) -printf "BIN:%f\0134n" 2>/dev/null
        done

        # 2. Локализованные man-страницы
        if [ "$lang" != "en" ] && [ -d "/usr/share/man/$lang" ]; then
            find "/usr/share/man/$lang" -type f 2>/dev/null | sed "s|^|LOC:|"
        fi
        # 3. Английские man-страницы
        find /usr/share/man/man* -type f 2>/dev/null | sed "s|^|ENG:|"
    } | awk -F/ -v l="$lang" \047
    /^BIN:/ {
        bin[substr($0, 5)] = 1
        next
    }
    /^(LOC|ENG):/ {
        tag = substr($0, 1, 3)
        f = $NF
        sub(/\0134.(gz|zst|xz|bz2)$/, "", f)
        if (match(f, /\0134.[0-9][a-zA-Z]*$/)) {
            name = substr(f, 1, RSTART - 1)
            sec  = substr(f, RSTART + 1)
            key  = name " (" sec ")"
            if (name in bin) {
                if (tag == "LOC") {
                    has_loc[key] = 1
                } else if (tag == "ENG") {
                    has_eng[key] = 1
                }
            }
        }
    }
    END {
        for (k in has_loc) {
            printf "1\0134t%s [%s]\0134n", k, l
        }
        for (k in has_eng) {
            if (!(k in has_loc)) {
                printf "2\0134t%s [en]\0134n", k
            }
        }
    }\047 | sort -u | cut -f2 | run_wofi --dmenu -i -p "Man ($lang/en):" \0134
        --width='$((font*20))' \0134
        --location=top_right --xoffset=-'$((font*2))' --yoffset=0 --lines=20
) || exit 0
[ -z "$page" ] && exit 0
# Парсим выбор вида: "ls (1) [ru]"
name=$(echo "$page" | awk \047{print $1}\047)
sec=$(echo "$page" | awk \047{gsub(/[()]/,"",$2); print $2}\047)
chosen_lang=$(echo "$page" | awk \047{gsub(/[\0134[\0134]]/,"",$3); print $3}\047)
if [ "$chosen_lang" = "en" ]; then
    "$term" -e env LANG=C.UTF-8 man -L en "$sec" "$name"
else
    "$term" -e env LANG="$loc" man -L "$chosen_lang" "$sec" "$name"
fi' | tee /mnt/home/"$username"/.config/waybar/scripts/man_help.sh /mnt/root/.config/waybar/scripts/man_help.sh
#
echo -e '#!/usr/bin/env bash
snd="/usr/share/sounds/freedesktop/stereo/audio-volume-change.oga"
notify_osd() {
    local v m p ico
    v=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null) || return
    m=$(echo "$v" | grep -c MUTED)
    p=$(echo "$v" | awk \047{printf "%d", $2*100}\047)
    if [ "$m" -eq 1 ]; then
        notify-send -a "volume" -u low -t 1500 \0134
            -h string:x-canonical-private-synchronous:volume \0134
            -h int:value:0 \0134
            "🔇 Звук выключен"
    else
        [ "$p" -le 30 ] && ico="🔈" || { [ "$p" -le 70 ] && ico="🔉" || ico="🔊"; }
        notify-send -a "volume" -u low -t 1500 \0134
            -h string:x-canonical-private-synchronous:volume \0134
            -h int:value:"$p" \0134
            "$ico Громкость: ${p}%"
        [ -f "$snd" ] && pw-play "$snd" >/dev/null 2>&1 &
    fi
}
case "$1" in
    toggle)
        wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle
        notify_osd
        exit 0
        ;;
    up)
        wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+
        [ -p /tmp/wb_pipe_vol ] && printf \047\0134n\047 > /tmp/wb_pipe_vol
        notify_osd
        exit 0
        ;;
    down)
        wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-
        [ -p /tmp/wb_pipe_vol ] && printf \047\0134n\047 > /tmp/wb_pipe_vol
        notify_osd
        exit 0
        ;;
esac
if [ -f /tmp/wb_flash_vol ]; then
    last_txt=$(cat /tmp/wb_last_vol 2>/dev/null || echo "🔊 50%")
    printf \047{"text": "%s", "class": ["flash"]}\0134n\047 "$last_txt"
    exit 0
fi
vol=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null)
if [ -z "$vol" ]; then
    txt="<span foreground=\047#666666\047>🔇 --%</span>"
    cls=\047["muted"]\047
else
    mute=$(echo "$vol" | grep -c MUTED)
    pct=$(echo "$vol" | awk \047{printf "%d", $2*100}\047)

    if [ "$mute" -eq 1 ]; then
        txt="<span foreground=\047#666666\047>🔇 00%</span>"
        cls=\047["muted"]\047
    else
        [ "$pct" -le 30 ] && ico="🔈" || { [ "$pct" -le 70 ] && ico="🔉" || ico="🔊"; }
        txt="$ico ${pct}%"
        cls=\047[]\047
    fi
fi
echo "$txt" > /tmp/wb_last_vol
printf \047{"text": "%s", "class": %s}\0134n\047 "$txt" "$cls"' | tee /mnt/home/"$username"/.config/waybar/scripts/volume.sh /mnt/root/.config/waybar/scripts/volume.sh
#
echo -e '#!/bin/bash
STATE_FILE="$HOME/.config/waybar/rotation.state"
LOCK_FILE="$HOME/.config/waybar/rotation.lock"
SWAY_ROT_CONF="$HOME/.config/sway/rotation.conf"
mkdir -p "$(dirname "$STATE_FILE")" "$(dirname "$SWAY_ROT_CONF")"
# Поиск активного дисплея
get_output() {
    local out
    out=$(swaymsg -t get_outputs -r | jq -r \047.[] | select(.active == true and (.name | test("^(DSI|eDP)"))) | .name\047 | head -n1)
    [ -z "$out" ] && out=$(swaymsg -t get_outputs -r | jq -r \047.[] | select(.active == true) | .name\047 | head -n1)
    echo "$out"
}
# Определение базового угла по физическому разрешению матрицы (портретная -> 90°, альбомная -> 0°)
get_default_angle() {
    local out dims w h
    out=$(get_output)
    [ -z "$out" ] && echo "0" && return
    dims=$(swaymsg -t get_outputs -r | jq -r --arg out "$out" \047.[] | select(.name == $out) | "\0134(.current_mode.width) \0134(.current_mode.height)"\047)
    read -r w h <<< "$dims"
    if [ -n "$w" ] && [ -n "$h" ] && [ "$h" -gt "$w" ]; then
        echo "90"
    else
        echo "0"
    fi
}
# Запись явного конфига Sway и перечитывание
write_sway_config() {
    local angle="$1"
    local out
    out=$(get_output)
    [ -z "$out" ] && return
    cat << EOF > "$SWAY_ROT_CONF"
output "$out" transform $angle
input "type:touch" map_to_output "$out"
input "type:tablet_tool" map_to_output "$out"
EOF
    swaymsg -q reload
}
# Применение поворота
apply_runtime_rotation() {
    local angle="$1"
    local out fb_val
    out=$(get_output)
    [ -z "$out" ] && return
    swaymsg -q "output \0134"$out\0134" transform $angle"
    swaymsg -q "input \0134"type:touch\0134" map_to_output \0134"$out\0134""
    swaymsg -q "input \0134"type:tablet_tool\0134" map_to_output \0134"$out\0134""
    case "$angle" in
        0)   fb_val=0 ;;
        90)  fb_val=1 ;;
        180) fb_val=2 ;;
        270) fb_val=3 ;;
        *)   fb_val=0 ;;
    esac
    [ -e /sys/class/graphics/fbcon/rotate_all ] && echo "$fb_val" | sudo tee /sys/class/graphics/fbcon/rotate_all >/dev/null
}
# Запись угла в конфиг Sway, загрузчики и kmscon
save_persistent_rotation() {
    local angle="$1"
    local fb_val kms_val loader_entry grub_cfg
    write_sway_config "$angle"
    case "$angle" in
        0)   fb_val=0; kms_val="normal"      ;;
        90)  fb_val=1; kms_val="right"       ;;
        180) fb_val=2; kms_val="upside-down" ;;
        270) fb_val=3; kms_val="left"        ;;
        *)   fb_val=0; kms_val="normal"      ;;
    esac
    # 2. Динамический fbcon на лету
    [ -e /sys/class/graphics/fbcon/rotate_all ] && echo "$fb_val" | sudo tee /sys/class/graphics/fbcon/rotate_all >/dev/null
    # 3. Поддержка systemd-boot (/boot/loader/entries/arch.conf)
    loader_entry="/boot/loader/entries/arch.conf"
    if [ -f "$loader_entry" ]; then
        if grep -q "fbcon=rotate:[0-3]" "$loader_entry"; then
            sudo sed -i "s/fbcon=rotate:[0-3]/fbcon=rotate:${fb_val}/g" "$loader_entry"
        else
            sudo sed -i "/^options / s/$/ fbcon=rotate:${fb_val}/" "$loader_entry"
        fi
    fi
    # 4. Поддержка GRUB
    grub_cfg="/etc/default/grub"
    if [ -f "$grub_cfg" ] && command -v grub-mkconfig >/dev/null 2>&1; then
        if grep -q "fbcon=rotate:[0-3]" "$grub_cfg"; then
            sudo sed -i "s/fbcon=rotate:[0-3]/fbcon=rotate:${fb_val}/g" "$grub_cfg"
        else
            sudo sed -i "s/\0134(GRUB_CMDLINE_LINUX_DEFAULT=\0134"[^\0134"]*\0134)\0134"/\01341 fbcon=rotate:${fb_val}\0134"/" "$grub_cfg"
        fi
        sudo grub-mkconfig -o /boot/grub/grub.cfg >/dev/null 2>&1 &
    fi
    # 5. Синхронизация конфига kmscon
    if [ -d /etc/kmscon ] && command -v kmscon >/dev/null 2>&1; then
        if [ ! -f /etc/kmscon/kmscon.conf ]; then
            if [ -f /etc/kmscon/kmscon.conf.example ]; then
                sudo cp /etc/kmscon/kmscon.conf.example /etc/kmscon/kmscon.conf
            else
                sudo touch /etc/kmscon/kmscon.conf
            fi
        fi
        if grep -qE \047^\0134s*#?\0134s*screen\0134s*=\047 /etc/kmscon/kmscon.conf; then
            sudo sed -i -E "s|^\0134s*#?\0134s*screen\0134s*=.*|screen=${kms_val}|" /etc/kmscon/kmscon.conf
        else
            echo "screen=${kms_val}" | sudo tee -a /etc/kmscon/kmscon.conf >/dev/null
        fi
    fi
}
# 1. Инициализация угла и файла rotation.conf при самом первом запуске
if [ ! -f "$STATE_FILE" ]; then
    DEF_ANGLE=$(get_default_angle)
    echo "$DEF_ANGLE" > "$STATE_FILE"
    write_sway_config "$DEF_ANGLE"
elif [ ! -f "$SWAY_ROT_CONF" ]; then
    write_sway_config "$(cat "$STATE_FILE")"
fi
# Вывод JSON для Waybar
print_status() {
    local cur icon lock_status sensor_status classes=()
    cur=$(cat "$STATE_FILE" 2>/dev/null || get_default_angle)
    [ -f /tmp/wb_flash_rot ] && classes+=("\0134"flash\0134"")
    if [ -f "$LOCK_FILE" ]; then
        icon="🅳"
        lock_status="Автоповорот: ЗАБЛОКИРОВАН"
        classes+=("\0134"locked\0134"")
    else
        icon="🄳"
        lock_status="Автоповорот: разрешен"
    fi
    if systemctl is-active --quiet iio-sensor-proxy 2>/dev/null; then
        sensor_status="Акселерометр: активен"
    else
        sensor_status="Акселерометр: отсутствует"
    fi
    local class_json
    class_json=$(IFS=,; echo "[${classes[*]}]")
    printf \047{"text": "%s %s°", "class": %s, "tooltip": "Угол экрана: %s°\0134\0134n%s\0134\0134n%s\0134\0134nЛКМ: повернуть на +90° \0134\0134nПКМ: блок автоповорота"}\0134n\047 \0134
        "$icon" "$cur" "$class_json" "$cur" "$lock_status" "$sensor_status"
}
# Фоновый слушатель акселерометра
ensure_sensor_daemon() {
    local has_accel=false
    for dev in /sys/bus/iio/devices/iio:device*; do
        if [ -f "$dev/in_accel_x_raw" ] || [ -f "$dev/in_accel_mount_matrix" ]; then
            has_accel=true
            break
        fi
    done
    [ "$has_accel" = false ] && return
    if ! command -v monitor-sensor >/dev/null 2>&1; then
        sudo pacman -S --noconfirm --needed iio-sensor-proxy >/dev/null 2>&1
    fi
    systemctl is-active --quiet iio-sensor-proxy || sudo systemctl enable --now iio-sensor-proxy >/dev/null 2>&1
    if ! pgrep -f "monitor-sensor.sh sensor-loop" >/dev/null 2>&1; then
        nohup "$0" sensor-loop >/dev/null 2>&1 &
    fi
}
# === ТОЧКИ ВХОДА ===
case "$1" in
    status)
        ensure_sensor_daemon
        print_status
        ;;
    cw|ccw)
        cur=$(cat "$STATE_FILE" 2>/dev/null || get_default_angle)
        if [[ "$1" == "cw" ]]; then
            new=$(( (cur + 90) % 360 ))
        else
            new=$(( (cur + 270) % 360 ))
        fi
        echo "$new" > "$STATE_FILE"
        save_persistent_rotation "$new"
        ;;
        0|90|180|270)
        echo "$1" > "$STATE_FILE"
        save_persistent_rotation "$1"
        ;;
    reset|default)
        def_angle=$(get_default_angle)
        echo "$def_angle" > "$STATE_FILE"
        save_persistent_rotation "$def_angle"
        ;;
    toggle-lock)
        if [ -f "$LOCK_FILE" ]; then
            rm -f "$LOCK_FILE"
        else
            touch "$LOCK_FILE"
        fi
        ;;
    sensor-loop)
        monitor-sensor | awk \047/Accelerometer orientation changed:/ { sub(/\0134r/, "", $NF); print $NF; fflush() }\047 | while read -r line
        do
            [ -f "$LOCK_FILE" ] && continue
            case "$line" in
                "right-up")  angle=90  ;;
                "bottom-up") angle=180 ;;
                "normal")    angle=0   ;;
                "left-up")   angle=270 ;;
                *) continue ;;
            esac
            apply_runtime_rotation "$angle"
        done
        ;;
esac' | tee /mnt/home/"$username"/.config/waybar/scripts/monitor-sensor.sh /mnt/root/.config/waybar/scripts/monitor-sensor.sh
#
echo -e '#!/usr/bin/env bash
KIND="$1"
if [ "$KIND" = "web" ]; then
    u=$(wl-paste -n 2>/dev/null | head -n1 | tr -d \047\r\047)
    case "$u" in http://*|https://*) printf \047%s\047 "$u"; exit 0 ;; esac
fi
types=$(wl-paste -l 2>/dev/null)
if echo "$types" | grep -q \047text/uri-list\047; then
    uri=$(wl-paste -t text/uri-list 2>/dev/null | head -n1 | tr -d \047\r\047)
    path=$(python3 -c \047import sys,urllib.parse; print(urllib.parse.unquote(urllib.parse.urlparse(sys.argv[1]).path))\047 "$uri" 2>/dev/null)
else
    path=$(wl-paste -n 2>/dev/null | head -n1 | tr -d \047\r\047)
fi
[ -e "$path" ] || exit 0
case "$KIND" in
    "")
        printf \047%s\047 "$path"
        ;;
    image)
        [ -f "$path" ] && file -b --mime-type "$path" | grep -q \047^image/\047 && printf \047%s\047 "$path"
        ;;
    text)
        [ -f "$path" ] && file -b --mime-type "$path" | grep -Eq \047^(text/|application/(json|xml|x-shellscript|javascript))\047 && printf \047%s\047 "$path"
        ;;
    doc)
        [ -f "$path" ] && printf \047%s\047 "$path" | grep -Eiq \047\.(odt|ods|odp|doc|docx|xls|xlsx|ppt|pptx|rtf|csv|md|markdown|txt|pdf)$\047 && printf \047%s\047 "$path"
        ;;
    web)
        [ -f "$path" ] && printf \047%s\047 "$path" | grep -Eiq \047\.(html|htm|xhtml|mhtml|svg|pdf)$\047 && printf \047%s\047 "$path"
        ;;
esac' | tee /mnt/home/"$username"/.config/waybar/scripts/clip_path.sh /mnt/root/.config/waybar/scripts/clip_path.sh
#
echo -e 'window {
    background-size: cover;
    background-position: center;
}
#window-box {
    background-color: rgba(29, 32, 33, 0.85);
    border: 2px solid #2bf92b;
    border-radius: 12px;
    padding: 30px 40px;
    box-shadow: 0 8px 32px rgba(0, 0, 0, 0.8);
}
#clock-label {
    font-family: "Fantasque Sans Mono", monospace;
    font-size: '$((font*4))'px;
    font-weight: bold;
    color: #2bf92b;
    margin-bottom: 10px;
}
#date-label {
    font-family: "Fantasque Sans Mono", monospace;
    font-size: '"$(($font/2+$font))"'px;
    color: #a89984;
    margin-bottom: 20px;
}
#input-label {
    font-family: "Fantasque Sans Mono", monospace;
    font-size: '$font'px;
    color: #ebdbb2;
}
#input-field {
    font-family: "Fantasque Sans Mono", monospace;
    font-size: '"$(($font/2+$font))"'px;
    background-color: #2b2b2b;
    color: #2bf92b;
    border: 1px solid #458588;
    border-radius: 6px;
    padding: 8px 12px;
    margin-top: 8px;
}
#input-field:focus {
    border-color: #2bf92b;
}
#unlock-button {
    font-family: "Fantasque Sans Mono", monospace;
    background-color: #2bf92b;
    color: #1d2021;
    font-weight: bold;
    border-radius: 6px;
    padding: 8px 16px;
    margin-top: 12px;
}' | tee /mnt/home/"$username"/.config/gtklock/style.css /mnt/root/.config/gtklock/style.css
#
#Создание конфигурации для wlsunset.
echo -e "\033[36mНастройка GeoClue для нативного ночного режима wlsunset.\033[0m"
# Разрешаем демону wlsunset получать координаты от системы для автоматического расчета заката и рассвета
echo '[wlsunset]
allowed=true
system=false
users=' >> /mnt/etc/geoclue/geoclue.conf
#
#Отключение запроса пароля.
echo -e "\033[36mОтключение запроса пароля.\033[0m"
echo 'polkit.addRule(function(action, subject) {
    if (subject.isInGroup("wheel")) {
        return polkit.Result.YES;
    }
});' > /mnt/etc/polkit-1/rules.d/49-nopasswd_global.rules
#
#Создание директории и конфига gtk (Внешний вид gtk программ).
echo -e "\033[36mСоздание конфига gtk (Внешний вид gtk программ).\033[0m"
mkdir -p /mnt/etc/{gtk-3.0,gtk-4.0}
echo '[Settings]
gtk-application-prefer-dark-theme=true
gtk-cursor-theme-name=breeze_cursors
gtk-font-name=Fantasque Sans Mono '"$font"'
gtk-icon-theme-name=Papirus-Dark
gtk-theme-name=Breeze-Dark
gtk-decoration-layout=menu:
gtk-overlay-scrolling=false' | tee /mnt/etc/gtk-3.0/settings.ini /mnt/etc/gtk-4.0/settings.ini
echo 'gtk-application-prefer-dark-theme=true
gtk-cursor-theme-name="Breeze"
gtk-font-name="Fantasque Sans Mono '"$font"'"
gtk-icon-theme-name="Papirus-Dark"
gtk-theme-name="Breeze-Dark"
gtk-decoration-layout=menu:' > /mnt/usr/share/gtk-2.0/gtkrc
echo '@define-color theme_bg_color #2b2b2b;
@define-color theme_fg_color #b2b2b2;
@define-color theme_base_color #232323;
@define-color theme_text_color #b2b2b2;
@define-color theme_selected_bg_color #283544;
@define-color theme_selected_fg_color #ffffff;
@define-color borders #3c3c3c;
@define-color insensitive_bg_color #252525;
@define-color insensitive_fg_color #6e6e6e;
window.xfce4-appfinder {
    font-family: "Fantasque Sans Mono", monospace;
    font-size: '${font}'px;
    border: 1px solid #3c3c3c;
}' | tee /mnt/etc/gtk-3.0/gtk.css
echo '@define-color window_bg_color #2b2b2b;
@define-color window_fg_color #b2b2b2;
@define-color view_bg_color #232323;
@define-color view_fg_color #b2b2b2;
@define-color headerbar_bg_color #2b2b2b;
@define-color headerbar_fg_color #b2b2b2;
@define-color card_bg_color #232323;
@define-color card_fg_color #b2b2b2;
@define-color popover_bg_color #2b2b2b;
@define-color popover_fg_color #b2b2b2;
@define-color accent_bg_color #283544;
@define-color accent_color #4a7096;
@define-color accent_fg_color #ffffff;' | tee /mnt/etc/gtk-4.0/gtk.css
#
echo -e "\033[36mСоздание конфига audacious.\033[0m"
echo '[statusicon]
close_to_tray=TRUE
reverse_scroll=TRUE' | tee -a /mnt/home/"$username"/.config/audacious/config /mnt/root/.config/audacious/config
#
echo -e "\033[36mСоздание конфига wireplumber.\033[0m"
mkdir -p /mnt/home/"$username"/.config/wireplumber/wireplumber.conf.d/
echo 'wireplumber.settings = {
  # Включаем глобальное автоматическое переключение на любое новое подключенное устройство
  node.features.audio.auto-switch = true
}
monitor.alsa.rules = [
  {
    matches = [
      {
        node.name = "~alsa_output.*"
      }
    ]
    actions = {
      update-props = {
        api.alsa.headphone-jack-detection = true
        api.alsa.mic-jack-detection = true
      }
    }
  }
]
monitor.bluez.rules = [
  {
    matches = [
      {
        # Применяется ко всем Bluetooth аудио-устройствам
        device.name = "~bluez_card.*"
      }
    ]
    actions = {
      update-props = {
        # Выставляем беспроводным наушникам наивысший приоритет при подключении
        node.shared-placement = true
        bluez5.auto-connect = [ a2dp_sink hfp_hf hsp_hs ]
      }
    }
  }
]' | tee -a /mnt/home/"$username"/.config/wireplumber/wireplumber.conf.d/95-hotplug-switch.conf /mnt/root/.config/wireplumber/wireplumber.conf.d/95-hotplug-switch.conf
#
echo -e "\033[36mНастройка звука.\033[0m"
mkdir -p /mnt/etc/pipewire/pipewire.conf.d/
# Прописываем наивысшее качество ресемплинга (10) и алгоритм
echo -e 'context.properties = {\0134n    spa.bluez5.codecs = [ ldac aptx_hd aptx sbc_xq sbc ]\0134n}' > /mnt/etc/pipewire/pipewire.conf.d/99-custom-audio.conf
# Для изменения именно качества ресемпла создается файл client.conf:
mkdir -p /mnt/etc/pipewire/client.conf.d/
echo -e 'filter.properties = {
    resample.quality = 10
}' > /mnt/etc/pipewire/client.conf.d/99-resample.conf
#
#Создание директории и конфига Wofi.
echo -e "\033[36mСоздание конфига Wofi.\033[0m"
echo 'show=drun
width=400
height=500
location=top_left
xoffset='$((font/2))'
yoffset='$((font*2))'
layer=overlay
allow_images=true
image_size='$((font*2))'
term=foot
insensitive=true
prompt=Поиск программы:' | tee /mnt/home/"$username"/.config/wofi/config /mnt/root/.config/wofi/config
echo 'window {
    font-family: "Fantasque Sans Mono", monospace;
    font-size: '"$font"'px;
    background-color: #2b2b2b;
    color: #b2b2b2;
    border: 1px solid #3c3c3c;
    border-radius: 0px;
}
#input {
    margin: 5px;
    border: none;
    border-radius: 0px;
    background-color: #232323;
    color: #ffffff;
}
#outer-box {
    margin: 4px;
}
#entry {
    padding: 6px 8px;
}
#entry:selected {
    background-color: #283544;
    color: #ffffff;
    outline: none;
}
#img {
    margin-right: '"$font"'px;
}' | tee /mnt/home/"$username"/.config/wofi/style.css /mnt/root/.config/wofi/style.css
mkdir /mnt/{home/"$username",root}/.config/wofi/scripts
echo -e '#!/bin/bash
source ~/.config/wofi/scripts/wofi-lib.sh
# Цветовая палитра
C_CAT="#89b4fa"   # Голубой (заголовки)
C_KEY="#a6e3a1"   # Зелёный (клавиши)
C_ICON="#f9e2af"  # Жёлтый (значки панели)
C_DESC="#cdd6f4"  # Светлый (описание)
# НАСТРОЙКА ШПАРГАЛКИ И КОМАНД
SHORTCUTS=(
    "CAT :: ОСНОВНЫЕ ПРОГРАММЫ И СИСТЕМА"
    "KEY :: Win + Enter         :: Запустить терминал (Foot)                   :: foot"
    "KEY :: Win + D             :: Запуск Wmenu (программа запуска)            :: wmenu-run"
    "KEY :: Win + M             :: Меню приложений xfce4-appfinder             :: xfce4-appfinder"
    "KEY :: Win + F1            :: Запустить Firefox                           :: firefox"
    "KEY :: Win + Shift + Q     :: Закрыть окно в фокусе                       :: swaymsg kill"
    "KEY :: Print Screen        :: Снимок выделенной области (Ножницы)         :: grim -g \0134"\0134$(slurp)\0134" - | wl-copy"
    "KEY :: Win + Print         :: Снимок всего экрана                         :: grim - | wl-copy"
    "CAT :: ЗНАЧКИ ПАНЕЛИ"
    "ICON:: 🌐 Браузер         :: Запустить Firefox                           :: firefox"
    "ICON:: 🗂 Файлы         :: Запустить Nemo                               :: nemo"
    "ICON:: 🗋  Офис             :: Запустить LibreOffice                       :: libreoffice"
    "ICON:: 📃 Редактор        :: Запустить текстовый редактор Xed            :: xed"
    "ICON:: 🖩  Калькулятор      :: Запустить KAlgebra                          :: kalgebra"
    "ICON:: 🎨 Рисование       :: Запустить KolourPaint                       :: kolourpaint"
    "ICON:: 📸 Камера          :: Запустить Kamoso                            :: kamoso"
    "ICON:: 🖨️ Сканер          :: Запустить Skanlite                          :: skanlite"
    "ICON:: ⎙ Скриншот         :: Снимок выделенной области (grim + swappy)   :: bash -c \047g=\0134$(slurp) && grim -g \0134"\0134$g\0134" - | swappy -f - && canberra-gtk-play -i screen-capture\047"
    "ICON:: 🄳 Поворот          :: Сбросить ориентацию экрана по умолчанию      :: ~/.config/waybar/scripts/monitor-sensor.sh reset"
    "ICON:: 🛈 Справка          :: Справка по горячим клавишам SwayWM           :: ~/.config/wofi/scripts/menu_help.sh"
    "ICON:: ⏻ Питание          :: Управление питанием ПК                       :: ~/.config/wofi/scripts/powermenu.sh"
    "CAT :: УПРАВЛЕНИЕ МЫШЬЮ И ОКНАМИ"
    "KEY :: Win + T             :: Прозрачность окна (Колесико мыши)           :: bash -c \047sleep 0.2 && ~/.config/sway/scripts/wheel_opacity.sh\047"
    "KEY :: Win + I             :: Информация о процессе и содержимом окна     :: bash -c \047sleep 0.2 && ~/.config/sway/scripts/window_info.sh\047"
    "KEY :: Win + F             :: Развернуть окно во весь экран               :: swaymsg fullscreen toggle"
    "KEY :: Win + ПКМ           :: Плавающий режим (Вкл / Выкл)                :: swaymsg floating toggle"
    "KEY :: Win + СКМ           :: Свернуть окно в черновик (Скретчпад)        :: swaymsg move scratchpad"
    "KEY :: Win + H / V         :: Разделить экран: горизонтально / вертикально:: swaymsg split toggle"
    "KEY :: Win + S / W / E     :: Режимы: стек / вкладки / переключить деление:: swaymsg layout toggle stacking tabbed splitv splith"
    "CAT :: РАБОЧИЕ СТОЛЫ, ЧЕРНОВИК И SWAY"
    "KEY :: Win + Alt + 1       :: Восстановление раскладки рабочего стола №1  :: ~/.config/sway/scripts/layout_ws1.sh"
    "KEY :: Win + Shift + Minus :: Спрятать окно в черновик                    :: swaymsg move scratchpad"
    "KEY :: Win + Minus         :: Достать окно из черновика                   :: swaymsg scratchpad show"
    "KEY :: Win + R             :: Режим изменения размеров окон               :: swaymsg mode resize"
    "KEY :: Win + Shift + C     :: Перезагрузить конфиг Sway                   :: swaymsg reload"
    "KEY :: Win + Shift + E     :: Выход из сессии Sway                        :: swaymsg exit"
)
show_help_menu() {
    local menu_lines=""
    for entry in "${SHORTCUTS[@]}"; do
        local type="${entry%%::*}"
        local rest="${entry#*::}"
        local key="${rest%%::*}"
        rest="${rest#*::}"
        local desc="${rest%%::*}"
        type=$(echo "$type" | xargs)
        key=$(echo "$key" | sed \047s/^[[:space:]]*//;s/[[:space:]]*$//\047)
        desc=$(echo "$desc" | sed \047s/^[[:space:]]*//;s/[[:space:]]*$//\047)
        if [[ "$type" == "CAT" ]]; then
            menu_lines+="<span color=\047$C_CAT\047><b>━━━  $key  ━━━</b></span>\0134n"
        elif [[ "$type" == "ICON" ]]; then
            menu_lines+="<span color=\047$C_ICON\047><b>$(printf \047%-22s\047 "$key")</b></span> <span color=\047$C_DESC\047>$desc</span>\0134n"
        else
            menu_lines+="<span color=\047$C_KEY\047><b>$(printf \047%-22s\047 "$key")</b></span> <span color=\047$C_DESC\047>$desc</span>\0134n"
        fi
    done
    local chosen_line
    chosen_line=$(echo -e "${menu_lines%\0134\0134n}" | run_wofi --dmenu \0134
        --allow-markup \0134
        --insensitive \0134
        --prompt="Поиск или запуск команды..." \0134
        --location=top_right --xoffset=-'$((font*2))' --yoffset=0 --lines=20) || return 0
    [[ -z "$chosen_line" ]] && return 0
    for entry in "${SHORTCUTS[@]}"; do
        [[ "$entry" == CAT* ]] && continue
        local rest="${entry#*::}"
        local key="${rest%%::*}"
        rest="${rest#*::}"
        local desc="${rest%%::*}"
        local cmd="${entry##*::}"
        key=$(echo "$key" | sed \047s/^[[:space:]]*//;s/[[:space:]]*$//\047)
        desc=$(echo "$desc" | sed \047s/^[[:space:]]*//;s/[[:space:]]*$//\047)
        cmd=$(echo "$cmd" | sed \047s/^[[:space:]]*//;s/[[:space:]]*$//\047)
        if [[ "$chosen_line" == *"$key"* && "$chosen_line" == *"$desc"* && -n "$cmd" ]]; then
            sleep 0.1
            nohup bash -c "$cmd" >/dev/null 2>&1 &
            break
        fi
    done
}
# ОСНОВНОЕ МЕНЮ
ITEMS="img:/usr/share/icons/Papirus/16x16/apps/help-browser.svg:text:Подсказка\0134n"
ITEMS+="img:/usr/share/icons/Papirus-Dark/16x16/apps/conky.svg:text:Системный монитор\0134n"
ITEMS+="img:/usr/share/icons/Papirus-Dark/16x16/apps/preferences-desktop-display.svg:text:Прозрачность окон\0134n"
ITEMS+="img:/usr/share/icons/Papirus-Dark/16x16/apps/window-duplicate.svg:text:Информация об окне"
CHOSEN=$(echo -e "$ITEMS" | run_wofi --dmenu \0134
    -D hide_search=true \0134
    --width='$((font*20))' \0134
    --location=top_right --xoffset=-'$((font*2))' --yoffset=0 --lines=4) || exit 0
case "$CHOSEN" in
    *"Подсказка"*)
        show_help_menu
        ;;
    *"Системный монитор"*)
        CONF="$HOME/.config/conky/conky.conf"
        if grep -qE \047^[[:space:]]*--own_window_hints\047 "$CONF"; then
            sed -i -E \047s/^([[:space:]]*)--own_window_hints/\01341own_window_hints/\047 "$CONF"
        else
            sed -i -E \047s/^([[:space:]]*)own_window_hints/\01341--own_window_hints/\047 "$CONF"
        fi
        ;;
    *"Прозрачность окон"*)
        (sleep 0.2 && ~/.config/sway/scripts/wheel_opacity.sh) &
        ;;
    *"Информация об окне"*)
        (sleep 0.2 && ~/.config/sway/scripts/window_info.sh) &
        ;;
esac' | tee /mnt/home/"$username"/.config/wofi/scripts/menu_help.sh /mnt/root/.config/wofi/scripts/menu_help.sh
echo -e '#!/bin/bash
source ~/.config/wofi/scripts/wofi-lib.sh
ITEMS="img:/usr/share/icons/Papirus-Dark/16x16/actions/application-exit.svg:text:Выход из Sway\0134n"
ITEMS+="img:/usr/share/icons/Papirus/16x16/apps/system-reboot.svg:text:Перезагрузка\0134n"
ITEMS+="img:/usr/share/icons/Papirus-Dark/16x16/apps/system-shutdown.svg:text:Завершение работы"
CHOSEN=$(echo -e "$ITEMS" | run_wofi --dmenu \0134
    -D hide_search=true \0134
    --width='$((font*20))' \0134
    --location=top_right --xoffset=0 --yoffset=0 --lines=3) || exit 0
case "$CHOSEN" in
    *"Выход"*)
        swaynag -t warning -m \047Вы действительно хотите выйти из Sway?\047 -B \047Да, выйти\047 \047pw-play /usr/share/sounds/freedesktop/stereo/service-logout.oga && swaymsg exit\047
        ;;
    *"Перезагрузка"*)
        systemctl reboot
        ;;
    *"Завершение"*)
        systemctl poweroff
        ;;
esac' | tee /mnt/home/"$username"/.config/wofi/scripts/menu_power.sh /mnt/root/.config/wofi/scripts/menu_power.sh
echo -e '#!/bin/bash
run_wofi() {
    if pgrep -x wofi >/dev/null; then
        pkill -x wofi
        return 1
    fi
    # Отключаем автофокус при наведении мыши, чтобы вести курсор через окна спокойно
    swaymsg -q focus_follows_mouse no
    (
        sleep 0.2
        swaymsg -t subscribe \047["window", "workspace"]\047 | while read -r event; do
            if echo "$event" | grep -qE \047"change":\s*"(focus|init)"\047; then
                pkill -x wofi
                break
            fi
        done
    ) &
    local WATCHER_PID=$!
    wofi "$@"
    local RET=$?
    # Возвращаем штатное поведение мыши в Sway и убиваем watcher
    swaymsg -q focus_follows_mouse yes
    kill "$WATCHER_PID" 2>/dev/null
    return $RET
}' | tee /mnt/home/"$username"/.config/wofi/scripts/wofi-lib.sh /mnt/root/.config/wofi/scripts/wofi-lib.sh
#
mkdir -p /mnt/{home/"$username",root}/.config/scripts/security-check
echo -e '#!/bin/bash
BASE_DIR="$HOME/.config/scripts/security-check"
CHECKPOINT="$BASE_DIR/audit.checkpoint"
LOGFILE="$BASE_DIR/alerts.log"
ALERTS=""
# 0. Строгая синхронизация исключений rkhunter и pacman-хука
RKH_UPDATED=0
if sudo test -f /etc/rkhunter.conf; then
    # Эталонный список разрешенных исключений
    WHITELIST_RULES=(
        "SCRIPTWHITELIST=/usr/bin/egrep"
        "SCRIPTWHITELIST=/usr/bin/fgrep"
#        "SCRIPTWHITELIST=/usr/bin/ldd"
#        "ALLOWHIDDENFILE=/etc/.updated"
#        "ALLOWHIDDENFILE=/usr/share/man/man5/.k5login.5.gz"
#        "ALLOWHIDDENFILE=/usr/share/man/man5/.k5identity.5.gz"
#        "ALLOWDEVFILE=/dev/shm/qb-*-usbguard-*"
#        "ALLOWDEVFILE=/dev/shm/u1000-ValveIPCSharedObj-Steam"
#        "ALLOW_SSH_ROOT_USER=no"
    )
    # Удаляем любые активные правила ALLOW* / SCRIPTWHITELIST, которых нет в WHITELIST_RULES
    CURRENT_RULES=$(sudo grep -E \047^(SCRIPTWHITELIST|ALLOWHIDDENFILE|ALLOWHIDDENDIR|ALLOWDEVFILE|ALLOWPROCMEM|ALLOW_SSH_ROOT_USER)=\047 /etc/rkhunter.conf)
    while IFS= read -r line; do
        [ -z "$line" ] && continue
        FOUND=0
        for allowed in "${WHITELIST_RULES[@]}"; do
            if [ "$line" = "$allowed" ]; then
                FOUND=1
                break
            fi
        done
        if [ "$FOUND" -eq 0 ]; then
            sudo sed -i "\0134|^${line}$|d" /etc/rkhunter.conf
            RKH_UPDATED=1
        fi
    done <<< "$CURRENT_RULES"
    # Добавляем недостающие правила из WHITELIST_RULES
    for rule in "${WHITELIST_RULES[@]}"; do
        if ! sudo grep -Fxq "$rule" /etc/rkhunter.conf; then
            echo "$rule" | sudo tee -a /etc/rkhunter.conf >/dev/null
            RKH_UPDATED=1
        fi
    done
fi
if sudo test -f /etc/ssh/sshd_config && ! sudo grep -q \047^PermitRootLogin no\047 /etc/ssh/sshd_config; then
    echo "PermitRootLogin no" | sudo tee -a /etc/ssh/sshd_config >/dev/null
fi
if [ ! -f /etc/pacman.d/hooks/rkhunter.hook ]; then
    sudo mkdir -p /etc/pacman.d/hooks
    cat << \047HOOK\047 | sudo tee /etc/pacman.d/hooks/rkhunter.hook >/dev/null
[Trigger]
Operation = Install
Operation = Upgrade
Operation = Remove
Type = Package
Target = *
[Action]
Description = Обновление базы хешей rkhunter...
When = PostTransaction
Exec = /usr/bin/rkhunter --propupd --rwo
Depends = rkhunter
HOOK
    RKH_UPDATED=1
fi
if [ "$RKH_UPDATED" -eq 1 ]; then
    sudo rkhunter --propupd --rwo 2>/dev/null
fi
# 1. Проверка событий auditd по ключу identity
AUDIT_EVENTS=$(sudo ausearch --checkpoint "$CHECKPOINT" -k identity -i 2>/dev/null)
if [ $? -eq 0 ] && [ -n "$AUDIT_EVENTS" ]; then
    {
        echo "=== [$(date \047+%d.%m.%Y %H:%M:%S\047)] Auditd: правило identity ==="
        echo "$AUDIT_EVENTS"
        echo ""
    } >> "$LOGFILE"

    PROCS=$(echo "$AUDIT_EVENTS" | grep -oP \047comm=\0134K\0134S+\047 | sort -u | sed \047s/^/  - /\047)
    [ -z "$PROCS" ] && PROCS="  - неизвестно"
    ALERTS+="• Auditd (изменены файлы):\0134n${PROCS}\0134n"
fi
# 2. Проверка сбойных служб systemd (списком построчно)
FAILED_SYS=$(systemctl --failed --no-legend --plain | awk \047{print "  - " $1}\047)
FAILED_USR=$(systemctl --user --failed --no-legend --plain | awk \047{print "  - " $1 " (user)"}\047)
if [ -n "$FAILED_SYS" ] || [ -n "$FAILED_USR" ]; then
    {
        echo "=== [$(date \047+%d.%m.%Y %H:%M:%S\047)] Systemd: сбойные службы ==="
        [ -n "$FAILED_SYS" ] && echo "[System]:" && systemctl --failed --no-pager
        [ -n "$FAILED_USR" ] && echo "[User]:" && systemctl --user --failed --no-pager
        echo ""
    } >> "$LOGFILE"

    ALERTS+="• Службы:\0134n"
    [ -n "$FAILED_SYS" ] && ALERTS+="${FAILED_SYS}\0134n"
    [ -n "$FAILED_USR" ] && ALERTS+="${FAILED_USR}\0134n"
fi
# 3. Проверка целостности пакетов
PACMAN_WARN=$(sudo LC_ALL=C pacman -Qkk 2>&1 >/dev/null | grep -vE \0134
#    "/usr/share/gtk-2.0/gtkrc|/boot/intel-ucode.img|/usr/lib/utempter/utempter|/var/log/swtpm/libvirt/qemu|/usr/lib/vlc/plugins/plugins.dat|/usr/NX/|/etc/ssl/private|/etc/reframe|/var/lib/rkhunter/db/mirrors.dat|/etc/sing-box/config.json|/etc/smbnetfs/.smb|/var/log/journal|/etc/cups/printers.conf|/etc/rkhunter.conf|/etc/ssh/sshd_config")
    "/usr/share/gtk-2.0/gtkrc|/boot/intel-ucode.img")
if [ -n "$PACMAN_WARN" ]; then
    {
        echo "=== [$(date \047+%d.%m.%Y %H:%M:%S\047)] Pacman -Qkk: отклонения целостности ==="
        echo "$PACMAN_WARN"
        echo ""
    } >> "$LOGFILE"
    SHORT_FILES=$(echo "$PACMAN_WARN" | awk -F\047: \047 \047{print $3}\047 | awk \047{print $1}\047 | xargs -r -n1 basename | sort -u | sed \047s/^/  - /\047)
    ALERTS+="• Pacman:\0134n${SHORT_FILES}\0134n"
fi
# 4. Проверка на руткиты
RKH_WARN=$(sudo rkhunter --check --sk --rwo 2>/dev/null | grep -v "Protocol")
if [ -n "$RKH_WARN" ]; then
    {
        echo "=== [$(date \047+%d.%m.%Y %H:%M:%S\047)] Rkhunter: предупреждения ==="
        echo "$RKH_WARN"
        echo ""
    } >> "$LOGFILE"
    SHORT_RKH=$(echo "$RKH_WARN" | grep -oE \047/[^[:space:]:]+\047 | xargs -r -n1 basename | sort -u | sed \047s/^/  - /\047)
    [ -z "$SHORT_RKH" ] && SHORT_RKH="  - см. alerts.log"
    ALERTS+="• Rkhunter:\0134n${SHORT_RKH}\0134n"
fi
# Копируем в буфер Wayland и показываем уведомление
if [ -n "$ALERTS" ]; then
    CLEAN_TEXT=$(printf "%b" "${ALERTS%\0134\0134n}")
    printf "%s\0134n" "$CLEAN_TEXT" | wl-copy
    notify-send -w -u critical "🛡️ Проверка безопасности" "$CLEAN_TEXT"
fi' | tee /mnt/home/"$username"/.config/scripts/security-check.sh /mnt/root/.config/scripts/security-check.sh
#
#Создание конфига samba (Стандартный набор программ взаимодействия Windows для Linux и Unix).
mkdir -p /mnt/home/"$username"/Documents/Public/
echo -e "\033[36mСоздание конфига samba (Стандартный набор программ взаимодействия Windows для Linux и Unix).\033[0m"
echo '[global]
workgroup = WORKGROUP
security = user
map to guest = bad user
wins support = no
dns proxy = no
usershare path = /var/lib/samba/usershares
usershare max shares = 100
usershare allow guests = yes
usershare owner only = yes
[private]
path = /home/'"$username"'/Documents/Public/
valid users = @wheel
guest ok = no
browsable = yes
writable = yes' > /mnt/etc/samba/smb.conf
#
#Создание конфига gigolo (браузер общих ресурсов Samba (SMB/CIFS)).
echo -e "\033[36mСоздание конфига gigolo (браузер общих ресурсов Samba (SMB/CIFS)).\033[0m"
echo '[general]
file_manager=gio open
terminal=foot
autoconnect_interval=60
[ui]
save_geometry=true
show_in_systray=true
start_in_systray=true
show_toolbar=true
show_panel=true
show_autoconnect_errors=true' >> /mnt/home/"$username"/.config/gigolo/config
#
#Создание конфига copyq.
echo -e "\033[36mСоздание конфига copyq.\033[0m"
echo -e '[General]
plugin_priority=itemimage, itemtext, itemencrypted, itemtags, wayland
[Options]
check_clipboard=true
check_selection=false
copy_clipboard=true
copy_selection=false
hide_main_window=true' | tee /mnt/home/"$username"/.config/copyq/copyq.conf
#
#Редактирование конфига nanorc.
echo -e "\033[36mРедактирование конфига nanorc.\033[0m"
echo 'include "/usr/share/nano-syntax-highlighting/*.nanorc"' >> /mnt/etc/nanorc
sed -i 's/# set autoindent/set autoindent/' /mnt/etc/nanorc
sed -i 's/# set minibar/set minibar/' /mnt/etc/nanorc
sed -i 's/# set positionlog/set positionlog/' /mnt/etc/nanorc
sed -i 's/# set softwrap/set softwrap/' /mnt/etc/nanorc
sed -i 's/# set tabsize 8/set tabsize 4/' /mnt/etc/nanorc
sed -i 's/# set tabstospaces/set tabstospaces/' /mnt/etc/nanorc
sed -i 's/# set titlecolor/set titlecolor/' /mnt/etc/nanorc
#
#Установка шрифтов.
echo -e "\033[36mУстановка шрифтов.\033[0m"
for (( i=0; i<"${#massfont[*]}"; i=i+2 ))
    do
        curl --create-dirs -o /mnt/usr/share/fonts/google/"${massfont[$i]}" "${massfont[($i+1)]}"
    done
chmod o+rx /mnt/usr/share/fonts/google
mkfontdir /mnt/usr/share/fonts/google
mkfontdir /mnt/usr/share/fonts/TTF
#
#Определяем, есть ли ssd.
echo -e "\033[36mОпределяем, есть ли ssd.\033[0m"
massd=($(lsblk -dno rota))
for (( j=0, i=1; i<="${#massd[*]}"; i++, j++ ))
    do
        if [ "${massd[$j]}" = 0 ];
            then
                fstrim -v -a
                arch-chroot /mnt systemctl enable fstrim.timer
            break
        fi
    done
#
#Создание конфигурации межсетевого экрана Nftables.
echo -e "\033[36mСоздание конфигурации nftables и настройка сети...\033[0m"
echo '#!/usr/bin/nft -f
table inet filter {
    set ssh_limit {
        type ipv4_addr
        flags dynamic, timeout
        timeout 1m
    }
    chain input {
        type filter hook input priority filter; policy drop;
        # Разрешаем уже установленные и связанные соединения (Критично для работы интернета)
        ct state established,related accept
        # Разрешаем локальный петлевой интерфейс (localhost)
        iif "lo" accept
        # Разрешаем весь трафик из вашей локальной сети
        ip saddr 192.168.0.0/24 accept
        # Ограничение и защита SSH (порт 22)
        tcp dport 22 ct state new update @ssh_limit { ip saddr limit rate over 4/minute } drop
        tcp dport 22 ct state new accept
        # Открываем порты для мультимедиа, сети и VNC
        tcp dport 5900 accept
        udp dport 5353 accept
        # Открываем порты для торрент-клиента Deluge
        tcp dport 58846 accept                        # Порт управления демоном Deluge
        tcp dport 6881 accept                         # Торрент-трафик TCP
        udp dport 6881 accept                         # Торрент-трафик UDP
    }
    chain forward {
        type filter hook forward priority filter; policy drop;
        # Разрешаем пересылку трафика, если входящий или выходящий интерфейс — wg0
        iifname "wg0" accept
        oifname "wg0" accept
        # Разрешаем пересылку уже существующих соединений
        ct state established,related accept
    }

    chain output {
        type filter hook output priority filter; policy accept; # Исходящий трафик разрешен всегда
    }
}' > /mnt/etc/nftables.conf
#
#Настройка удаленного рабочего стола.
echo -e "\033[36mНастройка удаленного рабочего стола.\033[0m"
echo '[Unit]
Description=KMS/DRM Framebuffer VNC Server
After=systemd-udev-settle.service
Wants=systemd-udev-settle.service
[Service]
Type=simple
ExecStart=/usr/bin/kmsvnc --port 5900
Restart=on-failure
RestartSec=1
[Install]
WantedBy=multi-user.target' > /mnt/etc/systemd/system/kmsvnc.service
#
echo '[Unit]
Description=Restart kmsvnc on active TTY change
After=kmsvnc.service
[Service]
Type=simple
ExecStart=/usr/local/bin/kmsvnc-tty-watcher.sh
Restart=always
[Install]
WantedBy=multi-user.target' > /mnt/etc/systemd/system/kmsvnc-watcher.service
echo '#!/bin/bash
LAST_TTY=$(cat /sys/class/tty/tty0/active)
while true; do
    sleep 1
    CUR_TTY=$(cat /sys/class/tty/tty0/active)
    if [ "$CUR_TTY" != "$LAST_TTY" ]; then
        LAST_TTY="$CUR_TTY"
        sleep 1
        systemctl restart kmsvnc.service
    fi
done' > /mnt/usr/local/bin/kmsvnc-tty-watcher.sh
#
#Настройка ly-dm.
echo -e "\033[36mНастройка ly-dm.\033[0m"
sed -i 's/animation = none/animation = matrix/' /mnt/etc/ly/config.ini
sed -i 's/bigclock = none/bigclock = en/' /mnt/etc/ly/config.ini
sed -i 's/bigclock_seconds = false/bigclock_seconds = true/' /mnt/etc/ly/config.ini
sed -i 's/lang = en/lang = ru/' /mnt/etc/ly/config.ini
sed -i 's/fg = 0x00FFFFFF/fg = 0x0000FF00/' /mnt/etc/ly/config.ini
sed -i 's/border_fg = 0x00FFFFFF/border_fg = 0x0000FF00/' /mnt/etc/ly/config.ini
#
#Установка помощника yay для работы с AUR (Репозиторий пользователей).
echo -e "\033[36mУстановка помощника yay для работы с AUR (Репозиторий пользователей).\033[0m"
arch-chroot /mnt/ sudo -u "$username" bash -c 'cd /home/'"$username"'/
git clone https://aur.archlinux.org/yay.git
cd /home/'"$username"'/yay
BUILDDIR=/tmp/makepkg makepkg -i --noconfirm'
rm -Rf /mnt/home/"$username"/yay
#
#Установка программ из AUR (Репозиторий пользователей).
echo -e "\033[36mУстановка программ из AUR (Репозиторий пользователей).\033[0m"
for (( i=0; i<"${#massallaurprog[*]}"; i++ ))
            do
                if [ -n "$(arch-chroot /mnt sudo -u "$username" yay -Ssq "${massallaurprog[$i]}" | grep --color=never ^"${massallaurprog[$i]}" | tail -n 1)" ];
                    then massaurprog+=( "$(arch-chroot /mnt sudo -u "$username" yay -Ssq "${massallaurprog[$i]}" | grep --color=never ^"${massallaurprog[$i]}" | tail -n 1)" )
                fi
            done
arch-chroot /mnt sudo -u "$username" yay -S "${massaurprog[@]}" --noconfirm --ask 4
#
#Автозапуск служб.
echo -e "\033[36mАвтозапуск служб.\033[0m"
arch-chroot /mnt ln -sf /usr/lib/systemd/system/kmsconvt@.service /etc/systemd/system/autovt@.service
# 1. Системные службы
arch-chroot /mnt systemctl enable acpid bluetooth fancontrol NetworkManager reflector.timer \
ly@tty2 avahi-daemon ananicy-cpp dbus-broker rngd smartd smb iio-sensor-proxy \
wsdd saned.socket cups.socket kmsvnc auditd usbguard nftables kmsvnc-watcher.service \
power-profiles-daemon
# 2. Пользовательские службы и сокеты (С --global)
arch-chroot /mnt systemctl --global enable dbus-broker gcr-ssh-agent.socket ydotool
read -p "Нажмите [Enter], чтобы продолжить..."
arch-chroot /mnt timedatectl set-ntp true
#
#Создание скрипта, который после перезагрузки продолжит установку.
echo -e "\033[36mСоздание скрипта, который после перезагрузки продолжит установку.\033[0m"
echo -e '#!/bin/bash
sleep 10
nmcli device wifi connect "\047"$(find /var/lib/iwd -type f -name "*.psk" -printf "%f" | sed s/.psk//)"\047" password "\047"$(grep Passphrase= /var/lib/iwd/"$(find /var/lib/iwd -type f -name "*.psk" -printf "%f")" | sed s/Passphrase=//)"\047"
echo -e "\033[36mЗавершение установки.\033[0m"
#
#Счетчик.
while [[ -z "$(swaymsg -t get_tree | grep -iE \047"app_id": "firefox"|"name": ".*Mozilla Firefox"\047)" ]]; do
    echo -e "\033[31mПродолжение установки! \033[0m"
    sleep 5
done
sleep 10
#
#Обнаружение кулеров.
echo -e "\033[36mОбнаружение кулеров.\033[0m"
sudo sensors-detect --auto
#
#Настройка браузера.
echo -e "\033[36mНастройка браузера.\033[0m"
ls ~/.mozilla/firefox/*.default-release
echo -e \047user_pref("layout.css.devPixelsPerPx", "'"$fox"'");
user_pref("accessibility.typeaheadfind", true);
user_pref("intl.regional_prefs.use_os_locales", true);
user_pref("widget.gtk.overlay-scrollbars.enabled", false);
user_pref("browser.startup.page", 3);
user_pref("browser.download.useDownloadDir", false);\047 > $_/user.js
#
#Настройка sway.
echo -e "\033[36mНастройка sway.\033[0m"
if [ -n "$(clinfo -l)" ];
    then sed -i \047s/#TechnicalSymbolV //\047 ~/.config/sway/config
    else sed -i \047/#TechnicalSymbolV /d\047 ~/.config/sway/config
fi
#
#Настройка звука.
echo -e "\033[36mНастройка звука.\033[0m"
soundmass=($(aplay -l | grep -i \047^card\047 | awk \047{print $2}\047 | tr -d \047:\047 | sort -u))
for j in "${soundmass[@]}"
            do
amixer -c "$j" sset Master unmute
amixer -c "$j" sset Speaker unmute
amixer -c "$j" sset Headphone unmute
amixer -c "$j" sset "Auto-Mute Mode" Disabled
amixer -c "$j" sset "HP/Speaker Auto Detect" unmute
            done
alsactl store
#
#Настройка внешнего вида программ.
echo -e "\033[36mНастройка внешнего вида программ.\033[0m"
gsettings set org.gnome.desktop.interface gtk-theme "Breeze-Dark"
gsettings set org.gnome.desktop.interface color-scheme "prefer-dark"
gsettings set org.gnome.desktop.interface icon-theme Papirus-Dark
gsettings set org.gnome.desktop.interface font-name \047Fantasque Sans Mono, '"$font"'\047
gsettings set org.gnome.desktop.interface document-font-name \047Fantasque Sans Mono Bold Italic '"$font"'\047
gsettings set org.gnome.desktop.interface monospace-font-name \047Fantasque Sans Mono '"$font"'\047
gsettings set org.gnome.desktop.wm.preferences titlebar-font \047Fantasque Sans Mono Bold '"$font"'\047
gsettings set org.gnome.desktop.wm.preferences button-layout \047:\047
gsettings set org.gnome.libgnomekbd.indicator font-size '"$font"'
gsettings set org.gnome.meld custom-font \047monospace, '"$font"'\047
gsettings set org.cinnamon.desktop.default-applications.terminal exec \047foot\047
gsettings set org.cinnamon.desktop.default-applications.terminal exec-arg \047-e\047
#
#Запуск демона синхронизации времени.
sudo timedatectl set-ntp true
#
#Cкопирует список пакетов из репозитория Debian.
echo -e "\033[36mCкопирует список пакетов из репозитория Debian.\033[0m"
sudo debtap -u
#
#Создание двоичного кэша данных, хранящихся в файлах.desktop и MIME, которые фреймворк KService использует для поиска плагинов, приложений и других сервисов.
echo -e "\033[36mСоздание двоичного кэша данных, хранящихся в файлах.desktop и MIME, которые фреймворк KService использует для поиска плагинов, приложений и других сервисов.\033[0m"
kbuildsycoca6
#
#Настройка wine (Позволяет запускать приложения Windows).
echo -e "\033[36mНастройка wine (Позволяет запускать приложения Windows).\033[0m"
WINEARCH=win32 winetricks d3dx9
winetricks dxvk
#
#Устанавливаем приложения по умолчанию.
xdg-mime default nemo.desktop inode/directory
xdg-mime default nemo.desktop application/x-directory
xdg-mime default org.mozilla.Thunderbird.desktop x-scheme-handler/mailto
xdg-mime default vlc.desktop video/mp4
xdg-mime default vlc.desktop video/x-matroska
xdg-mime default vlc.desktop video/x-msvideo
xdg-mime default vlc.desktop video/quicktime
xdg-mime default vlc.desktop x-flv
xdg-mime default vlc.desktop x-ms-wmv
xdg-mime default org.geeqie.Geeqie.desktop image/jpeg
xdg-mime default org.geeqie.Geeqie.desktop image/png
xdg-mime default org.geeqie.Geeqie.desktop image/gif
xdg-mime default org.geeqie.Geeqie.desktop image/bmp
xdg-mime default org.geeqie.Geeqie.desktop image/svg+xml
xdg-mime default audacious.desktop audio/mpeg
xdg-mime default audacious.desktop audio/wav
xdg-mime default audacious.desktop audio/ogg
xdg-mime default audacious.desktop audio/x-flac
xdg-mime default audacity.desktop audio/x-ms-wma
xdg-mime default audacity.desktop audio/wav
xdg-mime default org.gnome.font-viewer.desktop font/ttf
xdg-mime default org.gnome.font-viewer.desktop font/otf
xdg-mime default org.x.editor.desktop text/plain
xdg-settings set default-web-browser firefox.desktop
xdg-mime default firefox.desktop text/html
xdg-mime default xreader.desktop application/pdf
xdg-mime default org.gnome.FileRoller.desktop application/zip
xdg-mime default org.gnome.FileRoller.desktop application/x-tar
xdg-mime default org.gnome.FileRoller.desktop application/x-gzip
xdg-mime default org.gnome.FileRoller.desktop application/x-bzip2
#
sudo nft list ruleset
#Удаление временных файлов.
echo -e "\033[36mУдаление временных файлов.\033[0m"
sed -i \047/#TechnicalString/d\047 ~/.config/sway/config
sed -i \047s/#TechnicalSymbol//\047 ~/.config/sway/config
#rm ~/archinstall.sh' > /mnt/home/"$username"/archinstall.sh
#
# Обновление системного кэша шрифтов Fontconfig
echo -e "\033[36mОбновление системного кэша шрифтов...\033[0m"
arch-chroot /mnt fc-cache -fv
#
#Настройка samba (Стандартный набор программ взаимодействия Windows для Linux и Unix).
echo -e "\033[36mНастройка samba (Стандартный набор программ взаимодействия Windows для Linux и Unix).\033[0m"
mkdir /mnt/var/lib/samba/usershares
arch-chroot /mnt groupadd -r sambashare
arch-chroot /mnt chown root:sambashare /var/lib/samba/usershares
arch-chroot /mnt chmod 1770 /var/lib/samba/usershares
arch-chroot /mnt gpasswd -a "$username" sambashare
#
#Настройка virtualbox учитывая хост/гость в Wayland.
echo -e "\033[36mНастройка virtualbox учитывая хост/гость.\033[0m"
GPU_INFO=$(lspci | grep -iE 'vga|3d')
if echo "$GPU_INFO" | grep -iE -q 'vmware svga|virtualbox'; then
    echo -e "\033[36mНастройка системы в режиме ГОСТЯ VirtualBox...\033[0m"
    arch-chroot /mnt systemctl enable vboxservice.service
    # Добавляем пользователя в группу для доступа к общим папкам (Shared Folders)
    arch-chroot /mnt gpasswd -a "$username" vboxsf
    echo "WLR_NO_HARDWARE_CURSORS=1
WLR_RENDERER=pixman
WLR_DRM_NO_MODIFIERS=1" >> /mnt/etc/environment
    echo "exec VBoxClient-all" | tee -a /mnt/home/"$username"/.config/sway/config /mnt/root/.config/sway/config
else
    echo -e "\033[36mНастройка системы в режиме ХОСТА (Эмуляция виртуальных машин)...\033[0m"
    arch-chroot /mnt pacman -Sy virtualbox-host-dkms virtualbox --noconfirm
    arch-chroot /mnt sudo -u "$username" yay -S virtualbox-ext-oracle --noconfirm
    echo "vboxdrv
vboxnetflt
vboxnetadp" > /mnt/etc/modules-load.d/virtualboxhosts.conf
    # Добавляем пользователя в группу управления виртуальными машинами
    arch-chroot /mnt gpasswd -a "$username" vboxusers
fi
#
#Ограничение на размер дампа.
echo -e "\033[36mОграничение на размер дампа.\033[0m"
echo "* hard core 0" >> /mnt/etc/security/limits.conf
#
#Настройка прав: Только пользователь создатель имеет разрешения на чтение, запись и выполнение.
echo -e "\033[36mНастройка прав: Только пользователь создатель имеет разрешения на чтение, запись и выполнение.\033[0m"
sed -i 's/umask 022/umask 077/' /mnt/etc/profile
#
#Настройка разрешения локального имени хоста (mDNS для Avahi/SANE/CUPS).
echo -e "\033[36mНастройка разрешения локального имени хоста (nsswitch)...\033[0m"
sed -i 's/^hosts:.*/hosts: mymachines mdns_minimal [NOTFOUND=return] resolve [!UNAVAIL=return] files myhostname dns/' /mnt/etc/nsswitch.conf
#
#Обновление часового пояса после подключения к сети через NetworkManager.
echo -e "\033[36mОбновление часового пояса после подключения к сети через NetworkManager.\033[0m"
echo '#!/bin/sh
case "$2" in
    up)
        timedatectl set-timezone "$(curl -f https://ipapi.co/timezone)"
    ;;
esac' > /mnt/etc/NetworkManager/dispatcher.d/09-timezone
#
# Делаем системные скрипты и меню Wofi исполняемыми.
echo -e "\033[36mВыдача прав на исполнение для системных скриптов и меню...\033[0m"
chmod +x /mnt/etc/NetworkManager/dispatcher.d/09-timezone /mnt/home/"$username"/archinstall.sh /mnt/usr/local/bin/kmsvnc-tty-watcher.sh
chmod +x /mnt/home/"$username"/.config/scripts/* /mnt/root/.config/scripts/*
chmod +x /mnt/home/"$username"/.config/waybar/scripts/* /mnt/root/.config/waybar/scripts/*
chmod +x /mnt/home/"$username"/.config/sway/scripts/* /mnt/root/.config/sway/scripts/*
chmod +x /mnt/home/"$username"/.config/wofi/scripts/* /mnt/root/.config/wofi/scripts/*
#
#Удаленное включение компьютера с помощью Wake-on-LAN (WOL).
echo -e "\033[36mУдаленное включение компьютера с помощью Wake-on-LAN (WOL).\033[0m"
arch-chroot /mnt ethtool -s "$netdev" wol g
#
#Добавление правил auditd (Аудит доступа к основным файлам общей безопасности).
echo -e "\033[36mДобавление правил auditd (Аудит доступа к основным файлам общей безопасности).\033[0m"
echo '-w /etc/group -p wa -k identity
-w /etc/passwd -p wa -k identity
-w /etc/shadow -p wa -k identity
-w /etc/sudoers -p wa -k identity' > /mnt/etc/audit/rules.d/rules.rules
#
#Создание конфига xdg-user-dirs (Пользовательские директории).
echo -e "\033[36mСоздание конфига xdg-user-dirs (Пользовательские директории).\033[0m"
echo 'XDG_DESKTOP_DIR="$HOME/Documents/Desktop"
XDG_DOCUMENTS_DIR="$HOME/Documents"
XDG_DOWNLOAD_DIR="$HOME/Documents/Downloads"
XDG_MUSIC_DIR="$HOME/Documents/Music"
XDG_PICTURES_DIR="$HOME/Documents/Pictures"
XDG_PROJECTS_DIR="$HOME/Documents/Projects"
XDG_PUBLICSHARE_DIR="$HOME/Documents/Public"
XDG_TEMPLATES_DIR="$HOME/Documents/Templates"
XDG_VIDEOS_DIR="$HOME/Documents/Videos"' | tee /mnt/home/"$username"/.config/user-dirs.dirs /mnt/root/.config/user-dirs.dirs
#
#Передача прав созданному пользователю.
echo -e "\033[36mПередача прав созданному пользователю.\033[0m"
arch-chroot /mnt chown -R "$username" /home/"$username"/
arch-chroot /mnt gpasswd -a "$username" input
#Ограничение прав к ключям ssh.
echo -e "\033[36mОграничение прав к ключям ssh.\033[0m"
chmod 600 /mnt/etc/ssh/sshd_config
#
#Установка завершена, после перезагрузки вас встретит настроенная и готовая к работе ОС.
echo -e "\033[36mУстановка завершена, после перезагрузки скрипт продолжит установку.\033[0m"
while [[ 0 -ne $tic ]]; do
    echo -e "\033[31m...\033[36m$tic\033[31m...\033[0m"
    sleep 1
    tic=$(($tic-1))
done
#fdisk -l
lsblk -l
