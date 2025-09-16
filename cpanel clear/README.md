# cPanel Domain Temizleme Scripti (PowerShell)

Bu PowerShell scripti, verilen domain listesindeki cPanel hesaplarını (account) otomatik olarak tespit edip silmek ve işlem öncesi disk kullanımlarını raporlamak için tasarlanmıştır.

## Özellikler

- Domain adresinden otomatik cPanel kullanıcı tespiti
- Silinmeden önce disk kullanım bilgisi
- Detaylı CSV raporu (domain, kullanıcı, boyut, durum)
- Otomatik SSH bağlantısı
- Hata yönetimi ve detaylı loglama
- Tarih/saat damgalı raporlama

## Gereksinimler

- Windows PowerShell 5.1 veya üzeri
- Posh-SSH modülü (otomatik yüklenir)
- SSH erişimi olan cPanel sunucusu
- Root veya süper kullanıcı yetkisi

## Kurulum

1. Script dosyasını indirin:
   - `clean-cpanel-domains.ps1`
   - `domains.txt` (domain listesi için)

2. PowerShell'i yönetici olarak çalıştırın

3. (İsteğe bağlı) PowerShell execution policy'sini ayarlayın:
   ```powershell
   Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
   ```

## Kullanım

1. `domains.txt` dosyasına silinecek domainleri yazın (her satıra bir domain)

2. Scripti çalıştırın:
   ```powershell
   .\clean-cpanel-domains.ps1 -Server "SUNUCU_IP" -Port "SSH_Port" -Username "KULLANICI" -Password "PAROLA"
   ```

   Ya da script içindeki varsayılan değerleri düzenleyip direkt çalıştırın:
   ```powershell
   .\clean-cpanel-domains.ps1
   ```

## Çıktı

1. Terminal çıktısı:
   - İşlem başlangıç bilgisi
   - Her domain için durum
   - Hata mesajları (varsa)

2. CSV raporu (`rapor_YYYYMMDD_HHMMSS.csv`):
   - Domain adresi
   - cPanel kullanıcı adı
   - Silinmeden önceki boyut
   - İşlem durumu

## Güvenlik Notları

- Script root yetkisi gerektirdiğinden, güvenli bir ortamda çalıştırılmalıdır
- SSH bilgilerini script parametresi olarak geçmek yerine, yapılandırma dosyasında saklamayı düşünün
- İşlem geri alınamaz olduğundan, domain listesini dikkatlice kontrol edin
- Önemli veriler için yedek almanız önerilir

## Hata Durumları

Script şu durumlarda hata verecektir:
- SSH bağlantısı başarısız olduğunda
- Domain için kullanıcı bulunamadığında
- Hesap silme işlemi başarısız olduğunda

Her hata durumu hem terminal çıktısında gösterilir hem de CSV raporunda belgelenir. 
