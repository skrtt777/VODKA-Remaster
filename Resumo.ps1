$ErrorActionPreference='Stop'
$id=[IO.File]::ReadAllText("$PSScriptRoot\ultima.txt").Trim()
if($id -notmatch '^\d{8}-\d{6}-\d{3}-modo[0-3]$'){throw 'Sessão inválida'}
$file="$PSScriptRoot\resultados\$id"
$ini=[IO.File]::ReadAllLines("$file.ini")
$log=[IO.File]::ReadAllLines("$PSScriptRoot\jogo.log")
$ctx=@($log -match 'FSR frame generation: context made').Count
$fallback=@($log -match "FSR frame generation: .*presented as they are").Count
$delays=@(foreach($line in $log){if($line -match 'hitch: frame interval .*dt_ms=(\d+)'){[int]$Matches[1]}})
$fps=@(foreach($line in $log){if($line -match 'host: ([0-9.]+) fps, .*? (\d+) draws/frame' -and [int]$Matches[2] -ge 1000){[double]$Matches[1]}})
$ordered=@($fps | Sort-Object)
if($ordered.Count){
    $mid=[math]::Floor($ordered.Count/2)
    $median=($ordered[$mid]+$ordered[$ordered.Count-1-$mid])/2
}
$summary=@(
    "Dimas Vodka $((Get-Content "$PSScriptRoot\versao.txt" -Raw).Trim()) | $id"
    if(Test-Path -LiteralPath "$file.console"){
        $model=[IO.File]::ReadAllText("$file.console")
        if($model -eq 'series-x'){'Xbox Series X'}elseif($model -eq 'series-s'){'Xbox Series S'}
    }
    $ini -match '^(frame_generation|frame_generator|frame_rate|upscaler|upscaler_mode) = [a-zA-Z0-9 ]+$'
    "FSR FG | contextos criados: $ctx | falhas com retorno aos quadros originais: $fallback"
    'Contexto criado não confirma quantos quadros foram exibidos.'
    "Pausas registradas de pelo menos 1 s (inclui carregamento): $(@($delays -ge 1000).Count)"
    if($delays.Count){"Maior pausa registrada (ms inteiros): $(($delays|Measure-Object -Maximum).Maximum)"}
    if($fps.Count){"FPS base medianos em $($fps.Count) janelas com pelo menos 1000 desenhos/quadro: $median"}
)
$out="$PSScriptRoot\Resumo-$id.txt"
$summary | Set-Content -LiteralPath $out -Encoding UTF8
$summary
Write-Host "Arquivo para compartilhar: $out"
