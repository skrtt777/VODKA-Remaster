# Depois da partida: pergunta se foi bem e junta o resultado em um arquivo local.
# Nada é enviado. Com -Partida, espera o jogo fechar; sem ele, abre na hora.
param([int]$Partida,[Parameter(Mandatory)][string]$Sessao,[switch]$Rp)
$ErrorActionPreference='Stop'
. "$PSScriptRoot\Transacao.ps1"
. "$PSScriptRoot\Diagnostico.ps1"
. "$PSScriptRoot\Resultado.ps1"
if($Sessao -cnotmatch '^\d{8}-\d{6}-\d{3}-modo[0-3]$'){return}
$minutes=0
if($Partida){
    $game=Get-Process -Id $Partida -ErrorAction SilentlyContinue
    if($game -and $game.ProcessName -eq 'vodka'){
        $from=$game.StartTime
        $game.WaitForExit()
        $minutes=([datetime]::Now-$from).TotalMinutes
    }
    # O F4 grava o código de saída, e o RP guarda o progresso, logo depois do jogo.
    foreach($i in 1..60){
        if(([IO.File]::Exists("$PSScriptRoot\resultados\$Sessao.exit") -or ![IO.File]::Exists("$PSScriptRoot\resultados\$Sessao.pending")) -and !(Get-Process Painel -ErrorAction SilentlyContinue)){break}
        Start-Sleep -Milliseconds 500
    }
    if($Rp){Start-Sleep -Seconds 2}
    if((Get-Process vodka -ErrorAction SilentlyContinue) -or (Get-SessionId $PSScriptRoot) -cne $Sessao){return}
}else{
    try{$minutes=[math]::Max(0,((Get-Item -LiteralPath "$PSScriptRoot\resultados\$Sessao.exit").LastWriteTime-(Get-Item -LiteralPath "$PSScriptRoot\resultados\$Sessao.ini").LastWriteTime).TotalMinutes)}catch{}
}
$summary=$null
try{$summary=Get-SessionSummary $PSScriptRoot $Sessao}catch{}
$kind=Get-ResultKind $summary $minutes
if($Partida -and !(Test-ResultQuestion $PSScriptRoot $kind ([bool]$Rp) $minutes)){return}
Show-ResultWindow $PSScriptRoot $summary $kind ([bool]$Rp) $minutes
