$ErrorActionPreference='Stop'
$source=[IO.File]::ReadAllText((Join-Path $PSScriptRoot '..\Menu.ps1'))
$start=$source.IndexOf('function Read-NvidiaRecoveryRows')
$end=$source.IndexOf('function Read-MenuOptions')
if($start -lt 0 -or $end -le $start){throw 'Consulta ausente'}
. ([scriptblock]::Create($source.Substring($start,$end-$start)))
function Get-CimInstance { [pscustomobject]@{Name='NVIDIA GeForce RTX 4090'} }
function Read-NvidiaRecoveryRows { "NVIDIA GeForce RTX 4090, $script:action" }
foreach($script:action in 'None','N/A','indefinido'){Confirm-CampaignDevice}
foreach($script:action in 'Drain and Reset','Reboot','Reset'){
    try{Confirm-CampaignDevice;throw 'Abertura indevida'}catch{if(!$_.Exception.Message.Contains("($script:action)")){throw}}
}
function Get-CimInstance { [pscustomobject]@{Name='AMD Radeon RX 7600'} }
Confirm-CampaignDevice
function Get-CimInstance { [pscustomobject]@{Name='NVIDIA GeForce RTX 4090'}; [pscustomobject]@{Name='Intel UHD'} }
Confirm-CampaignDevice
'Consulta NVIDIA e seleção de placa OK'
