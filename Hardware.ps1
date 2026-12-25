# Runs in a separate runspace. Read-only, no network or machine identifiers.
param([string]$homeDir,$DetectedGraphics)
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
# A mesma seleção alimenta o guia, os perfis, o histórico e a aba Desempenho.
$graphics=if($null -ne $DetectedGraphics){$DetectedGraphics}else{Get-GraphicsInfo $homeDir}
$gpu=$graphics.GPU
$cards=$graphics.Cards
$ramtype=switch($mem[0].SMBIOSMemoryType){26{'DDR4'}34{'DDR5'}24{'DDR3'}default{''}}
$details=[ordered]@{
 'Placa gráfica'=$gpu.Name
 'Seleção'=if($graphics.Confirmed){'Usada na última partida'}else{'Estimativa local. Confira após jogar.'}
 'Memória de vídeo'=if($gpu.VRAM){"$($gpu.VRAM) GiB informados pelo Windows"}else{'Não informada ou compartilhada'}
 'Driver de vídeo'=$gpu.Driver
 'Monitor ativo'=$gpu.Screen
 'Controles no jogo'=if(Test-SdlComponent "$homeDir\runtime"){'SDL3 disponível e XInput'}else{'XInput. SDL3 ausente ou inválido.'}
 'Processador'=$cpu.Name
 'Núcleos e threads'="$($cpu.NumberOfCores) núcleos · $($cpu.NumberOfLogicalProcessors) threads · $($cpu.MaxClockSpeed) MHz nominais"
 'Memória RAM'="$ram GiB $ramtype · $($mem.Count) módulos · $($mem[0].ConfiguredClockSpeed) MT/s"
 'RAM disponível'="$([math]::Round($os.FreePhysicalMemory/1MB,1)) GiB ao abrir o painel"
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
$runs=Get-RecentSessions $homeDir $gpu
$hz=if($gpu.Screen -match '(\d{1,4}) Hz$'){[int]$Matches[1]}else{0}
[pscustomobject]@{CPU=$cpu.Name;Threads=$cpu.NumberOfLogicalProcessors;Build=[int]$os.BuildNumber;Hz=$hz;GPU=$gpu.Name;Driver=$gpu.Driver;Summary=$runs.Summary;Tests=$runs.Tests;VRAM=$gpu.VRAM;Cores=$cpu.NumberOfCores;RAM=$ram;Details=$details;History=$runs.History}
