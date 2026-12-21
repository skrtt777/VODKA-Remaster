# A interface e os filtros são exercitados com dados artificiais, sem chamar o jogo.
$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
. "$repo\Diagnostico.ps1"
. "$repo\Previsao.ps1"
function Check($pass,$message){if(!$pass){throw $message}}
$root=Join-Path ([IO.Path]::GetTempPath()) ('DV-History-'+[guid]::NewGuid().ToString('N'))
$gpu=[pscustomobject]@{Name='AMD Radeon RX 7600';Driver='35.0.1.2'}
try{
    [void][IO.Directory]::CreateDirectory("$root\resultados")
    Copy-Item "$repo\Padrao" $root -Recurse
    Copy-Item "$repo\versao.txt" $root
    $version=[IO.File]::ReadAllText("$root\versao.txt").Trim()
    $n=0
    foreach($kind in 'base','quality','fg'){
        $n++
        $id="20261221-10000$n-012-modo1"
        $prefix="$root\resultados\$id"
        $path=if($n -eq 3){"$root\jogo.log"}else{"$prefix.log"}
        $meta=@{scenario=$kind;version=$version;gpu=$gpu.Name;driver=$gpu.Driver;record=$true;mods=$false;private='segredo'}
        [IO.File]::WriteAllText("$prefix.json",($meta|ConvertTo-Json))
        [IO.File]::WriteAllText("$prefix.console",'series-s')
        $ini=Read-IniMap "$repo\Padrao\settings.ini"
        foreach($item in 'reflex','frame_warp','neural_rendering','hdr','ray_reconstruction'){$ini[$item]='off'}
        $ini.frame_rate='default'
        $ini.upscaler=if($n -eq 1){'off'}else{'fsr'}
        $ini.frame_generation=if($n -eq 3){'2x'}else{'off'}
        $ini.frame_generator='fsr'
        [IO.File]::WriteAllLines("$prefix.ini",[string[]]@($ini.Keys|ForEach-Object {"$_ = $($ini[$_])"}))
        $fg=if($n -eq 3){'fsr'}else{'off'}
        $more=if($n -eq 3){1}else{0}
        $header="selected hardware adapter name=$($gpu.Name) luid=segredo driver_umd=35.0.1.2 local=C:\segredo`ndisplay: the mode reported to the title width=3840 height=2160`nswap chain: presenting to a window width=1920 height=1080 format=28"
        $rows=foreach($batch in 1..7){
            "DIMAS_GPU_V1 scale_req=$($ini.upscaler) scale=$($ini.upscaler) fg_req=$fg fg=$fg fg_extra_req=$more reflex=off generated=$($more*200) output=1920x1080 base_fps=40.0 present_fps=$((1+$more)*40).0 fallback=no batch=$batch frames=200 intervals=200 p50_ms=22.5 p95_ms=24.0 p99_ms=39.0 window_ms=5000.0 min_draws=3200 dropped=0 making=0 over50=1 over100=0"
        }
        [IO.File]::WriteAllText($path,($header+"`n"+($rows -join "`n")+"`ntitle: ending (window closed)`n"))
        [IO.File]::WriteAllText("$prefix.csv",("batch,interval_us`n"+((1..7|ForEach-Object {"$_,25000`n"*200}) -join '')))
    }
    [IO.File]::WriteAllText("$root\ultima.txt",$id)
    $openLog=[IO.File]::Open($path,'Open','ReadWrite','ReadWrite')
    $openCsv=[IO.File]::Open("$prefix.csv",'Open','ReadWrite','ReadWrite')
    try{$first=Get-RecentSessions $root $gpu}finally{$openLog.Dispose();$openCsv.Dispose()}
    Check ($first.Summary.resolucao -eq '1920x1080') 'Confundiu modo informado ao console com a saída real'
    Check ($first.History.Count -eq 3 -and $first.Tests.Count -eq 3) 'Perfis ausentes'
    Check ($first.Tests.fg.fpsSaidaMotor -eq 80 -and $first.Tests.fg.fpsBase -eq 40 -and $first.Tests.fg.janelas -eq 6) 'Contagem FG'
    Check ($first.Summary.testes.Count -eq 3) 'Resumo incompleto'
    Check ((Format-TestResults $first.Tests) -match '40 base   /   80 saída') 'Resumo de testes'
    Export-SessionSummary $first.Summary "$root\export.json"
    Check (([IO.File]::ReadAllText("$root\export.json")) -notmatch 'segredo|luid=|"luid"|C:\\') 'Informação privada'
    $profile=($first.History | Where-Object scenario -eq 'fg').config.Clone()
    $prediction=Get-Forecast @{GPU=$gpu.Name;History=$first.History} $profile
    Check ($prediction.real -eq '40' -and $prediction.generated -eq '80' -and $prediction.genLabel -eq 'FPS de saída') 'Calibração FG'
    $withMods=Get-Forecast @{GPU=$gpu.Name;History=$first.History} $profile -WithMods
    Check ($withMods.note -match 'sem o efeito dos mods' -and $withMods.genLabel -eq 'FG teórico') 'Estimativa de mods usou sessão limpa como medida'
    $profile.frame_generation='off'
    $profile.resolution='2560x1440'
    $prediction=Get-Forecast @{GPU=$gpu.Name;History=$first.History} $profile
    Check ($prediction.genLabel -ne 'FPS de saída' -and $prediction.note -match 'Projeção') 'Mistura de perfis'
    $data=[IO.File]::ReadAllText($path)
    $foreground=$data.Replace('over100=0','over100=0 focus=active')+"`ngame save: accepted update queue drained`n"
    [IO.File]::WriteAllText($path,$foreground)
    $ok=Get-RecentSessions $root $gpu
    Check ($ok.Summary.primeiroPlano -eq 6 -and $ok.Summary.filaDeSavesConcluida -and $ok.Summary.janelasComGeracao -eq 6 -and $ok.Summary.quadrosGeradosConfirmados -eq 1200) 'Contagem em foco e fila de gravações'
    Check ($ok.Tests.fg -and (Format-TestResults $ok.Tests) -match 'Qualidade FSR' -and (Format-SessionSummary $ok.Summary) -match '1200 quadros extras') 'Nome do provedor na comparação e contagem de geração'
    Check ($null -eq $ok.Summary.atividadeDeSaves) 'Sessão antiga não tem contadores de save'
    $event='INFO DIMAS_SAVE_V1 commits=3 archive_commits=1 archive_reads=2 failures=0'
    Check (!(Read-SaveActivity ($event+' caminho=segredo'))) 'Linha de save com dados a mais'
    Check (!(Read-SaveActivity ($event.Replace('commits=3','commits=0')))) 'Contagem de campanha acima do total'
    Check (!(Read-SaveActivity ($event.Replace('reads=2','reads=-1')))) 'Leitura de campanha negativa'
    [IO.File]::WriteAllText($path,$foreground.Replace('game save:',"$event`ngame save:"))
    $saved=Get-RecentSessions $root $gpu
    $counts=$saved.Summary.atividadeDeSaves
    Check ($counts.gravacoes -eq 3 -and $counts.gravacoesDaCampanha -eq 1 -and $counts.leiturasDaCampanha -eq 2 -and $saved.Tests.fg) 'Contadores privados do motor'
    Check ((Format-SessionSummary $saved.Summary) -match 'Gravações concluídas 1') 'Detalhes da gravação'
    [IO.File]::WriteAllText($path,$foreground+"`n"+$event.Replace('archive_commits=1','archive_commits=0'))
    $zero=Get-RecentSessions $root $gpu
    Check ((Format-SessionSummary $zero.Summary) -match 'Nenhuma gravação de campanha confirmada') 'Perfil gravado sem save de campanha'
    [IO.File]::WriteAllText($path,$event.Replace('failures=0','failures=1')+"`n"+$foreground)
    $badSave=Get-RecentSessions $root $gpu
    Check ($badSave.Summary.encerramento -eq 'gravacao' -and $badSave.Summary.atividadeDeSaves.falhas -eq 1 -and !$badSave.Tests.fg) 'Erro de gravação ignorado'
    $metaFile=[IO.File]::ReadAllText("$prefix.json")
    $tracked=$metaFile|ConvertFrom-Json
    $tracked | Add-Member -NotePropertyName tracking -NotePropertyValue 1
    [IO.File]::WriteAllText("$prefix.json",($tracked|ConvertTo-Json))
    [IO.File]::WriteAllText($path,$foreground.Replace('game save:',"$event`ngame save:"))
    foreach($code in @('','1','-1073741819','0abc','000','2447483648','0')){
        [IO.File]::WriteAllText("$prefix.exit",$code)
        $t=Get-RecentSessions $root $gpu
        Check ($t.Summary.encerramentoConfirmado -eq ($code -ceq '0')) "Código de saída aceito incorretamente $code"
        if($code -ceq '0'){Check ($t.Tests.fg -and $t.Summary.codigoDeSaida -eq 0) 'Saída confirmada ausente'}
        else{Check (!$t.Tests.fg) "Código de saída incorreto na comparação $code"}
    }
    [IO.File]::WriteAllText($path,$foreground)
    Check (!(Get-RecentSessions $root $gpu).Tests.fg) 'Saída sem confirmação do motor'
    $tracked.tracking=2
    [IO.File]::WriteAllText("$prefix.json",($tracked|ConvertTo-Json))
    $qualified=$foreground.Replace('game save:',"$event`ngame save:").Replace('focus=active','focus=active gameplay=playing')
    [IO.File]::WriteAllText($path,$qualified)
    $verified=Get-RecentSessions $root $gpu
    Check ($verified.Summary.adaptador -eq 'confere' -and $verified.Tests.fg) 'Adaptador em jogo'
    foreach($mismatch in @(@('35.0.1.2','35.0.1.3','driver'),@('35.0.1.2','unknown','desconhecido'),@('RX 7600','RX 7700','placa'))){
        $changed=$qualified.Replace($mismatch[0],$mismatch[1])
        [IO.File]::WriteAllText($path,$changed+"`ndriver_umd=35.0.1.2 outro_adaptador=1")
        $session=Get-RecentSessions $root $gpu
        Check ($session.Summary.adaptador -eq $mismatch[2] -and !$session.Tests.fg -and $session.History.Count -eq 2) "Referência incorreta $($mismatch[2])"
        Check ($session.Summary.medianaFPS -eq 40 -and (Format-SessionSummary $session.Summary) -match 'fora das estimativas') 'Medição deve permanecer visível'
    }
    [IO.File]::WriteAllText($path,$qualified+"`nINFO DIMAS_SETTINGS_V1 live_profile_changed=1")
    $changed=Get-RecentSessions $root $gpu
    Check ($changed.Summary.perfilAlteradoDuranteJogo -and $changed.Summary.medianaFPS -eq 40 -and $changed.Summary.encerramentoConfirmado) 'Preservar medição mista'
    Check ($changed.History.Count -eq 2 -and !$changed.Tests.fg -and (Format-SessionSummary $changed.Summary) -match 'mais de uma configuração') 'Perfil misto entrou na previsão'
    foreach($token in 'focus=active','gameplay=playing'){
        [IO.File]::WriteAllText($path,$qualified.Replace($token,''))
        $session=Get-RecentSessions $root $gpu
        Check (!$session.Tests.fg -and $session.History.Count -eq 2) "Partida com $token ausente"
    }
    [IO.File]::Delete("$prefix.exit")
    [IO.File]::WriteAllText("$prefix.json",$metaFile)
    foreach($status in 'background','unknown','mixed'){
        [IO.File]::WriteAllText($path,$foreground.Replace('focus=active',"focus=$status"))
        $bg=Get-RecentSessions $root $gpu
        Check (!$bg.Tests.fg -and $bg.History.Count -eq 2 -and $bg.Summary.medianaFPS -eq 40 -and (Format-SessionSummary $bg.Summary) -match 'primeiro plano') "Sessão sem foco usada no histórico $status"
    }
    $last='DIMAS_GPU_V1 '+(($rows[-1] -split 'DIMAS_GPU_V1 ')[1]).Replace('batch=7','batch=8').Replace('40.0 present_fps=80.0','10.0 present_fps=20.0')+' focus=background'
    [IO.File]::WriteAllText($path,$foreground.Replace('title: ending',"$last`ntitle: ending"))
    $origTrace=[IO.File]::ReadAllText("$prefix.csv")
    [IO.File]::AppendAllText("$prefix.csv","8,25000`n"*200)
    $mixed=Get-RecentSessions $root $gpu
    Check ($mixed.Tests.fg.janelas -eq 6 -and $mixed.Summary.segundoPlano -eq 1 -and $mixed.Summary.ultimaEmJogo.base_fps -eq 40 -and $mixed.Summary.ultimaJanela.base_fps -eq 10) 'Alt-Tab ao sair da partida'
    [IO.File]::WriteAllText("$prefix.csv",$origTrace)
    foreach($case in @(@('over50=1','over50=201'),@('generated=200','generated=0'),@('fg=fsr','fg=off'),@('title: ending','fatal error'),@('fallback=no','fallback=yes'),@('output=1920x1080','output=1920x1200'))){
        [IO.File]::WriteAllText($path,$data.Replace($case[0],$case[1]))
        Check (!(Get-RecentSessions $root $gpu).Tests.fg) "Teste inválido aceito $($case[1])"
    }
    # Um problema grave pode sair das 100 últimas linhas muito antes do fechamento.
    foreach($cause in 'game save: shutdown grace expired','game save: console close timed out','game save: operation failed','DXGI_ERROR_DEVICE_REMOVED'){
        [IO.File]::WriteAllText($path,$cause+"`n"+("outros eventos de renderização`n"*1300)+$data)
        $failed=Get-RecentSessions $root $gpu
        $expected=if($cause.StartsWith('game save')){'gravacao'}else{'erro'}
        Check ($failed.Summary.encerramento -eq $expected -and !$failed.Summary.encerramentoConfirmado -and !$failed.Tests.fg) "Falha anterior à suspensão ignorada $cause"
        if($expected -eq 'gravacao'){Check ((Format-SessionSummary $failed.Summary) -match 'problema com os saves') 'Aviso de gravação'}
    }
    $noise="evento comum de apresentação`n"*1600
    [IO.File]::WriteAllText($path,$data+$noise)
    $parsed=Get-RecentSessions $root $gpu
    Check ($parsed.Tests.fg.fpsSaidaMotor -eq 80 -and $parsed.Summary.encerramento -eq 'concluida') 'Leitura de sessão longa'
    $fields='scale=dlss scale_ver=4.1.2 fg=fsr base_fps=39.88 present_fps=78.2 generated=200 min_draws=4231 budget_mib=6000 reflex=on over50=4 fg_ver=1.2.3.4 output=1920x1080 segredo=sim vram_mib=9999999999 draws=malformado'
    $parsed=ConvertFrom-GpuLine $fields
    Check ($parsed.Count -eq 12 -and $parsed.base_fps -eq 39.88 -and !$parsed.segredo -and !$parsed.vram_mib -and !$parsed.draws) 'Filtro da telemetria'
    if(Initialize-TraceReader){
        $fast=[DimasVodka.SessionReaderV3]::Parse($fields,$script:gpuPattern)
        Check ($parsed.Count -eq $fast.Count) 'Tamanho da leitura .NET'
        foreach($key in $parsed.Keys){Check ($fast[$key] -ceq $parsed[$key]) "Leitura .NET $key"}
    }
    [IO.File]::WriteAllText($path,$data)
    $meta.mods=$true
    [IO.File]::WriteAllText("$prefix.json",($meta|ConvertTo-Json))
    Check (!(Get-RecentSessions $root $gpu).Tests.fg) 'Mods'
    $big="$root\grande.csv"
    [IO.File]::WriteAllText($big,"batch,interval_us`n"+("1,22000`n"*40000)+("2,10950`n"*10000))
    $longFile=[IO.File]::Open($big,'Open','ReadWrite','ReadWrite')
    try{$index=Read-TraceIndex $big}finally{$longFile.Dispose()}
    Check ($index[1] -eq 40000 -and $index[2] -eq 10000) 'Lotes longos'
    [IO.File]::AppendAllText($big,"1,7000`n")
    Check ($null -eq (Read-TraceIndex $big)) 'Lote fora de ordem'
    $gpu.Driver='35.0.2.3'
    Check (!(Get-RecentSessions $root $gpu).Tests.Count) 'Driver trocado'
    'Testes comum, qualidade e FG, histórico, substituição, driver e relatório local OK'
}finally{
    if([IO.Directory]::Exists($root) -and [IO.Path]::GetDirectoryName($root) -eq [IO.Path]::GetTempPath().TrimEnd('\') -and [IO.Path]::GetFileName($root) -match '^DV-History-[0-9a-f]{32}$'){Remove-Item -LiteralPath $root -Recurse -Force}
}
