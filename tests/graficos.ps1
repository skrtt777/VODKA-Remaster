$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
. "$repo\Transacao.ps1"
. "$repo\CompatNR.ps1"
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
    foreach($model in $nv,$amd,'NVIDIA GeForce RTX 3060','NVIDIA GeForce RTX 4090 Laptop GPU','NVIDIA GeForce RTX 5090'){
        $card=@{Name=$model}
        $full=Get-NativeFramePlan $card $root -FullCity
        $light=Get-NativeFramePlan $card $root
        $desktop=$model -in $nv,'NVIDIA GeForce RTX 5090'
        $console=if($desktop){'series-x'}else{'series-s'}
        $resolution=if($desktop){1}else{2}
        Check ($full.profile.ConsoleModel -eq $console -and $full.profile.Resolution -eq $resolution) "Modelo e resolução de $model"
        Check ($full.profile.Generation -eq 1 -and $full.profile.Frames -eq 0 -and $full.profile.SkipMods -and !$full.profile.Record) 'Sem FG, limite, mods ou CSV'
        Check ($full.ini.scaling_mode -ceq '1/1' -and $full.ini.texture_detail -ceq 'full') 'Imagem a 100% com texturas completas'
        foreach($key in 'crowd_density','traffic_density','draw_scale'){Check ($full.ini[$key] -ceq '100%') "Valor $key"}
        Check ($light.profile.ConsoleModel -eq 'series-s' -and $light.ini.draw_scale -eq '60%' -and $light.ini.crowd_density -eq '50%' -and $light.ini.traffic_density -eq '45%' -and $light.ini.texture_detail -eq 'near priority') 'Perfil leve independente'
        if($model -eq $amd){
            Check ($full.profile.Scale -eq 9 -and $full.profile.FsrNativeS -eq 1 -and $full.note -match '1080p.*Series S.*FSR AA') 'FSR em 1080p'
        }else{
            Check ($full.profile.Scale -eq 3 -and $full.profile.FsrNativeS -eq 0 -and $full.note -match 'DLAA') 'DLAA'
        }
        Check (!(Get-GraphicsIssue $full.profile $model $full.ini $root)) 'Pedido aceito pelos verificadores'
    }
    Check (!(Get-NativeFramePlan @{Name=''} $root -FullCity).profile) 'Placa ausente'
    $mock="$root\runtime\dlss\nvngx_dlss.dll"
    [IO.File]::Move($mock,"$mock.fora")
    try{
        $full=Get-NativeFramePlan @{Name=$nv} $root -FullCity
        $light=Get-NativeFramePlan @{Name=$nv} $root
        Check ($full.profile.Scale -eq 9 -and $full.profile.Resolution -eq 1 -and $full.profile.FsrNativeS -eq 0 -and $full.profile.ConsoleModel -eq 'series-x') 'FSR sem DLSS no Series X'
        Check ($light.profile.Scale -eq 9 -and $light.profile.Resolution -eq 2 -and $light.profile.FsrNativeS -eq 1) 'FSR sem DLSS no Series S só em 1080p'
    }finally{[IO.File]::Move("$mock.fora",$mock)}
    $meta=@{scenario='nativefull';mods=$false}
    $world=@{upscaler='dlss';upscaler_mode='native';scaling_mode='1/1';frame_generation='off';frame_rate='default';texture_detail='full';draw_scale='100%';crowd_density='100%';traffic_density='100%'}
    Check ((Get-SessionScenario $meta $world $false) -ceq 'nativefull') 'Identificação do perfil completo'
    foreach($key in $world.Keys){
        $other=$world.Clone()
        $other.Remove($key)
        Check ((Get-SessionScenario $meta $other $false) -ceq 'custom') "Opção ausente $key"
        $other[$key]='75%'
        Check ((Get-SessionScenario $meta $other $false) -ceq 'custom') "Opção diferente $key"
    }
    Check ((Get-SessionScenario $meta $world $true) -ceq 'custom') 'Alteração durante a partida'
    Check ((Get-SessionScenario @{scenario='nativefull';mods=$true} $world $false) -ceq 'custom') 'Não combinar com mods'
    Check ((Get-SessionScenario @{scenario='native'} $world $false) -ceq 'native') 'Compatibilidade com testes anteriores'
    $r=Get-GraphicsSupport $amd $root
    Check ($r.FSR -and $r.FSRFG -and $r.AntiLag -and !$r.DLSS -and $r.Generation -eq 3 -and $r.Hint -match 'AMD FSR 2×') 'Guia RX 7600'
    $r=Get-GraphicsSupport $nv $root
    Check ($r.FSR -and $r.DLSSFG -and !$r.Multi -and !$r.AntiLag -and $r.Generation -eq 0 -and $r.Hint -match 'DLSS 2×') 'Guia RTX 4090'
    $r=Get-GraphicsSupport 'NVIDIA GeForce RTX 3060' $root
    Check ($r.DLSS -and !$r.DLSSFG -and $r.FSRFG -and $r.Hint -match 'DLSS.*FSR 2×' -and $r.Hint -notmatch 'Personalizado') 'Perfil misto em RTX 30'
    foreach($model in 'NVIDIA GeForce RTX 3050','NVIDIA GeForce RTX 3060 Ti','NVIDIA GeForce RTX 3070 Laptop GPU','NVIDIA GeForce RTX3080 Ti','NVIDIA GeForce RTX 3090 Ti','NVIDIA GeForce RTX 2060'){
        $r=Get-GraphicsSupport $model $root
        $canTrial=$model -notmatch '2060'
        $ids=if($canTrial){'6,0,3,1,4,5'}else{'6,0,3,1'}
        Check ($r.MultiTrial -eq $canTrial -and !$r.Multi) 'Distinguir teste de suporte nativo'
        Check ($r.OlderRtx -and $r.TrialFG -and $r.AutoFG -and $r.Generation -eq 6 -and $r.FSRFG -and !$r.DLSSFG -and ((Get-NvidiaGenerators $r) -join ',') -eq $ids) "FSR 2× no seletor NVIDIA de $model"
        $mix=Get-SessionPlan fg $model $root
        Check ($mix.Generation -eq 6 -and $mix.Scale -eq 0 -and $mix.Frames -eq 0 -and !(Get-GraphicsIssue $mix $model @{} $root)) 'Teste misto sem limite'
        Check (!(Get-GraphicsIssue @{Generation=2;Scale=0} $model @{frame_generation='2x';frame_generator='dlss'} $root)) 'Manter pedido de DLSS 2×'
        Check (Get-GraphicsIssue @{Generation=2;Scale=0} $model @{frame_generation='4x';frame_generator='default'} $root) 'Automático não libera 4×'
        Check ((!(Get-GraphicsIssue @{Generation=4;Scale=0} $model @{} $root)) -eq $canTrial) 'Limitar teste de geração múltipla'
        Check (Get-GraphicsIssue @{Generation=5;Scale=6} $model @{} $root) 'Imagem FSR não ativa teste DLSS múltiplo'
        Check (Get-GraphicsIssue @{Generation=6;Scale=4} $model @{} $root) 'Geração automática exige imagem'
        Check (!(Get-GraphicsIssue @{Generation=3;Scale=0} $model @{} $root)) 'Continuar permitindo FSR 2× explícito'
        Check (Get-GraphicsIssue @{Generation=2;Scale=0} $model @{frame_generation='3x';frame_generator='fsr'} $root) 'Geração FSR limitada a 2×'
    }
    Check (Get-GraphicsIssue @{Generation=6;Scale=6} $amd @{} $root) 'Modo NVIDIA não deve ser importado em Radeon'
    Check (!(Test-OlderGeForce 'NVIDIA RTX 3000 Ada Generation') -and !(Test-OlderGeForce 'NVIDIA RTX A3000') -and !(Test-OlderGeForce 'AMD Radeon RX 7600') -and !(Test-OlderGeForce 'NVIDIA GeForce RTX 30900')) 'Não confundir outras placas'
    Check (((Get-NvidiaGenerators (Get-GraphicsSupport $nv $root)) -join ',') -eq '0,1,3,4,5') 'RTX 40 oferece DLSS, FSR e testes'
    Check (((Get-NvidiaGenerators (Get-GraphicsSupport 'NVIDIA GeForce RTX 5090' $root)) -join ',') -eq '0,1,4,5,3') 'RTX 50 preserva geração múltipla'
    Check ((Get-GraphicsSupport 'NVIDIA GeForce RTX 5090' $root).Multi) 'Geração múltipla em RTX 50'
    Check ((Get-GraphicsSupport '' $root).Generation -eq 1) 'Sem diagnóstico de placa'
    $part="$root\runtime\streamline\sl.common.dll"
    [IO.File]::Move($part,"$part.off")
    $r=Get-GraphicsSupport $nv $root
    Check (!$r.DLSSFG -and $r.Generation -eq 3 -and (Get-SessionPlan fg $nv $root).Generation -eq 3) 'Streamline incompleto'
    $missing=Get-GraphicsSupport 'NVIDIA GeForce RTX 3060' $root
    Check (!$missing.TrialFG -and !$missing.AutoFG -and $missing.Generation -eq 3 -and ((Get-NvidiaGenerators $missing) -join ',') -eq '3,1') 'Sem Streamline, oferecer FSR explícito'
    Check (Get-GraphicsIssue @{Scale=0;Generation=6} 'NVIDIA GeForce RTX 3060' @{} $root) 'Sem Streamline, não prometer seleção automática'
    [IO.File]::Move("$part.off",$part)
    $fg=Get-SessionPlan fg $nv $root
    Check (!(Get-GraphicsIssue $fg $nv @{} $root)) 'DLSS FG'
    Check (Get-GraphicsIssue $fg $amd @{} $root) 'DLSS em Radeon'
    Check (!(Get-GraphicsIssue $fg 'NVIDIA GeForce RTX 3060' @{} $root)) 'DLSS 2× experimental em RTX 3060'
    $fg.Generation=5
    Check (!(Get-GraphicsIssue $fg $nv @{} $root) -and (Get-GraphicsSupport $nv $root).MultiTrial) 'Pedido experimental em RTX 40'
    foreach($id in 'NVIDIA RTX 3000 Ada Generation','NVIDIA RTX 4000','NVIDIA RTX A3000','NVIDIA GeForce RTX 40900','AMD Radeon RX 7600','NVIDIA RTX 2060',''){
        Check (!(Test-DimasMultiTrial $id) -and (Get-GraphicsIssue $fg $id @{} $root)) "Teste indevido em $id"
    }
    Check (!(Get-GraphicsIssue $fg 'NVIDIA GeForce RTX 5090' @{} $root)) '4× em RTX 50'
    $o=Get-SessionPlan fg $amd $root
    Check ($o.Scale -eq 6 -and $o.Generation -eq 3 -and !(Get-GraphicsIssue $o $amd @{} $root)) 'FSR FG'
    [IO.File]::Delete("$root\AMD\amd_fidelityfx_framegeneration_dx12.dll")
    Check (Get-GraphicsIssue $o $amd @{} $root) 'FG ausente'
    $noDll=Get-GraphicsSupport 'NVIDIA GeForce RTX 3060' $root
    Check ($noDll.Generation -eq 0 -and !$noDll.AutoFG -and ((Get-NvidiaGenerators $noDll) -join ',') -eq '0,1,4,5') 'Sem componente FSR, apenas testes DLSS explícitos'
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
    Check ($with -ceq (ConvertTo-SessionJson $summary $pc)) 'Prévia diferente do arquivo com PC'
    $parsed=$with|ConvertFrom-Json
    Check ($parsed.pcAtual.nucleos -eq 6 -and $parsed.pcAtual.threads -eq 12 -and $parsed.pcAtual.monitorHz -eq 144 -and $with -notmatch 'segredo|nome|bios') 'Campos opcionais'
    $pc.CPU='C:\segredo'
    $pc.RAM=1e12
    Check (!(Get-SharedSpecs $pc).processador -and !(Get-SharedSpecs $pc).ramGiB) 'Dados extras rejeitados'
    $pc.Driver='2.0.0.0'
    Export-SessionSummary $summary "$root\antigo.json" -Machine $pc
    Check ([IO.File]::ReadAllText("$root\antigo.json") -notmatch 'pcAtual') 'PC de outra sessão'
    Export-SessionSummary $summary "$root\export.json"
    Check ([IO.File]::ReadAllText("$root\export.json") -ceq (ConvertTo-SessionJson $summary)) 'Prévia diferente do arquivo padrão'
    Check ([IO.File]::ReadAllText("$root\export.json") -notmatch 'pcAtual') 'Exportação padrão após consentimento anterior'
    Check ((Get-Content "$root\export.json" -Raw) -notmatch 'segredo|luid=|C:\\') 'Dados privados'
    # Sem abrir o driver ou iniciar o jogo. A decisão é renovada a cada tentativa.
    & {
        $script:queries=0
        function Read-NvidiaRecoveryRows {$script:queries++;return $script:lines}
        $nvCard=@{Name=$nv};$amdCard=@{Name=$amd}
        $single=@{GPU=$nvCard;Cards=@($nvCard);Confirmed=$false}
        $script:lines=@("$nv, Drain and Reset")
        foreach($card in $amdCard,@{Name='Intel Arc A770'},@{Name=''},@{Name=$nv;Driver='Simulação'}){
            Confirm-GraphicsReady @{GPU=$card;Cards=@($card)}
        }
        Confirm-GraphicsReady @{GPU=$nvCard;Cards=@($nvCard,$amdCard);Confirmed=$false}
        Confirm-GraphicsReady @{GPU=$nvCard;Cards=@($nvCard,$nvCard);Confirmed=$true}
        Check ($script:queries -eq 0) 'Não consultar placas de outra marca, simuladas ou ambíguas'
        foreach($state in 'Reset','Reboot','Drain P2P','Drain and Reset','Recover IMEX Domain','Bus Reset','System Reboot'){
            $script:lines=@('NVIDIA GeForce RTX 3060, None',"  $nv,  $state  ",'')
            $message=''
            try{Confirm-GraphicsReady $single}catch{$message=$_.Exception.Message}
            Check ($message.Contains("($state)") -and $message.Contains($nv) -and $message.Contains('reinicie o Windows')) "Recuperação explícita $state"
        }
        $script:lines=@("$nv, None")
        Confirm-GraphicsReady $single
        Check ($script:queries -eq 8) 'Sem bloquear depois da recuperação'
        foreach($line in '','erro',"$nv, None","$nv, [N/A]","$nv, N/A","$nv, ???","$nv Ti, Reset","$nv, Reset, extra","$nv, Reset requested",'NVIDIA GeForce RTX 3060, Reboot'){
            $script:lines=@($line)
            Confirm-GraphicsReady $single
        }
        $script:lines=@("$nv, None","$nv, Reset")
        Confirm-GraphicsReady $single
        $script:lines=@("$nv, Reset","$nv, ???, outra coluna")
        Confirm-GraphicsReady $single
        $script:lines=@("$nv, Drain and Reset")
        $multi=@{GPU=$nvCard;Cards=@($nvCard,$amdCard);Confirmed=$true}
        Check ((Get-NvidiaRecoveryAction $multi) -ceq 'Drain and Reset') 'Placa confirmada com outro adaptador'
    }
    'Perfis, troca de GPU, dependências, diagnóstico e privacidade OK'
}finally{
    if([IO.Directory]::Exists($root) -and [IO.Path]::GetFileName($root) -match '^DV-Fixture-[0-9a-f]{32}$'){Remove-Item -LiteralPath $root -Recurse -Force}
}
