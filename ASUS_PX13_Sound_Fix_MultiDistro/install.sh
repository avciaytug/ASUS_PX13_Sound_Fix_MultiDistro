#!/usr/bin/env bash
# ==============================================================================
# ASUS ProArt PX13 (Strix Halo) Evrensel Ses ve Uyku Çözümü Kurulumu
# ==============================================================================
# Bu betik Linux (Arch, Ubuntu/Debian, Fedora vb.) sistemlerde ASUS ProArt PX13 
# hoparlör (tas2783), mikrofon (rt721) ve uyku (suspend/iommu) sorunlarınıözer.
# Eski hatalı "PCI Reset" betiklerini temizler ve güvenli UCM profilleri kurar.
# ==============================================================================

set -e

GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${BLUE}============================================================${NC}"
echo -e "${GREEN}  ASUS ProArt PX13 Evrensel Kurulum Aracına Hoş Geldiniz!${NC}"
echo -e "${BLUE}============================================================${NC}"
echo ""

if [ "$EUID" -ne 0 ]; then
  echo -e "${RED}Lütfen bu betiği ROOT yetkileriyle (sudo) çalıştırın!${NC}"
  exit 1
fi

echo -e "\n${BLUE}[1/5] Paket Yöneticisi Tespiti ve Bağımlılıkların Kurulumu...${NC}"
if command -v pacman &> /dev/null; then
    echo -e "Arch tabanlı sistem tespit edildi."
    pacman -S --needed --noconfirm alsa-ucm-conf pipewire wireplumber git sed
elif command -v apt-get &> /dev/null; then
    echo -e "Debian/Ubuntu tabanlı sistem tespit edildi."
    apt-get update
    apt-get install -y alsa-ucm-conf pipewire wireplumber git sed
elif command -v dnf &> /dev/null; then
    echo -e "Fedora/RHEL tabanlı sistem tespit edildi."
    dnf install -y alsa-ucm-conf pipewire wireplumber git sed
else
    echo -e "${YELLOW}Desteklenmeyen paket yöneticisi! Bağımlılıklar atlanıyor...${NC}"
fi

echo -e "\n${BLUE}[2/5] Eski/Hatalı Topluluk Betiklerinin Temizlenmesi...${NC}"
systemctl disable --now px13-audio-rebind.service px13-audio-resume.service 2>/dev/null || true
rm -f /etc/systemd/system/px13-audio-rebind.service
rm -f /etc/systemd/system/px13-audio-resume.service
rm -f /usr/local/sbin/px13-audio-fix.sh
systemctl daemon-reload
echo -e "${GREEN}Eski sistemd servisleri temizlendi.${NC}"

echo -e "\n${BLUE}[3/5] ALSA UCM Profilleri ve Güvenli DSP Ses Ayarları...${NC}"
cp -f ucm/tas2783.conf /usr/share/alsa/ucm2/sof-soundwire/tas2783.conf
cp -f ucm/rt721.conf /usr/share/alsa/ucm2/sof-soundwire/rt721.conf

UCM_PATH="/usr/share/alsa/ucm2/conf.d/amd-soundwire"
if ls $UCM_PATH/ASUSTeKCOMPUTERINC.-ProArtPX13* 1> /dev/null 2>&1; then
    sed -i 's/Regex "dmic"/Regex "^dm(ic)?$"/' $UCM_PATH/ASUSTeKCOMPUTERINC.-ProArtPX13* || true
    echo -e "${GREEN}Mikrofon Regex hatası onarıldı.${NC}"
else
    echo -e "${YELLOW}Uyarı: $UCM_PATH altında cihaz profili bulunamadı. CachyOS/AUR yaması eksik olabilir.${NC}"
fi

echo -e "\n${BLUE}[4/5] Uyku Kilitlenmesi (IOMMU) ve Firmware Yedek Bağlantıları...${NC}"
if grep -q "iommu=pt" /etc/default/grub; then
    echo -e "iommu=pt zaten GRUB içinde mevcut."
else
    sed -i 's/GRUB_CMDLINE_LINUX_DEFAULT="/GRUB_CMDLINE_LINUX_DEFAULT="iommu=pt /' /etc/default/grub
    if command -v update-grub &> /dev/null; then update-grub; elif command -v grub2-mkconfig &> /dev/null; then grub2-mkconfig -o /boot/grub2/grub.cfg; elif command -v grub-mkconfig &> /dev/null; then grub-mkconfig -o /boot/grub/grub.cfg; fi
    echo -e "${GREEN}GRUB güncellendi (iommu=pt).${NC}"
fi

# Fallback firmware links
ln -sf /usr/lib/firmware/1714-1-8.bin.zst /usr/lib/firmware/FFFF-1-8.bin.zst 2>/dev/null || true
ln -sf /usr/lib/firmware/1714-1-B.bin.zst /usr/lib/firmware/FFFF-1-B.bin.zst 2>/dev/null || true
ln -sf /usr/lib/firmware/1714-1-8.bin /usr/lib/firmware/FFFF-1-8.bin 2>/dev/null || true
ln -sf /usr/lib/firmware/1714-1-B.bin /usr/lib/firmware/FFFF-1-B.bin 2>/dev/null || true
ln -sf /usr/lib/firmware/1714-1-8.bin.zst /usr/lib/firmware/tas2783/0000-1-8.bin.zst 2>/dev/null || true
ln -sf /usr/lib/firmware/1714-1-B.bin.zst /usr/lib/firmware/tas2783/0000-1-B.bin.zst 2>/dev/null || true
ln -sf /usr/lib/firmware/1714-1-8.bin /usr/lib/firmware/tas2783/0000-1-8.bin 2>/dev/null || true
ln -sf /usr/lib/firmware/1714-1-B.bin /usr/lib/firmware/tas2783/0000-1-B.bin 2>/dev/null || true

echo -e "\n${BLUE}[5/5] Yeni Uyku Modülü (Modprobe) Servisi Kurulumu...${NC}"
cp -f systemd/px13-audio-modprobe.sh /usr/local/sbin/px13-audio-modprobe.sh
chmod +x /usr/local/sbin/px13-audio-modprobe.sh
cp -f systemd/px13-audio-sleep.service /etc/systemd/system/
systemctl daemon-reload
systemctl enable px13-audio-sleep.service
echo -e "${GREEN}Yeni uyku kurtarma servisi aktif edildi.${NC}"

echo -e "\n${BLUE}============================================================${NC}"
echo -e "${GREEN}KURULUM KUSURSUZ ŞEKİLDE TAMAMLANDI!${NC}"
echo -e "${YELLOW}Lütfen değişikliklerin tam uygulanması için BİLGİSAYARI YENİDEN BAŞLATIN.${NC}"
echo -e "${BLUE}============================================================${NC}"
