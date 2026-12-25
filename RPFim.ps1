# Espera a partida do GTA6 RP terminar, guarda o progresso e retira o VISE do runtime.
param([Parameter(Mandatory)][int]$Partida)
$ErrorActionPreference='Stop'
. "$PSScriptRoot\Transacao.ps1"
. "$PSScriptRoot\RP.ps1"
try{
    $game=Get-Process -Id $Partida -ErrorAction SilentlyContinue
    if($game -and $game.ProcessName -eq 'vodka'){$game.WaitForExit()}
    $gate=$null
    foreach($i in 1..40){
        try{$gate=Lock-Local $PSScriptRoot 'update';break}catch{Start-Sleep -Milliseconds 500}
    }
    # Outra partida pode ter começado. Quem a abriu já tratou a limpeza.
    if(!$gate -or (Get-Process vodka -ErrorAction SilentlyContinue)){return}
    try{
        Close-RpProgress $PSScriptRoot
        Remove-RpRuntime $PSScriptRoot
        [void](Backup-RpProgress $PSScriptRoot)
        Set-RpCity $PSScriptRoot $false
        Set-MpReady $PSScriptRoot 0
    }finally{$gate.Dispose()}
}catch{
    try{Write-LocalText (Get-LocalPath $PSScriptRoot 'RP/ultimo-erro.txt') $_.Exception.Message}catch{}
}
