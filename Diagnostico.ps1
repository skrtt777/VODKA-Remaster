# Dados locais. Somente campos conhecidos e validados entram na exportação.
function Get-SessionId([string]$base) {
    $pointer=Join-Path $base 'ultima.txt'
    if([IO.File]::Exists($pointer)){
        $value=[IO.File]::ReadAllText($pointer).Trim()
        if($value -cmatch '^\d{8}-\d{6}-\d{3}-modo[0-3]$'){return $value}
    }
}
function Read-IniMap([string]$path) {
    $map=@{}
    if([IO.File]::Exists($path)){
        foreach($line in [IO.File]::ReadLines($path)){
            if($line -match '^\s*([a-z0-9_]+)\s*=\s*([^;]+)'){$map[$Matches[1]]=$Matches[2].Trim()}
        }
    }
    return $map
}
function ConvertFrom-GpuLine([string]$fields){
    $gpu=@{}
    foreach($pair in $fields.Split(' ')){
        if($pair -cmatch '^(scale|fg|reflex|scale_req|fg_req|reflex_req|antilag|antilag_req|fallback)=(dlss|off|fsr|xess|mixed|on|auto|boost|yes|no|unknown)$'){$gpu[$Matches[1]]=$Matches[2]}
        elseif($pair -cmatch '^(reason|reflex_reason|antilag_reason)=(none|scale_unavailable|native_limit|fg_unavailable|fg_stopped|driver_cap|fg_capped|pending|xell|reflex_unavailable|dlss_requires_reflex|unsupported|not_amd|conflict|driver_error|stopped)$'){$gpu[$Matches[1]]=$Matches[2]}
        elseif($pair -cmatch '^(render|output)=(\d{2,5}x\d{2,5})$'){$gpu[$Matches[1]]=$Matches[2]}
        elseif($pair -cmatch '^(scale_ver|fg_ver)=(\d{1,4}(\.\d{1,4}){1,3})$'){$gpu[$Matches[1]]=$Matches[2]}
        elseif($pair -cmatch '^(base_fps|present_fps|generated|vram_mib|budget_mib|nr_frames|frames|intervals|p50_ms|p95_ms|p99_ms|window_ms|batch|draws|min_draws|dropped|making|over50|over100|fg_extra_req)=(\d{1,9}(\.\d{1,6})?)$'){$gpu[$Matches[1]]=[double]$Matches[2]}
    }
    return $gpu
}
function Read-SessionWindows([string]$path,[string]$csv='',[bool]$recorded=$false) {
    if(![IO.File]::Exists($path)){return}
    $counts=@{}
    $bad=$false
    $hasTrace=$csv -and [IO.File]::Exists($csv)
    if($hasTrace){
        $first=$true
        $prev=0
        foreach($s in [IO.File]::ReadLines($csv)){
            if($first){$first=$false;if($s -cne 'batch,interval_us'){$bad=$true;break};continue}
            $comma=$s.IndexOf(',')
            if($comma -le 0 -or $comma -gt 9){$bad=$true;break}
            $b=0
            $v=0L
            if(![int]::TryParse($s.Substring(0,$comma),[ref]$b) -or ![long]::TryParse($s.Substring($comma+1),[ref]$v) -or $b -lt 1 -or $b -lt $prev -or $v -lt 0 -or $v -gt 4294967295){$bad=$true;break}
            $prev=$b
            $counts[$b]++
        }
    }
    $seen=@{}
    foreach($line in [IO.File]::ReadLines($path)){
        if($line -notmatch 'DIMAS_GPU_V1 (.+)$'){continue}
        $g=ConvertFrom-GpuLine $Matches[1]
        $batch=[int]$g.batch
        $trace=(!$recorded -and !$hasTrace) -or (!$bad -and $hasTrace -and $counts[$batch] -eq $g.intervals)
        $ok=$trace -and $batch -gt 1 -and !$seen[$batch] -and $g.min_draws -ge 3000 -and $g.dropped -eq 0 -and $g.making -eq 0 -and $g.window_ms -ge 4000 -and $g.window_ms -le 6500 -and $g.frames -ge 2 -and $g.intervals -eq $g.frames -and $g.base_fps -gt 0 -and $null -ne $g.p50_ms -and $g.p95_ms -ge $g.p50_ms -and $g.p99_ms -ge $g.p95_ms -and $null -ne $g.over100 -and $g.over50 -ge $g.over100
        $seen[$batch]=$true
        [pscustomobject]@{Valid=$ok;TraceOK=$trace;FPS=$g.base_fps;Presented=$g.present_fps;P50=$g.p50_ms;P95=$g.p95_ms;P99=$g.p99_ms;Draw=$g.draws;Seconds=($g.window_ms/1000);GPU=$g;Over50=$g.over50;Over100=$g.over100}
    }
}
function Get-Median($numbers) {
    $sorted=@($numbers | Where-Object {$null -ne $_} | Sort-Object)
    if(!$sorted.Count){return}
    $i=[int][math]::Floor($sorted.Count/2)
    return [math]::Round((([double]$sorted[$i]+[double]$sorted[$sorted.Count-1-$i])/2),2)
}
function Get-SessionSummary([string]$base,[string]$id) {
    if(!$id){$id=Get-SessionId $base}
    if(!$id -or $id -cnotmatch '^\d{8}-\d{6}-\d{3}-modo[0-3]$'){return}
    $file="$base\resultados\$id"
    $log=if($id -eq (Get-SessionId $base)){"$base\jogo.log"}else{"$file.log"}
    if(![IO.File]::Exists($log) -or ![IO.File]::Exists("$file.ini")){return}
    $ini=Read-IniMap "$file.ini"
    $request=[ordered]@{}
    foreach($k in 'upscaler','upscaler_mode','frame_generator','frame_generation','frame_rate','reflex','neural_rendering','display_mode'){
        if($ini[$k] -cmatch '^(off|on|dlss|fsr|xess|default|boost|[234]x|20|30|40|60|120|native|quality|performance|balanced|ultra quality|ultra performance|windowed|borderless)$'){$request[$k]=$ini[$k]}
    }
    $meta=$null
    if([IO.File]::Exists("$file.json")){try{$meta=[IO.File]::ReadAllText("$file.json") | ConvertFrom-Json}catch{}}
    $gpu='Desconhecida'
    $driver='—'
    $resol='—'
    foreach($line in (Get-Content -LiteralPath $log -Encoding UTF8 -TotalCount 800)){
        if($line -match 'selected hardware adapter name=((?:NVIDIA|AMD|Intel)[a-zA-Z0-9 .()_-]{1,82}) luid='){$gpu=$Matches[1]}
        if($line -match 'driver_umd=(\d+(?:\.\d+){1,4})\s'){$driver=$Matches[1]}
        if($line -match 'display: the mode reported to the title width=(\d+) height=(\d+)'){$resol="$($Matches[1])x$($Matches[2])"}
    }
    $windows=@(Read-SessionWindows $log "$file.csv" ([bool]$meta.record))
    $valid=@($windows | Where-Object Valid)
    $latest=$null
    if($windows.Count){$latest=$windows[-1].GPU}
    $duration=($valid | Measure-Object Seconds -Sum).Sum
    $badTraces=@($windows|Where-Object {!$_.TraceOK}).Count
    $console=if([IO.File]::Exists("$file.console")){[IO.File]::ReadAllText("$file.console").Trim()}
    $report=[ordered]@{
        schema=1
        versao=if($meta.version -cmatch '^\d+\.\d+\.\d+$'){$meta.version}else{'—'}
        gpu=$gpu;driver=$driver;resolucao=$resol;console=if($console -cin 'series-s','series-x'){$console}else{'—'}
        modo=[int]$id.Substring($id.Length-1)
        cenario=if($meta.scenario -cin 'base','quality','fg','safe','custom','recommended','city','night','road'){$meta.scenario}else{'—'}
        mods=$(if($meta.mods -is [bool]){$meta.mods}else{$null})
        solicitado=$request
        ultimaJanela=$latest
        janelas=$valid.Count
        excluidas=($windows.Count-$valid.Count)
        lotesIncompletos=$badTraces
        duracaoSegundos=[math]::Round([double]$duration,2)
        pausas50PorMinuto=$(if($duration){[math]::Round(60*($valid|Measure-Object Over50 -Sum).Sum/$duration,2)}else{$null})
        pausas100PorMinuto=$(if($duration){[math]::Round(60*($valid|Measure-Object Over100 -Sum).Sum/$duration,2)}else{$null})
        medianaFPS=Get-Median $valid.FPS
        medianaApresentados=Get-Median $valid.Presented
        medianaP50ms=Get-Median $valid.P50
        medianaP95ms=Get-Median $valid.P95
        medianaP99ms=Get-Median $valid.P99
        criterio='Sem o primeiro lote. Janelas de 4 a 6,5 s com pelo menos 3.000 desenhos por quadro e sem descartes ou compilação de pipelines. A última janela pode incluir menus.'
    }
    return [pscustomobject]$report
}
function Format-SessionSummary($summary) {
    if(!$summary){return 'Nenhuma sessão completa encontrada. Jogue uma partida para registrar as medições.'}
    $eff=$summary.ultimaJanela
    $req=$summary.solicitado
    $fg=if($req.frame_generation -in '2x','3x','4x'){"$($req.frame_generator) $($req.frame_generation)"}else{$req.frame_generation}
    $rows=@(
        "$($summary.gpu)   ·   $($summary.resolucao)   ·   $($summary.console)"
        "Pedido na partida   $($req.upscaler) $($req.upscaler_mode)   ·   FG $fg   ·   Reflex $($req.reflex)"
        if($eff){
            "Última janela   $($eff.scale) $($eff.scale_ver)   ·   FG $($eff.fg) $($eff.fg_ver)   ·   Reflex $($eff.reflex)"
            if($null -ne $eff.present_fps){"Motor   $($eff.base_fps) FPS de base   ·   $($eff.present_fps) apresentados pelo motor"}
            if($eff.fallback -eq 'yes'){
                switch($eff.reason){
                    'native_limit' {'Qualidade ajustada por limite do perfil de console.'}
                    'fg_unavailable' {'Geração indisponível neste dispositivo.'}
                    'fg_stopped' {'A geração de quadros parou nesta janela.'}
                    'scale_unavailable' {'Ampliador indisponível. O motor usou outra opção.'}
                    default {'O motor usou uma alternativa ao recurso solicitado.'}
                }
            }
            if($eff.antilag_req -eq 'on'){"Anti-Lag 2   $($eff.antilag)   ·   $($eff.antilag_reason)"}
            if($eff.nr_frames){"Renderização neural   $($eff.nr_frames) quadros processados"}
            if($eff.render -and $eff.output){"Imagem   $($eff.render) → $($eff.output)"}
            if($eff.vram_mib){"Vídeo   $($eff.vram_mib) MiB usados   ·   orçamento de $($eff.budget_mib) MiB"}
        }else{'Recursos efetivos ainda sem confirmação do motor.'}
        if($summary.janelas){
            "Medianas   $($summary.medianaFPS) FPS base   ·   P99 $($summary.medianaP99ms) ms   ·   $($summary.janelas) amostras"
            "P50 $($summary.medianaP50ms) ms   ·   P95 $($summary.medianaP95ms) ms   ·   Pausas > 50 / 100 ms por min   $($summary.pausas50PorMinuto) / $($summary.pausas100PorMinuto)"
        }else{'Aguardando amostras válidas de jogo.'}
        if($summary.lotesIncompletos){"Lotes CSV incompletos excluídos   $($summary.lotesIncompletos)"}
    )
    return ($rows -join [Environment]::NewLine).Replace('unknown','sem confirmação')
}
function Export-SessionSummary($summary,[string]$path) {
    if(!$summary){throw 'Jogue uma partida antes de exportar.'}
    $txt=$summary | ConvertTo-Json -Depth 6
    [IO.File]::WriteAllText($path,$txt,[Text.UTF8Encoding]::new($false))
}
