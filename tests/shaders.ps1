$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
. "$repo\Shaders.ps1"
function Check($ok,$name){if(!$ok){throw $name}}
$start=Get-PreparationProgress 'containers   scanning for shaders' '' $false
Check ($start.percent -eq 0 -and $start.kind -eq 'running') 'Busca inicial'
Check ((Get-PreparationProgress "PROGRESS 1/20`r`nPROGRESS 7/20`r`n" '' $false).percent -eq 35) 'Contagem atual'
Check ((Get-PreparationProgress 'PROGRESS 0/0' '' $false).percent -eq 0) 'Divisão por zero'
Check ((Get-PreparationProgress 'PROGRESS 100/100' '' $false).percent -eq 99) 'Espera da conferência'
Check ((Get-PreparationProgress 'prepared   1/1 shaders' '' $true 1).kind -eq 'failed') 'Saída com erro'
Check ((Get-PreparationProgress 'prepared   1/1 shaders' '' $true 0 $true).kind -eq 'cancelled') 'Interrupção'
Check ((Get-PreparationProgress 'prepared   25758/25985 shaders' '' $true 0).message -match '227 ignorados') 'Entradas não suportadas'
Check ((Get-PreparationProgress 'prepared   20/20 shaders' 'Shader preparation: 2 pipeline checks failed.' $true 0).kind -eq 'partial') 'Falha no driver'
Check ((Get-PreparationProgress 'prepared   0/0 shaders' '' $true 0).kind -eq 'failed') 'Pasta incorreta'
Check ((Get-PreparationProgress 'prepared   100/100 shaders' '' $true 0).percent -eq 100) 'Fim confirmado'
$base=Join-Path ([IO.Path]::GetTempPath()) ('DV-Prep-'+[guid]::NewGuid().ToString('N'))
try{
    [void][IO.Directory]::CreateDirectory("$base\Meu teste")
    $file="$base\Meu teste\game_scarlett_master.exe"
    [IO.File]::WriteAllText($file,'fixture')
    foreach($mode in 'fast','balanced','full'){
        foreach($model in 'series-s','series-x'){
            Check ((Get-PreparationArguments $file $model $mode 4) -ceq ('prepare-shaders "'+$base+'\Meu teste" --console '+$model+' --prepare-mode '+$mode+' --jobs 4')) 'Argumentos'
        }
    }
    $bad=$false
    try{Get-PreparationArguments $file 'series-s' 'outra opção' 4}catch{$bad=$true}
    Check $bad 'Parâmetro inválido'
    [IO.File]::WriteAllText("$base\log.txt",('x'*48000)+"`nPROGRESS 8/10")
    Check ((Get-PreparationProgress (Read-PreparationTail "$base\log.txt") '' $false).percent -eq 80) 'Leitura limitada'
}finally{
    if([IO.Directory]::Exists($base) -and [IO.Path]::GetDirectoryName($base) -eq [IO.Path]::GetTempPath().TrimEnd('\') -and [IO.Path]::GetFileName($base) -match '^DV-Prep-[0-9a-f]{32}$'){Remove-Item -LiteralPath $base -Recurse -Force}
}
'Preparação de shaders, S/X, três modos, andamento, pendências e falhas OK'
$sample=@"
scan_cache   reused=20 bytes=2147483648 indexed=22 refresh=false saved=true
timing       wall_ms=17000 scan_ms=5678 dedup_ms=12 enqueue_ms=23
prepared     299/300 shaders (235 cached, 64 newly translated, 299 pipelines, 1 skipped)
"@
$warm=Get-PreparationProgress $sample '' $true
Check ($warm.kind -eq 'partial' -and $warm.percent -eq 99 -and $warm.reused -eq 20 -and $warm.readSaved -eq 2GB) 'Índice sem mascarar pendências'
Check ($warm.cached -eq 235 -and $warm.newShaders -eq 64 -and $warm.wallMs -eq 17000 -and $warm.scanMs -eq 5678) 'Contagem de cache e tempos'
Check (!$warm.refresh -and $warm.indexSaved -and $warm.message -match 'GiB de leitura evitada') 'Explicação da preparação'
$badIndex=Get-PreparationProgress ($sample.Replace('reused=20 bytes=2147483648','reused=0 bytes=0').Replace('refresh=false saved=true','refresh=true saved=false')) '' $true
Check ($badIndex.refresh -and !$badIndex.indexSaved -and $badIndex.message -match 'Releitura' -and $badIndex.message -match 'Índice não salvo') 'Releitura forçada e erro de escrita'
Check ((Get-PreparationProgress $sample '' $true 1).kind -eq 'failed') 'Código final tem prioridade'
Check ((Get-PreparationProgress $sample '' $true 0 $true).kind -eq 'cancelled') 'Interrupção tem prioridade'
'Preparação • tempo de busca, cache, releitura e falha ao salvar índice OK'
$reading="containers   scanning for shaders (files scanned: 14, unique shaders: 29, processed: 28)`r`ncontainers   scanning for shaders (files scanned: 18, unique shaders: 31, processed: 30)"
$scan=Get-PreparationProgress $reading '' $false
Check ($scan.kind -eq 'running' -and $scan.files -eq 18 -and $scan.found -eq 31 -and $scan.processed -eq 30 -and $scan.percent -eq 0 -and $scan.message -match '18 arquivos') 'Busca atual sem inventar porcentagem'
Check ((Get-PreparationProgress "$reading`nPROGRESS 50/200" '' $false).percent -eq 25) 'Contagem de shaders depois da busca'
$mixed="pipeline_reuse same_run=80 previous=20 state=warm`npipelines    100 reused, 199 created`n$sample"
$report=Get-PreparationProgress $mixed '' $true 0
Check ($report.kind -eq 'partial' -and $report.duplicates -eq 80 -and $report.previous -eq 20 -and $report.created -eq 199 -and $report.message -match '100 verificações no driver evitadas') 'Repetições e acertos de outra preparação'
foreach($bad in @($mixed.Replace('80 previous','81 previous'),$mixed.Replace('state=warm','state=cold'),$mixed.Replace('199 created','899 created'),$mixed.Replace('state=warm','state=forced'))){
    Check (!$((Get-PreparationProgress $bad '' $true).ContainsKey('duplicates'))) 'Total de verificações divergente'
}
$forced="pipeline_reuse same_run=0 previous=0 state=forced`npipelines    0 reused, 299 created`n$sample"
Check ((Get-PreparationProgress $forced '' $true).message -match 'sem reaproveitamento') 'Verificação completa no driver'
$local=$mixed.Replace('80 previous=20 state=warm','100 previous=0 state=cold')
Check ((Get-PreparationProgress $local '' $true).duplicates -eq 100) 'Reaproveitamento na mesma preparação com driver frio'
'Driver • repetições na sessão, histórico, contadores inválidos e diagnóstico OK'
