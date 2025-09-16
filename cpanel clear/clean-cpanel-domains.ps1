# cPanel Domain Temizleme Scripti
param(
    [string]$Server = "SUNUCU_IP_ADRESI",
    [int]$Port = "SSH PORTU",
    [string]$Username = "KULLANICI_ADI",
    [string]$Password = "PAROLA",
    [string]$DomainsFile = "domains.txt"
)

# Fonksiyonlar
function Write-Log {
    param($Message)
    Write-Host "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss'): $Message"
}

function Initialize-SSHSession {
    try {
        # Posh-SSH modülünü kontrol et ve yükle
        if (!(Get-Module -ListAvailable -Name Posh-SSH)) {
            Write-Log "Posh-SSH modulu yukleniyor..."
            Install-Module -Name Posh-SSH -Force -Scope CurrentUser
        }
        Import-Module Posh-SSH

        # SSH oturumu oluştur
        $securePassword = ConvertTo-SecureString $Password -AsPlainText -Force
        $credentials = New-Object System.Management.Automation.PSCredential($Username, $securePassword)
        
        $session = New-SSHSession -ComputerName $Server -Port $Port -Credential $credentials -AcceptKey
        
        if ($session) {
            Write-Log "SSH baglantisi basarili"
            return $session
        } 
        else {
            throw "SSH baglantisi basarisiz"
        }
    }
    catch {
        Write-Log "HATA: SSH baglantisi kurulamadi: $_"
        exit 1
    }
}

function Get-CPanelUser {
    param($Session, $Domain)
    
    $command = "grep `"^${Domain}:`" /etc/userdomains | cut -d: -f2 | tr -d ' '"
    $result = Invoke-SSHCommand -SessionId $Session.SessionId -Command $command
    
    if ($result.ExitStatus -eq 0) {
        return $result.Output.Trim()
    }
    return $null
}

function Get-DiskUsage {
    param($Session, $Username)
    
    $command = "du -sh /home/$Username 2>/dev/null | cut -f1"
    $result = Invoke-SSHCommand -SessionId $Session.SessionId -Command $command
    
    if ($result.ExitStatus -eq 0) {
        return $result.Output.Trim()
    }
    return "0"
}

function Remove-CPanelAccount {
    param($Session, $Username)
    
    $command = "/scripts/removeacct $Username --force"
    $result = Invoke-SSHCommand -SessionId $Session.SessionId -Command $command
    
    return $result.ExitStatus -eq 0
}

# Ana Script
try {
    # Domains.txt dosyasını kontrol et
    if (!(Test-Path $DomainsFile)) {
        throw "Domain listesi dosyasi bulunamadi: $DomainsFile"
    }

    # Domains.txt dosyasını oku
    $domains = Get-Content $DomainsFile | Where-Object { $_.Trim() -ne "" }
    
    Write-Log "Toplam $($domains.Count) domain islenecek"

    # CSV dosyası oluştur
    $csvPath = "rapor_$(Get-Date -Format 'yyyyMMdd_HHmmss').csv"
    "Domain,Kullanici,Disk Kullanimi,Durum" | Out-File $csvPath -Encoding UTF8

    # SSH bağlantısı
    $sshSession = Initialize-SSHSession

    # Her domain için işlem yap
    foreach ($domain in $domains) {
        $domain = $domain.Trim()
        Write-Log "Isleniyor: $domain"

        try {
            # Kullanıcı adını bul
            $cpanelUser = Get-CPanelUser -Session $sshSession -Domain $domain
            
            if (!$cpanelUser) {
                throw "Domain icin kullanici bulunamadi"
            }

            # Disk kullanımını al
            $diskUsage = Get-DiskUsage -Session $sshSession -Username $cpanelUser

            # Hesabı sil
            $removed = Remove-CPanelAccount -Session $sshSession -Username $cpanelUser
            
            if ($removed) {
                $status = "Basarili"
                Write-Log "* Basarili: $domain ($cpanelUser)"
            } 
            else {
                $status = "Silme Hatasi"
                Write-Log "! Silme Hatasi: $domain ($cpanelUser)"
            }
        }
        catch {
            $status = "Hata: $_"
            Write-Log "x Hata: $domain - $_"
            $cpanelUser = "BULUNAMADI"
            $diskUsage = "YOK"
        }

        # CSV'ye yaz
        "$domain,$cpanelUser,$diskUsage,$status" | Out-File $csvPath -Append -Encoding UTF8
    }
}
catch {
    Write-Log "KRITIK HATA: $_"
}
finally {
    # SSH oturumunu kapat
    if ($sshSession) {
        Remove-SSHSession -SessionId $sshSession.SessionId | Out-Null
        Write-Log "SSH oturumu kapatildi"
    }
    
    Write-Log "Islem tamamlandi. Rapor: $csvPath"
} 