# Launcher do OpenMU original + cliente MuMain (estudo interno).
# Sobe o servidor no Docker, baixa o cliente MuMain oficial (github.com/sven-n/MuMain) na
# primeira vez, confere o sha256 de tudo e abre o jogo ja apontado pro servidor deste PC.
#   launcher.ps1             liga e joga
#   launcher.ps1 -Atualizar  baixa a versao mais nova do MuMain antes de jogar
#   launcher.ps1 -Desligar   desliga o servidor (personagens ficam guardados)
param([switch]$Atualizar, [switch]$Desligar)

# Continue (nao Stop): no PowerShell 5.1 a saida de erro do docker viraria excecao. Cada passo confere sozinho.
$ErrorActionPreference = 'Continue'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Set-Location -LiteralPath $PSScriptRoot

$Cliente = Join-Path $PSScriptRoot 'cliente'
$Baixando = Join-Path $PSScriptRoot 'baixando'
$PortaMuMain = 44406

function Passo($texto) { Write-Host ''; Write-Host "== $texto" -ForegroundColor Cyan }
function Falha($texto) { Write-Host ''; Write-Host $texto -ForegroundColor Red; Read-Host 'Enter pra fechar'; exit 1 }

# ---------- Docker ----------
function Docker-Pronto {
    if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
        Falha 'Docker nao encontrado. Instale o Docker Desktop (docker.com), abra ele uma vez e rode de novo.'
    }
    docker info *> $null
    if ($LASTEXITCODE -eq 0) { return }
    $exe = Join-Path $env:ProgramFiles 'Docker\Docker\Docker Desktop.exe'
    if (Test-Path $exe) {
        Passo 'Abrindo o Docker Desktop (pode levar 1 minuto)'
        Start-Process $exe
        for ($i = 0; $i -lt 90; $i++) {
            Start-Sleep -Seconds 2
            docker info *> $null
            if ($LASTEXITCODE -eq 0) { return }
        }
    }
    Falha 'O Docker nao respondeu. Abra o Docker Desktop, espere ficar "Engine running" e rode de novo.'
}

if ($Desligar) {
    Docker-Pronto
    Passo 'Desligando o servidor'
    docker compose down
    Write-Host 'Desligado. Os personagens ficam guardados pra proxima vez.'
    Read-Host 'Enter pra fechar'
    exit 0
}

# ---------- Cliente MuMain ----------
function Baixar($url, $destino) {
    Write-Host "  $url"
    curl.exe -L --fail --retry 3 -# -o $destino $url
    if ($LASTEXITCODE -ne 0) { Falha "Nao consegui baixar $url" }
}

function Conferir($arquivo, $esperado) {
    $tem = (Get-FileHash -LiteralPath $arquivo -Algorithm SHA256).Hash
    if ($tem -ne $esperado.ToUpperInvariant()) {
        Remove-Item -LiteralPath $arquivo -Force
        Falha "O arquivo $(Split-Path $arquivo -Leaf) veio diferente do publicado (sha256). Apaguei; rode de novo."
    }
    Write-Host "  conferido: $(Split-Path $arquivo -Leaf)"
}

function Instalar-MuMain {
    Passo 'Procurando a versao mais nova do MuMain no GitHub'
    try {
        $rel = Invoke-RestMethod -UseBasicParsing -ErrorAction Stop -Headers @{ 'User-Agent' = 'openmu-mumain' } `
            -Uri 'https://api.github.com/repos/sven-n/MuMain/releases/latest'
    } catch { Falha "Nao consegui falar com o GitHub: $($_.Exception.Message)" }
    $asset = $rel.assets | Where-Object { $_.name -eq 'MuMain-windows-native-x64-release-editor-off-no-data.tar.gz' }
    if (-not $asset) { Falha "A versao $($rel.tag_name) nao tem o pacote Windows." }
    $m = [regex]::Match([string]$rel.body, 'data-[0-9a-f]{16}')
    if (-not $m.Success) { Falha "A versao $($rel.tag_name) nao diz qual pacote de dados usa." }
    $dados = $m.Value
    Write-Host "  cliente $($rel.tag_name), dados $dados (cerca de 900 MB no total)"

    New-Item -ItemType Directory -Force $Baixando | Out-Null
    $runtime = Join-Path $Baixando "MuMain-$($rel.tag_name)-windows.tar.gz"
    $dadosTgz = Join-Path $Baixando "MuMain-$dados.tar.gz"
    $dadosSha = "$dadosTgz.sha256"
    $base = 'https://github.com/sven-n/MuMain/releases/download'

    if (-not (Test-Path $runtime)) { Passo 'Baixando o cliente'; Baixar $asset.browser_download_url $runtime }
    Conferir $runtime ([string]$asset.digest).Replace('sha256:', '')

    Baixar "$base/$dados/MuMain-$dados.tar.gz.sha256" $dadosSha
    if (-not (Test-Path $dadosTgz)) { Passo 'Baixando os dados do jogo'; Baixar "$base/$dados/MuMain-$dados.tar.gz" $dadosTgz }
    Conferir $dadosTgz ((Get-Content -LiteralPath $dadosSha -Raw).Trim().Split()[0])

    Passo 'Descompactando'
    $novo = "$Cliente.novo"
    if (Test-Path $novo) { Remove-Item -Recurse -Force $novo }
    New-Item -ItemType Directory $novo | Out-Null
    # MuClient.lib, Main.pdb e Main.map sao de quem compila (2 GB): ficam de fora.
    tar.exe --exclude MuClient.lib --exclude Main.pdb --exclude Main.map -xzf $runtime -C $novo
    if ($LASTEXITCODE -ne 0) { Falha 'Falhou ao descompactar o cliente.' }
    foreach ($f in 'MuClient.lib', 'Main.pdb', 'Main.map') { Remove-Item -LiteralPath (Join-Path $novo $f) -Force -ErrorAction SilentlyContinue }
    tar.exe -xzf $dadosTgz -C $novo
    if ($LASTEXITCODE -ne 0) { Falha 'Falhou ao descompactar os dados.' }
    foreach ($f in 'Main.exe', 'MUnique.Client.Library.dll') {
        if (-not (Test-Path (Join-Path $novo $f))) { Falha "O pacote veio sem $f." }
    }
    if (Test-Path $Cliente) { Remove-Item -Recurse -Force $Cliente }
    Rename-Item $novo (Split-Path $Cliente -Leaf)
    Set-Content -LiteralPath (Join-Path $Cliente 'versao-instalada.txt') "$($rel.tag_name) $dados"
    Remove-Item -Recurse -Force $Baixando
    Write-Host "  MuMain $($rel.tag_name) instalado em $Cliente"
}

# ---------- Servidor ----------
# O Docker Desktop aceita a conexao antes do servidor subir; pronto e quando o connect server
# manda o pacote de boas-vindas (C1 04 00 01).
function Servidor-Pronto($porta) {
    $c = New-Object Net.Sockets.TcpClient
    try {
        if (-not $c.ConnectAsync('127.0.0.1', $porta).Wait(2000)) { return $false }
        $s = $c.GetStream(); $s.ReadTimeout = 3000
        $b = New-Object byte[] 4
        return ($s.Read($b, 0, 4) -gt 0 -and $b[0] -eq 0xC1)
    } catch { return $false } finally { $c.Close() }
}

Docker-Pronto

# O pacote antigo (openmu-pc) usa as mesmas portas: se estiver ligado, para ele (os dados dele ficam).
$antigos = docker ps -q --filter 'name=^openmu-startup$' --filter 'name=^nginx-80$' --filter 'name=^database$'
if ($antigos) {
    Passo 'O OpenMU do pacote antigo esta ligado: parando ele (os personagens dele ficam guardados)'
    docker stop $antigos | Out-Null
}

if (-not (Test-Path '.env')) {
    Passo 'Primeira vez: escolha a senha do painel do servidor (usuario: murilo)'
    $senha = Read-Host 'Senha'
    "OPENMU_ADMIN_USER=murilo`nOPENMU_ADMIN_PASSWORD=$senha" | Set-Content -LiteralPath '.env' -Encoding ASCII
}

Passo 'Ligando o servidor OpenMU'
docker compose up -d
if ($LASTEXITCODE -ne 0) { Falha 'O docker compose falhou (veja a mensagem acima).' }

if ($Atualizar -or -not (Test-Path (Join-Path $Cliente 'Main.exe'))) { Instalar-MuMain }

Passo 'Esperando o servidor aceitar o cliente (na primeira vez o banco leva uns 3 minutos)'
$fim = (Get-Date).AddMinutes(8)
while (-not (Servidor-Pronto $PortaMuMain)) {
    if ((Get-Date) -gt $fim) { Falha 'O servidor nao abriu a porta 44406 em 8 minutos. Veja: docker compose logs openmu-startup' }
    Start-Sleep -Seconds 3
}

Passo "Abrindo o MuMain ($((Get-Content (Join-Path $Cliente 'versao-instalada.txt')) -join ' '))"
Write-Host '  Contas: test0 a test9 (senha igual ao usuario), test300, test400, testgm'
Write-Host '  Painel do servidor: http://localhost:8090/'
Start-Process -FilePath (Join-Path $Cliente 'Main.exe') -WorkingDirectory $Cliente `
    -ArgumentList 'connect', '/u127.0.0.1', "/p$PortaMuMain"
Start-Sleep -Seconds 3
