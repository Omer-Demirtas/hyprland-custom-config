#!/bin/bash

# Laptop kapağı veya Alt+L kısayolu ile laptop ekranını aç/kapat

# eDP-1 bağlı mı kontrol et
if hyprctl monitors 2>/dev/null | grep -q "eDP-1"; then
    # Laptop ekranı bağlı, kapat
    hyprctl keyword monitor "eDP-1,disable"
    notify-send "Laptop ekranı kapalı" "Harici monitöre geçildi"
else
    # Laptop ekranı kapalı, aç
    hyprctl keyword monitor "eDP-1,2880x1800@120.00,0x0,2.25"
    notify-send "Laptop ekranı açık"
fi
