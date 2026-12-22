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
    Check-Result (!(Get-ProfileRecoveryNote '' $false $false)) 'Aviso sem erro'
    Check-Result ((Get-ProfileRecoveryNote 'Saída.' $false $false) -like 'Saída. Escolha Modo seguro*') 'Faltou aviso genérico'
    Check-Result ((Get-ProfileRecoveryNote '' $true $false) -like 'Preferências inválidas.*') 'Preferências inválidas'
    Check-Result ((Get-ProfileRecoveryNote '' $true $true) -like 'O arquivo de opções*') 'Opções incompletas'
    foreach($msg in @('Falha de gravação. Salve uma cópia.',(Get-DeviceExitNote))){
        Check-Result ((Get-ProfileRecoveryNote $msg $true $true) -eq $msg) 'Aviso oculto por configuração incompleta'
    }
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
    # Uma linha de encerramento posterior ou o código 0 não apagam a perda
    # do dispositivo. Uma falha de save merece a primeira orientação.
    foreach($lost in @(
        @('larp: host GPU failure: device removed while checking relay fences', '0'),
        @('ERROR larp_gpu::host: device removed: erro local (0x887A0006)', '0'),
        @('DXGI_ERROR_DEVICE_HUNG', '0'),
        @('larp: host GPU failure: no upload memory', '-2005270523'),
        @('', '-2005270523'), @('', '-2005270522'), @('', '-2005270521')
    )){
        Write-LocalText "$file.exit" $lost[1]
        Write-LocalText "$file.pending" 'aberta'
        Write-LocalText "$base\jogo.log" ($good+"`n"+$lost[0]+$end)
        Write-LocalText $last 'anterior'
        $message=Get-RecoveryState
        $record=Get-SessionSummary $base $id
        $shared=ConvertTo-SessionJson $record
        $local=Format-SessionSummary $record
        Check-Result ($record.encerramento -eq 'erro' -and $local -like '*Falha gráfica.*' -and $local -notmatch 'erro local') 'O relatório ignorou a falha gráfica'
        Check-Result ($shared -notmatch 'falhaGraficaLocal|erro local|relay fences|host GPU') 'Incluiu diagnóstico local no resumo exportado'
        Check-Result ($message -like 'Falha gráfica.*' -and $message -notmatch 'erro local|perdeu a conexão|no upload memory') 'Faltou identificar falha gráfica'
        Check-Result ([IO.File]::Exists("$file.pending") -and [IO.File]::ReadAllText($last) -eq 'anterior') 'Promoveu sessão com erro gráfico'
    }
    # Mesmo sem metadados ou com metadados quebrados, um .exit de falha
    # impede que uma linha de saída limpa promova o perfil.
    [IO.File]::Delete("$file.json")
    Write-LocalText "$file.exit" '-2005270523'
    [IO.File]::Delete("$base\jogo.log")
    Check-Result ((Get-RecoveryState) -like 'Falha gráfica.*') 'Ignorou saída DirectX sem log'
    Write-LocalText "$base\jogo.log" ($good+$end)
    foreach($format in 'ausente','quebrado','desconhecido'){
        if($format -eq 'quebrado'){Write-LocalText "$file.json" '{'}
        if($format -eq 'desconhecido'){Write-LocalText "$file.json" '{"tracking":7}'}
        Write-LocalText "$file.exit" '-2005270523'
        $note=Get-RecoveryState
        $record=Get-SessionSummary $base $id
        Check-Result ($note -like 'Falha gráfica.*' -and $record.encerramento -eq 'erro' -and $record.falhaGraficaLocal) "Código perdido com formato $format"
        Check-Result ((ConvertTo-SessionJson $record) -notmatch 'falhaGraficaLocal') 'Diagnóstico local na exportação'
        Write-LocalText "$file.exit" '0'
        Check-Result ((Get-RecoveryState) -and (Get-SessionSummary $base $id).encerramento -eq 'pendente') "Promoveu saída com formato $format"
        Check-Result ([IO.File]::Exists("$file.pending") -and [IO.File]::ReadAllText($last) -eq 'anterior') 'Substituiu o último perfil íntegro'
    }
    $legacy=@{exit='concluida'}
    Confirm-SessionExit "$base\legada" $null $legacy
    Check-Result ($legacy.exit -eq 'concluida' -and !$legacy.ContainsKey('code')) 'Alterou a leitura de partida legada'
    Write-LocalText "$file.json" '{'
    Write-LocalText "$base\jogo.log" ($good+"`nlarp: host GPU failure: device removed"+$end)
    Check-Result ((Get-RecoveryState) -like 'Falha gráfica.*') 'Metadados inválidos ocultaram erro do DirectX'
    Write-LocalText "$file.json" '{"tracking":2}'
    Write-LocalText "$base\jogo.log" ($good+"`nlarp: host GPU failure: device removed"+$end.Replace('failures=0','failures=1'))
    Check-Result ((Get-RecoveryState) -like 'Falha de gravação*') 'Falha de save tem prioridade sobre a GPU'
    Write-LocalText "$file.exit" '0'
    Write-LocalText "$base\jogo.log" ($good+"`nINFO gameinput: device removed: mouse"+$end)
    Check-Result (!(Get-RecoveryState) -and [IO.File]::ReadAllText($last) -eq $id) 'Confundiu saída de periférico com GPU'
    'Recuperação • cena ativa, perda de foco, menu pesado, falhas e última partida verificada'
}finally{
    $safe=[IO.Path]::GetFullPath($base)
    if([IO.Directory]::Exists($safe) -and [IO.Path]::GetDirectoryName($safe) -eq [IO.Path]::GetTempPath().TrimEnd('\') -and [IO.Path]::GetFileName($safe) -match '^DV-Recovery-[0-9a-f]{32}$'){
        Remove-Item -LiteralPath $safe -Recurse -Force
    }
}
