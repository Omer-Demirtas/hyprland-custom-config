#!/bin/bash
# Hyprland Custom Tools - Kurulum Scripti
# Idempotent: birden fazla kez çalıştırılabilir

set -euo pipefail

# Renk tanımları
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Argümanlar: --dry-run, --force, --uninstall
DRY_RUN=false
FORCE=false
UNINSTALL=false

for arg in "$@"; do
    case $arg in
        --dry-run)
            DRY_RUN=true
            echo -e "${YELLOW}[DRY-RUN] Gerçek değişiklik yapılmayacak.${NC}"
            ;;
        --force)
            FORCE=true
            ;;
        --uninstall)
            UNINSTALL=true
            ;;
    esac
done

# Hata fonksiyonları
error_exit() {
    echo -e "${RED}HATA: $1${NC}" >&2
    exit 1
}

# Home dizinlerini al
HYPR_DIR="$HOME/.config/hypr"
SCRIPTS_DIR="$HYPR_DIR/scripts"
LOCAL_BIN="$HOME/.local/bin"
HYPRLAND_CONF="$HYPR_DIR/hyprland.conf"

# Uninstall modu
if [ "$UNINSTALL" = true ]; then
    echo "Kaldırılıyor..."
    rm -f "$LOCAL_BIN/hypr-zoom"
    rm -f "$SCRIPTS_DIR/monitor-handler.sh"
    rm -f "$SCRIPTS_DIR/toggle-display.sh"
    
    # Hyprland.conf'tan keybind'leri kaldır (backup'tan geri yükle)
    if [ -f "$HYPRLAND_CONF.bak" ]; then
        cp "$HYPRLAND_CONF.bak" "$HYPRLAND_CONF"
        echo "Hyprland.conf geri yüklendi."
    fi
    echo "Kaldırma tamamlandı."
    exit 0
fi

# Temel dizinleri oluştur
mkdir -p "$SCRIPTS_DIR" "$LOCAL_BIN" || error_exit "Dizin oluşturulamadı"

echo "Hyprland Custom Tools Kuruluyor..."

# Hypr-zoom binary'sini kur
echo "Hypr-zoom binary'si kuruluyor..."
if [ -f "$LOCAL_BIN/hypr-zoom" ]; then
    if [ "$FORCE" = true ]; then
        echo "  Mevcut binary üzerine yazılıyor (--force)..."
    else
        echo "  Mevcut binary tespit edildi. Güncellemek için --force kullanın."
    fi
else
    cp hypr-zoom/hypr-zoom "$LOCAL_BIN/hypr-zoom" || error_exit "Binary kopyalanamadı"
    chmod +x "$LOCAL_BIN/hypr-zoom"
    echo "  Tamamlandı."
fi

# Scriptleri kopyala
echo "Scriptler kopyalanıyor..."
if [ "$FORCE" = true ] || [ ! -f "$SCRIPTS_DIR/monitor-handler.sh" ] || [ ! -f "$SCRIPTS_DIR/toggle-display.sh" ]; then
    cp monitor-handler.sh "$SCRIPTS_DIR/" || error_exit "monitor-handler.sh kopyalanamadı"
    cp toggle-display.sh "$SCRIPTS_DIR/" || error_exit "toggle-display.sh kopyalanamadı"
    chmod +x "$SCRIPTS_DIR/monitor-handler.sh" "$SCRIPTS_DIR/toggle-display.sh"
    echo "  Tamamlandı."
else
    echo "  Scriptler zaten mevcut. Güncellemek için --force kullanın."
fi

# Hyprland.conf güncelleme (idempotent)
echo "Hyprland konfigürasyonu güncelleniyor..."

# Backup oluştur (varsa)
if [ -f "$HYPRLAND_CONF" ] && [ ! -f "$HYPRLAND_CONF.bak" ]; then
    cp "$HYPRLAND_CONF" "$HYPRLAND_CONF.bak"
    echo "  Backup oluşturuldu: $HYPRLAND_CONF.bak"
fi

# Keybind'leri ekle veya güncelle
if grep -q "Magnifier (hypr-zoom)" "$HYPRLAND_CONF" 2>/dev/null; then
    if [ "$FORCE" = true ]; then
        echo "  Mevcut keybind'ler güncelleniyor..."
        # Önce eski bloğu kaldır, sonra yeni bloğu ekle
        sed -i '/# Magnifier (hypr-zoom)/,/# Monitor handler/d' "$HYPRLAND_CONF"
    else
        echo "  Keybind'ler zaten mevcut. Güncellemek için --force kullanın."
        exit 0
    fi
else
    # Yeni ekle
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
    echo "  Yeni keybind'ler eklendi."
fi

# ~/.local/bin PATH'e ekle (eğer yoksa)
BASHRC="$HOME/.bashrc"
if [ -f "$BASHRC" ] && ! grep -q "HOME/.local/bin" "$BASHRC" 2>/dev/null; then
    echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$BASHRC"
    echo "  PATH güncellendi: $BASHRC"
fi

# Dry-run modunda tüm değişiklikleri göster
if [ "$DRY_RUN" = true ]; then
    echo -e "\n${YELLOW}[DRY-RUN] Her şey tamam. Gerçek değişiklik yapılmadı.${NC}"
    exit 0
fi

# Özet
echo -e "\n${GREEN}Kurulum tamamlandı!${NC}"
echo "Kısayollar:"
echo "  Alt+Q: 1x zoom"
echo "  Alt+W: 3x zoom"
echo "  Alt+E: 4x zoom"
echo "  Alt+R: 6.5x zoom"
echo "  Alt+L: Laptop ekranı aç/kapat"
echo ""
echo "Hyprland'ı yeniden başlatmayı unutma: hyprctl reload"
echo "Kaldırmak için: ./install.sh --uninstall"
