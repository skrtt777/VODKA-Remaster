$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
$base=Join-Path ([IO.Path]::GetTempPath()) ('DV-Recovery-'+[guid]::NewGuid().ToString('N'))
function Check-Result($test,$reason){if(!$test){throw $reason}}
try{
    [void][IO.Directory]::CreateDirectory("$base\resultados")
    Copy-Item "$repo\Transacao.ps1","$repo\Diagnostico.ps1","$repo\Recuperacao.ps1" $base
    . "$base\Transacao.ps1"
    . "$base\Diagnostico.ps1"
    . "$base\Recuperacao.ps1"
    $id='20261221-111111-123-modo1'
    $file="$base\resultados\$id"
    $last="$base\Backups\ultimo-perfil.txt"
    Write-LocalText "$base\ultima.txt" $id
    Write-LocalText "$file.ini" 'frame_rate = default'
    Write-LocalText "$file.prefs" '{}'
    Write-LocalText "$file.json" '{"tracking":2}'
    $good='DIMAS_GPU_V1 scale=fsr min_draws=3630.55 dropped=0 making=0 intervals=200 focus=active gameplay=playing'
    $end="`ntitle: ending (suspended)`nDIMAS_SAVE_V1 commits=2 archive_commits=1 archive_reads=3 failures=0`ngame save: accepted update queue drained`n"
    foreach($why in 'inactive','mixed','unknown','missing','background','exit','lost','save','good'){
        $sample=switch($why){
            'missing'{$good.Replace(' gameplay=playing','')}
            'background'{$good.Replace('focus=active','focus=background')}
            default{if($why -in 'inactive','mixed','unknown'){$good.Replace('playing',$why)}else{$good}}
        }
        $tail=if($why -eq 'save'){$end.Replace('failures=0','failures=1')}else{$end}
        $code=if($why -eq 'exit'){'5'}elseif($why -eq 'lost'){''}else{'0'}
        Write-LocalText "$file.exit" $code
        Write-LocalText "$file.pending" 'aberta'
        Write-LocalText "$base\jogo.log" ($sample+$tail)
        Write-LocalText $last 'anterior'
        $message=Get-RecoveryState
        $mustWarn=$why -in 'exit','lost','save'
        Check-Result ([bool]$message -eq $mustWarn) "Aviso incorreto $why"
        Check-Result ([IO.File]::Exists("$file.pending") -eq $mustWarn) "Estado pendente incorreto $why"
        Check-Result (([IO.File]::ReadAllText($last) -eq $id) -eq ($why -eq 'good')) "Perfil incorreto $why"
    }
    'Recuperação • cena ativa, perda de foco, menu pesado, falhas e última partida verificada'
}finally{
    $safe=[IO.Path]::GetFullPath($base)
    if([IO.Directory]::Exists($safe) -and [IO.Path]::GetDirectoryName($safe) -eq [IO.Path]::GetTempPath().TrimEnd('\') -and [IO.Path]::GetFileName($safe) -match '^DV-Recovery-[0-9a-f]{32}$'){
        Remove-Item -LiteralPath $safe -Recurse -Force
    }
}
