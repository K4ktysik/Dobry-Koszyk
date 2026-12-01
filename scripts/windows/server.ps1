<#
  Сервер «Dobry Koszyk» на Windows (Docker Desktop).

  Использование (PowerShell в папке проекта):
    .\scripts\windows\server.ps1 start      # первый запуск / запуск: создаёт .env с секретами, собирает и стартует
    .\scripts\windows\server.ps1 status     # состояние и адреса для телефона
    .\scripts\windows\server.ps1 logs       # журнал API и фоновых задач (Ctrl+C — выход)
    .\scripts\windows\server.ps1 update     # git pull + пересборка (данные сохраняются)
    .\scripts\windows\server.ps1 stop       # остановить
    .\scripts\windows\server.ps1 admin -Email you@example.com -Password 'длинный-пароль'
    .\scripts\windows\server.ps1 firewall   # (от администратора) открыть порт 8000 в домашней сети
  Подробности: docs/WINDOWS_SERVER.md
#>
param(
    [ValidateSet('start', 'stop', 'restart', 'status', 'logs', 'update', 'admin', 'firewall')]
    [string]$Command = 'start',
    [string]$Email,
    [string]$Password,
    [int]$Port = 8000
)
$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}
$Root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
Set-Location $Root

function Write-Step([string]$text) { Write-Host "==> $text" -ForegroundColor Cyan }

function Assert-Docker {
    if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
        throw 'Docker Desktop не найден. Установите его: https://www.docker.com/products/docker-desktop/ и перезапустите PowerShell.'
    }
    docker info *> $null
    if ($LASTEXITCODE -ne 0) { throw 'Docker Desktop не запущен. Откройте Docker Desktop, дождитесь «Engine running» и повторите.' }
}

function New-Secret([int]$bytes = 32) {
    $b = New-Object byte[] $bytes
    [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($b)
    return ([BitConverter]::ToString($b) -replace '-', '').ToLower()
}

function Initialize-Env {
    $envFile = Join-Path $Root '.env'
    if (Test-Path $envFile) { return }
    Write-Step 'Создаю .env со случайными паролями (файл не попадает в git)'
    $t = Get-Content (Join-Path $Root '.env.example') -Raw -Encoding UTF8
    $t = $t -replace '(?m)^DK_ENVIRONMENT=.*$', 'DK_ENVIRONMENT=production'
    $t = $t -replace '(?m)^DK_JWT_SECRET=.*$', ('DK_JWT_SECRET=' + (New-Secret 32))
    $t = $t -replace '(?m)^POSTGRES_PASSWORD=.*$', ('POSTGRES_PASSWORD=' + (New-Secret 16))
    $t = $t -replace '(?m)^DK_CORS_ORIGINS=.*$', 'DK_CORS_ORIGINS=["*"]'
    # UTF-8 без BOM: так .env читают Docker и Python
    [IO.File]::WriteAllText($envFile, $t, (New-Object Text.UTF8Encoding $false))
}

function Wait-Healthy {
    Write-Step "Жду, пока сервер ответит на http://localhost:$Port/health (первый запуск: до нескольких минут)"
    for ($i = 0; $i -lt 90; $i++) {
        try {
            $r = Invoke-WebRequest -UseBasicParsing -TimeoutSec 5 "http://localhost:$Port/health"
            if ($r.StatusCode -eq 200) { return $true }
        } catch {}
        Start-Sleep -Seconds 5
    }
    return $false
}

function Show-Addresses {
    $ips = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
        Where-Object { $_.IPAddress -notmatch '^(127\.|169\.254\.)' -and $_.InterfaceAlias -notmatch 'vEthernet|WSL|Loopback' } |
        Select-Object -ExpandProperty IPAddress
    Write-Host ''
    Write-Host 'Сервер работает.' -ForegroundColor Green
    Write-Host "  На этом компьютере:      http://localhost:$Port/docs   (API)   http://localhost:$Port/admin   (админка)"
    foreach ($ip in $ips) { Write-Host "  Для телефона в той же Wi-Fi сети:  http://${ip}:$Port" -ForegroundColor Yellow }
    Write-Host '  В приложении: Профиль → Адрес сервера → вставьте адрес выше → «Обновить цены».'
    Write-Host '  Доступ из интернета для всех пользователей: docs/WINDOWS_SERVER.md, раздел 5.'
}

switch ($Command) {
    'start' {
        Assert-Docker
        Initialize-Env
        Write-Step 'Собираю и запускаю контейнеры (PostgreSQL, API, фоновые задачи, резервные копии)'
        docker compose up -d --build
        if ($LASTEXITCODE -ne 0) { throw 'docker compose завершился с ошибкой — смотрите сообщения выше.' }
        if (Wait-Healthy) { Show-Addresses } else {
            Write-Warning 'Сервер не ответил вовремя. Журнал: .\scripts\windows\server.ps1 logs'
            exit 1
        }
    }
    'restart' { Assert-Docker; docker compose restart; if (Wait-Healthy) { Show-Addresses } }
    'stop' { Assert-Docker; docker compose stop; Write-Host 'Остановлено. Данные сохранены.' }
    'status' {
        Assert-Docker
        docker compose ps
        try {
            Invoke-WebRequest -UseBasicParsing -TimeoutSec 5 "http://localhost:$Port/health" | Out-Null
            Show-Addresses
        } catch { Write-Warning 'API не отвечает.' }
    }
    'logs' { Assert-Docker; docker compose logs -f --tail 200 api worker }
    'update' {
        Assert-Docker
        if (Get-Command git -ErrorAction SilentlyContinue) {
            Write-Step 'Загружаю обновления (git pull)'
            git pull --ff-only
            if ($LASTEXITCODE -ne 0) { throw 'git pull не удался (есть локальные изменения?).' }
        } else { Write-Warning 'git не найден — обновите файлы проекта вручную.' }
        Initialize-Env
        docker compose up -d --build
        if (Wait-Healthy) { Show-Addresses }
    }
    'admin' {
        Assert-Docker
        if (-not $Email -or -not $Password) { throw 'Укажите -Email и -Password (не короче 12 символов).' }
        docker compose exec api python -m app.cli create-admin $Email $Password
    }
    'firewall' {
        $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
            [Security.Principal.WindowsBuiltInRole]::Administrator)
        if (-not $isAdmin) { throw 'Запустите PowerShell «от имени администратора» для этой команды.' }
        if (-not (Get-NetFirewallRule -DisplayName 'Dobry Koszyk API' -ErrorAction SilentlyContinue)) {
            New-NetFirewallRule -DisplayName 'Dobry Koszyk API' -Direction Inbound -Protocol TCP -LocalPort $Port `
                -Action Allow -Profile Private | Out-Null
        }
        Write-Host "Порт $Port открыт для частных (домашних) сетей." -ForegroundColor Green
    }
}
