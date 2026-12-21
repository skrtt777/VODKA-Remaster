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
$adapters=@(Get-CimInstance Win32_VideoController)
$registry=@(Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}'|Get-ItemProperty)
$cards=@(foreach($a in $adapters){
    if($a.Name -match 'Virtual|Remote Display|Basic Render|Mirror Driver'){continue}
    $key=$registry | Where-Object DriverDesc -eq $a.Name | Select-Object -First 1
    $bytes=$key.'HardwareInformation.qwMemorySize'
    $vram=if($bytes){[math]::Round($bytes/1GB,1)}else{0}
    [pscustomobject]@{Name=$a.Name;VRAM=$vram;Driver=$a.DriverVersion;Screen=if($a.CurrentHorizontalResolution){"$($a.CurrentHorizontalResolution) × $($a.CurrentVerticalResolution) · $($a.CurrentRefreshRate) Hz"}else{''}}
})
$gpu=$cards|Sort-Object VRAM -Descending|Select-Object -First 1
$lastLog=Join-Path $homeDir 'jogo.log'
if(Test-Path $lastLog){
    $last=Get-Content $lastLog -TotalCount 600 | Select-String 'selected hardware adapter name=(.+?) luid='| Select-Object -First 1
    if($last){
        $used=$cards|Where-Object Name -eq $last.Matches[0].Groups[1].Value|Select-Object -First 1
        if($used){$gpu=$used}
    }
}
$ramtype=switch($mem[0].SMBIOSMemoryType){26{'DDR4'}34{'DDR5'}24{'DDR3'}default{''}}
$details=[ordered]@{
 'Placa gráfica'=$gpu.Name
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
    $fps=@(foreach($match in [regex]::Matches($lines,'host: ([0-9.]+) fps, [^\n]*? (\d+) draws/frame; dropped per frame: 0 without a host pipeline \(0 being made\)')){
        if([int]$match.Groups[2].Value -ge 3000){[double]$match.Groups[1].Value}
    })
    if($fps.Count -lt 6){continue}
    $cfg=@{}
    foreach($line in Get-Content "$folder\$id.ini"){if($line -match '^(\w+) = (.+)$'){$cfg[$Matches[1]]=$Matches[2].Trim()}}
    if($lines -notmatch 'display: the mode reported to the title width=(\d+) height=(\d+)'){continue}
    $cfg.resolution="$($Matches[1])x$($Matches[2])"
    $cfg.console=if(Test-Path "$folder\$id.console"){[IO.File]::ReadAllText("$folder\$id.console")}else{'series-s'}
    $cfg.engine=$id.Substring($id.Length-1)
    $history+=@{config=$cfg;fps=$fps}
}
[pscustomobject]@{GPU=$gpu.Name;VRAM=$gpu.VRAM;Cores=$cpu.NumberOfCores;RAM=$ram;Details=$details;History=$history}
