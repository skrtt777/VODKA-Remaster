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
# A mesma lista de campos vale para a implementação .NET e para a alternativa
# em PowerShell. Campos desconhecidos nunca são exportados.
$script:gpuFields=@(
    '(?<key>scale|fg|reflex|scale_req|fg_req|reflex_req|antilag|antilag_req|fallback)=(?<v>dlss|off|fsr|xess|mixed|on|auto|boost|yes|no|unknown)'
    '(?<key>reason|reflex_reason|antilag_reason)=(?<v>none|scale_unavailable|native_limit|fg_unavailable|fg_stopped|driver_cap|fg_capped|pending|xell|reflex_unavailable|dlss_requires_reflex|unsupported|not_amd|conflict|driver_error|stopped)'
    '(?<key>focus)=(?<v>active|background|mixed|unknown)'
    '(?<key>gameplay)=(?<v>playing|inactive|mixed|unknown)'
    '(?<key>render|output)=(?<v>[0-9]{2,5}x[0-9]{2,5})'
    '(?<key>scale_ver|fg_ver)=(?<v>[0-9]{1,4}(\.[0-9]{1,4}){1,3})'
    '(?<key>base_fps|present_fps|generated|vram_mib|budget_mib|nr_frames|frames|intervals|p50_ms|p95_ms|p99_ms|window_ms|batch|draws|min_draws|dropped|making|over50|over100|fg_extra_req)=(?<n>[0-9]{1,9}(\.[0-9]{1,6})?)'
)
$script:gpuPattern=[regex]('(?:^| )(?:'+($script:gpuFields -join '|')+')(?= |$)')
function ConvertFrom-GpuLine([string]$fields){
    $gpu=@{}
    foreach($match in $script:gpuPattern.Matches($fields)){
        $part=$match.Groups
        $gpu[$part['key'].Value]=if($part['n'].Success){[double]$part['n'].Value}else{$part['v'].Value}
    }
    return $gpu
}
# Um teste a 60 FPS pode gerar mais de 430 mil linhas. Conte por lote sem
# criar objetos de pipeline para cada quadro. A ausência do compilador mantém
# o leitor simples disponível.
function Initialize-TraceReader {
    if('DimasVodka.SessionReaderV2' -as [type]){return $true}
    if($script:traceUnavailable){return $false}
    try{
        Add-Type -ErrorAction Stop -TypeDefinition @"
using System;
using System.IO;
using System.Collections;
using System.Globalization;
using System.Text.RegularExpressions;
namespace DimasVodka {
    public static class SessionReaderV2 {
        public static Hashtable Parse(string fields, Regex pattern) {
            var result = new Hashtable(StringComparer.OrdinalIgnoreCase);
            foreach (Match field in pattern.Matches(fields)) {
                Group n = field.Groups["n"];
                result[field.Groups["key"].Value] = n.Success
                    ? (object)double.Parse(n.Value, NumberStyles.AllowDecimalPoint, CultureInfo.InvariantCulture)
                    : field.Groups["v"].Value;
            }
            return result;
        }
        public static Hashtable Read(string path) {
            var counts = new Hashtable();
            using(var input = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete))
            using(var r = new StreamReader(input)) {
                if(r.ReadLine() != "batch,interval_us") return null;
                int prev = 0, count = 0;
                string s;
                while((s=r.ReadLine()) != null) {
                    int comma=s.IndexOf(','), b;
                    uint value;
                    if(comma <= 0 || comma > 9 ||
                        !Int32.TryParse(s.Substring(0,comma), NumberStyles.None, CultureInfo.InvariantCulture, out b) ||
                        !UInt32.TryParse(s.Substring(comma+1), NumberStyles.None, CultureInfo.InvariantCulture, out value) ||
                        b < 1 || b < prev) return null;
                    if(b != prev) {
                        if(prev > 0) counts[prev]=count;
                        prev=b;
                        count=0;
                    }
                    count++;
                }
                if(prev > 0) counts[prev]=count;
            }
            return counts;
        }
    }
}
"@
        return $true
    }catch{$script:traceUnavailable=$true;return $false}
}
function Read-TraceIndex([string]$path){
    if((Get-Item -LiteralPath $path).Length -gt 32KB -and (Initialize-TraceReader)){
        try{return [DimasVodka.SessionReaderV2]::Read($path)}catch{}
    }
    $counts=@{}
    $first=$true
    $prev=0
    $stream=[IO.File]::Open($path,'Open','Read',([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete))
    try{
        $reader=[IO.StreamReader]::new($stream)
        try{
            while($null -ne ($s=$reader.ReadLine())){
                if($first){$first=$false;if($s -cne 'batch,interval_us'){return};continue}
                if($s -cnotmatch '^([0-9]{1,9}),([0-9]+)$'){return}
                $b=[int]$Matches[1]
                $v=[uint32]0
                if(![uint32]::TryParse($Matches[2],[ref]$v) -or $b -lt 1 -or $b -lt $prev){return}
                $prev=$b
                $counts[$b]++
            }
        }finally{$reader.Dispose()}
    }finally{$stream.Dispose()}
    if(!$first){return $counts}
}
# Com os contadores agregados do motor é possível separar gravações da
# campanha de ajustes de perfil, sem copiar endereços, nomes ou identificadores.
function Read-SaveActivity([string]$line) {
    if($line -cnotmatch '(?:^|\s)DIMAS_SAVE_V1 commits=(\d{1,9}) archive_commits=(\d{1,9}) archive_reads=(\d{1,9}) failures=(\d{1,9})\s*$'){return}
    if([int]$Matches[2] -gt [int]$Matches[1]){return}
    return [pscustomobject][ordered]@{
        gravacoes=[int]$Matches[1]
        gravacoesDaCampanha=[int]$Matches[2]
        leiturasDaCampanha=[int]$Matches[3]
        falhas=[int]$Matches[4]
    }
}
function Update-SessionEnd([hashtable]$state,[string]$line){
    if($line.Contains('game save: accepted update queue drained')){$state.drained=$true}
    if($line.Contains('DIMAS_SAVE_V1 ')){
        $result=Read-SaveActivity $line
        if($result){
            $state.saves=$result
            if($result.falhas -gt 0){$state.exit='gravacao'}
        }
    }
    $result=Get-SessionEnd $line
    if($result -eq 'gravacao' -or ($result -ne 'pendente' -and $state.exit -notin 'gravacao','erro')){$state.exit=$result}
}
function Read-SessionWindows([string]$path,[string]$csv='',[bool]$recorded=$false,[hashtable]$state=@{}) {
    if(![IO.File]::Exists($path)){return}
    $counts=@{}
    $bad=$false
    $hasTrace=$csv -and [IO.File]::Exists($csv)
    if($hasTrace){
        try{$counts=Read-TraceIndex $csv;$bad=$null -eq $counts}catch{$bad=$true}
    }
    $fast=(Get-Item -LiteralPath $path).Length -gt 32KB -and (Initialize-TraceReader)
    $state.exit='pendente'
    $state.drained=$false
    $state.saves=$null
    $marker='DIMAS_GPU_V1 '
    $seen=@{}
    $stream=[IO.File]::Open($path,'Open','Read',([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete))
    try{
        $reader=[IO.StreamReader]::new($stream)
        try{
            while($null -ne ($line=$reader.ReadLine())){
                $at=$line.IndexOf($marker,[StringComparison]::Ordinal)
                if($at -lt 0){
                    if($line -match 'title: ending|game save:|DIMAS_SAVE_V1 |panicked|DXGI_ERROR_DEVICE|fatal error'){
                        Update-SessionEnd $state $line
                    }
                    continue
                }
                $fields=$line.Substring($at+$marker.Length)
                if($fast){$g=[DimasVodka.SessionReaderV2]::Parse($fields,$script:gpuPattern)}
                else{$g=ConvertFrom-GpuLine $fields}
                $batch=[int]$g.batch
                $trace=(!$recorded -and !$hasTrace) -or (!$bad -and $hasTrace -and $counts[$batch] -eq $g.intervals)
                # Algumas telas desenham o cenário 3D completo atrás do menu.
                # O sinal da campanha vale para o lote inteiro. Versões antigas
                # sem esse campo ainda podem ser lidas pelo critério anterior.
                $playing=$g.gameplay -ceq 'playing' -or (!$state.requireScene -and !$fields.Contains('gameplay='))
                $ok=$playing -and $trace -and $batch -gt 1 -and !$seen[$batch] -and $g.min_draws -ge 3000 -and $g.dropped -eq 0 -and $g.making -eq 0 -and $g.window_ms -ge 4000 -and $g.window_ms -le 6500 -and $g.frames -ge 2 -and $g.intervals -eq $g.frames -and $g.base_fps -gt 0 -and $null -ne $g.p50_ms -and $g.p95_ms -ge $g.p50_ms -and $g.p99_ms -ge $g.p95_ms -and $null -ne $g.over100 -and $g.over50 -ge $g.over100 -and $g.over50 -le $g.intervals
                $seen[$batch]=$true
                [pscustomobject]@{Valid=$ok;TraceOK=$trace;FPS=$g.base_fps;Presented=$g.present_fps;P50=$g.p50_ms;P95=$g.p95_ms;P99=$g.p99_ms;Draw=$g.draws;Seconds=($g.window_ms/1000);GPU=$g;Over50=$g.over50;Over100=$g.over100}
            }
        }finally{$reader.Dispose()}
    }finally{$stream.Dispose()}
}
function Get-Median($numbers) {
    $sorted=@($numbers | Where-Object {$null -ne $_} | Sort-Object)
    if(!$sorted.Count){return}
    $i=[int][math]::Floor($sorted.Count/2)
    return [math]::Round((([double]$sorted[$i]+[double]$sorted[$sorted.Count-1-$i])/2),2)
}
function Get-OutputSize([string]$header){
    # The emulated console reports a display mode independently of the DXGI swap chain.
    $sizes=[regex]::Matches($header,'swap chain: presenting to a window width=(\d{2,5}) height=(\d{2,5})\b')
    if(!$sizes.Count){return}
    $row=$sizes[$sizes.Count-1]
    return "$($row.Groups[1].Value)x$($row.Groups[2].Value)"
}
function Get-SessionEnd([string]$tail) {
    # A suspension request is not sufficient. The engine emits ending only at teardown.
    if($tail -match 'game save: (shutdown grace expired|console close timed out|operation failed)'){return 'gravacao'}
    if($tail -match 'panicked|DXGI_ERROR_DEVICE|fatal error'){return 'erro'}
    if($tail -match 'title: ending \(did not finish suspending in time\)'){return 'prazo'}
    if($tail -match 'title: ending \('){return 'concluida'}
    return 'pendente'
}
# Versões antigas não gravavam o código de saída. A partir do acompanhamento
# v1, um pedido de saída sem confirmação final nunca comprova estabilidade.
function Confirm-SessionExit([string]$file,$meta,[hashtable]$state){
    if(!$meta -or $meta.tracking -notin 1,2){return}
    $code=$null
    try{
        $end=[IO.FileInfo]::new("$file.exit")
        if($end.Exists -and $end.Length -le 11 -and !($end.Attributes -band [IO.FileAttributes]::ReparsePoint)){
            $text=[IO.File]::ReadAllText($end.FullName)
            if($text -cmatch '\A(?:0|-?[1-9][0-9]{0,9})\z'){$code=[int]$text}
        }
    }catch{}
    $state.code=$code
    if($state.exit -in 'gravacao','erro'){return}
    if($null -ne $code -and $code -ne 0){$state.exit='erro';return}
    if($null -eq $code -or !$state.saves -or !$state.drained){$state.exit='pendente'}
}
function Get-SessionSummary([string]$base,[string]$id,[object[]]$windows,[hashtable]$state=@{}) {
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
    $header=Get-Content -LiteralPath $log -Encoding UTF8 -TotalCount 800
    $resol=Get-OutputSize ($header -join "`n")
    foreach($line in $header){
        if($line -match 'selected hardware adapter name=((?:NVIDIA|AMD|Intel)[a-zA-Z0-9 .()_-]{1,82}) luid='){$gpu=$Matches[1]}
        if($line -match 'driver_umd=(\d+(?:\.\d+){1,4})\s'){$driver=$Matches[1]}
    }
    $state.requireScene=$meta.tracking -eq 2
    if(!$PSBoundParameters.ContainsKey("windows")){$windows=@(Read-SessionWindows $log "$file.csv" ([bool]$meta.record) $state)}
    $measured=@($windows | Where-Object Valid)
    $active=@($measured | Where-Object {$_.GPU.focus -eq 'active'})
    $background=@($measured | Where-Object {$_.GPU.focus -eq 'background'}).Count
    $transition=@($measured | Where-Object {$_.GPU.focus -in 'mixed','unknown'}).Count
    # Give precedence to foreground measurements. When all were in the background
    # keep the observed numbers visible but never feed them to the prediction.
    if($active.Count){$valid=$active}else{$valid=$measured}
    $confirmed=@($valid | Where-Object {$_.GPU.generated -gt 0 -and $_.Presented -gt 0 -and $_.GPU.fg -in 'fsr','dlss','xess'})
    $latest=$null
    if($windows.Count){$latest=$windows[-1].GPU}
    if(!$resol){$resol=if($latest.output){$latest.output}else{'—'}}
    $duration=($valid | Measure-Object Seconds -Sum).Sum
    $badTraces=@($windows|Where-Object {!$_.TraceOK}).Count
    $console=if([IO.File]::Exists("$file.console")){[IO.File]::ReadAllText("$file.console").Trim()}
    if(!$state.exit){$state.exit=Get-SessionEnd ((Get-Content -LiteralPath $log -Encoding UTF8 -Tail 100) -join ' ')}
    Confirm-SessionExit $file $meta $state
    $exit=$state.exit
    $report=[ordered]@{
        codigoDeSaida=$state.code
        encerramentoConfirmado=($exit -in 'concluida','prazo')
        encerramento=$exit
        filaDeSavesConcluida=if($state.drained){$true}elseif($exit -eq 'gravacao'){$false}else{$null}
        atividadeDeSaves=$state.saves
        foraDaCampanha=@($windows | Where-Object {$_.GPU.gameplay -in 'inactive','mixed'}).Count
        cenaIndefinida=@($windows | Where-Object {$_.GPU.gameplay -eq 'unknown' -or ($state.requireScene -and !$_.GPU.gameplay)}).Count
        primeiroPlano=$active.Count
        segundoPlano=$background
        focoIndefinido=$transition
        janelasComGeracao=$confirmed.Count
        quadrosGeradosConfirmados=[long](($confirmed | ForEach-Object {$_.GPU.generated} | Measure-Object -Sum).Sum)
        schema=1
        versao=if($meta.version -cmatch '^\d+\.\d+\.\d+$'){$meta.version}else{'—'}
        resolucaoSolicitada=if($meta.resolution -cmatch '^\d{2,5}x\d{2,5}$'){$meta.resolution}else{$null}
        gpu=$gpu;driver=$driver;resolucao=$resol;console=if($console -cin 'series-s','series-x'){$console}else{'—'}
        modo=[int]$id.Substring($id.Length-1)
        cenario=if($meta.scenario -cin 'base','quality','fg','safe','custom','recommended','city','night','road'){$meta.scenario}else{'—'}
        mods=$(if($meta.mods -is [bool]){$meta.mods}else{$null})
        carregamento=$(if($meta.pipelineMode -eq 1){'sob demanda'}elseif($meta.pipelineMode -eq 2){'sob demanda com histórico'}else{'padrão'})
        limiteVramMiB=if($meta.cardMiB -is [int] -and $meta.cardMiB -in 0,6144,7168,8192,10240,12288,16384,20480){$meta.cardMiB}else{$null}
        metaCarregamentoMiB=if($meta.streamMiB -is [int] -and $meta.streamMiB -in 0,2048,3072,4096,5120,6144){$meta.streamMiB}else{$null}
        solicitado=$request
        ultimaJanela=$latest
        ultimaEmJogo=$(if($valid.Count){$valid[-1].GPU}else{$null})
        janelas=$valid.Count
        excluidas=($windows.Count-$valid.Count)
        lotesIncompletos=$badTraces
        duracaoSegundos=[math]::Round([double]$duration,2)
        pausas50PorMinuto=$(if($duration){[math]::Round(60*($valid|Measure-Object Over50 -Sum).Sum/$duration,2)}else{$null})
        pausas100PorMinuto=$(if($duration){[math]::Round(60*($valid|Measure-Object Over100 -Sum).Sum/$duration,2)}else{$null})
        medianaFPS=Get-Median $valid.FPS
        medianaApresentados=Get-Median @($valid.Presented|Where-Object {$_ -gt 0})
        medianaP50ms=Get-Median $valid.P50
        medianaP95ms=Get-Median $valid.P95
        medianaP99ms=Get-Median $valid.P99
        criterio='Sem o primeiro lote. O motor atual exige campanha ativa durante todas as leituras da janela. Janelas de 4 a 6,5 s com pelo menos 3.000 desenhos por quadro e sem descartes ou compilação de pipelines. Se houver medições em primeiro plano, a mediana usa só essas janelas. A última janela pode incluir menus.'
    }
    return [pscustomobject]$report
}
function Format-GraphicsState([string]$value){
    switch($value){
        'on' {'ligado'}
        'off' {'desligado'}
        'default' {'padrão'}
        'boost' {'Boost'}
        'auto' {'automático'}
        'dlss' {'DLSS'}
        'fsr' {'FSR'}
        'xess' {'XeSS'}
        'mixed' {'misto'}
        'native' {'Nativo'}
        'quality' {'Qualidade'}
        'balanced' {'Equilibrado'}
        'performance' {'Desempenho'}
        'ultra performance' {'Ultra desempenho'}
        'ultra quality' {'Ultra qualidade'}
        default {'sem confirmação'}
    }
}
function Format-SessionSummary($summary) {
    if(!$summary){return 'Nenhuma sessão completa encontrada. Jogue uma partida para registrar as medições.'}
    $eff=$summary.ultimaEmJogo
    $played=[bool]$eff
    if(!$played){$eff=$summary.ultimaJanela}
    $req=$summary.solicitado
    $console=switch($summary.console){'series-s'{'Series S'}'series-x'{'Series X'}default{'—'}}
    $image=if($req.upscaler -eq 'off'){'Padrão do jogo'}elseif($req.upscaler -and $req.upscaler_mode){"$(Format-GraphicsState $req.upscaler) $(Format-GraphicsState $req.upscaler_mode)"}else{Format-GraphicsState $req.upscaler}
    $fg=if($req.frame_generation -in '2x','3x','4x'){"$(Format-GraphicsState $req.frame_generator) $($req.frame_generation.Replace('x','×'))"}else{Format-GraphicsState $req.frame_generation}
    $rows=@(
        "$($summary.gpu)   ·   $($summary.resolucao)   ·   $console"
        if($summary.resolucaoSolicitada -and $summary.resolucaoSolicitada -ne $summary.resolucao){"Saída solicitada   $($summary.resolucaoSolicitada)   ·   saída confirmada   $($summary.resolucao)"}
        "Pedido   $image   ·   FG $fg   ·   Reflex $(Format-GraphicsState $req.reflex)"
        if($eff){
            if($played){
                $scale=if($eff.scale_req -eq 'off' -and $eff.scale -in 'unknown','off'){'sem ampliador externo'}else{Format-GraphicsState $eff.scale}
                $generator=Format-GraphicsState $eff.fg
                if($eff.scale_ver){$scale+=" $($eff.scale_ver)"}
                if($eff.fg_ver){$generator+=" $($eff.fg_ver)"}
                "Em jogo   $scale   ·   FG $generator   ·   Reflex $(Format-GraphicsState $eff.reflex)"
                if($eff.present_fps -gt 0){"Motor   $($eff.base_fps) FPS de base   ·   $($eff.present_fps) apresentados pelo motor"}
                elseif($eff.base_fps){"Motor   $($eff.base_fps) FPS de base   ·   saída sem confirmação"}
            }elseif($eff.making -gt 0){"Preparação em andamento na última leitura. Faltavam $([int]$eff.making) etapas."}
            if($eff.fallback -eq 'yes'){
                switch($eff.reason){
                    'native_limit' {'Qualidade ajustada por limite do perfil de console.'}
                    'fg_unavailable' {'Geração indisponível neste dispositivo.'}
                    'driver_cap' {'O driver limitou o multiplicador de geração.'}
                    'fg_capped' {'O motor reduziu o número de quadros gerados.'}
                    'fg_stopped' {'A geração de quadros parou nesta janela.'}
                    'scale_unavailable' {'Ampliador indisponível. O motor usou outra opção.'}
                    default {'O motor usou uma alternativa ao recurso solicitado.'}
                }
            }
            if($eff.reflex_reason -eq 'dlss_requires_reflex'){'O DLSS FG ativou o Reflex automaticamente.'}
            if($eff.reflex_reason -eq 'reflex_unavailable'){'Reflex indisponível nesta sessão.'}
            if($eff.antilag_req -eq 'on'){
                $reason=switch($eff.antilag_reason){
                    'none'{''}
                    'not_amd'{' · requer Radeon'}
                    'driver_error'{' · o driver recusou a ativação'}
                    'conflict'{' · incompatível com outro recurso selecionado'}
                    'pending'{' · aguardando o motor'}
                    'unsupported'{' · indisponível nesta configuração'}
                    'stopped'{' · interrompido'}
                    default{''}
                }
                "Anti-Lag 2   $(Format-GraphicsState $eff.antilag)$reason"
            }
            if($eff.nr_frames){"Renderização neural   $($eff.nr_frames) quadros processados"}
            if($eff.render -and $eff.output){"Imagem   $($eff.render) → $($eff.output)"}
            if($eff.vram_mib){"Vídeo   $($eff.vram_mib) MiB usados   ·   orçamento de $($eff.budget_mib) MiB"}
        }else{'Recursos efetivos ainda sem confirmação do motor.'}
        if($summary.primeiroPlano -gt 0 -and ($summary.segundoPlano -or $summary.focoIndefinido)){
            "Foco   $($summary.primeiroPlano) em primeiro plano   ·   $($summary.segundoPlano+$summary.focoIndefinido) fora do cálculo"
        }elseif(!$summary.primeiroPlano -and ($summary.segundoPlano -or $summary.focoIndefinido)){
            if($summary.segundoPlano){'Medição em segundo plano. Para comparar, clique na janela do jogo e mantenha a partida em primeiro plano.'}
            else{'Foco instável ou desconhecido. Para comparar, mantenha o jogo em primeiro plano.'}
        }
        if($played -and $req.frame_generation -in '2x','3x','4x'){
            if($summary.janelasComGeracao){"Geração confirmada   $($summary.quadrosGeradosConfirmados) quadros extras em $($summary.janelasComGeracao) de $($summary.janelas) amostras"}
            elseif(!$summary.segundoPlano -or $summary.primeiroPlano){'Geração sem confirmação. Verifique se o jogo está em primeiro plano e se a placa e o driver são compatíveis.'}
            else{'A geração pode ser pausada quando o jogo fica em segundo plano.'}
        }
        if($summary.foraDaCampanha){"Fora da campanha ou em transição   ·   $($summary.foraDaCampanha) amostras excluídas"}
        if($summary.cenaIndefinida){"Estado da campanha indisponível   ·   $($summary.cenaIndefinida) amostras excluídas"}
        if($summary.carregamento -ne 'padrão'){"Carregamento experimental   ·   $($summary.carregamento)"}
        if($summary.limiteVramMiB -or $summary.metaCarregamentoMiB){
            $vram=if($summary.limiteVramMiB){"$($summary.limiteVramMiB) MiB"}else{'auto'}
            $stream=if($summary.metaCarregamentoMiB){"$($summary.metaCarregamentoMiB) MiB"}else{'auto'}
            "Limites solicitados   VRAM $vram   ·   texturas e geometria $stream"
        }
        if($summary.janelas){
            $out=if($summary.medianaApresentados){"   /   $($summary.medianaApresentados) de saída"}else{''}
            "Medianas   $($summary.medianaFPS) FPS base$out   ·   P99 $($summary.medianaP99ms) ms"
            "Tempo aceito   $($summary.duracaoSegundos) s   ·   Amostras aceitas   $($summary.janelas)   ·   Excluídas   $($summary.excluidas)"
            "P50 $($summary.medianaP50ms) ms   ·   P95 $($summary.medianaP95ms) ms   ·   Pausas > 50 / 100 ms por min   $($summary.pausas50PorMinuto) / $($summary.pausas100PorMinuto)"
        }else{'Aguardando amostras válidas de jogo.'}
        if($null -ne $summary.codigoDeSaida -and $summary.codigoDeSaida -ne 0){"O processo terminou com código $($summary.codigoDeSaida)."}
        if($summary.atividadeDeSaves){
            $save=$summary.atividadeDeSaves
            "Campanha   ·   Leituras de dados $($save.leiturasDaCampanha)   ·   Gravações concluídas $($save.gravacoesDaCampanha)"
            if($save.falhas){"O motor registrou $($save.falhas) falha(s) de escrita. Confira o último save antes de continuar."}
            elseif(!$save.gravacoesDaCampanha){'Nenhuma gravação de campanha confirmada nesta partida. Confira a data do último save no início do painel.'}
        }
        if($summary.encerramento -eq 'gravacao'){'O motor registrou um problema com os saves. Antes de jogar de novo, preserve uma cópia em Perfis e confira a data do progresso.'}
        elseif($summary.encerramento -eq 'prazo' -and $summary.filaDeSavesConcluida){'O jogo atingiu o limite de suspensão. A fila de gravações recebidas foi concluída.'}
        elseif($summary.encerramento -eq 'prazo'){'O jogo foi encerrado no limite de tempo de suspensão.'}
        elseif($summary.encerramento -eq 'concluida' -and $summary.filaDeSavesConcluida){'O jogo encerrou e concluiu a fila de gravações recebidas.'}
        elseif($summary.encerramento -eq 'erro'){'O motor registrou uma falha. Revise o perfil antes de jogar novamente.'}
        elseif(!$summary.encerramentoConfirmado){'Saída normal ainda sem confirmação.'}
        if($summary.lotesIncompletos){"Lotes CSV incompletos excluídos   $($summary.lotesIncompletos)"}
    )
    return ($rows -join [Environment]::NewLine).Replace('unknown','sem confirmação')
}
function Get-SharedSpecs($pc){
    # Allow a few hardware characteristics. Never export the full WMI records or the Details table.
    $out=[ordered]@{}
    $cpu=([string]$pc.CPU).Trim()
    if($cpu -cmatch '^(?:Intel|AMD|Qualcomm)[a-zA-Z0-9 ®™().@_+-]{2,100}$'){$out.processador=$cpu}
    foreach($field in @(@('Cores','nucleos',512),@('Threads','threads',1024),@('RAM','ramGiB',8192),@('VRAM','vramGiB',1024),@('Build','buildWindows',999999),@('Hz','monitorHz',2000))){
        $v=$pc.($field[0])
        if($v -isnot [ValueType] -or $v -is [bool]){continue}
        if($v -is [double] -or $v -is [int] -or $v -is [uint32] -or $v -is [long]){
            if($v -gt 0 -and $v -le $field[2]){$out[$field[1]]=[Math]::Round([double]$v,1)}
        }
    }
    return $out
}
function Export-SessionSummary($summary,[string]$path,$Machine=$null) {
    if(!$summary){throw 'Jogue uma partida antes de exportar.'}
    $export=$summary
    if($Machine -and $summary.gpu -eq $Machine.GPU -and $summary.driver -eq $Machine.Driver){
        $export=$summary.PSObject.Copy()
        $export | Add-Member -NotePropertyName pcAtual -NotePropertyValue (Get-SharedSpecs $Machine)
    }
    $txt=$export | ConvertTo-Json -Depth 6
    [IO.File]::WriteAllText($path,$txt,[Text.UTF8Encoding]::new($false))
}

# Uma troca de GPU/driver, mod ou configuração invalida a comparação.
function Test-SampleMatch($sample,$cfg){
    $g=$sample.GPU
    if(!$sample.Valid -or $g.fallback -ne 'no' -or ($g.focus -and $g.focus -ne 'active')){return $false}
    if($cfg.upscaler -eq 'off'){
        if($g.scale_req -ne 'off' -or $g.scale -notin 'off','unknown'){return $false}
    }elseif($cfg.upscaler -in 'fsr','dlss','xess' -and $g.scale -ne $cfg.upscaler){return $false}
    if($cfg.frame_generation -eq 'off'){
        if($g.fg_req -ne 'off' -or $g.fg -ne 'off'){return $false}
    }elseif($cfg.frame_generation -in '2x','3x','4x'){
        if($g.fg -ne $cfg.frame_generator -or $g.fg_extra_req -ne ([int]($cfg.frame_generation.Substring(0,1))-1)){return $false}
    }
    if($cfg.antilag -and $g.antilag -ne 'on'){return $false}
    if($g.output -and $cfg.resolution -and $g.output -ne $cfg.resolution){return $false}
    return $true
}
function Get-TestResult($meta,$cfg,$rows,[bool]$complete,[hashtable]$defaults) {
    if($meta.scenario -cnotin 'base','quality','fg' -or $meta.mods -or !$meta.record -or !$complete){return}
    if($cfg.console -ne 'series-s' -or $cfg.resolution -ne '1920x1080' -or $cfg.engine -ne '1' -or $cfg.antilag -or $cfg.pipelineMode -or $cfg.cardMiB -or $cfg.streamMiB -or $cfg.frame_rate -ne 'default'){return}
    if($meta.scenario -eq 'base'){
        if($cfg.upscaler -ne 'off'){return}
    }elseif($cfg.upscaler -notin 'dlss','fsr' -or $cfg.upscaler_mode -ne 'quality'){return}
    if($meta.scenario -eq 'fg'){
        if($cfg.frame_generation -ne '2x' -or $cfg.frame_generator -notin 'dlss','fsr'){return}
    }elseif($cfg.frame_generation -ne 'off'){return}
    foreach($k in $defaults.Keys){
        if($k -in 'upscaler','upscaler_mode','frame_rate','frame_generator','frame_generation'){continue}
        $want=if($k -in 'frame_warp','reflex','neural_rendering','ray_reconstruction','hdr'){'off'}else{$defaults[$k]}
        if($cfg[$k] -cne $want){return}
    }
    $use=@($rows | Where-Object { $_.Presented -gt 0 -and ($meta.scenario -ne 'fg' -or $_.GPU.generated -gt 0) -and (Test-SampleMatch $_ $cfg)})
    if($use.Count -lt 6){return}
    $seconds=($use|Measure-Object Seconds -Sum).Sum
    [pscustomobject][ordered]@{
        teste=$meta.scenario
        imagem=$cfg.upscaler
        geracao=if($meta.scenario -eq 'fg'){$cfg.frame_generator}else{'off'}
        janelas=$use.Count
        segundos=[math]::Round($seconds,2)
        fpsBase=Get-Median $use.FPS
        fpsSaidaMotor=Get-Median $use.Presented
        p50ms=Get-Median $use.P50
        p95ms=Get-Median $use.P95
        p99ms=Get-Median $use.P99
        pausas50PorMinuto=[math]::Round(60*($use|Measure-Object Over50 -Sum).Sum/$seconds,2)
        pausas100PorMinuto=[math]::Round(60*($use|Measure-Object Over100 -Sum).Sum/$seconds,2)
    }
}
function Format-TestResults($tests){
    $items=[ordered]@{base='01   Comum';quality='02   Qualidade';fg='03   Geração 2×'}
    $lines=foreach($k in $items.Keys){
        $v=$tests[$k]
        if($v){
            $provider=if($k -ne 'base'){' '+(Format-GraphicsState $v.imagem)}else{''}
            if($k -eq 'fg' -and $v.geracao -ne $v.imagem){$provider+=' + '+(Format-GraphicsState $v.geracao)}
            "$($items[$k])$provider   ·   $($v.fpsBase) base   /   $($v.fpsSaidaMotor) saída   ·   P99 $($v.p99ms) ms"
        }
        else{"$($items[$k])   ·   Pendente"}
    }
    return ($lines -join [Environment]::NewLine)
}

function Get-RecentSessions([string]$homeDir,$gpu){
    $history=@()
    $lastLog=Join-Path $homeDir 'jogo.log'
    $summary=$null
    $tests=[ordered]@{}
    $defaults=Read-IniMap "$homeDir\Padrao\settings.ini"
    $version=[IO.File]::ReadAllText("$homeDir\versao.txt").Trim()
    $folder=Join-Path $homeDir 'resultados'
    $logs=@(Get-ChildItem $folder -Filter '*-modo?.log' | Sort-Object LastWriteTime -Descending | Select-Object -First 10)
    if(Test-Path $lastLog){$logs=@((Get-Item $lastLog))+$logs}
    foreach($f in $logs){
        if(!$gpu.Name -or $f.Length -gt 128MB){continue}
        $id=if($f.Name -eq 'jogo.log'){Get-SessionId $homeDir}else{$f.BaseName}
        if($id -notmatch '^\d{8}-\d{6}-\d{3}-modo[0-3]$'){continue}
        if(![IO.File]::Exists("$folder\$id.ini") -or ![IO.File]::Exists("$folder\$id.json")){continue}
        try{$meta=[IO.File]::ReadAllText("$folder\$id.json")|ConvertFrom-Json -ErrorAction Stop}catch{continue}
        if($meta.version -ne $version -or $meta.driver -ne $gpu.Driver -or $meta.mods -or $meta.gpu -ne $gpu.Name){continue}
        $header=[string]::Join("`n",([string[]](Get-Content -LiteralPath $f.FullName -Encoding UTF8 -TotalCount 800)))
        if(!$header.Contains("selected hardware adapter name=$($gpu.Name) luid=")){continue}
        $outputSize=Get-OutputSize $header
        if(!$outputSize -or ($meta.resolution -and $meta.resolution -ne $outputSize)){continue}
        $cfg=Read-IniMap "$folder\$id.ini"
        $cfg.resolution=$outputSize
        $cfg.console=if(Test-Path "$folder\$id.console"){[IO.File]::ReadAllText("$folder\$id.console")}else{'series-s'}
        $cfg.engine=$id.Substring($id.Length-1)
        $cfg.antilag=[bool]$meta.antilag
        $cfg.pipelineMode=[int]$meta.pipelineMode
        $cfg.cardMiB=[int]$meta.cardMiB
        $cfg.streamMiB=[int]$meta.streamMiB
        $state=@{requireScene=$meta.tracking -eq 2}
        $rows=@(Read-SessionWindows $f.FullName "$folder\$id.csv" ([bool]$meta.record) $state)
        Confirm-SessionExit "$folder\$id" $meta $state
        if($f.Name -eq 'jogo.log'){$summary=Get-SessionSummary $homeDir $id -windows $rows -state $state}
        $complete=$state.exit -in 'concluida','prazo'
        if(!$complete){continue}
        if($meta.scenario -cin 'base','quality','fg' -and !$tests.Contains($meta.scenario)){
            $result=Get-TestResult $meta $cfg $rows $complete $defaults
            if($result){$tests[$meta.scenario]=$result}
        }
        $samples=@($rows | Where-Object {Test-SampleMatch $_ $cfg})
        $fps=@($samples|ForEach-Object FPS)
        if($fps.Count -lt 6){continue}
        $presented=@($samples|Where-Object {$_.Presented -gt 0 -and ($cfg.frame_generation -notin '2x','3x','4x' -or $_.GPU.generated -gt 0)}|ForEach-Object Presented)
        $history+=@{config=$cfg;fps=$fps;scenario=$meta.scenario;presented=$presented}
    }
    if(!$summary){$summary=Get-SessionSummary $homeDir}
    if($summary -and $summary.gpu -eq $gpu.Name -and $summary.versao -eq $version -and ($summary.driver -eq $gpu.Driver -or $summary.driver -eq '—')){
        $summary | Add-Member -NotePropertyName testes -NotePropertyValue @($tests.Values)
    }
    [pscustomobject]@{Summary=$summary;History=$history;Tests=$tests}
}
