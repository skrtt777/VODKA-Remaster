# Runs in a separate runspace. Read-only, no network or machine identifiers.
param([string]$homeDir)
$ErrorActionPreference='SilentlyContinue'
$cpu=Get-CimInstance Win32_Processor | Select-Object -First 1
$os=Get-CimInstance Win32_OperatingSystem
$board=Get-CimInstance Win32_BaseBoard | Select-Object -First 1
$bios=Get-CimInstance Win32_BIOS
$mem=@(Get-CimInstance Win32_PhysicalMemory)
$ram=[math]::Round(($mem|Measure-Object Capacity -Sum).Sum/1GB,1)
if(!$ram){$ram=[math]::Round($os.TotalVisibleMemorySize/1MB,1)}
. "$PSScriptRoot\Graficos.ps1"
. "$PSScriptRoot\Diagnostico.ps1"
$graphics=Get-GraphicsInfo $homeDir
$gpu=$graphics.GPU
$cards=$graphics.Cards
$lastLog=Join-Path $homeDir 'jogo.log'
$ramtype=switch($mem[0].SMBIOSMemoryType){26{'DDR4'}34{'DDR5'}24{'DDR3'}default{''}}
$details=[ordered]@{
 'Placa gráfica'=$gpu.Name
 'Seleção'=if($graphics.Confirmed){'Usada na última partida'}else{'Estimativa local. Confira após jogar.'}
 'Memória de vídeo'=if($gpu.VRAM){"$($gpu.VRAM) GiB disponíveis para o adaptador"}else{'Não informada ou compartilhada'}
 'Driver de vídeo'=$gpu.Driver
 'Monitor ativo'=$gpu.Screen
 'Processador'=$cpu.Name
 'Núcleos e threads'="$($cpu.NumberOfCores) núcleos · $($cpu.NumberOfLogicalProcessors) threads · $($cpu.MaxClockSpeed) MHz nominais"
 'Memória RAM'="$ram GB $ramtype · $($mem.Count) módulos · $($mem[0].ConfiguredClockSpeed) MT/s"
 'RAM disponível'="$([math]::Round($os.FreePhysicalMemory/1MB,1)) GB ao abrir o painel"
 'Placa-mãe'="$($board.Manufacturer) $($board.Product)"
 'BIOS'=$bios.SMBIOSBIOSVersion
 'Sistema'="$($os.Caption) · $($os.OSArchitecture) · build $($os.BuildNumber)"
}
$index=0
foreach($c in $cards){
    if($c.Name -ne $gpu.Name){$index++;$details["Outro adaptador $index"]="$($c.Name) · $($c.Driver) $($c.Screen)"}
}
foreach($disk in Get-CimInstance Win32_DiskDrive){$details["Disco $($disk.Index)"]="$($disk.Model) · $([math]::Round($disk.Size/1GB)) GiB"}
foreach($vol in Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3'){$details["Unidade $($vol.DeviceID)"]="$([math]::Round($vol.FreeSpace/1GB,1)) GiB livres de $([math]::Round($vol.Size/1GB)) GiB"}
foreach($m in Get-CimInstance Win32_SoundDevice){$details["Áudio · $($m.Name)"]=$m.Manufacturer}
$history=@()
$folder=Join-Path $homeDir 'resultados'
$logs=@(Get-ChildItem $folder -Filter '*-modo?.log' | Sort-Object LastWriteTime -Descending | Select-Object -First 10)
if(Test-Path $lastLog){$logs=@((Get-Item $lastLog))+$logs}
foreach($f in $logs){
    if(!$gpu.Name -or $f.Length -gt 32MB){continue}
    $lines=[IO.File]::ReadAllText($f.FullName)
    if(!$lines.Contains("adapter name=$($gpu.Name) luid=")){continue}
    $id=if($f.Name -eq 'jogo.log'){(Get-Content "$homeDir\ultima.txt" -First 1)}else{$f.BaseName}
    if($id -notmatch '^\d{8}-\d{6}-\d{3}-modo[0-3]$'){continue}
    if(![IO.File]::Exists("$folder\$id.ini") -or ![IO.File]::Exists("$folder\$id.json")){continue}
    try{$meta=[IO.File]::ReadAllText("$folder\$id.json")|ConvertFrom-Json -ErrorAction Stop}catch{continue}
    if($meta.version -ne [IO.File]::ReadAllText("$homeDir\versao.txt").Trim() -or $meta.driver -ne $gpu.Driver -or $meta.mods -or $meta.gpu -ne $gpu.Name){continue}
    if($lines -notmatch 'DIMAS_GPU_V1 '){continue}
    $samples=@(Read-SessionWindows $f.FullName "$folder\$id.csv" ([bool]$meta.record) | Where-Object {$_.Valid -and $_.GPU.fallback -eq 'no'})
    $fps=@($samples|ForEach-Object FPS)
    if($fps.Count -lt 6){continue}
    $cfg=@{}
    foreach($line in Get-Content "$folder\$id.ini"){if($line -match '^(\w+) = (.+)$'){$cfg[$Matches[1]]=$Matches[2].Trim()}}
    if($lines -notmatch 'display: the mode reported to the title width=(\d+) height=(\d+)'){continue}
    $cfg.resolution="$($Matches[1])x$($Matches[2])"
    $cfg.console=if(Test-Path "$folder\$id.console"){[IO.File]::ReadAllText("$folder\$id.console")}else{'series-s'}
    $cfg.engine=$id.Substring($id.Length-1)
    $cfg.antilag=[bool]$meta.antilag
    $history+=@{config=$cfg;fps=$fps;scenario=$meta.scenario;presented=@($samples.Presented | Where-Object {$_ -gt 0})}
}
$summary=Get-SessionSummary $homeDir
[pscustomobject]@{GPU=$gpu.Name;Driver=$gpu.Driver;Summary=$summary;VRAM=$gpu.VRAM;Cores=$cpu.NumberOfCores;RAM=$ram;Details=$details;History=$history}
