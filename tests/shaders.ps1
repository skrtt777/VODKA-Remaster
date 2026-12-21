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
