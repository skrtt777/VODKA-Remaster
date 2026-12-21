$ErrorActionPreference='Stop'
. "$PSScriptRoot\Diagnostico.ps1"
$summary=Get-SessionSummary $PSScriptRoot
Format-SessionSummary $summary
if($summary){
    $out="$PSScriptRoot\Resumo-$(Get-SessionId $PSScriptRoot).json"
    Export-SessionSummary $summary $out
    Write-Host "Resumo para compartilhar: $out"
}
