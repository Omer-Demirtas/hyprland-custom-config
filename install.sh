#!/bin/bash
# Hyprland Custom Tools - Kurulum Scripti
# Marker-based approach: sadece kendi bloğumuzu yönetir

set -euo pipefail

# Renk tanımları
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

# Argümanlar
DRY_RUN=false
FORCE=false
UNINSTALL=false

for arg in "$@"; do
    case $arg in
        --dry-run)  DRY_RUN=true ;;
        --force)    FORCE=true ;;
        --uninstall) UNINSTALL=true ;;
        *) echo -e "${RED}Bilinmeyen argüman: $arg${NC}" >&2; exit 1 ;;
    esac
done

# Hata fonksiyonları
error_exit() {
    echo -e "${RED}HATA: $1${NC}" >&2
    exit 1
}

# Dizinler
HYPR_DIR="$HOME/.config/hypr"
SCRIPTS_DIR="$HYPR_DIR/scripts"
LOCAL_BIN="$HOME/.local/bin"
HYPRLAND_CONF="$HYPR_DIR/hyprland.conf"

# Marker'lar (blok sınırları)
START_MARKER="# === hyprland-custom-tools START ==="
END_MARKER="# === hyprland-custom-tools END ==="

# Yeni blok içeriği (bu fonksiyon döndürür)
generate_block() {
    cat << 'EOF'
# === hyprland-custom-tools START ===
# Bu blok install.sh tarafından yönetilir.
# Manuel değişiklik yapmayın.

# Magnifier (hypr-zoom)
bind = ALT, Q, exec, hypr-zoom -target=1.0 -duration=400 -steps=60 -easing=InOutExpo -force
bind = ALT, W, exec, hypr-zoom -target=3.0 -duration=400 -steps=60 -easing=InOutExpo -force
bind = ALT, E, exec, hypr-zoom -target=4.0 -duration=400 -steps=60 -easing=InOutExpo -force
bind = ALT, R, exec, hypr-zoom -target=6.5 -duration=400 -steps=60 -easing=InOutExpo -force

# Laptop ekranı aç/kapat
bind = ALT, L, exec, ~/.config/hypr/scripts/toggle-display.sh

# Monitor handler
exec-once = ~/.config/hypr/scripts/monitor-handler.sh
# === hyprland-custom-tools END ===
EOF
}

# Uninstall modu
if [ "$UNINSTALL" = true ]; then
    echo "Kaldırılıyor..."
    
    # Marker'ları temizle
    if [ -f "$HYPRLAND_CONF" ] && grep -q "$START_MARKER" "$HYPRLAND_CONF"; then
        sed -i "/$START_MARKER/,/$END_MARKER/d" "$HYPRLAND_CONF"
        echo "  Keybind bloğu kaldırıldı."
    fi
    
    rm -f "$LOCAL_BIN/hypr-zoom"
    rm -f "$SCRIPTS_DIR/monitor-handler.sh"
    rm -f "$SCRIPTS_DIR/toggle-display.sh"
    
    echo -e "\n${GREEN}Kaldırma tamamlandı.${NC}"
    exit 0
fi

# Temel dizinleri oluştur
mkdir -p "$SCRIPTS_DIR" "$LOCAL_BIN" || error_exit "Dizin oluşturulamadı"

echo "Hyprland Custom Tools Kuruluyor..."

# Hypr-zoom binary'sini kur
echo "Hypr-zoom binary'si kuruluyor..."
if [ -f "$LOCAL_BIN/hypr-zoom" ]; then
    if [ "$FORCE" = true ]; then
        echo -e "  Mevcut binary üzerine yazılıyor (--force)..."
    else
        echo -e "  Mevcut binary tespit edildi. ${YELLOW}Güncellemek için --force kullanın.${NC}"
    fi
else
    cp hypr-zoom/hypr-zoom "$LOCAL_BIN/hypr-zoom" || error_exit "Binary kopyalanamadı"
    chmod +x "$LOCAL_BIN/hypr-zoom"
    echo -e "  Tamamlandı."
fi

# Scriptleri kopyala
echo "Scriptler kopyalanıyor..."
if [ "$FORCE" = true ] || [ ! -f "$SCRIPTS_DIR/monitor-handler.sh" ] || [ ! -f "$SCRIPTS_DIR/toggle-display.sh" ]; then
    cp monitor-handler.sh "$SCRIPTS_DIR/" || error_exit "monitor-handler.sh kopyalanamadı"
    cp toggle-display.sh "$SCRIPTS_DIR/" || error_exit "toggle-display.sh kopyalanamadı"
    chmod +x "$SCRIPTS_DIR/monitor-handler.sh" "$SCRIPTS_DIR/toggle-display.sh"
    echo -e "  Tamamlandı."
else
    echo -e "  Scriptler zaten mevcut. ${YELLOW}Güncellemek için --force kullanın.${NC}"
fi

# Hyprland.conf güncelleme (marker-based + diff + onay)
echo "Hyprland konfigürasyonu güncelleniyor..."

if [ -f "$HYPRLAND_CONF" ] && grep -q "$START_MARKER" "$HYPRLAND_CONF"; then
    # Mevcut blok var
    echo -e "  Mevcut blok tespit edildi. Güncelleme kontrol ediliyor..."
    
    # Mevcut ve yeni blokları al
    CURRENT_BLOCK=$(sed -n "/$START_MARKER/,/$END_MARKER/p" "$HYPRLAND_CONF")
    NEW_BLOCK=$(generate_block)
    
    if [ "$CURRENT_BLOCK" != "$NEW_BLOCK" ]; then
        echo -e "\n${YELLOW}Değişiklikler tespit edildi:${NC}\n"
        
        # Diff göster
        diff <(echo "$CURRENT_BLOCK") <(echo "$NEW_BLOCK") || true
        
        # Onay
        echo -e "\n${YELLOW}Mevcut blok silinip yeni versiyon yüklenecek. Devam etmek istiyor musunuz? (y/N)${NC}"
        read -r response
        if [[ ! "$response" =~ ^[Yy]$ ]]; then
            echo -e "\n${YELLOW}İptal edildi. Mevcut konfigürasyon korundu.${NC}"
            exit 0
        fi
        
        # Mevcut bloğu kaldır
        sed -i "/$START_MARKER/,/$END_MARKER/d" "$HYPRLAND_CONF"
        echo -e "  ${GREEN}Eski blok kaldırıldı.${NC}"
    else
        echo -e "  Blok zaten güncel. Değişiklik yok."
    fi
else
    # Yeni ekle
    echo -e "  Blok bulunamadı. Yeni ekleniyor..."
fi

# Yeni bloğu ekle (dosyanın sonuna)
echo "" >> "$HYPRLAND_CONF"
echo "$(generate_block)" >> "$HYPRLAND_CONF"

# ~/.local/bin PATH'e ekle (eğer yoksa)
BASHRC="$HOME/.bashrc"
if [ -f "$BASHRC" ] && ! grep -q "HOME/.local/bin" "$BASHRC" 2>/dev/null; then
    echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$BASHRC"
    echo -e "  ${GREEN}PATH güncellendi: $BASHRC${NC}"
fi

# Dry-run modu
if [ "$DRY_RUN" = true ]; then
    echo -e "\n${YELLOW}[DRY-RUN] Her şey tamam. Gerçek değişiklik yapılmadı.${NC}"
    exit 0
fi

# Özet
echo -e "\n${GREEN}Kurulum tamamlandı!${NC}"
echo -e "Kısayollar:"
echo -e "  Alt+Q: 1x zoom"
echo -e "  Alt+W: 3x zoom"
echo -e "  Alt+E: 4x zoom"
echo -e "  Alt+R: 6.5x zoom"
echo -e "  Alt+L: Laptop ekranı aç/kapat"
echo -e "\nHyprland'ı yeniden başlatmayı unutma: ${CYAN}hyprctl reload${NC}"
echo -e "Kaldırmak için: ${CYAN}./install.sh --uninstall${NC}"
