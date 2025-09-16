<?php
/**
 * cPanel Domain Temizleme Scripti
 * Bu script, verilen domain listesindeki hesapları cPanel'den tamamen siler
 */

require 'vendor/autoload.php';

use phpseclib3\Net\SSH2;

class DomainCleaner {
    private $ssh;
    private $csv;
    private $domains = [];

    public function __construct($config) {
        // SSH bağlantısı
        $this->ssh = new SSH2($config['host'], $config['port']);
        if (!$this->ssh->login($config['user'], $config['pass'])) {
            throw new Exception("SSH bağlantısı başarısız!");
        }

        // CSV dosyası oluştur
        $this->csv = fopen('rapor.csv', 'w');
        fputcsv($this->csv, ['Domain', 'Kullanıcı Adı', 'Silinmeden Önceki Boyut', 'Durum']);
    }

    public function loadDomains($filename) {
        if (!file_exists($filename)) {
            throw new Exception("Domain listesi dosyası bulunamadı: $filename");
        }
        $this->domains = file($filename, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES);
        return count($this->domains);
    }

    public function process() {
        $total = count($this->domains);
        $success = 0;
        $failed = 0;

        foreach ($this->domains as $domain) {
            $domain = trim($domain);
            if (empty($domain)) continue;

            echo "İşleniyor: $domain\n";
            
            try {
                // Kullanıcı adını bul
                $user = $this->findCpanelUser($domain);
                if (empty($user)) {
                    throw new Exception("Domain için kullanıcı bulunamadı");
                }

                // Boyut bilgisini al
                $size = $this->getDiskUsage($user);
                
                // Hesabı sil
                $this->removeAccount($user);
                
                // Başarılı
                fputcsv($this->csv, [$domain, $user, $size, 'Başarılı']);
                $success++;
                echo "✓ Başarılı: $domain ($user)\n";
                
            } catch (Exception $e) {
                fputcsv($this->csv, [$domain, '-', '-', 'Hata: ' . $e->getMessage()]);
                $failed++;
                echo "✗ Hata: $domain - " . $e->getMessage() . "\n";
            }
        }

        return [
            'total' => $total,
            'success' => $success,
            'failed' => $failed
        ];
    }

    private function findCpanelUser($domain) {
        $result = trim($this->ssh->exec("grep ^$domain: /etc/userdomains | cut -d: -f2 | tr -d ' '"));
        return $result;
    }

    private function getDiskUsage($user) {
        $result = trim($this->ssh->exec("du -sh /home/$user 2>/dev/null | cut -f1"));
        return empty($result) ? '0' : $result;
    }

    private function removeAccount($user) {
        $output = $this->ssh->exec("/scripts/removeacct $user --force 2>&1");
        if (stripos($output, 'error') !== false || stripos($output, 'failed') !== false) {
            throw new Exception("Hesap silme hatası: $output");
        }
    }

    public function __destruct() {
        if ($this->csv) {
            fclose($this->csv);
        }
    }
}

// Yapılandırma
$config = [
    'host' => 'SUNUCU_IP_ADRESI',  // Sunucu IP adresi
    'port' => 'SUNUCU_PORTU',      // SSH port
    'user' => 'KULLANICI_ADI',     // SSH kullanıcı adı (root yetkili olmalı)
    'pass' => 'PAROLA'             // SSH şifresi
];

try {
    echo "cPanel Domain Temizleme Scripti başlatılıyor...\n";
    
    $cleaner = new DomainCleaner($config);
    $count = $cleaner->loadDomains('domains.txt');
    
    echo "$count domain işlenecek.\n";
    echo "İşlem başlıyor...\n\n";
    
    $results = $cleaner->process();
    
    echo "\nİşlem tamamlandı!\n";
    echo "Toplam: {$results['total']}\n";
    echo "Başarılı: {$results['success']}\n";
    echo "Başarısız: {$results['failed']}\n";
    echo "\nDetaylı rapor 'rapor.csv' dosyasında.\n";
    
} catch (Exception $e) {
    die("Hata: " . $e->getMessage() . "\n");
} 