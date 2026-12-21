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
function Read-SessionWindows([string]$path) {
    if(![IO.File]::Exists($path)){return}
    $window=$null
    $gpu=$null
    foreach($line in [IO.File]::ReadLines($path)){
        if($line -match 'DIMAS_GPU_V1 (.+)$'){
            $gpu=@{}
            foreach($pair in $Matches[1].Split(' ')){
                if($pair -cmatch '^([a-z_]+)=([a-z0-9.]+)$'){$gpu[$Matches[1]]=$Matches[2]}
            }
            continue
        }
        if($line -match 'times between presents over (\d+) frames: .*?median ([\d.]+), 95th percentile ([\d.]+), 99th ([\d.]+), longest ([\d.]+);.*total interval (\d+) us'){
            $window=$Matches
            continue
        }
        if($window -and $line -match 'host: ([\d.]+) fps, [\d.]+ ms/frame .*?, (\d+) draws/frame; dropped per frame: (\d+) without a host pipeline \((\d+) being made\)'){
            $ok=[int]$Matches[2] -ge 3000 -and [int]$Matches[3] -eq 0 -and [int]$Matches[4] -eq 0 -and [long]$window[6] -ge 4000000 -and [long]$window[6] -le 6500000
            [pscustomobject]@{Valid=$ok;FPS=[double]$Matches[1];P50=[double]$window[2];P95=[double]$window[3];P99=[double]$window[4];Peak=[double]$window[5];Draw=[int]$Matches[2];Seconds=([long]$window[6]/1000000);GPU=$gpu}
            $window=$null
            $gpu=$null
        }
    }
}
function Get-Median($numbers) {
    $sorted=@($numbers | Where-Object {$null -ne $_} | Sort-Object)
    if(!$sorted.Count){return}
    $i=[int][math]::Floor($sorted.Count/2)
    return [math]::Round((([double]$sorted[$i]+[double]$sorted[$sorted.Count-1-$i])/2),2)
}
function Get-LatestTelemetry([string]$path) {
    if(![IO.File]::Exists($path)){return}
    $fields=@{}
    foreach($line in [IO.File]::ReadLines($path)){
        if($line -notmatch 'DIMAS_GPU_V1 (.+)$'){continue}
        $fields=@{}
        foreach($pair in $Matches[1].Split(' ')){
            if($pair -cmatch '^(scale|fg|reflex|scale_req|fg_req|reflex_req|fallback)=(dlss|off|fsr|xess|mixed|on|auto|boost|yes|no|unknown)$'){$fields[$Matches[1]]=$Matches[2]}
            elseif($pair -cmatch '^(scale_ver|fg_ver)=(\d{1,4}(\.\d{1,4}){1,3})$'){$fields[$Matches[1]]=$Matches[2]}
            elseif($pair -cmatch '^(base_fps|present_fps|generated|vram_mib|budget_mib|nr_frames)=(\d{1,8}(\.\d+)?)$'){$fields[$Matches[1]]=[double]$Matches[2]}
        }
    }
    if($fields.Count){return $fields}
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
    $windows=@(Read-SessionWindows $log)
    $valid=@($windows | Where-Object Valid)
    $latest=Get-LatestTelemetry $log
    $console=if([IO.File]::Exists("$file.console")){[IO.File]::ReadAllText("$file.console").Trim()}
    $report=[ordered]@{
        schema=1
        versao=if($meta.version -cmatch '^\d+\.\d+\.\d+$'){$meta.version}else{'—'}
        gpu=$gpu;driver=$driver;resolucao=$resol;console=if($console -cin 'series-s','series-x'){$console}else{'—'}
        modo=[int]$id.Substring($id.Length-1)
        cenario=if($meta.scenario -cin 'base','quality','fg','safe','custom','recommended','city','night','road'){$meta.scenario}else{'—'}
        mods=$(if($meta.mods -is [bool]){$meta.mods})
        solicitado=$request
        ultimaJanela=$latest
        janelas=$valid.Count
        excluidas=($windows.Count-$valid.Count)
        medianaFPS=Get-Median $valid.FPS
        medianaP50ms=Get-Median $valid.P50
        medianaP95ms=Get-Median $valid.P95
        medianaP99ms=Get-Median $valid.P99
        criterio='Janelas de 4 a 6,5 s com pelo menos 3.000 desenhos por quadro e sem descartes ou compilação de pipelines. A última janela pode incluir menus.'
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
            if($eff.fallback -eq 'yes'){'O motor usou uma alternativa ao recurso solicitado.'}
            if($eff.vram_mib){"Vídeo   $($eff.vram_mib) MiB usados   ·   orçamento de $($eff.budget_mib) MiB"}
        }else{'Recursos efetivos ainda sem confirmação do motor.'}
        if($summary.janelas){
            "Medianas   $($summary.medianaFPS) FPS base   ·   P99 $($summary.medianaP99ms) ms   ·   $($summary.janelas) janelas"
        }else{'Aguardando amostras válidas de jogo.'}
    )
    return ($rows -join [Environment]::NewLine).Replace('unknown','sem confirmação')
}
function Export-SessionSummary($summary,[string]$path) {
    if(!$summary){throw 'Jogue uma partida antes de exportar.'}
    $txt=$summary | ConvertTo-Json -Depth 6
    [IO.File]::WriteAllText($path,$txt,[Text.UTF8Encoding]::new($false))
}
