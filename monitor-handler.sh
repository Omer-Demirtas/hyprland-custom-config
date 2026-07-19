#!/bin/bash

# Önce HDMI bağlı mı diye genel bir kontrol yap
if hyprctl monitors | grep -q "HDMI-A-1"; then

    # Laptop ekranını kapat (İsteğine göre)
    hyprctl keyword monitor "eDP-1,disable"

    # ŞİMDİ HANGİ MONİTÖRÜN TAKILI OLDUĞUNA BAKALIM
    # "SyncMaster" kelimesi çıktı içinde geçiyor mu? (Senin şu anki monitörün)
    if hyprctl monitors | grep -q "SyncMaster"; then
        # ---> ŞU ANKİ (Düşük Çözünürlüklü) Monitör Ayarları
        # Scale 1.2 yaptık, istersen 1.25 yapabilirsin.
        hyprctl keyword monitor "HDMI-A-1, 1680x1050@60, 0x0, 1.2"
    else
        # ---> DİĞER (Yüksek Çözünürlüklü) Monitör Ayarları
        # SyncMaster değilse, demek ki o güçlü monitörünü taktın.
        hyprctl keyword monitor "HDMI-A-1, 2560x1440@99.95, 0x0, 1.25"
    fi

else
    # HDMI bağlı değilse: Laptop ekranına dön
    hyprctl keyword monitor "eDP-1, 2880x1800@120.00, 0x0, 2.25"
    hyprctl keyword monitor "HDMI-A-1, disable"
fi
