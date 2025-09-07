#!/bin/bash

######################################
# Print a given message in color
# Arguments:
#   Color.   eg: green, red
######################################
function print_color(){

  case $1 in
    "green") COLOR="\033[0;32m" ;;
    "red") COLOR="\033[0;31m" ;;
    "*") COLOR="\033[0m" ;;
  esac

  echo -e "${COLOR} $2 ${NC}"
}

function check_service_status(){

  is_service_active=$(systemctl is-active $1)

  if [ $is_service_active = "active" ]
  then
    print_color "green" "$1 сервис активен"
  else
    print_color "red" "$1 сервис не активен"
    return 1
  fi

}

# Имя процесса
PROCESS="nginx"
# URL для проверки
URL="https://httpbin.org/get"
# Файл для хранения PID процесса
PID_FILE="/run/${PROCESS}_monitor.pid"
# Файл для хранения лога
LOG_FILE="/var/log/monitoring.log"
# PID процесса
PID=$(pidof "$PROCESS")

print_color "green" "Проверка статуса процесса $PROCESS"
check_service_status nginx || exit 0


if [ -n "$PID" ]; then
    print_color "green" "Процесс $PROCESS запущен с PID $PID"

    # --- Проверка перезапуска ---
    if [ -f "$PID_FILE" ]; then
        OLD_PID=$(cat "$PID_FILE")
        if [ "$PID" != "$OLD_PID" ]; then
            echo "$(date) : Процесс $PROCESS перезапущен (старый PID=$OLD_PID, новый PID=$PID)" >> "$LOG_FILE"
        fi
    fi
    echo "$PID" > "$PID_FILE"

    # --- Проверка сервера ---
    RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" "$URL")
    if [ "$RESPONSE" -eq 200 ]; then
        print_color "green" "Удалось подключиться к $URL"
    else
	print_color "red" "Сервер $URL недоступен"
        echo "$(date) : Сервер $URL недоступен" >> "$LOG_FILE"
    fi
else
    print_color "red" "Процесс $PROCESS не запущен"
fi
