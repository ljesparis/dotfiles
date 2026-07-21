#!/bin/bash

STATE_FILE="/tmp/waybar_dropdown_state"

status() {
    if [[ -f "$STATE_FILE" ]]; then
        echo '{"text":"▴","class":"open","tooltip":"Menú abierto"}'
    else
        echo '{"text":"▾","class":"closed","tooltip":"Menú cerrado"}'
    fi
}

toggle() {
    if [[ -f "$STATE_FILE" ]]; then
        rm "$STATE_FILE"
    else
        touch "$STATE_FILE"
        choice=$(echo -e "Opción 1\nOpción 2\nOpción 3" | wofi --dmenu --width 200)
        case "$choice" in
            "Opción 1") notify-send "Elegiste Opción 1" ;;
            "Opción 2") notify-send "Elegiste Opción 2" ;;
            "Opción 3") notify-send "Elegiste Opción 3" ;;
        esac
        rm "$STATE_FILE"
    fi
    pkill -RTMIN+9 waybar
}

case "$1" in
    status) status ;;
    toggle) toggle ;;
esac
