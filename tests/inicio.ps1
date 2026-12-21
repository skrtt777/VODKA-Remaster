# Exercita as opções que chegam ao processo do jogo sem iniciar um executável.
$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
. "$repo\Transacao.ps1"
. "$repo\Campanha.ps1"
function Check($ok,[string]$name){if(!$ok){throw $name}}
$base=Join-Path ([IO.Path]::GetTempPath()) ('DV-Launch-'+[guid]::NewGuid().ToString('N'))
try{
    $runner=Join-Path $base 'runtime'
    $exe=Join-Path $runner 'vodka.exe'
    $titlePath=Join-Path $base 'game_scarlett_master.exe'
    [void][IO.Directory]::CreateDirectory("$runner\data\7952987A\saves")
    Copy-Item "$repo\Padrao\settings.ini" "$runner\data\7952987A\settings.ini"
    [void][IO.Directory]::CreateDirectory("$runner\sdl3")
    [IO.File]::WriteAllText("$runner\sdl3\SDL3.dll",'biblioteca de teste')
    Check (!(Test-SdlComponent $runner)) 'SDL3 adulterado'
    $o=Get-SessionPlan base 'AMD Radeon RX 7600' $base
    $opt=Get-LaunchSettings $o -BeforeInstall
    Check ($opt.LARP_SDL -eq '0' -and $opt.LARP_DS_TOUCHPAD -eq 'auto' -and $opt.LARP_DS_TRIGGERS -eq 'auto') 'Automático e fallback'
    Check ($opt.LARP_LAZY_PIPELINES -eq '0' -and $opt.LARP_LAZY_DRAWN_REPLAY -eq '0') 'Antecipado'
    $o.PipelineMode=1
    $opt=Get-LaunchSettings $o -BeforeInstall
    Check ($opt.LARP_LAZY_PIPELINES -eq '1' -and $opt.LARP_LAZY_DRAWN_REPLAY -eq '0') 'Sob demanda'
    $o.PipelineMode=2
    $o.PadBackend=1
    $o.PadTouch=1
    $o.PadTriggers=1
    $o.CardBudget=2
    $o.StreamBudget=3
    $opt=Get-LaunchSettings $o -BeforeInstall
    Check ($opt.LARP_LAZY_PIPELINES -eq '1' -and $opt.LARP_LAZY_DRAWN_REPLAY -eq '1') 'Sob demanda e histórico'
    Check ($opt.LARP_SDL -eq '0' -and $opt.LARP_DS_TOUCHPAD -eq 'map' -and $opt.LARP_DS_TRIGGERS -eq 'off') 'Touchpad e gatilhos'
    Check ((Get-RunArguments $o) -match ' --console series-s --card-budget 7168 --stream-budget 4096$') 'Memória'
    $o=Get-SessionPlan safe 'AMD Radeon RX 7600' $base
    $opt=Get-LaunchSettings $o -BeforeInstall
    Check ($opt.LARP_SDL -eq '0' -and $opt.LARP_DS_TOUCHPAD -eq 'off' -and !$o.PipelineMode -and (Get-RunArguments $o) -notmatch 'budget') 'Modo seguro'
    $o.CardBudget=1000
    $rejeitado=$false
    try{[void](Get-RunArguments $o)}catch{$rejeitado=$true}
    Check $rejeitado 'Índice de orçamento'
    'Limites de memória, carregamento, controle e modo seguro OK'
}finally{
    if([IO.Directory]::Exists($base) -and [IO.Path]::GetDirectoryName($base) -eq [IO.Path]::GetTempPath().TrimEnd('\') -and [IO.Path]::GetFileName($base) -match '^DV-Launch-[0-9a-f]{32}$'){Remove-Item -LiteralPath $base -Recurse -Force}
}
