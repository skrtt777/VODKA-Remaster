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
