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
    $events=@(
        '2026-12-21T23:59:59.950000Z  INFO vodka: Dimas Vodka 1.0.0 build="teste-local"',
        '2026-12-21T23:59:59.960000Z  INFO larp_gpu::pipeline::make: pipelines: earlier runs selective=true deferred_quads=123 their_target_sets=7',
        '2026-12-22T00:00:02.744000Z  INFO larp_gpu::pipeline::blobs: pipelines: startup cache reuse checkpoint="startup" shader_hits=100 shader_misses=8 shader_store_failures=1 made_without=4 write_failed=2',
        '2026-12-22T00:00:02.750000Z  INFO larp_gpu::pipeline::make: pipelines: startup queue drained, switching to steady workers made=521'
    )
    $first="$root\\teste-fila.log"
    $state=@{}
    [IO.File]::WriteAllLines($first,[string[]]$events)
    $null=Read-SessionWindows $first '' $false $state
    $result=$state.startup
    Check ($result.segundosAteFilaPronta -eq 2.8 -and $result.traducoesNovas -eq 8 -and $result.pipelinesPreparados -eq 521 -and $result.acertosDeShader -eq 100 -and $result.pipelinesSemCache -eq 4) 'Fila inicial passando da meia-noite'
    Check ($result.variacoesAdiadas -eq 123 -and $result.falhasDeGravacaoNoCache -eq 3) 'Seletivo e erros de gravação do cache'
    Check (($result|ConvertTo-Json) -notmatch '2026|teste-local|larp|T00') 'Sem datas e dados brutos no preparo'
    $baseReport=[pscustomobject]@{preparoInicial=$result;codigoDeSaida=0}
    Check ((Format-SessionSummary $baseReport) -match 'pronta em 2,8 s[\s\S]*8 traduções novas[\s\S]*123 variações[\s\S]*Falhas ao gravar') 'Resumo do preparo legível'
    $source=$events -join [Environment]::NewLine
    [IO.File]::WriteAllText($first,$source.Replace('selective=true','selective=false'))
    $null=Read-SessionWindows $first '' $false $state
    Check ($state.startup -and $null -eq $state.startup.variacoesAdiadas) 'Padrão sem contagem de adiamento'
    foreach($bad in @(
        $source.Replace('shader_hits=100','shader_hits=-1'),
        $source.Replace('shader_hits=100','shader_hits=1 shader_hits=2'),
        $source.Replace('made=521','made=9999999999'),
        $source.Replace('00:00:02.750000Z','00:00:01.000000Z'),
        $source.Replace('00:00:02.750000Z','05:00:01.000000Z'),
        $source.Replace('2026-12-21T23','2026-02-30T23'),
        $source.Replace('startup cache reuse',''),
        ($source+[Environment]::NewLine+$events[3])
    )){
        [IO.File]::WriteAllText($first,$bad)
        $null=Read-SessionWindows $first '' $false $state
        Check (!$state.startup) 'Recusar dados da fila de abertura ausentes, repetidos ou inconsistentes'
    }
    foreach($value in 0,135,501){
        [IO.File]::WriteAllText($first,"$source skipped_with_blob=501 manifest_skipped=$value")
        $null=Read-SessionWindows $first '' $false $state
        Check ($null -ne $state.localIndex -and $state.localIndex -eq $value) 'Índice de abertura sem contagem válida'
        $view=[pscustomobject]@{preparoInicial=$state.startup;indiceDeAberturaLocal=$state.localIndex;codigoDeSaida=0}
        $hint=Format-SessionSummary $view
        if($value){Check ($hint -match "Índice local.*$value") 'Abertura com índice'}
        else{Check ($hint -match 'sem usar o índice rápido') 'Abertura sem atalhos do índice'}
        $public=ConvertTo-SessionJson $view
        Check ($public -notmatch 'indiceDeAberturaLocal|manifest_skipped|skipped_with_blob' -and $view.indiceDeAberturaLocal -eq $value) 'Indicador local na exportação ou ausente na tela'
    }
    foreach($fields in '','manifest_skipped=1','skipped_with_blob=15','skipped_with_blob=0 manifest_skipped=0','skipped_with_blob=1 manifest_skipped=2','skipped_with_blob=522 manifest_skipped=22','skipped_with_blob=1 manifest_skipped=-1','skipped_with_blob=1 manifest_skipped=1 manifest_skipped=1','skipped_with_blob=1 manifest_skipped=0x5','skipped_with_blob=2 manifest_skipped= manifest_skipped=2'){
        [IO.File]::WriteAllText($first,"$source $fields")
        $null=Read-SessionWindows $first '' $false $state
        Check ($state.startup -and $null -eq $state.localIndex) 'Índice ausente ou inválido afetou o diagnóstico'
    }
    $amdLines=@(
        'INFO DIMAS_FSR_V1 preference=4 selection=automatic',
        'INFO DIMAS_NEAR_V1 active=1 requests=27',
        'INFO DIMAS_NEAR_V1 active=0 requests=43',
        'INFO DIMAS_FSR_V1 preference=4 selection=automatic segredo=nome',
        'INFO DIMAS_NEAR_V1 active=1 requests=99999999999999999',
        'INFO DLSS frame generation: running status=0x0 presented_each=1 most_generated=3 hudless=true',
        'INFO DLSS frame generation: running status=0x0 presented_each=2 most_generated=1 hudless=true',
        'INFO DLSS frame generation: running status=0x8 presented_each=4 most_generated=3 hudless=false'
    )
    [IO.File]::WriteAllLines($first,$amdLines)
    $null=Read-SessionWindows $first '' $false $state
    Check (!$state.near.ativa -and $state.near.pedidos -eq 43 -and $state.fsr.preferencia -ceq '4' -and $state.fsr.selecao -ceq 'automatic' -and $state.dlssMax -eq 2) 'Somente dados válidos de VRAM, FSR e Streamline'
    [IO.File]::WriteAllText($first,'INFO Sem dados')
    $null=Read-SessionWindows $first '' $false $state
    Check (!$state.near -and !$state.fsr -and !$state.dlssMax) 'Não repetir dados da sessão anterior'
    $match=@{Valid=$true;GPU=@{scale='fsr';scale_ver='3.1.6';fallback='no';focus='active'}}
    $pref=@{upscaler='fsr';fsrVersion=1}
    Check (!(Test-SampleMatch $match $pref)) 'Recusar versão diferente'
    $match.GPU.scale_ver='4.1.2'
    Check (Test-SampleMatch $match $pref) 'Histórico FSR 4'
    $pref.fsrVersion=2
    Check (!(Test-SampleMatch $match $pref)) 'FSR 4 não alimenta teste FSR 3.1'
    $match.GPU.scale_ver='3.1.6'
    Check (Test-SampleMatch $match $pref) 'Histórico FSR 3.1'
    $match.GPU.scale_ver=$null
    Check (!(Test-SampleMatch $match $pref)) 'Sem versão confirmada'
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
    $originalIni=[IO.File]::ReadAllText("$prefix.ini")
    $originalLog=[IO.File]::ReadAllText($path)
    [IO.File]::WriteAllText("$prefix.ini",$originalIni.Replace('frame_generator = fsr','frame_generator = default'))
    foreach($actual in 'dlss','fsr'){
        $autoLog=$originalLog.Replace('fg_req=fsr fg=fsr',"fg_req=auto fg=$actual nvfg=ready")
        [IO.File]::WriteAllText($path,$autoLog)
        $autoSessions=Get-RecentSessions $root $gpu
        Check ($autoSessions.Tests.fg.geracao -eq $actual -and $autoSessions.History.Count -eq 2) 'O teste deve exibir o gerador usado, sem misturar históricos'
    }
    [IO.File]::WriteAllText($path,$autoLog.Replace('batch=4 ','fg=dlss batch=4 '))
    Check (!(Get-RecentSessions $root $gpu).Tests.fg) 'Descartar o teste com dois geradores'
    [IO.File]::WriteAllText($path,$originalLog)
    [IO.File]::WriteAllText("$prefix.ini",$originalIni)
    Check ((Format-TestResults $first.Tests) -match '40 base   /   80 saída') 'Resumo de testes'
    Export-SessionSummary $first.Summary "$root\export.json"
    Check (([IO.File]::ReadAllText("$root\export.json")) -notmatch 'segredo|luid=|"luid"|C:\\') 'Informação privada'
    $profile=($first.History | Where-Object scenario -eq 'fg').config.Clone()
    $prediction=Get-Forecast @{GPU=$gpu.Name;History=$first.History} $profile
    Check ($prediction.real -eq '40' -and $prediction.generated -eq '80' -and $prediction.genLabel -eq 'FPS de saída') 'Calibração FG'
    $withMods=Get-Forecast @{GPU=$gpu.Name;History=$first.History} $profile -WithMods
    Check ($withMods.note -match 'sem o efeito dos mods' -and $withMods.genLabel -eq 'Com quadros extras') 'Estimativa de mods usou sessão limpa como medida'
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
    $reading=$ok.Summary.geracaoMedida
    Check ($reading.tecnologia -eq 'fsr' -and $reading.quadrosBase -eq 1200 -and $reading.quadrosGerados -eq 1200 -and $reading.extrasPorCem -eq 100) 'Amostra real sem multiplicação teórica'
    $series=@(foreach($n in 1..6){
        $g=@{fg='fsr';fg_req='fsr';fg_ver='3.1.6';fg_extra_req=1;focus='active';fallback='no';frames=200;generated=175}
        [pscustomobject]@{Valid=$true;GPU=$g;Presented=75.0}
    })
    $series[2].GPU.generated=0
    $series[2].GPU.frames=80
    $series[2].Presented=16.0
    $reading=Get-GenerationReport $series
    Check ($reading.quadrosGerados -eq 875 -and $reading.quadrosBase -eq 1080 -and $reading.extrasPorCem -eq 81 -and (Format-GenerationReport $reading) -match 'FSR 3.1.6') 'Ponderar pela base e incluir janelas sem quadro extra'
    Check (!(Get-GenerationReport $series[0..3])) 'Poucas janelas'
    foreach($row in $series){$row.GPU.fg_req='auto';$row.GPU.nvfg='gpu'}
    $brief=[pscustomobject]@{gpu='NVIDIA GeForce RTX 3060';geracaoMedida=(Get-GenerationReport $series);primeiroPlano=5;ultimaEmJogo=$series[0].GPU;janelasComGeracao=5}
    Check ($brief.geracaoMedida.tecnologia -eq 'fsr' -and $brief.geracaoMedida.selecao -eq 'automatica' -and (Format-NvidiaPath $brief) -match 'GPU.*usou FSR') 'O modo automático usou FSR após recusa da GPU'
    $series[2].GPU.fg='dlss'
    Check (!(Get-GenerationReport $series)) 'Duas tecnologias automáticas não podem ser somadas'
    foreach($row in $series){$row.GPU.fg='dlss';$row.GPU.nvfg='compat'}
    $brief.geracaoMedida=Get-GenerationReport $series
    Check ($brief.geracaoMedida.tecnologia -eq 'dlss' -and (Format-NvidiaPath $brief) -match 'camada de compatibilidade') 'Resultado DLSS-G experimental'
    $brief.geracaoMedida=$null;$brief.janelasComGeracao=0
    $brief.ultimaEmJogo.nvfg='scheduling'
    Check ((Format-NvidiaPath $brief) -match 'agendamento') 'Explicar motivo do Streamline'
    $brief.ultimaEmJogo.nvfg='ready'
    Check (!(Format-NvidiaPath $brief)) 'Prontidão não comprova geração'
    $refused=@{primeiroPlano=7;janelasComGeracao=0;ultimaEmJogo=@{fg_req='dlss';fg='off';nvfg='files';reason='fg_unavailable';generated=0}}
    Check ((Format-InactiveGeneration $refused) -match 'sem geração.*não troca para FSR') 'Só DLSS respeita a seleção manual'
    $refused.solicitado=@{frame_generator='dlss';frame_generation='2x'}
    $refused.gpu='NVIDIA GeForce RTX 3060'
    $why=Format-SessionSummary $refused
    Check ($why -match 'Faltam componentes' -and $why -match 'Só DLSS 2×' -and $why -notmatch 'Geração sem confirmação') 'Detalhes da recusa de geração'
    $refused.ultimaEmJogo.generated=$null
    Check (!(Format-InactiveGeneration $refused)) 'Sem contagem não comprovar ausência'
    $refused.ultimaEmJogo.generated=0
    $refused.ultimaEmJogo.fg_req='auto'
    Check ((Format-InactiveGeneration $refused) -match 'sem quadros extras') 'Automático sem gerador'
    $refused.janelasComGeracao=1
    Check (!(Format-InactiveGeneration $refused)) 'Não ocultar quadros gerados em outro trecho'
    $fields=ConvertFrom-GpuLine 'nvfg=compat path=C:\segredo'
    Check ($fields.nvfg -ceq 'compat' -and $fields.Count -eq 1 -and !(ConvertFrom-GpuLine 'nvfg=compatibility').Count) 'Somente enumerações do runtime'
    foreach($row in $series){$row.GPU.fg_req='fsr';$row.GPU.fg='fsr';$row.GPU.nvfg='unused'}

    foreach($case in @(@('generated',$null),@('generated',200.5),@('generated',201),@('generated',-1),@('fg_ver','3.1.5'),@('fg','xess'),@('fg_req','dlss'),@('fallback','yes'),@('focus','background'),@('frames',201.5),@('fg_extra_req',2))){
        $field=$case[0];$old=$series[1].GPU[$field]
        $series[1].GPU[$field]=$case[1]
        Check (!(Get-GenerationReport $series)) "Medição inválida em $field"
        $series[1].GPU[$field]=$old
    }
    $series[1].Presented=$null
    Check (!(Get-GenerationReport $series)) 'Sem saída confirmada'
    $series[1].Presented=75
    foreach($row in $series){$row.GPU.fg='dlss';$row.GPU.fg_req='dlss';$row.GPU.fg_extra_req=3;$row.GPU.fg_ver=$null;$row.GPU.generated=$row.GPU.frames*3}
    Check ((Get-GenerationReport $series).extrasPorCem -eq 300) 'Geração confirmada de três extras na RTX 50'
    foreach($row in $series){$row.GPU.generated=$row.GPU.frames;$row.GPU.fallback='yes';$row.GPU.reason='driver_cap'}
    $reduced=Get-GenerationReport $series
    Check ($reduced.pedido -eq 4 -and $reduced.fatorMedido -eq 2 -and $reduced.limitado -and (Format-GenerationReport $reduced) -match 'Pedido 4×.*Medido 2×') 'Distinguir multiplicador pedido e efetivo'
    $series[0].GPU.reason='fg_unavailable'
    Check (!(Get-GenerationReport $series)) 'Recusa não é redução de multiplicador'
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
    foreach($cause in 'game save: shutdown grace expired','game save: console close timed out','game save: operation failed','DXGI_ERROR_DEVICE_REMOVED','larp: host GPU failure: device removed while checking relay fences','ERROR larp_gpu::host: device removed: motivo do driver'){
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
