# Os valores de FPS são artificiais. A contagem deve exigir saídas
# confirmadas, lotes em ordem, GPU correspondente e foco durante a partida.
$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
$root=Join-Path ([IO.Path]::GetTempPath()) ('DV-Stability-'+[guid]::NewGuid().ToString('N'))
$card=[pscustomobject]@{Name='AMD Radeon RX 7600';Driver='32.1.2.3'}
$version=[IO.File]::ReadAllText("$repo\versao.txt").Trim()
function Assert-Result($result,[string]$why){if(!$result){throw $why}}
function New-CheckedRun([int]$n,[int]$batches,[string]$kind='sem',[string]$code='0',[string]$focus='active',[string]$build=$version){
    $id="20261221-01$($n.ToString('00'))00-001-modo1"
    $file="$root\resultados\$id"
    $settings=[ordered]@{tracking=2;referenceMods=$kind -eq 'referencia';scenario='fg';resolution='1920x1080';gpu=$card.Name;driver=$card.Driver;version=$build;record=$true;mods=$kind -ne 'sem';private='muito-pessoal'}
    [IO.File]::WriteAllText("$file.json",($settings|ConvertTo-Json -Compress))
    [IO.File]::WriteAllText("$file.console",'series-s')
    [IO.File]::WriteAllText("$file.ini","upscaler = fsr`nframe_generator = fsr`nframe_generation = 2x`n")
    $trace=[Text.StringBuilder]::new("batch,interval_us`n")
    $log=[Text.StringBuilder]::new("selected hardware adapter name=$($card.Name) luid=segredo driver_umd=$($card.Driver) pc=c:\pessoal`nswap chain: presenting to a window width=1920 height=1080 format=28`n")
    for($i=1;$i -le $batches;$i++){
        [void]$trace.Append("$i,25000`n"*200)
        [void]$log.Append("DIMAS_GPU_V1 scale_req=fsr scale=fsr fg_req=fsr fg=fsr fg_extra_req=1 reflex=off generated=200 output=1920x1080 base_fps=40.0 present_fps=80.0 fallback=no batch=$i frames=200 intervals=200 p50_ms=22.5 p95_ms=24.0 p99_ms=39.0 window_ms=5000.0 min_draws=3200 dropped=0 making=0 over50=1 over100=0 vram_mib=6900 budget_mib=7300 focus=$focus gameplay=playing`n")
    }
    [void]$log.Append("title: ending (suspended)`nDIMAS_SAVE_V1 commits=2 archive_commits=1 archive_reads=2 failures=0`ngame save: accepted update queue drained`n")
    [IO.File]::WriteAllText("$file.log",$log.ToString())
    [IO.File]::WriteAllText("$file.csv",$trace.ToString())
    if($code){[IO.File]::WriteAllText("$file.exit",$code)}
    return $file
}
try{
    [void][IO.Directory]::CreateDirectory("$root\resultados")
    [IO.File]::WriteAllText("$root\versao.txt",$version)
    $wrapper="$repo\Estabilidade.ps1"
    Assert-Result ((& $wrapper $root $card).sessoes.Count -eq 0) 'Instalação vazia'
    foreach($i in 1..10){[void](New-CheckedRun $i 7)}
    [void](New-CheckedRun 11 7 -build '0.0.0')
    $valid=& $wrapper $root $card
    Assert-Result ($valid.sessoes.Count -eq 10 -and $valid.aberturasSeguidas -eq 10 -and $valid.maiorSemModsSegundos -eq 30) 'Dez inícios válidos e outra versão'
    Assert-Result ($valid.sessoes[0].fpsBase -eq 40 -and $valid.sessoes[0].fpsSaidaMotor -eq 80 -and $valid.sessoes[0].gerados -eq 1200) 'Base, saída e quadros gerados'
    $m=$valid.sessoes[0].memoriaDeVideo
    Assert-Result ($m.amostras -eq 6 -and $m.picoMiB -eq 6900 -and $m.menorFolgaMiB -eq 400 -and $m.pertoDoLimite -eq 6) 'Orçamento apenas das janelas aceitas'
    [void](New-CheckedRun 12 7 -code '27')
    [void](New-CheckedRun 13 7 -code '')
    [void](New-CheckedRun 14 7 -focus 'background')
    $repeat=New-CheckedRun 15 7
    [IO.File]::WriteAllText("$repeat.log",[IO.File]::ReadAllText("$repeat.log").Replace('batch=6','batch=5'))
    $wrong=New-CheckedRun 16 7
    [IO.File]::WriteAllText("$wrong.log",[IO.File]::ReadAllText("$wrong.log").Replace($card.Driver,'22.2.2.2'))
    $bad=New-CheckedRun 17 7
    [IO.File]::AppendAllText("$bad.log","game save: operation failed`n")
    $corrupt=New-CheckedRun 18 7
    [IO.File]::AppendAllText("$corrupt.csv","9,bad`n")
    $check=& $wrapper $root $card
    Assert-Result (($check.sessoes[0..6].estado -join '/') -ceq 'intervalos/erro-save/adaptador/sequencia/curta/incompleta/falha') "Motivo incorreto $($check.sessoes.estado)"
    Assert-Result ($check.aberturasSeguidas -eq 0 -and $check.melhorSequencia -eq 10 -and $check.falhas -eq 2) 'Aberturas após uma falha'
    $menu=New-CheckedRun 19 9
    foreach($game in 'inactive','mixed','unknown','malformed',''){
        $body=[IO.File]::ReadAllText("$menu.log")
        try{
            $status=if($game){"gameplay=$game"}else{''}
            [IO.File]::WriteAllText("$menu.log",$body.Replace('gameplay=playing',$status).Replace('min_draws=3200','min_draws=3650'))
            $test=& $wrapper $root $card
            Assert-Result ($test.sessoes[0].segundosValidos -eq 0 -and $test.aberturasSeguidas -eq 0) "Menu 3D contado como jogo ($game)"
        }finally{[IO.File]::WriteAllText("$menu.log",$body)}
    }
    $unrecorded=New-CheckedRun 20 27
    [IO.File]::WriteAllText("$unrecorded.json",[IO.File]::ReadAllText("$unrecorded.json").Replace('"record":true','"record":false'))
    [IO.File]::Delete("$unrecorded.csv")
    [void](New-CheckedRun 21 10 -kind 'outros')
    $long=New-CheckedRun 22 1441 -kind 'referencia'
    [IO.File]::WriteAllText("$root\ultima.txt",[IO.Path]::GetFileName($long))
    [IO.File]::Move("$long.log","$root\jogo.log")
    $done=& $wrapper $root $card
    Assert-Result ($done.aberturasSeguidas -eq 4 -and $done.maiorComModsSegundos -eq 7200 -and $done.maiorSemModsSegundos -eq 40) 'Duas horas com mods de referência, sem misturar sessões'
    $raw=$done|ConvertTo-Json -Depth 5
    Assert-Result ($raw -notmatch 'pessoal|segredo|\bluid\b|C:\\|20261221-|\.log|private|\.json') 'O resumo expôs dados pessoais'
    'Estabilidade • 10 partidas, interrupções, duração, foco, mods e exportação privada OK'
}finally{
    $safe=[IO.Path]::GetFullPath($root)
    if([IO.Directory]::Exists($safe) -and [IO.Path]::GetDirectoryName($safe) -eq [IO.Path]::GetTempPath().TrimEnd('\') -and [IO.Path]::GetFileName($safe) -match '^DV-Stability-[0-9a-f]{32}$'){
        Remove-Item -LiteralPath $safe -Recurse -Force
    }
}
