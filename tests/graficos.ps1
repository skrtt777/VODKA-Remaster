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
    $r=Get-GraphicsSupport $amd $root
    Check ($r.FSR -and $r.FSRFG -and $r.AntiLag -and !$r.DLSS -and $r.Generation -eq 3 -and $r.Hint -match 'AMD FSR 2×') 'Guia RX 7600'
    $r=Get-GraphicsSupport $nv $root
    Check ($r.FSR -and $r.DLSSFG -and !$r.Multi -and !$r.AntiLag -and $r.Generation -eq 0 -and $r.Hint -match 'DLSS 2×') 'Guia RTX 4090'
    $r=Get-GraphicsSupport 'NVIDIA GeForce RTX 3060' $root
    Check ($r.DLSS -and !$r.DLSSFG -and $r.FSRFG -and $r.Hint -match 'Personalizado') 'Perfil misto em RTX 30'
    Check ((Get-GraphicsSupport 'NVIDIA GeForce RTX 5090' $root).Multi) 'Geração múltipla em RTX 50'
    Check ((Get-GraphicsSupport '' $root).Generation -eq 1) 'Sem diagnóstico de placa'
    $part="$root\runtime\streamline\sl.common.dll"
    [IO.File]::Move($part,"$part.off")
    $r=Get-GraphicsSupport $nv $root
    Check (!$r.DLSSFG -and $r.Generation -eq 3 -and (Get-SessionPlan fg $nv $root).Generation -eq 3) 'Streamline incompleto'
    [IO.File]::Move("$part.off",$part)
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
    $r=Get-GraphicsSupport $amd $root
    Check (!$r.FSRFG -and $r.FSR -and $r.Generation -eq 1 -and $r.Hint -match 'desligada') 'Não sugerir FSR FG incompleto'
    $denied=$false
    try{[void](Get-SessionPlan fg $amd $root)}catch{$denied=$_.Exception.Message -match 'Geração indisponível'}
    Check $denied 'Não iniciar teste sem componentes'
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
display: the mode reported to the title width=3840 height=2160
swap chain: presenting to a window width=1920 height=1080 format=28
times between presents over 200 frames: shortest 0.5 ms, median 21.5, 95th percentile 24.0, 99th 39.0, longest 54.1; x total interval 5000000 us
host: 40.0 fps, 25.0 ms/frame (timing), 3200 draws/frame; dropped per frame: 0 without a host pipeline (0 being made)
DIMAS_GPU_V1 scale=fsr scale_ver=4.1.2 fg=fsr fg_ver=3.1.5 reflex=off base_fps=40.0 present_fps=79.4 fallback=no secret=segredo batch=2 frames=200 intervals=200 p50_ms=21.5 p95_ms=24.0 p99_ms=39.0 window_ms=5000.0 min_draws=3200 dropped=0 making=0 over50=1 over100=0
"@)
    $summary=Get-SessionSummary $root
    Check ($summary.gpu -eq $amd -and $summary.medianaP99ms -eq 39 -and $summary.ultimaJanela.present_fps -eq 79.4) 'Telemetria'
    Check ($summary.pausas50PorMinuto -eq 12) 'Pausas por minuto'
    Check ((Format-SessionSummary $summary) -match 'FG FSR 2×' -and (Format-SessionSummary $summary) -match 'FSR 4.1.2') 'Leitura em português'
    [IO.File]::WriteAllText("$root\resultados\$id.csv","batch,interval_us`n2,20000`n")
    $bad=Get-SessionSummary $root
    Check ($bad.lotesIncompletos -eq 1 -and !$bad.janelas) 'CSV incompleto'
    [IO.File]::WriteAllText("$root\resultados\$id.csv","batch,interval_us`n"+("2,25000`n"*200))
    Check ((Get-SessionSummary $root).janelas -eq 1) 'CSV válido'
    $menu='DIMAS_GPU_V1 scale=unknown fg=off min_draws=11.00 making=21038 frames=3000 intervals=3000 batch=3 base_fps=621 present_fps=621'
    [IO.File]::AppendAllText("$root\jogo.log",([char]10+$menu+[char]10))
    $check=Get-SessionSummary $root
    Check ($check.ultimaJanela.base_fps -eq 621 -and $check.ultimaEmJogo.base_fps -eq 40) 'Última cena antes do menu'
    Check ((Format-SessionSummary $check) -notmatch '621' -and $check.carregamento -eq 'padrão') 'Menu e sessão anterior'
    [IO.File]::WriteAllText("$root\jogo.log",$menu)
    $blank=Format-SessionSummary (Get-SessionSummary $root)
    Check ($blank -notmatch '621' -and $blank -match '21038') 'FPS durante a preparação'
    Check ((Get-SessionEnd 'title: suspending (window closed)') -eq 'pendente') 'Suspensão incompleta'
    Check ((Get-SessionEnd 'title: ending (suspended)') -eq 'concluida') 'Fim confirmado'
    Check ((Get-SessionEnd 'title: ending (did not finish suspending in time)') -eq 'prazo') 'Prazo de suspensão'
    Check ((Get-SessionEnd 'DXGI_ERROR_DEVICE_REMOVED title: ending (suspended)') -eq 'erro') 'Falha antes da saída'
    $pc=[pscustomobject]@{CPU='AMD Ryzen 5 5600';Cores=6;Threads=[uint32]12;RAM=32.0;VRAM=8.0;Hz=144;Build=26300;GPU=$amd;Driver='1.2.3.4';Details=@{bios='segredo';user='nome'}}
    Export-SessionSummary $summary "$root\com-pc.json" -Machine $pc
    $with=[IO.File]::ReadAllText("$root\com-pc.json")
    $parsed=$with|ConvertFrom-Json
    Check ($parsed.pcAtual.nucleos -eq 6 -and $parsed.pcAtual.threads -eq 12 -and $parsed.pcAtual.monitorHz -eq 144 -and $with -notmatch 'segredo|nome|bios') 'Campos opcionais'
    $pc.CPU='C:\segredo'
    $pc.RAM=1e12
    Check (!(Get-SharedSpecs $pc).processador -and !(Get-SharedSpecs $pc).ramGiB) 'Dados extras rejeitados'
    $pc.Driver='2.0.0.0'
    Export-SessionSummary $summary "$root\antigo.json" -Machine $pc
    Check ([IO.File]::ReadAllText("$root\antigo.json") -notmatch 'pcAtual') 'PC de outra sessão'
    Export-SessionSummary $summary "$root\export.json"
    Check ([IO.File]::ReadAllText("$root\export.json") -notmatch 'pcAtual') 'Exportação padrão após consentimento anterior'
    Check ((Get-Content "$root\export.json" -Raw) -notmatch 'segredo|luid=|C:\\') 'Dados privados'
    'Perfis, troca de GPU, dependências, diagnóstico e privacidade OK'
}finally{
    if([IO.Directory]::Exists($root) -and [IO.Path]::GetFileName($root) -match '^DV-Fixture-[0-9a-f]{32}$'){Remove-Item -LiteralPath $root -Recurse -Force}
}
