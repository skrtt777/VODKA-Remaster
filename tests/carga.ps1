$ErrorActionPreference='Stop'
. (Join-Path (Split-Path $PSScriptRoot -Parent) 'Diagnostico.ps1')
function Assert-Stress($ok,$what){if(!$ok){throw $what}}
$file=[IO.Path]::GetTempFileName()
$trace=[IO.Path]::GetTempFileName()
function New-StressBatch($n,$draw,$fps,$making=0,$dropped=0,$focus='active',$scene='playing',$worst=0){
    return "DIMAS_GPU_V1 batch=$n frames=200 intervals=200 base_fps=$fps present_fps=80 window_ms=5000 p50_ms=25 p95_ms=32 p99_ms=41 draws=$draw min_draws=3000 making=$making dropped=$dropped focus=$focus gameplay=$scene over50=$worst over100=0"
}
try{
    $lines=@(
        New-StressBatch 1 8001 1
        New-StressBatch 2 3900 41
        New-StressBatch 3 5000 30 0 0 'background'
        New-StressBatch 4 7000 15 2 1 'active' 'playing' 1
        New-StressBatch 5 7400 2 0 0 'active' 'inactive'
        New-StressBatch 6 4500 40
        New-StressBatch 7 5000 39
        New-StressBatch 8 6000 35
        New-StressBatch 9 4010 40
        New-StressBatch 10 8000 5 5 20 'active' 'mixed'
        New-StressBatch 11 9200 3 0 0 'mixed'
    )
    [IO.File]::WriteAllLines($file,$lines)
    $values=[Collections.Generic.List[string]]::new()
    $values.Add('batch,interval_us')
    foreach($b in 1..11){
        foreach($i in 1..200){
            $us=if($b -eq 4 -and $i -eq 1){100000}elseif($b -eq 4 -and $i -le 12){40000}elseif($b -in 1,3,5,10,11){500000}else{25000}
            $values.Add("$b,$us")
        }
    }
    [IO.File]::WriteAllLines($trace,$values)
    $windows=@(Read-SessionWindows $file $trace $true)
    $stress=Get-HeavyReport $windows $trace
    Assert-Stress ($stress.janelas -eq 6 -and $stress.intervalos -eq 1200 -and $stress.janelasMaisDensas -eq 2 -and $stress.desenhosMinimos -eq 6000) 'Foco, primeiro lote, exclusão de menus e arredondamento do quinto mais denso'
    Assert-Stress ($stress.fpsBaseDensos -eq 25 -and $stress.fpsBaseMinimo -eq 15 -and $stress.loteMaisLento -eq 4) 'Médias por trecho'
    Assert-Stress ($stress.fpsUmPorCento -eq 22.22 -and $stress.maiorIntervaloMs -eq 100 -and $stress.acimaDe50ms -eq 1) 'Os 12 intervalos mais lentos somam 540 ms'
    Assert-Stress ($stress.janelasEmCompilacao -eq 1 -and $stress.picoEmCompilacao -eq 2 -and $stress.desenhosDescartados -eq 1 -and $stress.janelasComDescartes -eq 1) 'Pipelines, descartes e contadores'
    Assert-Stress (!$windows[3].Valid -and $windows[3].Heavy) 'Não interferir no filtro de calibração'
    Assert-Stress ($null -eq (Get-HeavyReport $windows).fpsUmPorCento) 'Não inventar dados sem CSV'
    Assert-Stress ($null -eq (Get-HeavyReport $windows[0..4] $trace)) 'Amostra insuficiente'
    Assert-Stress ($null -eq $stress.pipelines) 'Sem estimar pedidos de versões anteriores'
    Assert-Stress ($stress.acimaDe33ms -eq 12 -and $null -eq $stress.meta3060) 'Orçamento de tempo em 30 FPS e contagens incompatíveis'
    Assert-Stress ($null -eq (Get-HeavyReport $windows).acimaDe33ms) 'Sem inventar intervalos longos sem CSV'
    function New-GoalBatch($n,$frames,$base,$out,$gen,$mode='fsr',$extra=1,$ms=5000){
        "DIMAS_GPU_V1 batch=$n frames=$frames intervals=$frames window_ms=$ms base_fps=$base present_fps=$out generated=$gen fg=$mode fg_extra_req=$extra p50_ms=24 p95_ms=32 p99_ms=47 draws=5250 min_draws=3050 dropped=0 making=0 over50=0 over100=0 focus=active gameplay=playing"
    }
    $goalLines=@(
        New-GoalBatch 2 150 30 60 150
        New-GoalBatch 3 149 29.8 89.4 298 dlss 2
        New-GoalBatch 4 175 35 59.8 124
        New-GoalBatch 5 175 35 unknown unknown
        New-GoalBatch 6 150 30 60 150 fsr 1 5000.3
        New-GoalBatch 7 300 60 60 0 off 0
        New-GoalBatch 8 175 35 60 122
        New-GoalBatch 9 150 30 60.2 151
        New-GoalBatch 10 150 30 60 150 off
        New-GoalBatch 11 151 30.2 60 149 dlss 1 5000.2
        New-GoalBatch 12 160 32 60.4 141
        New-GoalBatch 13 160 32 60.1 141
    )
    [IO.File]::WriteAllLines($file,$goalLines)
    $goals=(Get-HeavyReport @(Read-SessionWindows $file)).meta3060
    Assert-Stress ($goals.base30 -eq 10 -and $goals.comSaida -eq 7 -and $goals.comGeracao -eq 6) 'Medições incompletas, nativas e inconsistentes continuam separadas'
    Assert-Stress ($goals.base30Saida60 -eq 3 -and $goals.menorSaida -eq 59.8) '30 e 60 no mesmo intervalo, com contagem do apresentador e sem promoção por arredondamento'
    $native=' scale_req=off scale=unknown fg_req=off nr_frames=0 fallback=no render=2560x1440 output=2560x1440 geo_frames=270 size_source=geometry over16=109'
    $readNative=(New-GoalBatch 2 300 60 60 0 off 0)+$native
    $lines60=@(
        $readNative
        ((New-GoalBatch 3 300 60 60 0 off 0 5000.2)+$native)
        ($readNative.Replace('batch=2','batch=4').Replace('render=2560x1440','render=1712x960'))
        ($readNative.Replace('batch=2','batch=5').Replace('geo_frames=270','geo_frames=269'))
        ($readNative.Replace('batch=2','batch=6').Replace('geometry','dispatch'))
        ($readNative.Replace('batch=2','batch=7').Replace('geo_frames=270','geo_frames=305'))
        ($readNative.Replace('batch=2','batch=8').Replace('nr_frames=0','nr_frames=275'))
        ((New-GoalBatch 9 300 60 120 300 dlss 1)+$native.Replace('fg_req=off','fg_req=dlss'))
    )
    [IO.File]::WriteAllLines($file,$lines60)
    $proof=(Get-HeavyReport @(Read-SessionWindows $file)).meta3060
    Assert-Stress ($proof.base60 -eq 7 -and $proof.nativos60 -eq 1 -and $proof.escalaNativa -eq 2 -and $proof.semAmpliacaoEsemGeracao -eq 7) 'Resolucao da cena, cobertura, geracao e arredondamento a 60'
    Assert-Stress ($proof.acimaDe16ms -eq 872 -and $proof.resolucaoNativa -ceq '2560x1440') 'Intervalos acima de 16,67 ms sem CSV'
    $other=(Get-HeavyReport @(Read-SessionWindows $file) -requestedSize '3840x2160').meta3060
    Assert-Stress ($other.nativos60 -eq 0 -and $other.escalaNativa -eq 2 -and $other.foraDaResolucaoAlvo -eq 2) 'Não promover uma saída menor à meta solicitada'
    foreach($filter in 'dlss','fsr'){
        $aa=$readNative.Replace('scale_req=off scale=unknown',"scale_req=$filter scale=$filter aa_req=on aa_frames=300 aa_periods=300").Replace('geometry','paired')
        $iniAA=@{console='series-s';resolution='1920x1080';upscaler=$filter;upscaler_mode='native';frame_generation='off';fsrNativeS=[int]($filter -ceq 'fsr')}
        $obsAA=$aa.Replace('2560x1440','1920x1080')
        $okAA=@{Valid=$true;GPU=(ConvertFrom-GpuLine $obsAA)}
        Assert-Stress (Test-SampleMatch $okAA $iniAA) "Histórico nativo confirmado em $filter"
        foreach($badAA in $obsAA.Replace('aa_req=on','aa_req=off'),$obsAA.Replace('geo_frames=270','geo_frames=269'),$obsAA.Replace('aa_frames=300','aa_frames=269'),$obsAA.Replace('render=1920x1080','render=1280x720'),$obsAA.Replace('paired','dispatch')){
            Assert-Stress (!(Test-SampleMatch @{Valid=$true;GPU=(ConvertFrom-GpuLine $badAA)} $iniAA)) "Não misturar amostras com o perfil nativo de $filter"
        }
        if($filter -ceq 'fsr'){
            $iniAA.fsrNativeS=0
            Assert-Stress (!(Test-SampleMatch $okAA $iniAA)) 'Separar as opções anteriores ao FSR nativo no Series S'
            $iniAA.console='series-x'
            Assert-Stress (Test-SampleMatch $okAA $iniAA) 'FSR nativo no Series X independe da preferência de Series S'
        }
        $rowsAA=@(
            $aa
            $aa.Replace('batch=2','batch=3').Replace('aa_req=on','aa_req=off')
            $aa.Replace('batch=2','batch=4').Replace('paired','geometry')
            $aa.Replace('batch=2','batch=5').Replace('paired','dispatch')
            $aa.Replace('batch=2','batch=6').Replace('render=2560x1440','render=1706x960')
            $aa.Replace('batch=2','batch=7').Replace('fallback=no','fallback=yes')
            $aa.Replace('batch=2','batch=8').Replace("scale=$filter",'scale=unknown')
            $aa.Replace('batch=2','batch=9').Replace('geo_frames=270','geo_frames=269')
            $aa.Replace('batch=2','batch=10').Replace('aa_frames=300','aa_frames=269')
            $aa.Replace('batch=2','batch=11').Replace('aa_periods=300','aa_periods=303')
            $aa.Replace('batch=2','batch=12').Replace('aa_periods=300','aa_periods=302').Replace('aa_frames=300','aa_frames=302')
        )
        [IO.File]::WriteAllLines($file,$rowsAA)
        $v=(Get-HeavyReport @(Read-SessionWindows $file)).meta3060
        Assert-Stress ($v.pedidosAA -eq 10 -and $v.aaNativo -eq 2 -and $v.escalaNativa -eq 2 -and $v.nativos60 -eq 2 -and $v.imagemMedida -eq 'variável') "AA nativo de $filter exige imagem, saída e geometria coincidentes"
    }
    $lines60[0]=$readNative.Replace('over16=109','over16=301').Replace('2560x1440','1920x1080')
    [IO.File]::WriteAllLines($file,$lines60)
    $proof=(Get-HeavyReport @(Read-SessionWindows $file)).meta3060
    Assert-Stress ($null -eq $proof.acimaDe16ms -and $proof.resolucaoNativa -ceq 'variável') 'Descartar total inconsistente e sinalizar troca de resolução'
    Assert-Stress ($null -eq $goals.acimaDe16ms -and !$goals.escalaNativa) 'Relatórios antigos não simulam 60 FPS nativos'
    Assert-Stress ($null -eq $stress.cargaDoPiorTrecho.cpu) 'Sem leitura de CPU no pior trecho'
    $press=@($lines -replace 'batch=4 ', 'batch=4 cpu_total=92.5 cpu_game=57.3 cpu_other=35.2 ')
    [IO.File]::WriteAllLines($file,$press)
    $measured=@(Read-SessionWindows $file $trace $true)
    $worst=(Get-HeavyReport $measured $trace).cargaDoPiorTrecho
    Assert-Stress ($worst.cpu.jogo -eq 57.3 -and $worst.cpu.outros -eq 35.2 -and $worst.desenhosPorQuadro -eq 7000 -and $worst.emCompilacao -eq 2 -and $worst.desenhosDescartados -eq 1) 'CPU, fila e descartes do mesmo trecho com queda'
    Assert-Stress ($null -eq (Get-CpuReport $measured)) 'O pior trecho com descarte continua fora da calibração'
    [IO.File]::WriteAllLines($file,($press -replace 'cpu_other=35.2','cpu_other=15'))
    Assert-Stress ($null -eq (Get-HeavyReport @(Read-SessionWindows $file $trace $true) $trace).cargaDoPiorTrecho.cpu) 'Descartar tempos inconsistentes'
    $withPso=@(foreach($row in $lines){
        $count=[int]($row -match 'batch=4 ')
        "$row indirect_drops=$count early_pso=3 unfinished_pso=$count"
    })
    [IO.File]::WriteAllLines($file,$withPso)
    $flow=(Get-HeavyReport @(Read-SessionWindows $file $trace $true) $trace).pipelines
    Assert-Stress ($flow.descartesDiretos -eq 0 -and $flow.descartesIndiretos -eq 1 -and $flow.pedidosAntecipados -eq 18 -and $flow.pedidosSemRespostaImediata -eq 1) 'Pedidos e descartes separados'
    [IO.File]::WriteAllLines($file,($withPso -replace 'indirect_drops=1','indirect_drops=3'))
    Assert-Stress ($null -eq (Get-HeavyReport @(Read-SessionWindows $file $trace $true) $trace).pipelines) 'Descartes indiretos excedem o total'
    [IO.File]::WriteAllLines($file,$lines)
    $values.RemoveAt(601)
    [IO.File]::WriteAllLines($trace,$values)
    Assert-Stress ($null -eq (Get-HeavyReport $windows $trace).fpsUmPorCento) 'CSV encurtado entre leituras'
    $now=@(Read-SessionWindows $file $trace $true)
    Assert-Stress ((Get-HeavyReport $now $trace).janelas -eq 5 -and !$now[3].Heavy) 'CSV incompleto exclui aquele lote'
    [IO.File]::AppendAllText($trace,"inválido")
    Assert-Stress ($null -eq (Get-HeavyReport @(Read-SessionWindows $file $trace $true) $trace)) 'CSV corrompido'
    'Carga alta • foco, 1% low, lote mais lento, compilação e integridade do CSV OK'
}finally{
    [IO.File]::Delete($file)
    [IO.File]::Delete($trace)
}
