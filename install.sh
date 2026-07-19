#!/bin/bash
# Hyprland Custom Tools - Installation Script
# Marker-based approach: only manages its own config block

set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

# Get script directory (works even if run from different path)
PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"

# Arguments
DRY_RUN=false
FORCE=false
UNINSTALL=false

for arg in "$@"; do
    case $arg in
        --dry-run)     DRY_RUN=true ;;
        --force)       FORCE=true ;;
        --uninstall)   UNINSTALL=true ;;
        *)             echo -e "${RED}Unknown argument: $arg${NC}" >&2; exit 1 ;;
    esac
done

# Error handler
error_exit() {
    echo -e "${RED}ERROR: $1${NC}" >&2
    exit 1
}

# Directories
HYPR_DIR="$HOME/.config/hypr"
HYPRLAND_SCRIPTS_DIR="$HYPR_DIR/scripts"
LOCAL_BIN="$HOME/.local/bin"
HYPRLAND_CONF="$HYPR_DIR/hyprland.conf"

# Marker'lar (blok sınırları)
START_MARKER="# === hyprland-custom-tools START ==="
END_MARKER="# === hyprland-custom-tools END ==="

# Generate new config block (marker-based)
generate_block() {
    cat << 'EOF'
# === hyprland-custom-tools START ===
# This block is managed by install.sh.
# Do not modify manually.

# Magnifier (hypr-zoom)
bind = ALT, Q, exec, hypr-zoom -target=1.0 -duration=400 -steps=60 -easing=InOutExpo -force
bind = ALT, W, exec, hypr-zoom -target=3.0 -duration=400 -steps=60 -easing=InOutExpo -force
bind = ALT, E, exec, hypr-zoom -target=4.0 -duration=400 -steps=60 -easing=InOutExpo -force
bind = ALT, R, exec, hypr-zoom -target=6.5 -duration=400 -steps=60 -easing=InOutExpo -force

# Laptop display toggle
bind = ALT, L, exec, ~/.config/hypr/scripts/toggle-display.sh

# Monitor handler
exec-once = ~/.config/hypr/scripts/monitor-handler.sh
# === hyprland-custom-tools END ===
EOF
}

# Uninstall mode
if [ "$UNINSTALL" = true ]; then
    echo "Uninstalling..."
    
    # Remove marker block from hyprland.conf
    if [ -f "$HYPRLAND_CONF" ] && grep -q "$START_MARKER" "$HYPRLAND_CONF"; then
        sed -i "/$START_MARKER/,/$END_MARKER/d" "$HYPRLAND_CONF"
        echo "  Keybind block removed."
    fi
    
    rm -f "$LOCAL_BIN/hypr-zoom"
    rm -f "$HYPRLAND_SCRIPTS_DIR/monitor-handler.sh"
    rm -f "$HYPRLAND_SCRIPTS_DIR/toggle-display.sh"
    
    echo -e "\n${GREEN}Uninstallation complete.${NC}"
    exit 0
fi

# Create base directories
mkdir -p "$HYPRLAND_SCRIPTS_DIR" "$LOCAL_BIN" || error_exit "Failed to create directories"

echo "Installing Hyprland Custom Tools..."

# Install hypr-zoom binary
echo "Installing hypr-zoom binary..."
if [ -f "$LOCAL_BIN/hypr-zoom" ]; then
    if [ "$FORCE" = true ]; then
        echo -e "  Overwriting existing binary (--force)..."
    else
        echo -e "  Existing binary detected. Use ${YELLOW}--force${NC} to update."
    fi
else
    cp "$PROJECT_DIR/hypr-zoom/hypr-zoom" "$LOCAL_BIN/hypr-zoom" || error_exit "Failed to copy binary"
    chmod +x "$LOCAL_BIN/hypr-zoom"
    echo -e "  ${GREEN}Done.${NC}"
fi

# Copy scripts
echo "Copying scripts..."
if [ "$FORCE" = true ] || [ ! -f "$HYPRLAND_SCRIPTS_DIR/monitor-handler.sh" ] || [ ! -f "$HYPRLAND_SCRIPTS_DIR/toggle-display.sh" ]; then
    cp "$PROJECT_DIR/monitor-handler.sh" "$HYPRLAND_SCRIPTS_DIR/" || error_exit "Failed to copy monitor-handler.sh"
    cp "$PROJECT_DIR/toggle-display.sh" "$HYPRLAND_SCRIPTS_DIR/" || error_exit "Failed to copy toggle-display.sh"
    chmod +x "$HYPRLAND_SCRIPTS_DIR/monitor-handler.sh" "$HYPRLAND_SCRIPTS_DIR/toggle-display.sh"
    echo -e "  ${GREEN}Done.${NC}"
else
    echo -e "  Scripts already exist. Use ${YELLOW}--force${NC} to update."
fi

# Update hyprland.conf (marker-based + diff + confirmation)
echo "Updating hyprland.conf..."

if [ -f "$HYPRLAND_CONF" ] && grep -q "$START_MARKER" "$HYPRLAND_CONF"; then
    # Existing block found
    echo -e "  Existing block detected. Checking for updates..."
    
    # Get current and new blocks
    CURRENT_BLOCK=$(sed -n "/$START_MARKER/,/$END_MARKER/p" "$HYPRLAND_CONF")
    NEW_BLOCK=$(generate_block)
    
    if [ "$CURRENT_BLOCK" != "$NEW_BLOCK" ]; then
        echo -e "\n${YELLOW}Changes detected:${NC}\n"
        
        # Show diff
        diff <(echo "$CURRENT_BLOCK") <(echo "$NEW_BLOCK") || true
        
        # Ask for confirmation
        echo -e "\n${YELLOW}The existing block will be replaced with the new version. Continue? (y/N)${NC}"
        read -r response
        if [[ ! "$response" =~ ^[Yy]$ ]]; then
            echo -e "\n${YELLOW}Cancelled. Current configuration preserved.${NC}"
            exit 0
        fi
        
        # Remove existing block
        sed -i "/$START_MARKER/,/$END_MARKER/d" "$HYPRLAND_CONF"
        echo -e "  ${GREEN}Old block removed.${NC}"
    else
        echo -e "  Block is already up-to-date. No changes needed."
    fi
else
    # New block - append to end
    echo -e "  Block not found. Appending new block..."
fi

# Append new block to config file
echo "" >> "$HYPRLAND_CONF"
echo "$(generate_block)" >> "$HYPRLAND_CONF"

# Add ~/.local/bin to PATH if not already present
BASHRC="$HOME/.bashrc"
if [ -f "$BASHRC" ] && ! grep -q "HOME/.local/bin" "$BASHRC" 2>/dev/null; then
    echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$BASHRC"
    echo -e "  ${GREEN}PATH updated: $BASHRC${NC}"
fi

# Dry-run mode
if [ "$DRY_RUN" = true ]; then
    echo -e "\n${YELLOW}[DRY-RUN] Installation complete. No changes were made.${NC}"
    exit 0
fi

# Summary
echo -e "\n${GREEN}Installation complete!${NC}"
echo -e "Shortcuts:"
echo -e "  Alt+Q: 1x zoom"
echo -e "  Alt+W: 3x zoom"
echo -e "  Alt+E: 4x zoom"
echo -e "  Alt+R: 6.5x zoom"
echo -e "  Alt+L: Toggle laptop display"
echo -e "\nRestart Hyprland: ${CYAN}hyprctl reload${NC}"
echo -e "Uninstall: ${CYAN}./install.sh --uninstall${NC}"
