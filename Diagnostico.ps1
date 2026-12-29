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
    '(?<key>nvfg)=(?<v>unused|ready|compat|driver|windows|scheduling|files|gpu|unavailable)'
    '(?<key>focus)=(?<v>active|background|mixed|unknown)'
    '(?<key>gameplay)=(?<v>playing|inactive|mixed|unknown)'
    '(?<key>size_source)=(?<v>geometry|dispatch|paired|unknown)'
    '(?<key>aa_req)=(?<v>on|off)'
    '(?<key>render|output)=(?<v>[0-9]{2,5}x[0-9]{2,5})'
    '(?<key>scale_ver|fg_ver)=(?<v>[0-9]{1,4}(\.[0-9]{1,4}){1,3})'
    '(?<key>base_fps|present_fps|generated|vram_mib|budget_mib|cpu_total|cpu_game|cpu_other|nr_frames|frames|intervals|p50_ms|p95_ms|p99_ms|window_ms|batch|draws|min_draws|dropped|indirect_drops|unfinished_pso|early_pso|making|over16|over50|over100|geo_frames|aa_frames|aa_periods|fg_extra_req)=(?<n>[0-9]{1,9}(\.[0-9]{1,6})?)'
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
    if('DimasVodka.SessionReaderV3' -as [type]){return $true}
    if($script:traceUnavailable){return $false}
    try{
        Add-Type -ErrorAction Stop -TypeDefinition @"
using System;
using System.IO;
using System.Collections;
using System.Globalization;
using System.Text.RegularExpressions;
namespace DimasVodka {
    public static class SessionReaderV3 {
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
        // Base frame intervals only. Validate every requested batch and
        // reject incomplete input before computing the slowest percentile.
        public static double[] Tails(string path, Hashtable selected) {
            int late30 = 0;
            long total = 0;
            foreach (object count in selected.Values) total += (int)count;
            if (total < 100 || total > 5000000) return null;
            var values = new uint[total];
            int i = 0, prev = 0, remaining = 0;
            bool include = false;
            using (var f = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete))
            using (var r = new StreamReader(f)) {
                if (r.ReadLine() != "batch,interval_us") return null;
                string line;
                while ((line = r.ReadLine()) != null) {
                    int comma = line.IndexOf(','), batch;
                    uint value;
                    if (comma <= 0 || comma > 9 ||
                        !Int32.TryParse(line.Substring(0, comma), NumberStyles.None, CultureInfo.InvariantCulture, out batch) ||
                        !UInt32.TryParse(line.Substring(comma + 1), NumberStyles.None, CultureInfo.InvariantCulture, out value) ||
                        batch < 1 || batch < prev) return null;
                    if (batch != prev) {
                        if (remaining != 0) return null;
                        include = selected.ContainsKey(batch);
                        remaining = include ? (int)selected[batch] : 0;
                        prev = batch;
                    }
                    if (include) {
                        if (remaining-- <= 0 || value == 0 || i >= total) return null;
                        values[i++] = value;
                        if(value>33333) late30++;
                    }
                }
            }
            if (i != total || remaining != 0) return null;
            Array.Sort(values);
            int slow = (i + 99) / 100;
            long sum = 0;
            for (int k = i - slow; k < i; k++) sum += values[k];
            return new[] { Math.Round(1000000.0 * slow / sum, 2), values[i - 1] / 1000.0, (double)late30 };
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
        try{return [DimasVodka.SessionReaderV3]::Read($path)}catch{}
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
# As mensagens podem estar traduzidas pelo Windows. Use também o código
# de término do DirectX. Não copie o texto do driver para o resumo.
$script:gpuFailurePattern='DXGI_ERROR_DEVICE|\bhost GPU failure:|\bdevice removed while checking relay fences\b|\bERROR\s+larp_gpu::host:\s+device removed:'
$script:engineFailurePattern="panicked|fatal error|$script:gpuFailurePattern"
$script:sessionEndPattern="title: ending|game save:|DIMAS_SAVE_V1 |$script:engineFailurePattern"
function Test-DeviceExit($code){
    # DXGI_ERROR_DEVICE_REMOVED, DEVICE_HUNG ou DEVICE_RESET em Int32.
    return $code -in -2005270523,-2005270522,-2005270521
}
function Get-DeviceExitNote {
    return 'Falha gráfica. O motor encerrou a partida. Salve seu trabalho e confira os alertas de vídeo do Windows. Se o erro se repetir, verifique o driver e a placa.'
}
function Update-SessionEnd([hashtable]$state,[string]$line){
    if($line -match $script:gpuFailurePattern){$state.gpuFailure=$true}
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
# Reuse the log pass. Keep the four milestones private and expose only counts
# and elapsed time from a complete, ordered startup, never wall clock values.
function Get-PipelineStartup([hashtable]$events){
    if($events.invalid -or !$events.start -or !$events.cache -or !$events.ready){return}
    $times=@{}
    foreach($key in 'start','plan','cache','ready'){
        if(!$events[$key]){continue}
        $line=$events[$key]
        if($line.Length -gt 2048 -or $line -cnotmatch '^(\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d\.\d{1,7}Z) '){return}
        [datetime]$t=[datetime]::MinValue
        if(![datetime]::TryParseExact($Matches[1],'yyyy-MM-ddTHH:mm:ss.FFFFFFFZ',[Globalization.CultureInfo]::InvariantCulture,[Globalization.DateTimeStyles]::RoundtripKind,[ref]$t)){return}
        $times[$key]=$t
    }
    $seconds=($times.ready-$times.start).TotalSeconds
    if($seconds -lt 0 -or $seconds -gt 14400 -or $times.cache -lt $times.start -or $times.cache -gt $times.ready){return}
    if($events.plan -and ($times.plan -lt $times.start -or $times.plan -gt $times.cache)){return}
    $counts=@{}
    foreach($e in @(
        @{line=$events.cache;keys=@('shader_hits','shader_misses','shader_store_failures','made_without','write_failed')}
        @{line=$events.ready;keys=@('made')}
    )){
        foreach($key in $e.keys){
            $hits=[regex]::Matches($e.line,"(?:^| )$key=([^ ]+)")
            if($hits.Count -ne 1 -or $hits[0].Groups[1].Value -cnotmatch '^[0-9]{1,9}$'){return}
            $counts[$key]=[int]$hits[0].Groups[1].Value
        }
    }
    $deferred=$null
    if($events.plan -cmatch ' selective=(true|false) deferred_quads=([0-9]{1,9})(?: |$)'){
        if($Matches[1] -ceq 'true'){$deferred=[int]$Matches[2]}
    }
    [pscustomobject][ordered]@{
        segundosAteFilaPronta=[math]::Round($seconds,2)
        acertosDeShader=$counts.shader_hits
        traducoesNovas=$counts.shader_misses
        pipelinesSemCache=$counts.made_without
        pipelinesPreparados=$counts.made
        variacoesAdiadas=$deferred
        falhasDeGravacaoNoCache=$counts.shader_store_failures+$counts.write_failed
    }
}
# Combinações confirmadas no disco e quantas dispensaram nova descrição
# graças ao índice da versão. Só a tela local precisa desta informação.
function Get-LocalPipelineIndex($startup,[string]$ready) {
    if(!$startup -or !$ready -or $ready.Length -gt 2048){return}
    $counts=@{}
    foreach($key in 'skipped_with_blob','manifest_skipped'){
        $values=[regex]::Matches($ready,"(?:^| )$key=([^ ]*)")
        if($values.Count -ne 1 -or $values[0].Groups[1].Value -cnotmatch '^(0|[1-9][0-9]{0,8})$'){return}
        $counts[$key]=[int]$values[0].Groups[1].Value
    }
    if($counts.skipped_with_blob -lt 1 -or $counts.skipped_with_blob -gt $startup.pipelinesPreparados -or $counts.manifest_skipped -gt $counts.skipped_with_blob){return}
    return $counts.manifest_skipped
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
    $state.gpuFailure=$false
    $state.drained=$false
    $state.profileChanged=$false
    $state.saves=$null
    $state.startup=$null
    $state.localIndex=$null
    $state.dlssMax=$null
    $state.near=$null
    $state.fsr=$null
    $events=@{}
    $marker='DIMAS_GPU_V1 '
    $seen=@{}
    $stream=[IO.File]::Open($path,'Open','Read',([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete))
    try{
        $reader=[IO.StreamReader]::new($stream)
        try{
            while($null -ne ($line=$reader.ReadLine())){
                $at=$line.IndexOf($marker,[StringComparison]::Ordinal)
                if($at -lt 0){
                    if($line.Contains(' INFO vodka: Dimas Vodka ') -or $line.Contains('pipelines: ')){
                        $event=$null
                        if($line.Contains(' INFO vodka: Dimas Vodka ')){$event='start'}
                        elseif($line.Contains(' their_target_sets=')){$event='plan'}
                        elseif($line.Contains('pipelines: startup cache reuse checkpoint="startup" ')){$event='cache'}
                        elseif($line.Contains('pipelines: startup queue drained,')){$event='ready'}
                        if($event){
                            if($events[$event] -or $line.Length -gt 2048){$events.invalid=$true}
                            else{$events[$event]=$line}
                        }
                    }
                    if($line.Contains('DLSS frame generation: running ') -and $line -cmatch 'DLSS frame generation: running status=0x0 presented_each=([2-4]) most_generated=([1-3]) hudless=(?:true|false)\s*$'){
                        $max=1+[int]$Matches[2]
                        if([int]$Matches[1] -le $max -and $max -gt $state.dlssMax){$state.dlssMax=$max}
                    }
                    if($line.Contains('DIMAS_NEAR_V1 ') -and $line -cmatch '(?:^|\s)DIMAS_NEAR_V1 active=([01]) requests=(\d{1,15})\s*$'){
                        $state.near=[ordered]@{ativa=$Matches[1] -ceq '1';pedidos=[long]$Matches[2]}
                    }
                    if($line.Contains('DIMAS_FSR_V1 ') -and $line -cmatch '(?:^|\s)DIMAS_FSR_V1 preference=(4|3\.1) selection=(matched|automatic|retry)\s*$'){
                        $state.fsr=[ordered]@{preferencia=$Matches[1];selecao=$Matches[2]}
                    }
                    if($line.Contains('DIMAS_SETTINGS_V1 live_profile_changed=1')){$state.profileChanged=$true}
                    if($line -match $script:sessionEndPattern){
                        Update-SessionEnd $state $line
                    }
                    continue
                }
                $fields=$line.Substring($at+$marker.Length)
                if($fast){$g=[DimasVodka.SessionReaderV3]::Parse($fields,$script:gpuPattern)}
                else{$g=ConvertFrom-GpuLine $fields}
                $batch=[int]$g.batch
                $trace=(!$recorded -and !$hasTrace) -or (!$bad -and $hasTrace -and $counts[$batch] -eq $g.intervals)
                # Algumas telas desenham o cenário 3D completo atrás do menu.
                # O sinal da campanha vale para o lote inteiro. Versões antigas
                # sem esse campo ainda podem ser lidas pelo critério anterior.
                $playing=$g.gameplay -ceq 'playing' -or (!$state.requireScene -and !$fields.Contains('gameplay='))
                $baseOK=$playing -and $trace -and $batch -gt 1 -and !$seen[$batch] -and $g.window_ms -ge 4000 -and $g.window_ms -le 6500 -and $g.frames -ge 2 -and $g.intervals -eq $g.frames -and $g.base_fps -gt 0 -and $null -ne $g.p50_ms -and $g.p95_ms -ge $g.p50_ms -and $g.p99_ms -ge $g.p95_ms -and $null -ne $g.over100 -and $g.over50 -ge $g.over100 -and $g.over50 -le $g.intervals
                $ok=$baseOK -and $g.min_draws -ge 3000 -and $g.dropped -eq 0 -and $g.making -eq 0
                $heavy=$baseOK -and $g.focus -ceq 'active' -and $g.gameplay -ceq 'playing' -and $g.draws -ge 3000 -and $null -ne $g.min_draws -and $null -ne $g.dropped -and $null -ne $g.making -and [int]$g.intervals -eq $g.intervals -and [int]$g.dropped -eq $g.dropped -and [int]$g.making -eq $g.making -and [int]$g.batch -eq $g.batch
                $seen[$batch]=$true
                [pscustomobject]@{Valid=$ok;Heavy=$heavy;TraceOK=$trace;FPS=$g.base_fps;Presented=$g.present_fps;P50=$g.p50_ms;P95=$g.p95_ms;P99=$g.p99_ms;Draw=$g.draws;Seconds=($g.window_ms/1000);GPU=$g;Over50=$g.over50;Over100=$g.over100}
            }
        }finally{$reader.Dispose()}
    }finally{$stream.Dispose()}
    $state.startup=Get-PipelineStartup $events
    $state.localIndex=Get-LocalPipelineIndex $state.startup $events.ready
}
function Get-Median($numbers) {
    $sorted=@($numbers | Where-Object {$null -ne $_} | Sort-Object)
    if(!$sorted.Count){return}
    $i=[int][math]::Floor($sorted.Count/2)
    return [math]::Round((([double]$sorted[$i]+[double]$sorted[$sorted.Count-1-$i])/2),2)
}
# As metas usam a mesma janela para base e saída. A falta de contagem não
# vira um sucesso, nem uma leitura zero. A medição pode incluir compilações.
function Test-PairedAA($g){
    return ($g.aa_req -ceq 'on' -and $g.scale_req -cin 'dlss','fsr' -and
        $g.scale -ceq $g.scale_req -and $g.size_source -ceq 'paired' -and
        $g.aa_periods -ge 2 -and $g.aa_periods -eq [long]$g.aa_periods -and [math]::Abs($g.aa_periods-$g.frames) -le 2 -and
        $g.aa_frames -ge 2 -and $g.aa_frames -le $g.aa_periods -and $g.aa_frames -eq [long]$g.aa_frames -and
        $g.aa_frames*10 -ge $g.aa_periods*9 -and $g.geo_frames -ge 2 -and $g.geo_frames -le $g.frames -and
        $g.geo_frames -eq [long]$g.geo_frames -and $g.geo_frames*10 -ge $g.frames*9)
}
function Get-FrameTarget($rows,[string]$requestedSize=''){
    if($requestedSize -cnotmatch '^[1-9][0-9]{2,4}x[1-9][0-9]{2,4}$'){$requestedSize=''}
    $otherSize=0
    $base30=0;$ok=0;$read=0;$min=$null;$fg=0
    $base60=0;$raw=0;$nativeRead=0;$native60=0;$size=$null
    $requestedAA=0;$appliedAA=0;$measuredSize=$null
    $budgetOK=$true;$tooSlow=[long]0
    foreach($row in $rows){
        $g=$row.GPU
        if($row.Seconds -lt 4 -or $row.Seconds -gt 6.5 -or $g.frames -lt 2 -or
           $g.frames -ne [long]$g.frames -or [Math]::Abs($g.frames-$row.Seconds*$row.FPS) -gt 0.04){return}
        # Os FPS são arredondados a duas casas no log. Compare as contagens
        # inteiras com o tempo registrado para não promover 29,996 a 30.
        $metBase=$g.frames -ge 30.0*$row.Seconds
        if($metBase){$base30++}
        $met60=$g.frames -ge 60.0*$row.Seconds
        if($met60){$base60++}
        if($null -eq $g.over16 -or $g.over16 -lt $g.over50 -or $g.over16 -gt $g.frames -or $g.over16 -ne [long]$g.over16){
            $budgetOK=$false
        }else{$tooSlow+=[long]$g.over16}
        $own=$g.scale_req -ceq 'off' -and $g.fg_req -ceq 'off'
        $aa=$g.aa_req -ceq 'on' -and $g.scale_req -cin 'dlss','fsr' -and $g.fg_req -ceq 'off'
        if($own){$raw++}
        if($aa){$requestedAA++}
        $extra=$g.generated
        if($row.Presented -le 0 -or $null -eq $extra -or $extra -lt 0 -or
           $extra -ne [long]$extra -or $extra -gt $g.frames*3){continue}
        # O apresentador e o motor podem atravessar a borda do lote em
        # instantes distintos. Contamos a saída informada pelo apresentador.
        $estimated=$row.Presented*$row.Seconds
        $count=[Math]::Round($estimated)
        if([Math]::Abs($estimated-$count) -gt 0.04 -or
           [Math]::Abs($g.frames+$extra-$count) -gt 2){continue}
        if($extra -gt 0){
            if($g.fg -cnotin 'dlss','fsr','xess' -or $g.fg_extra_req -notin 1,2,3 -or
               $extra -gt $g.frames*$g.fg_extra_req -or ($g.fg -cne 'dlss' -and $g.fg_extra_req -ne 1)){continue}
            $fg++
        }
        # Nem a preferência de escala nem o nome do filtro provam 100%.
        # No AA nativo, o motor exige que geometria, entrada do filtro e
        # saída tenham o mesmo tamanho em toda a janela observada.
        $title=$own -and $g.aa_req -cne 'on' -and $g.scale -cin 'off','unknown' -and $g.size_source -ceq 'geometry'
        $paired=$aa -and (Test-PairedAA $g)
        if(($title -or $paired) -and $extra -eq 0 -and $g.fg -ceq 'off' -and $g.fg_extra_req -eq 0 -and
           $g.nr_frames -eq 0 -and $g.fallback -ceq 'no' -and $g.geo_frames -ge 2 -and $g.geo_frames -le $g.frames -and
           $g.geo_frames -eq [long]$g.geo_frames -and $g.geo_frames*10 -ge $g.frames*9 -and
           $g.render -cmatch '^[1-9][0-9]{2,4}x[1-9][0-9]{2,4}$' -and $g.output -cmatch '^[1-9][0-9]{2,4}x[1-9][0-9]{2,4}$'){
            $image="$($g.render) → $($g.output)"
            if(!$measuredSize){$measuredSize=$image}elseif($measuredSize -cne $image){$measuredSize='variável'}
        }else{$image=$null}
        if($image -and $g.output -ceq $g.render){
            if($paired){$appliedAA++}
            if(!$size){$size=$g.render}elseif($size -cne $g.render){$size='variável'}
            $nativeRead++
            # Keep the confirmed image size visible. A smaller output is
            # useful evidence but cannot satisfy a larger requested target.
            if($requestedSize -and $g.output -cne $requestedSize){$otherSize++}
            elseif($met60){$native60++}
        }
        $read++
        if($null -eq $min -or $row.Presented -lt $min){$min=$row.Presented}
        if($metBase -and $count -ge 60.0*$row.Seconds){$ok++}
    }
    [pscustomobject][ordered]@{
        base30=$base30
        base60=$base60
        semAmpliacaoEsemGeracao=$raw
        pedidosAA=$requestedAA
        aaNativo=$appliedAA
        imagemMedida=$measuredSize
        escalaNativa=$nativeRead
        nativos60=$native60
        foraDaResolucaoAlvo=$otherSize
        resolucaoNativa=$size
        acimaDe16ms=if($budgetOK){$tooSlow}else{$null}
        comSaida=$read
        comGeracao=$fg
        base30Saida60=$ok
        menorSaida=$min
    }
}
# Leitura auxiliar da campanha em primeiro plano. Um descarte ou uma
# compilação retiram a janela da calibração, mas continuam visíveis aqui.
function Get-HeavyReport($rows,[string]$trace='',[string]$requestedSize='') {
    $use=@($rows|Where-Object Heavy)
    if($use.Count -lt 5){return}
    $byDraw=@($use|Sort-Object @{Expression='Draw';Descending=$true},@{Expression={$_.GPU.batch}})
    $busy=@($byDraw|Select-Object -First ([math]::Ceiling($use.Count/5.0)))
    $low=$null
    $batches=@{}
    $worst=$use[0]
    $detailsOK=$true;$indirect=[long]0;$early=[long]0;$unfinished=[long]0
    $compiling=0;$missing=0;$dropped=[long]0;$maxMaking=0;$spikes=0;$frames=0;$secs=0.0
    foreach($w in $use){
        $g=$w.GPU
        $b=[int]$g.batch
        if($batches.ContainsKey($b)){return}
        $batches[$b]=[int]$g.intervals
        if($w.FPS -lt $worst.FPS){$worst=$w}
        if($g.making -gt 0){$compiling++}
        if($g.dropped -gt 0){$missing++}
        if($g.making -gt $maxMaking){$maxMaking=$g.making}
        $dropped+=[long]$g.dropped
        foreach($field in 'indirect_drops','early_pso','unfinished_pso'){
            $v=$g.$field
            if($null -eq $v -or $v -lt 0 -or $v -gt 999999999 -or $v -ne [long]$v){$detailsOK=$false}
        }
        if($g.indirect_drops -gt $g.dropped){$detailsOK=$false}
        if($detailsOK){
            $indirect+=[long]$g.indirect_drops
            $early+=[long]$g.early_pso
            $unfinished+=[long]$g.unfinished_pso
        }
        $frames+=[long]$g.intervals
        $spikes+=[int]$w.Over100
        $secs+=$w.Seconds
    }
    if($trace -and [IO.File]::Exists($trace) -and (Initialize-TraceReader)){
        try{$low=[DimasVodka.SessionReaderV3]::Tails($trace,$batches)}catch{}
    }
    return [pscustomobject][ordered]@{
        janelas=$use.Count
        segundos=[math]::Round($secs,2)
        intervalos=$frames
        janelasMaisDensas=$busy.Count
        desenhosMinimos=[math]::Round($busy[-1].Draw,2)
        desenhosNoPico=[math]::Round($busy[0].Draw,2)
        fpsBaseDensos=Get-Median $busy.FPS
        meta3060=Get-FrameTarget $use $requestedSize
        acimaDe33ms=if($low -and $low.Length -ge 3){[long]$low[2]}else{$null}
        fpsBaseMinimo=$worst.FPS
        loteMaisLento=[int]$worst.GPU.batch
        cargaDoPiorTrecho=[pscustomobject][ordered]@{
            cpu=Get-CpuReport @($worst) -CargaAlta
            desenhosPorQuadro=[math]::Round($worst.Draw,2)
            emCompilacao=[int]$worst.GPU.making
            desenhosDescartados=[int]$worst.GPU.dropped
        }
        segundosDoLote=[math]::Round($worst.Seconds,2)
        fpsUmPorCento=if($low){$low[0]}else{$null}
        maiorIntervaloMs=if($low){$low[1]}else{$null}
        acimaDe50ms=[long]($use|Measure-Object Over50 -Sum).Sum
        acimaDe100ms=$spikes
        janelasEmCompilacao=$compiling
        janelasComDescartes=$missing
        picoEmCompilacao=$maxMaking
        desenhosDescartados=$dropped
        pipelines=if($detailsOK){
            [pscustomobject][ordered]@{
                descartesDiretos=$dropped-$indirect
                descartesIndiretos=$indirect
                pedidosAntecipados=$early
                pedidosSemRespostaImediata=$unfinished
            }
        }else{$null}
    }
}
# Médias ponderadas pela duração aceita. São intervalos de tempo de CPU,
# somados entre núcleos lógicos. A taxa de utilização exibida pelo Windows
# pode ter correção de frequência. Nenhum nome de outro programa é lido.
function Get-CpuReport($windows,[switch]$CargaAlta) {
    $samples=0;$span=0.0;$busy=0.0;$game=0.0;$other=0.0
    foreach($row in $windows){
        $g=$row.GPU
        $eligible=if($CargaAlta){$row.Heavy}else{$row.Valid}
        if(!$eligible -or $g.focus -cne 'active' -or $g.gameplay -cne 'playing'){continue}
        if($null -eq $g.cpu_total -or $null -eq $g.cpu_game -or $null -eq $g.cpu_other){continue}
        $a=[double]$g.cpu_total;$b=[double]$g.cpu_game;$c=[double]$g.cpu_other
        if($a -gt 100 -or $a -lt 0 -or $b -lt 0 -or $b -gt $a -or $c -lt 0 -or $c -gt $a -or [math]::Abs($a-$b-$c) -gt .011){continue}
        $s=[double]$row.Seconds
        if($s -lt 4 -or $s -gt 6.5){continue}
        $samples++
        $span+=$s
        $busy+=$s*$a
        $game+=$s*$b
        $other+=$s*$c
    }
    if(!$samples){return}
    [pscustomobject][ordered]@{
        amostras=$samples
        segundos=[math]::Round($span,2)
        total=[math]::Round($busy/$span,1)
        jogo=[math]::Round($game/$span,1)
        outros=[math]::Round($other/$span,1)
    }
}
# Only an engine acknowledgement in this launch confirms a manual budget.
# The menu preference alone is not evidence of the active limit.
function Get-EngineVideoLimit([string]$header) {
    $caps=[regex]::Matches($header,'(?m)^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(?:\.[0-9]{1,9})?Z +INFO +larp_gpu::cardmem: card memory: budget ([0-9]{1,6}) MB \(--card-budget\)(?:;[^\r\n]*)?\r?$')
    if($caps.Count -ne 1){return $null}
    $value=[int]$caps[0].Groups[1].Value
    if($value -in 6144,7168,8192,10240,12288,16384,20480){return $value}
    return $null
}
# O DXGI informa o uso do processo e um orçamento que pode mudar em jogo.
# Sempre compare os dois valores da mesma leitura. O maior uso pode ocorrer
# em outro instante que a menor folga. Ausência de medição não significa zero.
function Get-VideoMemoryReport($windows,[int]$EngineLimit=0) {
    $samples=0;$peak=0;$near=0;$over=0;$worst=0.0
    $peakBudget=$null;$headroom=$null;$minBudget=$null
    foreach($row in $windows){
        $g=$row.GPU
        if(!$row.Valid -or $g.focus -cne 'active' -or $g.gameplay -cne 'playing'){continue}
        $used=$g.vram_mib;$budget=$g.budget_mib
        if($null -eq $used -or $null -eq $budget -or $used -le 0 -or $budget -le 0 -or
           $used -gt 999999999 -or $budget -gt 999999999 -or
           $used -ne [math]::Truncate([double]$used) -or $budget -ne [math]::Truncate([double]$budget)){continue}
        $u=[int]$used;$b=[int]$budget
        if($EngineLimit -gt 0){$b=[math]::Min($b,$EngineLimit)}
        $samples++
        if($u -gt $peak){$peak=$u;$peakBudget=$b}
        if($null -eq $minBudget -or $b -lt $minBudget){$minBudget=$b}
        if($null -eq $headroom -or ($b-$u) -lt $headroom){$headroom=$b-$u}
        $worst=[Math]::Max($worst,100.0*$u/$b)
        if($u -gt $b){$over++}
        elseif(10.0*$u -ge 9.0*$b){$near++}
    }
    if(!$samples){return $null}
    return [pscustomobject][ordered]@{
        amostras=$samples
        picoMiB=$peak
        orcamentoNoPicoMiB=$peakBudget
        menorOrcamentoMiB=$minBudget
        menorFolgaMiB=$headroom
        maiorPercentual=[math]::Round($worst,1)
        pertoDoLimite=$near
        acimaDoLimite=$over
    }
}
# Nome e versão precisam vir do mesmo adaptador selecionado pelo motor.
# O Windows pode ter enumerado mais de uma placa ou ter atualizado o driver.
function Get-ReportedAdapter([string]$header) {
    $selected=[regex]::Matches($header,'selected hardware adapter name=((?:NVIDIA|AMD|Intel)[a-zA-Z0-9 .()_-]{1,82}) luid=[^\r\n]*')
    $name='Desconhecida';$driver='—'
    if($selected.Count){
        $entry=$selected[$selected.Count-1]
        $name=$entry.Groups[1].Value
        if($entry.Value -cmatch '(?:\s)driver_umd=(\d{1,6}(?:\.\d{1,6}){1,4})(?:\s|$)'){$driver=$Matches[1]}
    }
    [pscustomobject]@{Name=$name;Driver=$driver}
}
function Get-AdapterMatch($actual,$expected){
    if(!$expected -or !$expected.gpu -or !$expected.driver){return 'sem-referencia'}
    if($actual.Name -eq 'Desconhecida'){return 'desconhecido'}
    if($actual.Name -ne $expected.gpu){return 'placa'}
    if($actual.Driver -eq '—'){return 'desconhecido'}
    if($actual.Driver -ne $expected.driver){return 'driver'}
    return 'confere'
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
    if($tail -match $script:engineFailurePattern){return 'erro'}
    if($tail -match 'title: ending \(did not finish suspending in time\)'){return 'prazo'}
    if($tail -match 'title: ending \('){return 'concluida'}
    return 'pendente'
}
# Versões antigas não gravavam o código de saída. A partir do acompanhamento
# v1, um pedido de saída sem confirmação final nunca comprova estabilidade.
function Confirm-SessionExit([string]$file,$meta,[hashtable]$state){
    # A presença de .exit identifica uma sessão acompanhada mesmo se o
    # arquivo de metadados sumiu. Uma sessão legada não tinha esse arquivo.
    $tracked=$meta -and $meta.tracking -in 1,2
    if(!$tracked -and ![IO.File]::Exists("$file.exit")){return}
    $code=$null
    try{
        $end=[IO.FileInfo]::new("$file.exit")
        if($end.Exists -and $end.Length -le 11 -and !($end.Attributes -band [IO.FileAttributes]::ReparsePoint)){
            $text=[IO.File]::ReadAllText($end.FullName)
            if($text -cmatch '\A(?:0|-?[1-9][0-9]{0,9})\z'){$code=[int]$text}
        }
    }catch{}
    $state.code=$code
    if(Test-DeviceExit $code){$state.gpuFailure=$true}
    if($state.exit -in 'gravacao','erro'){return}
    if($null -ne $code -and $code -ne 0){$state.exit='erro';return}
    if(!$tracked -or $null -eq $code -or !$state.saves -or !$state.drained){$state.exit='pendente'}
}
# Use a contagem de quadros das mesmas janelas em primeiro plano.
# A diferença entre duas medianas de FPS não mede os quadros gerados.
function Get-GenerationReport([object[]]$rows){
    if($rows.Count -lt 5){return}
    $provider=$rows[0].GPU.fg
    $version=$rows[0].GPU.fg_ver
    $extra=$rows[0].GPU.fg_extra_req
    $requested=$rows[0].GPU.fg_req
    if($requested -ceq 'auto'){
        if($extra -ne 1 -or $provider -cnotin 'dlss','fsr'){return}
    }elseif($requested -cne $provider){return}
    if($provider -cnotin 'fsr','dlss','xess' -or $extra -notin 1,2,3 -or ($provider -cne 'dlss' -and $extra -ne 1)){return}
    [long]$frames=0
    [long]$generated=0
    $limited=$false
    foreach($row in $rows){
        $g=$row.GPU
        $cap=$provider -ceq 'dlss' -and $requested -ceq 'dlss' -and $extra -in 2,3 -and $g.fallback -ceq 'yes' -and $g.reason -cin 'fg_capped','driver_cap'
        if($cap){$limited=$true}
        if(!$row.Valid -or $g.focus -cne 'active' -or (!$cap -and $g.fallback -cne 'no') -or $g.fg -cne $provider -or
            $g.fg_req -cne $requested -or $g.fg_extra_req -ne $extra -or $g.fg_ver -cne $version -or $row.Presented -le 0){return}
        if($g.frames -lt 2 -or $g.frames -ne [long]$g.frames -or $null -eq $g.generated -or
            $g.generated -lt 0 -or $g.generated -ne [long]$g.generated -or $g.generated -gt $g.frames*$extra){return}
        $frames+=[long]$g.frames
        $generated+=[long]$g.generated
    }
    if(!$generated){return}
    [pscustomobject][ordered]@{
        tecnologia=$provider
        selecao=if($requested -ceq 'auto'){'automatica'}else{'manual'}
        versao=if($version -cmatch '^[0-9]{1,4}(\.[0-9]{1,4}){1,3}$'){$version}else{$null}
        quadrosBase=$frames
        quadrosGerados=$generated
        extrasPorCem=[math]::Round(100.0*$generated/$frames,1)
        pedido=1+[int]$extra
        fatorMedido=[math]::Round(1.0+$generated/[double]$frames,3)
        limitado=$limited
    }
}
function Format-GenerationReport($report){
    if(!$report){return}
    $name=Format-GraphicsState $report.tecnologia
    if($report.versao){$name+=" $($report.versao)"}
    $amount=$report.extrasPorCem.ToString('0.#',[Globalization.CultureInfo]::GetCultureInfo('pt-BR'))
    $detail=if($report.fatorMedido){
        $factor=([double]$report.fatorMedido).ToString('0.##',[Globalization.CultureInfo]::GetCultureInfo('pt-BR'))
        "   ·   Pedido $($report.pedido)×   ·   Medido $factor×$(if($report.limitado){' (limitado)'})"
    }
    "$name   ·   $amount extras a cada 100 quadros de base$detail"
}
# A API distingue o motivo da recusa. A confirmação exige contagens reais.
function Format-InactiveGeneration($summary){
    $g=$summary.ultimaEmJogo
    if(!$summary.primeiroPlano -or $summary.perfilAlteradoDuranteJogo -or $summary.janelasComGeracao -or
        $g.fg -cne 'off' -or $g.reason -cne 'fg_unavailable' -or $null -eq $g.generated -or $g.generated -ne 0){return}
    if($g.fg_req -ceq 'dlss' -and $g.fg_extra_req -in 2,3){return 'O teste de geração múltipla não produziu quadros extras. Experimente 2×.'}
    if($g.fg_req -ceq 'dlss'){return 'Última leitura em jogo sem geração. Em Só DLSS 2×, o motor não troca para FSR automaticamente.'}
    return 'Última leitura em jogo sem quadros extras. O motor informou que a geração estava indisponível.'
}
function Format-NvidiaPath($summary){
    $g=$summary.ultimaEmJogo
    if(!$summary.primeiroPlano -or $summary.perfilAlteradoDuranteJogo -or
       $g.fg_req -cnotin 'auto','dlss' -or $summary.gpu -notmatch 'NVIDIA.*RTX'){return}
    $route=$summary.geracaoMedida
    if($route.tecnologia -eq 'dlss'){
        if($g.nvfg -eq 'compat'){return 'O motor informou DLSS-G com uma camada de compatibilidade ativa.'}
        if($summary.gpu -match 'RTX\s*(?:20|30)(?!00)\d{2}(?!\d)'){return 'O motor informou DLSS-G. O uso nesta RTX é experimental.'}
        return
    }
    $why=switch($g.nvfg){
        'gpu' {'O Streamline não aceitou esta GPU para DLSS-G.'}
        'scheduling' {'O Streamline indicou que falta o agendamento de GPU por hardware do Windows.'}
        'driver' {'O Streamline indicou que o driver precisa de atualização.'}
        'windows' {'O Streamline indicou que o Windows precisa de atualização.'}
        'files' {'Faltam componentes do Streamline.'}
        'unavailable' {'O motor não conseguiu ativar o DLSS-G.'}
    }
    if($route.tecnologia -eq 'fsr' -and $route.selecao -eq 'automatica'){
        return ("$why O modo automático usou FSR 2× para gerar quadros.").Trim()
    }
    if(!$summary.janelasComGeracao -and $why){return "$why Experimente FSR 2×."}
}
function Get-SessionScenario($meta,$ini,[bool]$changed) {
    if($meta.scenario -isnot [string]){return '—'}
    if($meta.scenario -ceq 'nativefull'){
        # A name alone does not verify the requested settings. Measured
        # rendering resolution and frame generation are checked separately.
        if($changed -or $meta.mods -isnot [bool] -or $meta.mods -or
           $ini.upscaler -cnotin 'dlss','fsr' -or $ini.upscaler_mode -cne 'native' -or
           $ini.scaling_mode -cne '1/1' -or $ini.frame_generation -cne 'off' -or
           $ini.frame_rate -cne 'default' -or $ini.texture_detail -cne 'full'){return 'custom'}
        foreach($key in 'draw_scale','traffic_density','crowd_density'){
            if($ini[$key] -cne '100%'){return 'custom'}
        }
        return 'nativefull'
    }
    if($meta.scenario -cin 'base','quality','fg','safe','custom','recommended','city','citydetail','cityfg','native','sim3060','sim3060fg','night','road'){return $meta.scenario}
    return '—'
}
# O que aconteceu com os mods pedidos no HUD, segundo o registro do motor.
function Get-HudMeterReport([string]$log){
    $seen='sem-hud'
    $stream=[IO.File]::Open($log,'Open','Read','ReadWrite,Delete')
    $reader=[IO.StreamReader]::new($stream)
    try{
        while($null -ne ($s=$reader.ReadLine())){
            if($s.IndexOf('HUD meter: ',[StringComparison]::Ordinal) -lt 0){continue}
            if($s.Contains("running inside the title's HUD")){return 'funcionou'}
            if($s.Contains('gauge added')){$seen='adicionado'}
            elseif($seen -ne 'adicionado' -and $s.Contains('does not take the gauge')){$seen='recusado'}
        }
    }finally{$reader.Dispose()}
    return $seen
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
    if($ini.texture_detail -cin 'default','full','1 level down','2 levels down','near priority'){$request.texture_detail=$ini.texture_detail}
    foreach($key in 'draw_scale','crowd_density','traffic_density'){
        if($ini[$key] -cmatch '^(default|(?:0|10|20|25|30|40|45|50|60|65|70|75|80|85|90|100|125|150)%)$'){$request[$key]=$ini[$key]}
    }
    $meta=$null
    if([IO.File]::Exists("$file.json")){try{$meta=[IO.File]::ReadAllText("$file.json") | ConvertFrom-Json}catch{}}
    $header=[string]::Join("`n",([string[]]@(Get-Content -LiteralPath $log -Encoding UTF8 -TotalCount 800)))
    if($request.upscaler -eq 'fsr'){
        $request.fsrVersion=if($meta.fsrVersion -is [int] -and $meta.fsrVersion -in 1,2){@('auto','4','3.1')[$meta.fsrVersion]}else{'auto'}
    }
    if($meta.fsrNativeS -is [int] -and $meta.fsrNativeS -eq 1){$request.fsrNativeS=1}
    if($meta.fsrPacing -is [int] -and $meta.fsrPacing -eq 1){$request.fsrPacing='recuperar'}
    if($meta.nucleos -is [int] -and $meta.nucleos -in 1,2){$request.nucleos=@('','equilibrado','mais-fps')[$meta.nucleos]}
    $engineLimit=Get-EngineVideoLimit $header
    $resol=Get-OutputSize $header
    $actual=Get-ReportedAdapter $header
    $gpu=$actual.Name
    $driver=$actual.Driver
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
    if(!$state.exit){
        $tail=(Get-Content -LiteralPath $log -Encoding UTF8 -Tail 100) -join ' '
        $state.exit=Get-SessionEnd $tail
        if($tail -match $script:gpuFailurePattern){$state.gpuFailure=$true}
    }
    Confirm-SessionExit $file $meta $state
    $exit=$state.exit
    $report=[ordered]@{
        perfilAlteradoDuranteJogo=[bool]$state.profileChanged
        codigoDeSaida=$state.code
        falhaGraficaLocal=[bool]$state.gpuFailure
        encerramentoConfirmado=($exit -in 'concluida','prazo')
        encerramento=$exit
        filaDeSavesConcluida=if($state.drained){$true}elseif($exit -eq 'gravacao'){$false}else{$null}
        atividadeDeSaves=$state.saves
        preparoInicial=$state.startup
        indiceDeAberturaLocal=$state.localIndex
        texturasProximas=$(if($request.texture_detail -eq 'near priority'){$state.near})
        escolhaFsr=$(if($request.fsrVersion -in '4','3.1' -and $state.fsr.preferencia -ceq $request.fsrVersion){$state.fsr})
        foraDaCampanha=@($windows | Where-Object {$_.GPU.gameplay -in 'inactive','mixed'}).Count
        cenaIndefinida=@($windows | Where-Object {$_.GPU.gameplay -eq 'unknown' -or ($state.requireScene -and !$_.GPU.gameplay)}).Count
        primeiroPlano=$active.Count
        segundoPlano=$background
        focoIndefinido=$transition
        geracaoMedida=$(if(!$state.profileChanged){Get-GenerationReport $active})
        limiteDlssInformado=$(if(!$state.profileChanged -and $state.dlssMax -in 2,3,4 -and ($active | Where-Object {$_.GPU.fg -ceq 'dlss' -and $_.GPU.generated -gt 0} | Select-Object -First 1)){$state.dlssMax})
        janelasComGeracao=$confirmed.Count
        quadrosGeradosConfirmados=[long](($confirmed | ForEach-Object {$_.GPU.generated} | Measure-Object -Sum).Sum)
        schema=1
        versao=if($meta.version -cmatch '^\d+\.\d+\.\d+$'){$meta.version}else{'—'}
        resolucaoSolicitada=if($meta.resolution -cmatch '^\d{2,5}x\d{2,5}$'){$meta.resolution}else{$null}
        adaptador=Get-AdapterMatch $actual $meta
        gpu=$gpu;driver=$driver;resolucao=$resol;console=if($console -cin 'series-s','series-x'){$console}else{'—'}
        modo=[int]$id.Substring($id.Length-1)
        cenario=Get-SessionScenario $meta $ini ([bool]$state.profileChanged)
        mods=$(if($meta.mods -is [bool]){$meta.mods}else{$null})
        motor=if($meta.motor -cin 'novo','antigo','continued'){$meta.motor}else{$null}
        universalMFG=$(if($meta.mfg -is [bool]){$meta.mfg}else{$null})
        modsNoHud=$(if($meta.velocimetroHud -eq 1 -or $meta.avisosHud -eq 1 -or $meta.viagemHud -eq 1 -or $meta.giroHud -eq 1 -or $meta.cronometroHud -eq 1){[ordered]@{velocimetro=$meta.velocimetroHud -eq 1;avisos=$meta.avisosHud -eq 1;hodometro=$meta.viagemHud -eq 1;marchaGiro=$meta.giroHud -eq 1;cronometro=$meta.cronometroHud -eq 1;tela=$(if($meta.telaHud -eq 1){'alternativa'}else{'automática'});resultado=Get-HudMeterReport $log}}else{$null})
        carregamento=$(if($meta.pipelineMode -eq 1){'sob demanda'}elseif($meta.pipelineMode -eq 2){'sob demanda com histórico'}elseif($meta.pipelineMode -eq 3){'seletivo'}else{'padrão'})
        limiteVramMiB=if($meta.cardMiB -is [int] -and $meta.cardMiB -in 0,6144,7168,8192,10240,12288,16384,20480){$meta.cardMiB}else{$null}
        metaCarregamentoMiB=if($meta.streamMiB -is [int] -and $meta.streamMiB -in 0,2048,3072,4096,5120,6144){$meta.streamMiB}else{$null}
        solicitado=$request
        cargaAlta=Get-HeavyReport $windows "$file.csv" $meta.resolution
        usoDeCPU=Get-CpuReport $active
        memoriaDeVideo=Get-VideoMemoryReport $active
        limiteConfirmadoMiB=$engineLimit
        memoriaDoMotor=if($engineLimit){Get-VideoMemoryReport $active -EngineLimit $engineLimit}else{$null}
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
        if($summary.cenario -eq 'nativefull'){'Perfil solicitado   ·   Nativo com cidade a 100% e texturas completas'}
        elseif($summary.cenario -eq 'native' -and $req.draw_scale -eq '60%' -and $req.crowd_density -eq '50%' -and $req.traffic_density -eq '45%'){'Perfil solicitado   ·   Nativo com cidade leve'}
        if($summary.cenario -in 'sim3060','sim3060fg'){
            "Perfil RTX 3060 12 GB   ·   Simulação do orçamento de VRAM. Os FPS são da placa instalada."
            if($summary.limiteConfirmadoMiB -ne 12288){'O motor não confirmou o limite de 12 GB. Repita a partida com o perfil de simulação.'}
        }
        if($summary.resolucaoSolicitada -and $summary.resolucaoSolicitada -ne $summary.resolucao){"Saída solicitada   $($summary.resolucaoSolicitada)   ·   saída confirmada   $($summary.resolucao)"}
        if($summary.preparoInicial){
            $initial=$summary.preparoInicial
            $elapsed=$initial.segundosAteFilaPronta.ToString('0.##',[Globalization.CultureInfo]::GetCultureInfo('pt-BR'))
            "Abertura   ·   Fila gráfica pronta em $elapsed s desde o início do motor"
            "Shaders   $($initial.acertosDeShader) acertos no cache   ·   $($initial.traducoesNovas) traduções novas   ·   $($initial.pipelinesSemCache) pipelines criados sem cache"
            if($null -ne $summary.indiceDeAberturaLocal){
                if($summary.indiceDeAberturaLocal -eq 0){
                    'Índice local   ·   O motor conferiu as combinações gráficas sem usar o índice rápido. Isso pode aumentar o tempo de abertura mesmo com shaders salvos.'
                }else{
                    $amount=$summary.indiceDeAberturaLocal.ToString('N0',[Globalization.CultureInfo]::GetCultureInfo('pt-BR'))
                    "Índice local   ·   Combinações gráficas reconhecidas sem repetir a preparação detalhada   $amount"
                }
            }
            if($null -ne $initial.variacoesAdiadas){"Seletivo   ·   $($initial.variacoesAdiadas) variações adiadas até o primeiro uso"}
            if($initial.falhasDeGravacaoNoCache){"Falhas ao gravar o cache gráfico   $($initial.falhasDeGravacaoNoCache). A próxima abertura pode repetir parte da preparação."}
        }
        if($summary.cargaAlta){
            $h=$summary.cargaAlta
            "Carga alta   ·   $($h.janelas) janelas em primeiro plano   ·   $($h.segundos) s de campanha"
            "$($h.fpsBaseDensos) FPS de base nos 20% com mais chamadas de desenho. A mediana usa $($h.janelasMaisDensas) janelas a partir de $($h.desenhosMinimos) chamadas por quadro."
            if($h.meta3060){
                $target=$h.meta3060
                if($null -ne $target.base60){
                    "60 FPS reais em $($target.base60) de $($h.janelas) trechos. A contagem usa os quadros reais e a duração, antes do arredondamento."
                    if($target.semAmpliacaoEsemGeracao -or $target.pedidosAA){
                        $attempts=$target.semAmpliacaoEsemGeracao+$target.pedidosAA
                        if($target.imagemMedida){"Cena e saída medidas   $($target.imagemMedida)."}
                        $resNativa=if($target.resolucaoNativa){"   ·   $($target.resolucaoNativa)"}else{''}
                        "Escala 100% sem geração confirmada em $($target.escalaNativa) de $attempts trechos$resNativa."
                        if($target.pedidosAA){"AA nativo confirmado em $($target.aaNativo) de $($target.pedidosAA) trechos com o filtro solicitado."}
                        if($target.foraDaResolucaoAlvo){"$($target.foraDaResolucaoAlvo) trechos em outra resolução ficaram fora da meta de $($summary.resolucaoSolicitada)."}
                        "60 FPS nativos em $($target.nativos60) de $($h.janelas) trechos. Verificação pela geometria da cena e pelo tamanho da saída."
                    }
                    if($null -ne $target.acimaDe16ms){"$($target.acimaDe16ms) de $($h.intervalos) intervalos acima do orçamento de 16,67 ms."}
                }
                "Meta em trechos de cerca de 5 s   ·   $($target.base30) de $($h.janelas) com 30 FPS base   ·   $($target.base30Saida60) com 30 base e 60 de saída ou mais"
                "$($target.comGeracao) com quadros gerados   ·   $($h.janelas-$target.comSaida) sem medição da saída"
                if($target.comSaida){"Menor média de saída confirmada   $($target.menorSaida) FPS"}
            }
            if($null -ne $h.acimaDe33ms){"$($h.acimaDe33ms) de $($h.intervalos) quadros reais levaram mais de 33,33 ms."}
            "Pior média   $($h.fpsBaseMinimo) FPS durante $($h.segundosDoLote) s no lote $($h.loteMaisLento)."
            if($h.cargaDoPiorTrecho){
                $worst=$h.cargaDoPiorTrecho
                "Nesse trecho   ·   $($worst.desenhosPorQuadro) chamadas de desenho por quadro   ·   $($worst.emCompilacao) em compilação   ·   $($worst.desenhosDescartados) descartes"
                if($worst.cpu){"CPU no pior trecho   $($worst.cpu.total)%   ·   Jogo $($worst.cpu.jogo)%   ·   Outros $($worst.cpu.outros)%"}
            }
            if($h.fpsUmPorCento){"1% low   $($h.fpsUmPorCento) FPS sobre os intervalos de base mais lentos. Pior intervalo   $($h.maiorIntervaloMs) ms."}
            "$($h.acimaDe50ms) intervalos acima de 50 ms e $($h.acimaDe100ms) acima de 100 ms."
            "$($h.janelasEmCompilacao) janelas com pipelines em construção e $($h.janelasComDescartes) com descartes. $($h.desenhosDescartados) chamadas descartadas."
            if($h.pipelines){
                $flow=$h.pipelines
                "Descartes diretos   $($flow.descartesDiretos)   ·   indiretos   $($flow.descartesIndiretos)"
                "Preparações antecipadas   $($flow.pedidosAntecipados)   ·   pedidos ainda sem pipeline no momento de desenhar   $($flow.pedidosSemRespostaImediata)"
            }
        }
        if($summary.perfilAlteradoDuranteJogo){'Opções de imagem ou de cena alteradas durante a partida. Os números acima incluem mais de uma configuração.'}
        if($summary.adaptador -in 'placa','driver','desconhecido'){'A placa ou o driver do motor não corresponde ao detectado no início ou não foi identificado. Medição fora das estimativas.'}
        if($req.draw_scale -like '*%' -and $req.crowd_density -like '*%' -and $req.traffic_density -like '*%'){
            "Cidade   ·   Distância $($req.draw_scale)   ·   Pedestres $($req.crowd_density)   ·   Trânsito $($req.traffic_density)"
        }
        if($summary.texturasProximas){
            $near=$summary.texturasProximas
            "Texturas próximas   ·   $($near.pedidos) pedidos com mais detalhe   ·   prioridade $(if($near.ativa){'ativa'}else{'em espera'}) na última leitura"
        }
        if($req.fsrNativeS -eq 1){'Teste de FSR Native AA permitido em 1080p no perfil Series S.'}
        if($req.nucleos){"Distribuição experimental de núcleos pedida   ·   $(if($req.nucleos -ceq 'mais-fps'){'Mais FPS'}else{'Equilibrado'})"}
        if($req.fsrPacing -ceq 'recuperar'){'Cadência experimental solicitada para a geração FSR 2×.'}
        if($req.fsrVersion -in '4','3.1'){
            $image+=" (preferência FSR $($req.fsrVersion))"
            if($summary.escolhaFsr.selecao -eq 'automatic'){'A AMD não ofereceu a versão pedida. O motor usou a seleção automática.'}
            elseif($summary.escolhaFsr.selecao -eq 'retry'){'A versão escolhida não iniciou. O motor tentou novamente no modo automático.'}
        }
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
            if($summary.usoDeCPU){
                $c=$summary.usoDeCPU
                "Tempo médio de CPU   $($c.total)% em uso   ·   jogo $($c.jogo)%   ·   outros $($c.outros)%"
                "Carga do sistema   $($c.amostras) leituras em $($c.segundos) s. Para comparar, repita a cena com os mesmos aplicativos abertos."
            }
            if($summary.memoriaDeVideo){
                $m=$summary.memoriaDeVideo
                "VRAM   $($m.picoMiB) MiB no pico   ·   Windows ofereceu $($m.orcamentoNoPicoMiB) MiB nesse instante"
                if($summary.memoriaDoMotor -and $summary.limiteConfirmadoMiB){
                    $m=$summary.memoriaDoMotor
                    "Teto confirmado pelo motor   $($summary.limiteConfirmadoMiB) MiB   ·   vale o menor orçamento entre o teto e o Windows"
                }elseif($summary.limiteVramMiB){
                    'Teto manual sem confirmação. As leituras abaixo usam o orçamento do Windows.'
                }
                "Orçamento mínimo   $($m.menorOrcamentoMiB) MiB   ·   menor margem $($m.menorFolgaMiB) MiB"
                "Leituras de memória   $($m.amostras) em jogo   ·   $($m.pertoDoLimite) entre 90 e 100%   ·   $($m.acimaDoLimite) acima de 100%"
            }elseif($eff.vram_mib -gt 0 -and $eff.budget_mib -gt 0){"Vídeo   $($eff.vram_mib) MiB na leitura   ·   orçamento do Windows de $($eff.budget_mib) MiB"}
        }else{'Recursos efetivos ainda sem confirmação do motor.'}
        if($summary.primeiroPlano -gt 0 -and ($summary.segundoPlano -or $summary.focoIndefinido)){
            "Foco   $($summary.primeiroPlano) em primeiro plano   ·   $($summary.segundoPlano+$summary.focoIndefinido) fora do cálculo"
        }elseif(!$summary.primeiroPlano -and ($summary.segundoPlano -or $summary.focoIndefinido)){
            if($summary.segundoPlano){'Medição em segundo plano. Para comparar, clique na janela do jogo e mantenha a partida em primeiro plano.'}
            else{'Foco instável ou desconhecido. Para comparar, mantenha o jogo em primeiro plano.'}
        }
        if($played -and $req.frame_generation -in '2x','3x','4x'){
            Format-NvidiaPath $summary
            if($summary.limiteDlssInformado){"Maior limite informado pelo Streamline durante a geração   $($summary.limiteDlssInformado)×"}
            if($summary.geracaoMedida){
                "$(Format-GenerationReport $summary.geracaoMedida)   ·   $($summary.geracaoMedida.quadrosBase) quadros de base"
            }
            $inactive=Format-InactiveGeneration $summary
            if($summary.janelasComGeracao){"Geração confirmada   $($summary.quadrosGeradosConfirmados) quadros extras em $($summary.janelasComGeracao) de $($summary.janelas) amostras"}
            elseif($inactive){$inactive}
            elseif(!$summary.segundoPlano -or $summary.primeiroPlano){'Geração sem confirmação. Verifique se o jogo está em primeiro plano e se a placa e o driver são compatíveis.'}
            else{'A geração pode ser pausada quando o jogo fica em segundo plano.'}
        }
        if($summary.foraDaCampanha){"Fora da campanha ou em transição   ·   $($summary.foraDaCampanha) amostras excluídas"}
        if($summary.cenaIndefinida){"Estado da campanha indisponível   ·   $($summary.cenaIndefinida) amostras excluídas"}
        if($summary.motor){"Motor escolhido   ·   $(@{novo='padrão';antigo='antigo';continued='novo'}[$summary.motor])"}
        if($summary.universalMFG){'Componente de geração   ·   Universal MFG 1.7.3'}
        if($summary.modsNoHud){
            "Mods no HUD, tela $($summary.modsNoHud.tela)   ·   $(@{funcionou='O HUD do jogo os executou. Confira se apareceram na tela.';adicionado='Entregues ao jogo, mas o HUD não chegou a executá-los.';recusado='O HUD do jogo não aceitou a alteração.';'sem-hud'='O HUD esperado não foi carregado nesta partida.'}[$summary.modsNoHud.resultado])"
        }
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
        elseif($summary.encerramento -eq 'erro' -and ($summary.falhaGraficaLocal -or (Test-DeviceExit $summary.codigoDeSaida))){Get-DeviceExitNote}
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
function ConvertTo-SessionJson($summary,$Machine=$null) {
    if(!$summary){throw 'Jogue uma partida antes de exportar.'}
    $export=$summary.PSObject.Copy()
    # A prévia e o arquivo compartilhado preservam os campos já informados ao jogador.
    $export.PSObject.Properties.Remove('falhaGraficaLocal')
    $export.PSObject.Properties.Remove('indiceDeAberturaLocal')
    if($Machine -and $summary.gpu -eq $Machine.GPU -and $summary.driver -eq $Machine.Driver){
        $export | Add-Member -NotePropertyName pcAtual -NotePropertyValue (Get-SharedSpecs $Machine)
    }
    return ($export | ConvertTo-Json -Depth 6)
}
function Export-SessionSummary($summary,[string]$path,$Machine=$null) {
    $txt=ConvertTo-SessionJson $summary $Machine
    [IO.File]::WriteAllText($path,$txt,[Text.UTF8Encoding]::new($false))
}

# Uma troca de GPU/driver, mod ou configuração invalida a comparação.
function Test-SampleMatch($sample,$cfg){
    $g=$sample.GPU
    if(!$sample.Valid -or $g.fallback -ne 'no' -or (($g.focus -or $g.gameplay) -and $g.focus -ne 'active')){return $false}
    if($cfg.upscaler -cin 'dlss','fsr' -and $cfg.upscaler_mode -ceq 'native'){
        if(!(Test-PairedAA $g) -or $g.scale_req -cne $cfg.upscaler -or !$cfg.resolution -or
           $g.output -cne $cfg.resolution -or $g.render -cne $g.output){return $false}
        if($cfg.console -ceq 'series-s' -and $cfg.upscaler -ceq 'fsr' -and
           (!$cfg.fsrNativeS -or $g.output -cne '1920x1080')){return $false}
    }
    if($cfg.fsrVersion -eq 1 -and ($g.scale -ne 'fsr' -or $g.scale_ver -notmatch '^4\.')){return $false}
    if($cfg.fsrVersion -eq 2 -and ($g.scale -ne 'fsr' -or $g.scale_ver -notmatch '^3\.1(?:\.|$)')){return $false}
    if($cfg.upscaler -eq 'off'){
        if($g.scale_req -ne 'off' -or $g.scale -notin 'off','unknown'){return $false}
    }elseif($cfg.upscaler -in 'fsr','dlss','xess' -and $g.scale -ne $cfg.upscaler){return $false}
    if($cfg.frame_generation -eq 'off'){
        if($g.fg_req -ne 'off' -or $g.fg -ne 'off'){return $false}
    }elseif($cfg.frame_generation -in '2x','3x','4x'){
        if($g.fg_extra_req -ne ([int]($cfg.frame_generation.Substring(0,1))-1)){return $false}
        if($cfg.frame_generator -eq 'default'){
            if($cfg.frame_generation -ne '2x' -or $g.fg_req -ne 'auto' -or $g.fg -notin 'dlss','fsr'){return $false}
        }elseif($g.fg -ne $cfg.frame_generator -or $g.fg_req -ne $cfg.frame_generator){return $false}
    }
    if($cfg.reflex -in 'on','boost' -and $g.reflex -ne $cfg.reflex){return $false}
    if($cfg.antilag -and $g.antilag -ne 'on'){return $false}
    if($g.output -and $cfg.resolution -and $g.output -ne $cfg.resolution){return $false}
    return $true
}
function Get-TestResult($meta,$cfg,$rows,[bool]$complete,[hashtable]$defaults) {
    if($meta.scenario -cnotin 'base','quality','fg' -or $meta.mods -or !$meta.record -or !$complete){return}
    if($cfg.console -ne 'series-s' -or $cfg.resolution -ne '1920x1080' -or $cfg.engine -ne '1' -or $cfg.antilag -or $cfg.pipelineMode -or $cfg.fsrNativeS -or $cfg.fsrPacing -or $cfg.fsrVersion -or $cfg.cardMiB -or $cfg.streamMiB -or $cfg.frame_rate -ne 'default'){return}
    if($meta.scenario -eq 'base'){
        if($cfg.upscaler -ne 'off'){return}
    }elseif($cfg.upscaler -notin 'dlss','fsr' -or $cfg.upscaler_mode -ne 'quality'){return}
    if($meta.scenario -eq 'fg'){
        if($cfg.frame_generation -ne '2x' -or $cfg.frame_generator -notin 'dlss','fsr','default'){return}
    }elseif($cfg.frame_generation -ne 'off'){return}
    foreach($k in $defaults.Keys){
        if($k -in 'upscaler','upscaler_mode','frame_rate','frame_generator','frame_generation'){continue}
        $want=if($k -in 'frame_warp','reflex','neural_rendering','ray_reconstruction','hdr'){'off'}else{$defaults[$k]}
        if($cfg[$k] -cne $want){return}
    }
    $use=@($rows | Where-Object { $_.Presented -gt 0 -and ($meta.scenario -ne 'fg' -or $_.GPU.generated -gt 0) -and (Test-SampleMatch $_ $cfg)})
    if($use.Count -lt 6){return}
    if($meta.scenario -eq 'fg' -and $cfg.frame_generator -eq 'default'){
        if(@($use|Where-Object {$_.GPU.fg -ne $use[0].GPU.fg}).Count){return}
    }
    $seconds=($use|Measure-Object Seconds -Sum).Sum
    [pscustomobject][ordered]@{
        teste=$meta.scenario
        imagem=$cfg.upscaler
        geracao=if($meta.scenario -eq 'fg'){$use[0].GPU.fg}else{'off'}
        janelas=$use.Count
        segundos=[math]::Round($seconds,2)
        usoDeCPU=Get-CpuReport $use
        memoriaDeVideo=Get-VideoMemoryReport $use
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
        $actual=Get-ReportedAdapter $header
        if((Get-AdapterMatch $actual $meta) -ne 'confere'){continue}
        $outputSize=Get-OutputSize $header
        if(!$outputSize -or ($meta.resolution -and $meta.resolution -ne $outputSize)){continue}
        $cfg=Read-IniMap "$folder\$id.ini"
        $cfg.resolution=$outputSize
        $cfg.console=if(Test-Path "$folder\$id.console"){[IO.File]::ReadAllText("$folder\$id.console")}else{'series-s'}
        $cfg.engine=$id.Substring($id.Length-1)
        $cfg.antilag=[bool]$meta.antilag
        $cfg.motor=if($meta.motor -cin 'novo','continued'){$meta.motor}else{'antigo'}
        $cfg.pipelineMode=[int]$meta.pipelineMode
        $cfg.fsrNativeS=[int]($meta.fsrNativeS -is [int] -and $meta.fsrNativeS -eq 1 -and $cfg.console -ceq 'series-s')
        $cfg.fsrPacing=[int]($meta.fsrPacing -is [int] -and $meta.fsrPacing -eq 1)
        $cfg.nucleos=if($meta.nucleos -is [int] -and $meta.nucleos -in 1,2){$meta.nucleos}else{0}
        $cfg.fsrVersion=if($meta.fsrVersion -is [int] -and $meta.fsrVersion -in 1,2 -and $cfg.upscaler -eq 'fsr'){$meta.fsrVersion}else{0}
        $cfg.cardMiB=[int]$meta.cardMiB
        $cfg.streamMiB=[int]$meta.streamMiB
        $state=@{requireScene=$meta.tracking -eq 2}
        $rows=@(Read-SessionWindows $f.FullName "$folder\$id.csv" ([bool]$meta.record) $state)
        Confirm-SessionExit "$folder\$id" $meta $state
        if($f.Name -eq 'jogo.log'){$summary=Get-SessionSummary $homeDir $id -windows $rows -state $state}
        $complete=$state.exit -in 'concluida','prazo'
        if(!$complete -or $state.profileChanged -or $meta.rp){continue}
        if($meta.scenario -cin 'base','quality','fg' -and !$tests.Contains($meta.scenario)){
            $result=Get-TestResult $meta $cfg $rows $complete $defaults
            if($result){$tests[$meta.scenario]=$result}
        }
        # A different automatic provider may be picked at the next launch.
        # Keep its result in the test list but do not blend it with predictions.
        if($cfg.frame_generator -eq 'default' -and $cfg.frame_generation -eq '2x'){continue}
        $samples=@($rows | Where-Object {Test-SampleMatch $_ $cfg})
        $fps=@($samples|ForEach-Object FPS)
        if($fps.Count -lt 6){continue}
        $presented=@($samples|Where-Object {$_.Presented -gt 0 -and ($cfg.frame_generation -notin '2x','3x','4x' -or $_.GPU.generated -gt 0)}|ForEach-Object Presented)
        $history+=@{config=$cfg;fps=$fps;scenario=$meta.scenario;presented=$presented}
    }
    if(!$summary){$summary=Get-SessionSummary $homeDir}
    if($summary -and $summary.gpu -eq $gpu.Name -and $summary.versao -eq $version -and $summary.driver -eq $gpu.Driver -and $summary.adaptador -eq 'confere'){
        $summary | Add-Member -NotePropertyName testes -NotePropertyValue @($tests.Values)
    }
    [pscustomobject]@{Summary=$summary;History=$history;Tests=$tests}
}
