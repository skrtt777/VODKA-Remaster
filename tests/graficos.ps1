$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
. "$repo\Graficos.ps1"
. "$repo\Diagnostico.ps1"
function Check($ok,$label){if(!$ok){throw $label}}
$root=Join-Path ([IO.Path]::GetTempPath()) ('DV-Fixture-'+[guid]::NewGuid().ToString('N'))
try{
    foreach($f in 'AMD\amd_fidelityfx_loader_dx12.dll','AMD\amd_fidelityfx_upscaler_dx12.dll','AMD\amd_fidelityfx_framegeneration_dx12.dll','runtime\dlss\nvngx_dlss.dll','runtime\streamline\nvngx_dlssg.dll','runtime\streamline\sl.interposer.dll','runtime\streamline\sl.common.dll','runtime\streamline\sl.dlss_g.dll'){
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName("$root\$f"))
        [IO.File]::WriteAllText("$root\$f",'fixture')
    }
    $amd='AMD Radeon RX 7600';$nv='NVIDIA GeForce RTX 4090'
    $cards=@(@{Name='Intel UHD';VRAM=1},@{Name=$amd;VRAM=8},@{Name='Virtual Desktop';VRAM=32},@{Name=$nv;VRAM=24})
    Check ((Select-GraphicsCard $cards '').Name -eq $nv) 'VRAM'
    Check ((Select-GraphicsCard $cards $amd).Name -eq $amd) 'Último adaptador'
    Check ((Select-GraphicsCard @($cards[2]) '') -eq $null) 'Virtual'
    foreach($name in $nv,$amd,'Intel UHD',''){
        $o=Get-SessionPlan base $name $root
        Check ($o.ConsoleModel -eq 'series-s' -and $o.Generation -eq 1 -and $o.Scale -eq 4 -and $o.Frames -eq 0 -and $o.Resolution -eq 2 -and $o.Engine -eq 1 -and $o.SkipMods -and $o.Record) 'Teste comum'
        Check (!(Get-GraphicsIssue $o $name @{} $root)) 'Base disponível'
    }
    $fg=Get-SessionPlan fg $nv $root
    Check (!(Get-GraphicsIssue $fg $nv @{} $root)) 'DLSS FG'
    Check (Get-GraphicsIssue $fg $amd @{} $root) 'DLSS em Radeon'
    Check (Get-GraphicsIssue $fg 'NVIDIA GeForce RTX 3060' @{} $root) 'FG em RTX 3060'
    $fg.Generation=5
    Check (Get-GraphicsIssue $fg $nv @{} $root) '4× em RTX 40'
    Check (!(Get-GraphicsIssue $fg 'NVIDIA GeForce RTX 5090' @{} $root)) '4× em RTX 50'
    $o=Get-SessionPlan fg $amd $root
    Check ($o.Scale -eq 6 -and $o.Generation -eq 3 -and !(Get-GraphicsIssue $o $amd @{} $root)) 'FSR FG'
    [IO.File]::Delete("$root\AMD\amd_fidelityfx_framegeneration_dx12.dll")
    Check (Get-GraphicsIssue $o $amd @{} $root) 'FG ausente'
    $o.Generation=1
    Check (!(Get-GraphicsIssue $o $amd @{} $root)) 'FSR sem FG'
    [IO.File]::Delete("$root\runtime\dlss\nvngx_dlss.dll")
    Check ((Get-InitialGraphics $nv $root).Scale -eq 6) 'Fallback DLSS'
    [IO.File]::WriteAllText("$root\runtime\dlss\nvngx_dlssnr.dll",'invalid')
    Check (!(Get-OptionalGraphics 'NVIDIA GeForce RTX 5090' $root).neural_rendering) 'NR sem assinatura'
    $id='20261221-123456-999-modo1'
    [void][IO.Directory]::CreateDirectory("$root\resultados")
    [IO.File]::WriteAllText("$root\ultima.txt",$id)
    Check (!(Get-SessionSummary $root)) 'Log ausente'
    [IO.File]::WriteAllText("$root\resultados\$id.ini","upscaler = fsr`nframe_generator = fsr`nframe_generation = 2x`nreflex = C:\segredo")
    [IO.File]::WriteAllText("$root\jogo.log",@"
selected hardware adapter name=AMD Radeon RX 7600 luid=abc driver_umd=1.2.3.4 secret=segredo
display: the mode reported to the title width=1920 height=1080
times between presents over 200 frames: shortest 0.5 ms, median 21.5, 95th percentile 24.0, 99th 39.0, longest 54.1; x total interval 5000000 us
host: 40.0 fps, 25.0 ms/frame (timing), 3200 draws/frame; dropped per frame: 0 without a host pipeline (0 being made)
DIMAS_GPU_V1 scale=fsr scale_ver=4.1.2 fg=fsr fg_ver=3.1.5 reflex=off base_fps=40.0 present_fps=79.4 fallback=no secret=segredo batch=2 frames=200 intervals=200 p50_ms=21.5 p95_ms=24.0 p99_ms=39.0 window_ms=5000.0 min_draws=3200 dropped=0 making=0 over50=1 over100=0
"@)
    $summary=Get-SessionSummary $root
    Check ($summary.gpu -eq $amd -and $summary.medianaP99ms -eq 39 -and $summary.ultimaJanela.present_fps -eq 79.4) 'Telemetria'
    Check ($summary.pausas50PorMinuto -eq 12) 'Pausas por minuto'
    [IO.File]::WriteAllText("$root\resultados\$id.csv","batch,interval_us`n2,20000`n")
    $bad=Get-SessionSummary $root
    Check ($bad.lotesIncompletos -eq 1 -and !$bad.janelas) 'CSV incompleto'
    [IO.File]::WriteAllText("$root\resultados\$id.csv","batch,interval_us`n"+("2,25000`n"*200))
    Check ((Get-SessionSummary $root).janelas -eq 1) 'CSV válido'
    Export-SessionSummary $summary "$root\export.json"
    Check ((Get-Content "$root\export.json" -Raw) -notmatch 'segredo|luid=|C:\\') 'Dados privados'
    'Perfis, troca de GPU, dependências, diagnóstico e privacidade OK'
}finally{
    if([IO.Directory]::Exists($root) -and [IO.Path]::GetFileName($root) -match '^DV-Fixture-[0-9a-f]{32}$'){Remove-Item -LiteralPath $root -Recurse -Force}
}
