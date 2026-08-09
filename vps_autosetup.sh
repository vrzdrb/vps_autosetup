#!/bin/bash
#
# VPS Auto Setup
# Скрипт для первоначальной настройки VPS на Ubuntu/Debian.
#
# Важно:
# - Скрипт должен запускаться от root.
# - Рекомендуется выполнять пункты по порядку:
#   1 -> 2 -> 3 -> 4 -> 5 -> 6 ...
# - После изменения SSH-порта обязательно используйте новый порт
#   при последующем подключении.
# - После настройки Fail2ban проверьте, что в jail указан актуальный SSH-порт.
#
# Проверка на root
if [ "$(id -u)" != "0" ]; then
echo "Этот скрипт должен быть запущен от root" 1>&2
exit 1
fi
# Прерывание при ошибке
set -e
# Цвета
PURPLE='\e[38;5;213m'
CYAN='\e[96m'
GREEN='\e[92m'
YELLOW='\e[93m'
RED='\e[91m'
DIM='\e[2m'
NC='\e[0m' # No Color
# Функция для отображения заголовка
show_header() {
clear
echo -e "${PURPLE}  _    ______  _____                __                  __             ${NC}"
echo -e "${PURPLE} | |  / / __ \/ ___/   ____ ___  __/ /_____  ________  / /___  ______  ${NC}"
echo -e "${PURPLE} | | / / /_/ /\__ \   / __ '/ / / / __/ __ \/ ___/ _ \/ __/ / / / __ \ ${NC}"
echo -e "${PURPLE} | |/ / ____/___/ /  / /_/ / /_/ / /_/ /_/ (__  )  __/ /_/ /_/ / /_/ / ${NC}"
echo -e "${PURPLE} |___/_/    /____/   \__,_/\__,_/\__/\____/____/\___/\__/\__,_/ .___/  ${NC}"
echo -e "${PURPLE}                                                             /_/       ${NC}"
echo ""
}
# Функция для отображения меню
show_menu() {
show_header
echo -e "${PURPLE} 1.${NC} ${CYAN}Обновление системы${NC}"
echo -e "${PURPLE} 2.${NC} ${CYAN}Установка базового ПО${NC}"
echo -e "${PURPLE} 3.${NC} ${CYAN}Настройки сети${NC}"
echo -e "${PURPLE} 4.${NC} ${CYAN}Установка часового пояса${NC}"
echo -e "${PURPLE} 5.${NC} ${CYAN}Автоматическая перезагрузка по расписанию${NC}"
echo -e "${PURPLE} 6.${NC} ${CYAN}Установить политику паролей${NC}"
echo -e "${PURPLE} 7.${NC} ${CYAN}Создание пользователя${NC}"
echo -e "${PURPLE} 8.${NC} ${CYAN}Настройки SSH${NC}"
echo -e "${PURPLE} 9.${NC} ${CYAN}Настройки UFW${NC}"
echo -e "${PURPLE}10.${NC} ${CYAN}Запретить РКН (UFW)${NC} ${DIM}→ github.com/C24Be/AS_Network_List${NC}"
echo -e "${PURPLE}11.${NC} ${CYAN}Добавить подкачку${NC}"
echo -e "${PURPLE}12.${NC} ${CYAN}Включить логгирование sudo${NC}"
echo -e "${PURPLE}13.${NC} ${CYAN}Установить и настроить fail2ban${NC}"
echo -e "${PURPLE}14.${NC} ${CYAN}Изменить порты fail2ban${NC}"
echo -e "${PURPLE}15.${NC} ${CYAN}VPS Audit${NC} ${DIM}→ github.com/vernu/vps-audit${NC}"
echo -e "${PURPLE}16.${NC} ${CYAN}IPRegion${NC} ${DIM}→ ipregion.vrnt.xyz${NC}"
echo -e "${PURPLE}17.${NC} ${CYAN}IPQuality${NC} ${DIM}→ Check.Place${NC}"
echo -e "${PURPLE}18.${NC} ${CYAN}bench.sh${NC} ${DIM}→ github.com/teddysun/across${NC}"
echo -e "${PURPLE}19.${NC} ${CYAN}Установка Docker${NC}"
echo -e "${PURPLE}20.${NC} ${CYAN}Установка и настройка Micro${NC}"
echo -e "${PURPLE} 0.${NC} ${CYAN}Выход${NC}"
echo ""
echo -ne "${CYAN}Выберите пункт меню: ${NC}"
}
# ==========================================
# 1. Обновление системы
# ==========================================
run_update_upgrade() {
echo -e "${CYAN}Обновление системы...${NC}"
apt update -y
apt upgrade -y
apt autoremove -y
apt autoclean -y
echo -e "${GREEN}✓ Обновление системы завершено!${NC}"
echo -e "${YELLOW}Нажмите Enter для возврата в меню...${NC}"
read -r
}
# ==========================================
# 2. Установка базового ПО
# ==========================================
install_base_software() {
echo -e "${CYAN}Установка базового ПО...${NC}"
apt update
apt install -y tmux mc ufw htop jq sudo cron

# ==========================================
# Настройка tmux (Системный буфер обмена и хоткеи)
# ==========================================
echo -e "${CYAN}Настройка tmux...${NC}"
cat << 'EOF' > ~/.tmux.conf
# Синхронизация буфера tmux с системным буфером обмена (через OSC 52)
set -g set-clipboard on

# Включение поддержки мыши (упрощает выделение текста мышкой)
set -g mouse on

# Хоткеи, максимально близкие к системным (Ctrl+Shift+C / Ctrl+Shift+V)
# Копирование выделенного текста (работает в режиме копирования)
bind -T copy-mode-vi C-S-c send-keys -X copy-selection
# Вставка из буфера обмена в любую часть терминала
bind -T root C-S-v paste-buffer
EOF
echo -e "${GREEN}✓ tmux настроен.${NC}"
echo -e "${DIM}  Примечание: Если ваш локальный терминал перехватывает Ctrl+Shift+C/V,${NC}"
echo -e "${DIM}  используйте нативное копирование терминала — оно будет работать благодаря set-clipboard.${NC}"

# ==========================================
# Настройка темы Midnight Commander (nicedark)
# ==========================================
echo -e "${CYAN}Настройка темы Midnight Commander (nicedark)...${NC}"
MC_DIR="$HOME/.config/mc"
MC_INI="$MC_DIR/ini"
mkdir -p "$MC_DIR"

# Создаем или модифицируем конфиг для текущего пользователя (root)
if [ ! -f "$MC_INI" ]; then
    echo -e "[Midnight-Commander]\nskin=nicedark" > "$MC_INI"
else
    if grep -q "^skin=" "$MC_INI"; then
        sed -i 's/^skin=.*/skin=nicedark/' "$MC_INI"
    else
        if ! grep -q "^\[Midnight-Commander\]" "$MC_INI"; then
            echo -e "\n[Midnight-Commander]\nskin=nicedark" >> "$MC_INI"
        else
            sed -i '/^\[Midnight-Commander\]/a skin=nicedark' "$MC_INI"
        fi
    fi
fi

# Применяем тему для всех будущих пользователей (копируем в /etc/skel)
SKEL_MC_DIR="/etc/skel/.config/mc"
mkdir -p "$SKEL_MC_DIR"
cp "$MC_INI" "$SKEL_MC_DIR/ini"

echo -e "${GREEN}✓ Тема mc установлена на nicedark (для root и будущих пользователей).${NC}"

echo -e "${GREEN}✓ Базовое ПО установлено!${NC}"
echo -e "${YELLOW}Нажмите Enter для возврата в меню...${NC}"
read -r
}
# ==========================================
# 3. Настройки сети
# ==========================================
setup_network() {
echo -e "${CYAN}Настройка сети...${NC}"
echo -e "${CYAN}Установка и настройка systemd-resolved...${NC}"
apt install -y systemd-resolved
tee /etc/systemd/resolved.conf <<EOF
[Resolve]
DNS=1.1.1.1 8.8.8.8 1.0.0.1 8.8.4.4
#FallbackDNS=9.9.9.9
Domains=~.
DNSSEC=yes
DNSOverTLS=yes
EOF
systemctl enable systemd-resolved.service
systemctl start systemd-resolved.service
systemctl restart systemd-resolved.service
echo -e "${CYAN}Настройка BBR и отключение IPv6...${NC}"
if ! grep -q "net.core.default_qdisc = fq" /etc/sysctl.conf; then echo "net.core.default_qdisc = fq" >> /etc/sysctl.conf; fi
if ! grep -q "net.ipv4.tcp_congestion_control = bbr" /etc/sysctl.conf; then echo "net.ipv4.tcp_congestion_control = bbr" >> /etc/sysctl.conf; fi
if ! grep -q "net.ipv6.conf.all.disable_ipv6 = 1" /etc/sysctl.conf; then echo "net.ipv6.conf.all.disable_ipv6 = 1" >> /etc/sysctl.conf; fi
if ! grep -q "net.ipv6.conf.default.disable_ipv6 = 1" /etc/sysctl.conf; then echo "net.ipv6.conf.default.disable_ipv6 = 1" >> /etc/sysctl.conf; fi
if ! grep -q "net.ipv6.conf.lo.disable_ipv6 = 1" /etc/sysctl.conf; then echo "net.ipv6.conf.lo.disable_ipv6 = 1" >> /etc/sysctl.conf; fi
sysctl -p
echo -e "${GREEN}✓ Настройки сети завершены!${NC}"
echo -e "${YELLOW}Нажмите Enter для возврата в меню...${NC}"
read -r
}
# ==========================================
# 4. Установка часового пояса
# ==========================================
setup_timezone() {
echo -e "${CYAN}=== Настройка часового пояса ===${NC}"
CURRENT_TZ=$(timedatectl show --property=Timezone --value 2>/dev/null || timedatectl | grep "Time zone" | awk '{print $3}')
echo -e "${CYAN}Текущий часовой пояс: ${GREEN}${CURRENT_TZ}${NC}"
echo ""
echo -e "${CYAN}Популярные часовые пояса:${NC}"
echo -e "  ${DIM}Europe/Moscow${NC}     — Москва"
echo -e "  ${DIM}Europe/Kiev${NC}       — Киев"
echo -e "  ${DIM}Europe/Minsk${NC}      — Минск"
echo -e "  ${DIM}Europe/Berlin${NC}     — Берлин"
echo -e "  ${DIM}Europe/London${NC}     — Лондон"
echo -e "  ${DIM}America/New_York${NC}  — Нью-Йорк"
echo -e "  ${DIM}Asia/Almaty${NC}       — Алматы"
echo -e "  ${DIM}Asia/Tashkent${NC}     — Ташкент"
echo ""
echo -e "${CYAN}Полный список: ${DIM}timedatectl list-timezones${NC}"
echo ""
echo -ne "${CYAN}Введите новый часовой пояс (или Enter для отмены): ${NC}"
read -r new_tz
if [ -n "$new_tz" ]; then
if timedatectl set-timezone "$new_tz" 2>/dev/null; then
echo -e "${GREEN}✓ Часовой пояс установлен: $new_tz${NC}"
else
echo -e "${RED}Ошибка: не удалось установить часовой пояс '$new_tz'${NC}"
echo -e "${YELLOW}Проверьте правильность написания. Список: timedatectl list-timezones${NC}"
fi
else
echo -e "${YELLOW}Изменения отменены.${NC}"
fi
echo -e "${YELLOW}Нажмите Enter для возврата в меню...${NC}"
read -r
}
# ==========================================
# 5. Автоматическая перезагрузка по расписанию
# ==========================================
setup_auto_reboot() {
echo -e "${CYAN}=== Автоматическая перезагрузка по расписанию ===${NC}"
CURRENT_REBOOT=$(crontab -l 2>/dev/null | grep "/sbin/reboot" || echo "не настроено")
echo -e "${CYAN}Текущее расписание перезагрузки: ${GREEN}${CURRENT_REBOOT}${NC}"
echo ""
echo -e "${PURPLE}1.${NC} ${CYAN}Ежедневно${NC}"
echo -e "${PURPLE}2.${NC} ${CYAN}Еженедельно${NC}"
echo -e "${PURPLE}3.${NC} ${CYAN}Ежемесячно${NC}"
echo -e "${PURPLE}4.${NC} ${CYAN}Отключить автоперезагрузку${NC}"
echo ""
echo -ne "${CYAN}Выберите частоту: ${NC}"
read -r freq
case $freq in
4)
crontab -l 2>/dev/null | grep -v "/sbin/reboot" | crontab - 2>/dev/null || true
echo -e "${GREEN}✓ Автоперезагрузка отключена${NC}"
;;
1|2|3)
echo -ne "${CYAN}Введите час перезагрузки (0-23): ${NC}"
read -r hour
if ! [[ "$hour" =~ ^[0-9]+$ ]] || [ "$hour" -lt 0 ] || [ "$hour" -gt 23 ]; then
echo -e "${RED}Некорректный час. Отменено.${NC}"
echo -e "${YELLOW}Нажмите Enter для возврата в меню...${NC}"
read -r
return 0
fi
echo -ne "${CYAN}Введите минуты (0-59): ${NC}"
read -r minute
if ! [[ "$minute" =~ ^[0-9]+$ ]] || [ "$minute" -lt 0 ] || [ "$minute" -gt 59 ]; then
echo -e "${RED}Некорректные минуты. Отменено.${NC}"
echo -e "${YELLOW}Нажмите Enter для возврата в меню...${NC}"
read -r
return 0
fi
case $freq in
1)
cron_expr="$minute $hour * * *"
desc="Ежедневно в ${hour}:$(printf '%02d' $minute)"
;;
2)
echo -e "${CYAN}Выберите день недели:${NC}"
echo -e "  ${PURPLE}1${NC} — Понедельник"
echo -e "  ${PURPLE}2${NC} — Вторник"
echo -e "  ${PURPLE}3${NC} — Среда"
echo -e "  ${PURPLE}4${NC} — Четверг"
echo -e "  ${PURPLE}5${NC} — Пятница"
echo -e "  ${PURPLE}6${NC} — Суббота"
echo -e "  ${PURPLE}7${NC} — Воскресенье"
echo -ne "${CYAN}День: ${NC}"
read -r dow
if ! [[ "$dow" =~ ^[1-7]$ ]]; then
echo -e "${RED}Некорректный день. Отменено.${NC}"
echo -e "${YELLOW}Нажмите Enter для возврата в меню...${NC}"
read -r
return 0
fi
cron_expr="$minute $hour * * $dow"
desc="Еженедельно, день $dow в ${hour}:$(printf '%02d' $minute)"
;;
3)
echo -ne "${CYAN}Введите день месяца (1-28): ${NC}"
read -r dom
if ! [[ "$dom" =~ ^[0-9]+$ ]] || [ "$dom" -lt 1 ] || [ "$dom" -gt 28 ]; then
echo -e "${RED}Некорректный день месяца. Отменено.${NC}"
echo -e "${YELLOW}Нажмите Enter для возврата в меню...${NC}"
read -r
return 0
fi
cron_expr="$minute $hour $dom * *"
desc="Ежемесячно, $dom-го числа в ${hour}:$(printf '%02d' $minute)"
;;
esac
# Удаляем старые записи перезагрузки
crontab -l 2>/dev/null | grep -v "/sbin/reboot" | crontab - 2>/dev/null || true
# Добавляем новую
(crontab -l 2>/dev/null; echo "$cron_expr /sbin/reboot") | crontab -
echo -e "${GREEN}✓ Расписание установлено: $desc${NC}"
echo -e "${GREEN}  Cron: $cron_expr /sbin/reboot${NC}"
;;
*)
echo -e "${RED}Неверный выбор!${NC}"
;;
esac
echo -e "${YELLOW}Нажмите Enter для возврата в меню...${NC}"
read -r
}
# ==========================================
# 6. Установить политику паролей
# ==========================================
configure_password_policy() {
echo -e "${CYAN}=== Настройка политики паролей ===${NC}"
local pam_file="/etc/pam.d/common-password"
local pwquality_conf="/etc/security/pwquality.conf"
apt-get install -y libpam-pwquality
sed -i '/pam_pwquality.so/d' "$pam_file"
echo 'password requisite pam_pwquality.so retry=3 minlen=12 ucredit=-1 lcredit=-1 dcredit=-1 ocredit=-1 enforce_for_root' | tee -a "$pam_file" > /dev/null
cat > "$pwquality_conf" <<EOF
minlen = 12
ucredit = -1
lcredit = -1
dcredit = -1
ocredit = -1
EOF
pam-auth-update --force
echo -e "${GREEN}[OK] Политика паролей настроена.${NC}"
echo -e "${YELLOW}Внимание: если вы уже создали пользователя, вам потребуется сменить ему пароль, чтобы новая политика вступила в силу.${NC}"
echo -e "${YELLOW}Нажмите Enter для возврата в меню...${NC}"
read -r
}
# ==========================================
# 7. Создание пользователя
# ==========================================
create_user() {
echo -e "${CYAN}Создание нового пользователя...${NC}"
echo -ne "${CYAN}Введите имя пользователя: ${NC}"
read -r username
if id "$username" &>/dev/null; then
echo -e "${RED}Пользователь $username уже существует!${NC}"
else
useradd -m -s /bin/bash "$username"
echo -ne "${CYAN}Задайте пароль для пользователя $username: ${NC}"
passwd "$username"
usermod -aG sudo "$username"
echo -e "${GREEN}✓ Пользователь $username успешно создан и добавлен в группу sudo${NC}"
fi
echo -e "${YELLOW}Нажмите Enter для возврата в меню...${NC}"
read -r
}
# ==========================================
# 8. Настройки SSH
# ==========================================
setup_ssh() {
echo -e "${CYAN}Настройка SSH...${NC}"
echo -ne "${CYAN}Введите имя созданного пользователя (НЕ ROOT): ${NC}"
read -r username
IP=$(curl -s --max-time 5 ifconfig.me)
echo -e "${PURPLE}=======================================================================================${NC}"
echo -e "${PURPLE}ВНИМАТЕЛЬНО ПРОЧТИТЕ: сейчас вам нужно открыть терминал на своём компьютере${NC}"
echo -e "${PURPLE}И создать ssh-ключ для входа на сервер следующей командой:${NC}"
echo -e "${CYAN}ssh-keygen -t ed25519${NC}"
echo ""
echo -e "${PURPLE}Загрузите ключ на сервер (команда для Linux):${NC}"
echo -e "${CYAN}ssh-copy-id -i имяключа.pub $username@$IP${NC}"
echo ""
echo -e "${PURPLE}Команда для Windows:${NC}"
echo -e "${CYAN}cat id_ed25519.pub | ssh $username@$IP mkdir -p && cat >> ~/.ssh/authorized_keys${NC}"
echo ""
echo -e "${PURPLE}Попробуйте подключиться к вашему серверу при помощи этого ключа:${NC}"
echo -e "${CYAN}ssh -i имяключа $username@$IP${NC}"
echo ""
# Отключаем вход по паролю только после того, как пользователь подтвердит,
# что уже загрузил SSH-ключ и может подключиться по ключу.
echo -e "${PURPLE}ТОЛЬКО ЕСЛИ ВХОД УСПЕШЕН, нажмите здесь Enter для ОТКЛЮЧЕНИЯ ВХОДА В SSH ПО ПАРОЛЮ${NC}"
echo -e "${PURPLE}=======================================================================================${NC}"
read -r
SSHD_CONFIG="/etc/ssh/sshd_config"
SSH_CONFIG="/etc/ssh/ssh_config"
if [ ! -f "$SSHD_CONFIG" ]; then
echo -e "${RED}Ошибка: Файл $SSHD_CONFIG не найден${NC}"
echo -e "${YELLOW}Нажмите Enter для возврата в меню...${NC}"
read -r
return 0
fi
BACKUP_FILE="/etc/ssh/sshd_config.backup_$(date +%Y%m%d_%H%M%S)"
cp "$SSHD_CONFIG" "$BACKUP_FILE"
echo -e "${GREEN}Создана резервная копия: $BACKUP_FILE${NC}"
if grep -q "^PubkeyAuthentication" "$SSHD_CONFIG"; then sed -i 's/^PubkeyAuthentication.*/PubkeyAuthentication yes/' "$SSHD_CONFIG"; else echo "PubkeyAuthentication yes" >> "$SSHD_CONFIG"; fi
if grep -q "^PasswordAuthentication" "$SSHD_CONFIG"; then sed -i 's/^PasswordAuthentication.*/PasswordAuthentication no/' "$SSHD_CONFIG"; else echo "PasswordAuthentication no" >> "$SSHD_CONFIG"; fi
if grep -q "^GSSAPIAuthentication" "$SSHD_CONFIG"; then sed -i 's/^GSSAPIAuthentication.*/GSSAPIAuthentication no/' "$SSHD_CONFIG"; else echo "GSSAPIAuthentication no" >> "$SSHD_CONFIG"; fi
if grep -q "^PermitRootLogin" "$SSHD_CONFIG"; then sed -i 's/^PermitRootLogin.*/PermitRootLogin prohibit-password/' "$SSHD_CONFIG"; else echo "PermitRootLogin prohibit-password" >> "$SSHD_CONFIG"; fi
if grep -q "^GSSAPIAuthentication" "$SSH_CONFIG"; then sed -i 's/^GSSAPIAuthentication.*/GSSAPIAuthentication no/' "$SSH_CONFIG"; else echo "GSSAPIAuthentication no" >> "$SSH_CONFIG"; fi
if sshd -t -f "$SSHD_CONFIG"; then
echo -e "${GREEN}Конфигурация SSH корректна${NC}"
else
echo -e "${RED}Ошибка в конфигурации SSH! Восстанавливаем из резервной копии...${NC}"
cp "$BACKUP_FILE" "$SSHD_CONFIG"
echo -e "${GREEN}Конфигурация восстановлена из резервной копии${NC}"
echo -e "${YELLOW}Нажмите Enter для возврата в меню...${NC}"
read -r
return 0
fi
mkdir -p /etc/ssh/sshd_config.d
cat > /etc/ssh/sshd_config.d/99-security-settings.conf << 'EOF'
Port 22
PermitRootLogin prohibit-password
PubkeyAuthentication yes
PasswordAuthentication no
PermitEmptyPasswords no
GSSAPIAuthentication no
Protocol 2
X11Forwarding no
MaxAuthTries 3
MaxSessions 5
ClientAliveInterval 300
ClientAliveCountMax 2
UseDNS no
ChallengeResponseAuthentication no
KerberosAuthentication no
EOF
echo ""
read -p "$(echo -e ${CYAN}Введите новый SSH порт: ${NC})" port
echo ""
mkdir -p /home/$username/.ssh
chmod 700 /home/$username/.ssh
chown -R $username:$username /home/$username/.ssh
if [ -f /home/$username/.ssh/authorized_keys ]; then
chmod 600 /home/$username/.ssh/authorized_keys
chown $username:$username /home/$username/.ssh/authorized_keys
fi
sed -i "s/^#Port.*/Port $port/" /etc/ssh/sshd_config.d/99-security-settings.conf
sed -i "s/^Port.*/Port $port/" /etc/ssh/sshd_config.d/99-security-settings.conf
grep -q "^Port" /etc/ssh/sshd_config.d/99-security-settings.conf || echo "Port $port" >> /etc/ssh/sshd_config.d/99-security-settings.conf
if systemctl restart sshd; then
echo -e "${GREEN}Служба SSH перезапущена через sshd${NC}"
else
systemctl restart ssh
echo -e "${GREEN}Служба SSH перезапущена через ssh${NC}"
fi
echo -e "${GREEN}✓ SSH порт изменен на $port${NC}"
echo -e "${YELLOW}Нажмите Enter для возврата в меню...${NC}"
read -r
}
# ==========================================
# 9. Настройки UFW
# ==========================================
setup_ufw() {
echo -e "${CYAN}Настройка UFW...${NC}"
echo ""
read -p "$(echo -e ${CYAN}Введите ваш SSH порт: ${NC})" port
echo ""
# Разрешаем только SSH и HTTPS.
# Дополнительные порты при необходимости добавляются отдельно.
ufw --force reset
ufw limit $port/tcp comment 'SSH'
ufw allow 443/tcp comment 'WEB'
ufw --force enable
echo -e "${GREEN}✓ Настройки UFW завершены!${NC}"
echo -e "${YELLOW}Нажмите Enter для возврата в меню...${NC}"
read -r
}
# ==========================================
# 10. Запретить РКН (UFW)
# ==========================================
block_rkn() {
echo -e "${CYAN}Блокировка IP-адресов РКН...${NC}"
echo -e "${DIM}Источник: github.com/C24Be/AS_Network_List${NC}"
cat > add_blacklist.sh << 'EOF'
wget -O blacklist.txt https://raw.githubusercontent.com/C24Be/AS_Network_List/main/blacklists/blacklist.txt
if [[ ! -f blacklist.txt ]]; then
echo "Файл blacklist.txt не найден!"
exit 1
fi
while read -r subnet; do
ufw deny from "$subnet"
done < blacklist.txt
ufw status
EOF
chmod +x add_blacklist.sh
echo -e "${GREEN}Запускаем add_blacklist.sh...${NC}"
./add_blacklist.sh
if ! crontab -l 2>/dev/null | grep -q "add_blacklist.sh"; then
(crontab -l 2>/dev/null; echo "0 3 * * * $(pwd)/add_blacklist.sh") | crontab -
echo -e "${GREEN}Задание добавлено в crontab для ежедневного выполнения в 3:00 утра${NC}"
else
echo -e "${YELLOW}Задание уже существует в crontab${NC}"
fi
echo -e "${GREEN}✓ Настройка ufw под РКН завершена!${NC}"
echo -e "${YELLOW}Нажмите Enter для возврата в меню...${NC}"
read -r
}
# ==========================================
# 11. Добавить подкачку
# ==========================================
add_swap() {
echo -e "${CYAN}Добавление swap файла...${NC}"
swapfile="/swapfile"
if [ -f "$swapfile" ]; then
echo -e "${YELLOW}Swap файл уже существует${NC}"
else
dd if=/dev/zero of=$swapfile bs=1M count=1024
chmod 600 $swapfile
mkswap $swapfile
swapon $swapfile
echo "$swapfile none swap sw 0 0" >> /etc/fstab
echo -e "${GREEN}✓ 1Гб подкачки создан и активирован${NC}"
fi
echo -e "${YELLOW}Нажмите Enter для возврата в меню...${NC}"
read -r
}
# ==========================================
# 12. Включить логгирование sudo
# ==========================================
enable_sudo_logging() {
local sudoers_file="/etc/sudoers"
sed -i '/Defaults logfile/d' "$sudoers_file"
echo 'Defaults logfile="/var/log/sudo.log"' | tee -a "$sudoers_file" > /dev/null
if visudo -cf "$sudoers_file"; then
echo -e "${GREEN}[OK] Sudo logging enabled. Logs will be in /var/log/sudo.log${NC}"
else
echo -e "${RED}[ERROR] Failed to configure sudo logging${NC}"
fi
echo -e "${YELLOW}Нажмите Enter для возврата в меню...${NC}"
read -r
}
# ==========================================
# 13. Установить и настроить Fail2ban
# ==========================================
install_fail2ban() {
echo -e "${CYAN}=== Установка и настройка Fail2ban ===${NC}"
apt-get update
apt-get install -y fail2ban
SSH_PORT=$(grep -iE "^Port" /etc/ssh/sshd_config /etc/ssh/sshd_config.d/*.conf 2>/dev/null | grep -oE '[0-9]+' | head -n 1)
SSH_PORT=${SSH_PORT:-22}
echo -e "${YELLOW}Текущий порт SSH: $SSH_PORT${NC}"
read -p "Введите порты для защиты через запятую (например, $SSH_PORT,80,443) [по умолчанию $SSH_PORT]: " ports_input
ports_input=${ports_input:-$SSH_PORT}
read -p "Введите максимальное число неудачных попыток (maxretry) [по умолчанию 5]: " maxretry
maxretry=${maxretry:-5}
read -p "Введите время блокировки в секундах (bantime) [по умолчанию 3600]: " bantime
bantime=${bantime:-3600}
local jail_file="/etc/fail2ban/jail.local"
cat > "$jail_file" <<EOF
[DEFAULT]
ignoreip = 127.0.0.1/8 ::1
bantime  = $bantime
findtime = 600
maxretry = $maxretry
[sshd]
enabled = true
port = $ports_input
filter = sshd
logpath = /var/log/auth.log
maxretry = $maxretry
EOF
systemctl enable fail2ban
systemctl restart fail2ban
echo -e "${GREEN}[OK] Fail2ban установлен и настроен на порты: $ports_input${NC}"
echo -e "${YELLOW}Нажмите Enter для возврата в меню...${NC}"
read -r
}
# ==========================================
# 14. Изменить порты fail2ban
# ==========================================
change_fail2ban_ports() {
echo -e "${CYAN}=== Изменение портов Fail2ban ===${NC}"
local jail_file="/etc/fail2ban/jail.local"
if [ ! -f "$jail_file" ]; then
echo -e "${RED}Fail2ban ещё не установлен или файл конфигурации не найден.${NC}"
echo -e "${YELLOW}Нажмите Enter для возврата в меню...${NC}"
read -r
return 0
fi
# Читаем текущее значение port из jail.local,
# затем позволяем пользователю заменить его на новый список портов.
CURRENT_PORTS=$(grep -E "^port\s*=" "$jail_file" | head -n 1 | cut -d'=' -f2 | tr -d ' ')
CURRENT_PORTS=${CURRENT_PORTS:-"не указаны (используются стандартные)"}
echo -e "${YELLOW}Текущие порты: $CURRENT_PORTS${NC}"
read -p "Введите новые порты для защиты через запятую (например, 2222,80,443): " new_ports
if [ -z "$new_ports" ]; then
echo -e "${YELLOW}Ввод пустой, изменения отменены.${NC}"
else
if grep -q "^port\s*=" "$jail_file"; then
sed -i "s/^port\s*=.*/port = $new_ports/" "$jail_file"
else
sed -i "/^\[sshd\]/,/^\[/ s/enabled = true/enabled = true
port = $new_ports/" "$jail_file"
fi
systemctl restart fail2ban
echo -e "${GREEN}[OK] Порты обновлены на: $new_ports. Fail2ban перезапущен.${NC}"
fi
echo -e "${YELLOW}Нажмите Enter для возврата в меню...${NC}"
read -r
}
# ==========================================
# 15. VPS Audit
# ==========================================
run_vps_audit() {
echo -e "${CYAN}Запуск VPS Audit...${NC}"
echo -e "${DIM}Источник: github.com/vernu/vps-audit${NC}"
curl -O https://raw.githubusercontent.com/vernu/vps-audit/main/vps-audit.sh
chmod +x vps-audit.sh
./vps-audit.sh
echo -e "${YELLOW}Нажмите Enter для возврата в меню...${NC}"
read -r
}
# ==========================================
# 16. IPRegion
# ==========================================
run_ipregion() {
echo -e "${CYAN}Запуск IPRegion...${NC}"
echo -e "${DIM}Источник: ipregion.vrnt.xyz${NC}"
wget -O ipregion.sh https://ipregion.vrnt.xyz
chmod +x ipregion.sh
./ipregion.sh
echo -e "${YELLOW}Нажмите Enter для возврата в меню...${NC}"
read -r
}
# ==========================================
# 17. IPQuality
# ==========================================
run_ipquality() {
echo -e "${CYAN}Запуск IPQuality...${NC}"
echo -e "${DIM}Источник: Check.Place${NC}"
bash <(curl -sL https://Check.Place) -EI
echo -e "${YELLOW}Нажмите Enter для возврата в меню...${NC}"
read -r
}
# ==========================================
# 18. bench.sh
# ==========================================
run_bench() {
echo -e "${CYAN}Запуск bench.sh...${NC}"
echo -e "${DIM}Источник: github.com/teddysun/across${NC}"
curl -Lso- bench.sh | bash
echo -e "${YELLOW}Нажмите Enter для возврата в меню...${NC}"
read -r
}
# ==========================================
# 19. Установка Docker
# ==========================================
install_docker() {
echo -e "${CYAN}Определение операционной системы...${NC}"
if [ -f /etc/os-release ]; then
. /etc/os-release
OS_ID=$ID
else
echo -e "${RED}Не удалось определить ОС (файл /etc/os-release отсутствует).${NC}"
echo -e "${YELLOW}Нажмите Enter для возврата в меню...${NC}"
read -r
return 0
fi
if [ "$OS_ID" = "ubuntu" ]; then
echo -e "${CYAN}Обнаружена Ubuntu. Установка Docker для Ubuntu...${NC}"
apt remove -y docker.io docker-compose docker-compose-v2 docker-doc podman-docker containerd runc || true
apt update
apt install -y ca-certificates curl
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc
tee /etc/apt/sources.list.d/docker.sources <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: ${UBUNTU_CODENAME:-$VERSION_CODENAME}
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF
apt update
apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
systemctl enable docker
systemctl start docker
echo -e "${GREEN}✓ Docker успешно установлен и запущен!${NC}"
elif [ "$OS_ID" = "debian" ]; then
echo -e "${CYAN}Обнаружена Debian. Установка Docker для Debian...${NC}"
apt update
apt install -y ca-certificates curl
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc
tee /etc/apt/sources.list.d/docker.sources <<EOF
Types: deb
URIs: https://download.docker.com/linux/debian
Suites: $VERSION_CODENAME
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF
apt update
apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
systemctl enable docker
systemctl start docker
echo -e "${GREEN}✓ Docker успешно установлен и запущен!${NC}"
else
echo -e "${RED}Неподдерживаемая ОС: $OS_ID. Скрипт поддерживает только Ubuntu и Debian.${NC}"
fi
echo -e "${YELLOW}Нажмите Enter для возврата в меню...${NC}"
read -r
}
# ==========================================
# 20. Установка и настройка Micro
# ==========================================
install_micro() {
echo -e "${CYAN}=== Начало настройки Micro ===${NC}"
if ! command -v micro &> /dev/null; then
echo "Micro не найден. Начинаем установку..."
if command -v apt-get &> /dev/null; then
apt-get update && apt-get install -y micro
elif command -v dnf &> /dev/null; then
dnf install -y micro
elif command -v pacman &> /dev/null; then
pacman -Sy --noconfirm micro
elif command -v zypper &> /dev/null; then
zypper install -y micro
else
echo "Стандартный пакетный менеджер не найден. Установка через официальный скрипт..."
curl https://getmic.ro | bash -s -- -b /usr/local/bin
fi
echo -e "${GREEN}Micro успешно установлен.${NC}"
else
echo -e "${YELLOW}Micro уже установлен.${NC}"
fi
MICRO_CONFIG_DIR="$HOME/.config/micro"
SETTINGS_FILE="$MICRO_CONFIG_DIR/settings.json"
mkdir -p "$MICRO_CONFIG_DIR"
cat << 'EOF' > "$SETTINGS_FILE"
{
"/etc/*": {
"filetype": "conf"
},
"/home/*/.config/*": {
"filetype": "conf"
},
"autosu": true,
"colorscheme": "geany",
"mkparents": true,
"clipboard": "terminal"
}
EOF
echo -e "${GREEN}Файл settings.json успешно создан/обновлен.${NC}"
echo "Настраиваем micro как редактор по умолчанию..."
tee /etc/profile.d/micro-default.sh > /dev/null << 'PROFILE_EOF'
export EDITOR=micro
export VISUAL=micro
PROFILE_EOF
chmod +x /etc/profile.d/micro-default.sh
if ! grep -q "^EDITOR=micro" /etc/environment 2>/dev/null; then echo "EDITOR=micro" | tee -a /etc/environment > /dev/null; fi
if ! grep -q "^VISUAL=micro" /etc/environment 2>/dev/null; then echo "VISUAL=micro" | tee -a /etc/environment > /dev/null; fi
if command -v update-alternatives &> /dev/null; then
MICRO_PATH=$(command -v micro)
update-alternatives --install /usr/bin/editor editor "$MICRO_PATH" 100 2>/dev/null || true
update-alternatives --set editor "$MICRO_PATH" 2>/dev/null || true
fi
MC_INI=""
if [ -f "$HOME/.config/mc/ini" ]; then MC_INI="$HOME/.config/mc/ini"
elif [ -f "$HOME/.mc/ini" ]; then MC_INI="$HOME/.mc/ini"; fi
if [ -n "$MC_INI" ]; then
if grep -q "^editor=" "$MC_INI"; then sed -i 's/^editor=.*/editor=micro/' "$MC_INI"
else sed -i '/^\[Midnight-Commander\]/a editor=micro' "$MC_INI"; fi
echo -e "${GREEN}Конфигурация Midnight Commander обновлена.${NC}"
fi
echo -e "${GREEN}=== Настройка Micro успешно завершена! ===${NC}"
echo -e "${YELLOW}Важно: перезапустите терминал или mc, чтобы изменения вступили в силу.${NC}"
echo -e "${YELLOW}Нажмите Enter для возврата в меню...${NC}"
read -r
}
# ==========================================
# Главный цикл
# ==========================================
while true; do
show_menu
read -r choice
case $choice in
1) run_update_upgrade ;;
2) install_base_software ;;
3) setup_network ;;
4) setup_timezone ;;
5) setup_auto_reboot ;;
6) configure_password_policy ;;
7) create_user ;;
8) setup_ssh ;;
9) setup_ufw ;;
10) block_rkn ;;
11) add_swap ;;
12) enable_sudo_logging ;;
13) install_fail2ban ;;
14) change_fail2ban_ports ;;
15) run_vps_audit ;;
16) run_ipregion ;;
17) run_ipquality ;;
18) run_bench ;;
19) install_docker ;;
20) install_micro ;;
0) exit 0 ;;
*)
echo -e "${RED}Неверный выбор! Пожалуйста, выберите пункт от 0 до 20${NC}"
sleep 2
;;
esac
done
