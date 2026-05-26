#!/bin/bash
set -e

# 1. Проверка прав root
if [[ $EUID -ne 0 ]]; then
    echo "❌ Ошибка: требуется запуск от имени root."
    echo "Используйте: sudo bash $0"
    exit 1
fi

# Переменные
REBOOT_SCRIPT="/usr/local/bin/random_reboot.sh"
CRON_FILE="/etc/cron.d/random_reboot"
LOG_FILE="/var/log/random_reboot.log"
TZ_MSK="Europe/Moscow"

echo "🚀 Настройка автоматической перезагрузки (03:00–04:00 МСК)..."

# Резервное копирование, если файлы уже существуют
[[ -f "$REBOOT_SCRIPT" ]] && cp "$REBOOT_SCRIPT" "${REBOOT_SCRIPT}.bak.$(date +%F_%T)" 2>/dev/null || true
[[ -f "$CRON_FILE" ]]    && cp "$CRON_FILE"    "${CRON_FILE}.bak.$(date +%F_%T)"      2>/dev/null || true

# 2. Создание скрипта перезагрузки
echo "📝 Создание: $REBOOT_SCRIPT"
cat > "$REBOOT_SCRIPT" << 'INNEREOF'
#!/bin/bash
# === НАСТРОЙКИ ===
DRY_RUN=false  # ⚠️ Поставьте true для теста (перезагрузка не выполнится)
TZ="Europe/Moscow"
LOG="/var/log/random_reboot.log"
# ================
export TZ

DELAY=$(( RANDOM % 3600 ))
MINUTES=$(( DELAY / 60 ))
echo "[$(date)] Запланирована перезагрузка через ${MINUTES} мин (${DELAY} сек)" >> "$LOG"

sleep "$DELAY"

if [[ "$DRY_RUN" == "true" ]]; then
    echo "[$(date)] [ТЕСТ] Перезагрузка пропущена (режим отладки)" >> "$LOG"
else
    echo "[$(date)] Выполняется перезагрузка сервера" >> "$LOG"
    systemctl reboot
fi
INNEREOF
chmod 750 "$REBOOT_SCRIPT"

# 3. Создание cron-задачи
echo "⏱️ Создание: $CRON_FILE"
cat > "$CRON_FILE" << EOF
# Часовой пояс для cron
CRON_TZ=${TZ_MSK}
# Ежедневно в 03:00 МСК
0 3 * * * root ${REBOOT_SCRIPT}
EOF
chmod 644 "$CRON_FILE"

# 4. Подготовка лог-файла
touch "$LOG_FILE"
chmod 640 "$LOG_FILE"

# 5. Итог
echo ""
echo "✅ Настройка успешно завершена!"
echo "----------------------------------------"
echo "📂 Файлы:"
echo "  Скрипт: $REBOOT_SCRIPT"
echo "  Cron:   $CRON_FILE"
echo "  Лог:    $LOG_FILE"
echo "----------------------------------------"
echo "🧪 Тестирование:"
echo "1. Откройте: sudo nano $REBOOT_SCRIPT"
echo "2. Измените DRY_RUN=false на DRY_RUN=true"
echo "3. Дождитесь 03:00 МСК или запустите вручную: sudo $REBOOT_SCRIPT"
echo "4. Проверьте логи: sudo tail -f $LOG_FILE"
echo "5. После теста верните DRY_RUN=false для боевой работы."
