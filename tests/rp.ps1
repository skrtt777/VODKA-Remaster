# Progresso, peças e limpeza do GTA6 RP em uma pasta descartável. Não abre o jogo.
$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
. "$repo\Transacao.ps1"
. "$repo\RP.ps1"
function Get-Process {}   # o teste não depende de haver um jogo aberto
function Check($ok,[string]$name){if(!$ok){throw $name}}
function New-Save([string]$dir,[string]$mark){
    $v="$dir\0009000000000001\SARC0015~0123456789abcdef\v1";[void][IO.Directory]::CreateDirectory($v)
    foreach($n in 'manifest','blobs','0','1'){[IO.File]::WriteAllText("$v\$n","$mark $n")}
}
$base=Join-Path ([IO.Path]::GetTempPath()) ('DV-RP-'+[guid]::NewGuid().ToString('N'))
try{
    $live="$base\runtime\data\7952987A"
    [void][IO.Directory]::CreateDirectory("$live\storage\x")
    [IO.File]::WriteAllText("$live\storage\x\y",'s')
    [IO.File]::WriteAllText("$live\settings.ini",'fps = 60')
    New-Save "$live\saves" 'campanha'
    [void][IO.Directory]::CreateDirectory("$base\Pacotes")
    Copy-Item "$repo\Pacotes\rp" "$base\Pacotes" -Recurse
    $before=Get-RpDigest "$live\saves"
    $list=Read-RpList $base
    Remove-RpRuntime $base
    Check ((Get-RpStatus $base).campaign -and !(Get-RpStatus $base).own -and (Get-RpStatus $base).parts) 'Estado inicial'
    Open-RpProgress $base
    $p=Get-RpFolders $base
    Check ((Get-RpDigest $p.saves) -ceq $before -and [IO.File]::Exists("$($p.title)\storage\x\y") -and [IO.File]::Exists("$($p.title)\settings.ini")) 'Começar pela campanha'
    Check (@(Get-RpCopies $base).Count -eq 1) 'Primeira cópia'
    Install-RpRuntime $base
    foreach($n in $list.Keys){Check ((Get-LocalHash "$base\runtime\$n") -eq $list[$n]) "Instalar $n"}
    Check ([IO.File]::ReadAllText("$base\runtime\vise.ini") -match '(?m)^enable_luau_watch = true\r?$') 'O VISE só carrega o cidadão com enable_luau_watch'
    Check ((Test-RpDll $base 'vise_core.dll') -and !(Test-RpDll $base 'sixm.dll')) 'Reconhecer as DLLs'
    # A partida: o jogo grava no RP, o mod grava os dados e o jogador muda um ajuste.
    New-Save $p.saves 'rp'
    [void][IO.Directory]::CreateDirectory("$base\runtime\scripts\.data")
    [IO.File]::WriteAllText("$base\runtime\scripts\.data\dimas_rp.json",'{"cidadao":{"nome":"Teste"}}')
    [IO.File]::WriteAllText("$base\runtime\vise.log",'log')
    [IO.File]::WriteAllText("$($p.title)\settings.ini",'fps = 40')
    Close-RpProgress $base;Remove-RpRuntime $base
    Check (Backup-RpProgress $base) 'Cópia depois da partida'
    Check (!(Backup-RpProgress $base)) 'Sem cópia repetida'
    Check ([IO.File]::ReadAllText("$live\settings.ini") -eq 'fps = 40') 'Ajuste feito no jogo volta ao painel'
    foreach($n in 'vise_core.dll','xinput1_4.dll','vise.ini','vise.log','profiles','plugins','scripts'){Check (!(Test-Path "$base\runtime\$n")) "Retirar $n"}
    Check ((Get-RpDigest "$live\saves") -ceq $before) 'A campanha não muda'
    Check ((Get-RpStatus $base).name -ceq 'Teste') 'Nome do cidadão'
    # O painel mudou depois: a escolha do painel vale.
    Open-RpProgress $base;[IO.File]::WriteAllText("$live\settings.ini",'fps = 30');[IO.File]::WriteAllText("$($p.title)\settings.ini",'fps = 120');Close-RpProgress $base
    Check ([IO.File]::ReadAllText("$live\settings.ini") -eq 'fps = 30') 'Escolha do painel preservada'
    # Os dados do personagem entram de novo e um arquivo zerado não apaga os bons.
    Install-RpRuntime $base
    Check ([IO.File]::ReadAllText("$base\runtime\scripts\.data\dimas_rp.json") -match 'Teste') 'Dados voltam ao jogo'
    [IO.File]::WriteAllBytes("$base\runtime\scripts\.data\dimas_rp.json",[byte[]]::new(64))
    [IO.File]::WriteAllText("$base\runtime\scripts\meu.txt",'do jogador')
    Remove-RpRuntime $base
    Check ((Get-RpStatus $base).name -ceq 'Teste') 'Arquivo zerado ignorado'
    Check ([IO.File]::Exists("$base\runtime\scripts\meu.txt")) 'Arquivo alheio fica'
    # Save zerado por uma queda: volta sozinho para a última cópia boa.
    $good=Get-RpDigest $p.saves
    $zero=(Get-ChildItem $p.saves -Recurse -File|Where-Object Name -eq '1').FullName
    [IO.File]::WriteAllBytes($zero,[byte[]]::new(5000))
    Check (!(Test-RpSave $p.saves)) 'Notar save zerado'
    Open-RpProgress $base
    Check ((Get-RpDigest $p.saves) -ceq $good -and [IO.Directory]::Exists("$base\RP\trocados")) 'Recuperar a cópia boa'
    $oldest=@(Get-RpCopies $base)[-1].Name
    Restore-RpProgress $base $oldest
    Check ((Get-RpDigest $p.saves) -ceq $before) 'Voltar a uma cópia escolhida'
    # Plugin ou DLL de fora barram a abertura e não são apagados.
    [void][IO.Directory]::CreateDirectory("$base\runtime\plugins");[IO.File]::WriteAllText("$base\runtime\plugins\outro.asi",'x')
    $denied=$false;try{Install-RpRuntime $base}catch{$denied=$_.Exception.Message -match 'outro\.asi'};Check $denied 'Recusar plugin alheio'
    [IO.File]::Delete("$base\runtime\plugins\outro.asi")
    [IO.File]::WriteAllText("$base\runtime\vise_core.dll",'outra')
    $denied=$false;try{Install-RpRuntime $base}catch{$denied=$true};Check $denied 'Recusar DLL alheia'
    Remove-RpRuntime $base;Check ([IO.File]::ReadAllText("$base\runtime\vise_core.dll") -eq 'outra') 'Não apagar DLL alheia'
    [IO.File]::Delete("$base\runtime\vise_core.dll")
    [IO.File]::AppendAllText("$base\Pacotes\rp\runtime\scripts\dimas_rp.luau",' ')
    $denied=$false;try{Install-RpRuntime $base}catch{$denied=$true};Check $denied 'Recusar peça alterada'
    Check ((Get-RpEnvironment $base).LARP_DEVKIT -eq '1' -and !(Get-RpEnvironment $base).Contains('LARP_CAR_BODY')) 'Sem o Uno'
    [IO.File]::WriteAllText("$($p.extras)\corpo-uno.bin",'x')
    Check ((Get-RpEnvironment $base).LARP_CAR_BODY -eq "$($p.extras)\corpo-uno.bin") 'Com o Uno'
    [IO.File]::Delete("$($p.extras)\corpo-uno.bin")
    [void][IO.Directory]::CreateDirectory("$base\Pacotes\uno");foreach($n in 'corpo-uno.bin','luzes-uno.bin'){[IO.File]::WriteAllText("$base\Pacotes\uno\$n",'x')}
    Check ((Get-RpEnvironment $base).LARP_CAR_BODY -eq "$base\Pacotes\uno\corpo-uno.bin" -and (Get-RpEnvironment $base).LARP_CAR_LIGHTS -eq "$base\Pacotes\uno\luzes-uno.bin" -and (Get-RpStatus $base).uno) 'Uno do pacote dos testadores'
    'GTA6 RP: peças, progresso, cópias e limpeza OK'
}finally{
    if([IO.Path]::GetFileName($base) -match '^DV-RP-[0-9a-f]{32}$' -and [IO.Directory]::Exists($base)){Remove-Item -LiteralPath $base -Recurse -Force}
}
