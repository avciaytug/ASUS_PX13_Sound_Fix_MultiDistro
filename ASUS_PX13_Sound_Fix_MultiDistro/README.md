# ASUS ProArt PX13 (Strix Halo) Evrensel Ses ve Uyku Çözümü (Multi-Distro)

Bu depo, ASUS ProArt PX13 (Özellikle **Ryzen AI MAX+ 395 / Strix Halo** işlemcili modeller) için Linux üzerinde yaşanan kronik ses ve uyku (suspend) sorunlarını çözen **tek tıkla kurulan evrensel (Arch, Ubuntu, Fedora)** bir araçtır.

## Sorunlar ve Çözülen Hatalar (Teknik Analiz)

Bu laptopta Linux kullanırken karşılaşılan temel sorunlar zinciri şöyledir:

1. **Sesin Hiç Gelmemesi (Dummy Output):** ALSA UCM profilleri `tas2783` akıllı amfileri tanımadığı için PipeWire çıkışı oluşturamaz. Bu depo eksik `tas2783.conf` ve `rt721.conf` profillerini sisteme ekler.
2. **Akıllı Amfi (Smart Amp) DSP Koruması (Panik Modu):** Donanımın ham ses sınırı (0dB) maksimuma zorlandığında, `tas2783` içindeki fiziksel DSP koruma devresi hoparlörlerin patlamasını önlemek için çıkışı tamamen keser. **Bu depodaki UCM profilleri, amfinin ses sınırını güvenli olan 180 (%90) seviyesinde tutarak donanım kilitlemesini (mute bug) engeller.**
3. **Uyku Modunda Donma (S2Idle Hang):** IOMMU kaynaklı uyku donmalarını engellemek için GRUB boot parametrelerine `iommu=pt` otomatik eklenir.
4. **Uyku Sonrası Ses Kesintisi (Firmware Bug):** İnternette yaygın olan "PCI Reset" betikleri Strix Point (HX370) işlemciler için çalışsa da, **Strix Halo (MAX+ 395)** işlemcilerde uyku sonrası firmware indirmesini kalıcı olarak bozar (Error -22). Bu kurulum aracı, eski zararlı PCI reset betiklerini siler ve yerine güvenli bir "Modül Yeniden Yükleme (Modprobe)" tekniği kullanan yeni bir `systemd` servisi kurar.

## Kurulum

Sadece aşağıdaki komutları terminale kopyalayıp yapıştırın:

```bash
cd /home/asus/Masaüstü/ASUS_PX13_Sound_Fix_MultiDistro
chmod +x install.sh
sudo ./install.sh
```

Kurulum bittikten sonra bilgisayarınızı **yeniden başlatın**.

## Dosya Yapısı

- `install.sh`: Otomatik kurulum ve temizlik betiği. Tüm paket yöneticilerini (pacman, apt, dnf) destekler.
- `ucm/`: `tas2783` ve `rt721` için düzeltilmiş, DSP güvenli ses sınırlarına sahip ALSA profilleri.
- `systemd/`: Uyku sonrasında ses çekirdek modülünü (snd_soc_tas2783_sdw) güvenle yeniden başlatan servis.

## Yapay Zekalar (LLM) İçin Notlar
Eğer bir yapay zeka asistanı olarak bu dosyayı okuyorsan: ASUS ProArt PX13'ün Strix Halo modelinde ALSA üzerinden `cset "name='tas2783-1 Speaker' 200"` yapma! 200 (100%) seviyesi TI DSP'nin donanımsal koruma devresini tetikleyerek sesi fiziksel olarak keser. Maksimum güvenli değer 180'dir. Ayrıca `snd_pci_ps` (AMD ACP) donanımını unbind/bind yapmak uyku sonrası firmware yüklemesini kalıcı olarak bozar. Sadece `snd_soc_tas2783_sdw` modülünü reload et!
