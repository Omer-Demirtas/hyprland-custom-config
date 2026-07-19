#!/bin/bash
# Hyprland Custom Tools - Kurulum Scripti

set -e

echo "Hyprland Custom Tools Kuruluyor..."

# Home dizinini al
HYPR_DIR="$HOME/.config/hypr"
SCRIPTS_DIR="$HYPR_DIR/scripts"
LOCAL_BIN="$HOME/.local/bin"

# Scripts dizinini oluştur
mkdir -p "$SCRIPTS_DIR"
mkdir -p "$LOCAL_BIN"

# Hypr-zoom binary'sini kur
echo "Hypr-zoom binary'si kuruluyor..."
cp hypr-zoom/hypr-zoom "$LOCAL_BIN/hypr-zoom"
chmod +x "$LOCAL_BIN/hypr-zoom"

# Scriptleri kopyala
echo "Scriptler kopyalanıyor..."
cp monitor-handler.sh "$SCRIPTS_DIR/"
cp toggle-display.sh "$SCRIPTS_DIR/"
chmod +x "$SCRIPTS_DIR/monitor-handler.sh" "$SCRIPTS_DIR/toggle-display.sh"

# Hyprland.conf'a keybind'leri ekle
echo "Hyprland konfigürasyonu güncelleniyor..."
HYPRLAND_CONF="$HYPR_DIR/hyprland.conf"

# magnifier keybind'leri varsa güncelle, yoksa ekle
if ! grep -q "ALT, Q, exec, hypr-zoom" "$HYPRLAND_CONF" 2>/dev/null; then
    cat >> "$HYPRLAND_CONF" << 'EOF'

# Magnifier (hypr-zoom)
bind = ALT, Q, exec, hypr-zoom -target=1.0 -duration=400 -steps=60 -easing=InOutExpo -force
bind = ALT, W, exec, hypr-zoom -target=3.0 -duration=400 -steps=60 -easing=InOutExpo -force
bind = ALT, E, exec, hypr-zoom -target=4.0 -duration=400 -steps=60 -easing=InOutExpo -force
bind = ALT, R, exec, hypr-zoom -target=6.5 -duration=400 -steps=60 -easing=InOutExpo -force

# Laptop ekranı aç/kapat
bind = ALT, L, exec, ~/.config/hypr/scripts/toggle-display.sh

# Monitor handler
exec-once = ~/.config/hypr/scripts/monitor-handler.sh
EOF
else
    echo "Keybind'ler zaten mevcut, güncellenmedi."
fi

# ~/.local/bin PATH'e ekli mi kontrol et
if ! grep -q "HOME/.local/bin" "$HOME/.bashrc" 2>/dev/null; then
    echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.bashrc"
    echo "PATH güncellendi."
fi

echo "Kurulum tamamlandı!"
echo ""
echo "Kısayollar:"
echo "  Alt+Q: 1x zoom"
echo "  Alt+W: 3x zoom"
echo "  Alt+E: 4x zoom"
echo "  Alt+R: 6.5x zoom"
echo "  Alt+L: Laptop ekranı aç/kapat"
echo ""
echo "Hyprland'ı yeniden başlatmayı unutma: hyprctl reload"
