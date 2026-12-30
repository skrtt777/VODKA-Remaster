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
    # Mods da cidade: o que o servidor entregou entra com o prefixo cid_ e sai no fim da partida.
    $room=$null
    function Get-MpRoom {return $script:room}
    $cache="$base\RP\cidade\cache";[void][IO.Directory]::CreateDirectory($cache)
    function Add-Blob([string]$text){
        $tmp="$cache\novo";[IO.File]::WriteAllText($tmp,$text);$h=(Get-LocalHash $tmp).ToLowerInvariant();$n=(Get-Item $tmp).Length
        [IO.File]::Copy($tmp,"$cache\$h",$true);[IO.File]::Delete($tmp);return "$h $n"
    }
    $a=Add-Blob 'vise.log("oi")';$b=Add-Blob 'return {}';$c=Add-Blob 'imagem'
    $good2="$a scripts/cid_loja__client.luau`n$b scripts/lib/cid_loja__meu-util.v2.luau`n$c scripts/cid_loja/img/x.png`n"
    [IO.File]::WriteAllText("$base\RP\cidade\lista.txt",$good2)
    Install-RpRuntime $base
    Check (!(Test-Path "$base\runtime\scripts\cid_*")) 'Fora de uma cidade, nenhum mod dela entra'
    $script:room=[pscustomobject]@{id=1;mode='entrar';name='Teste';own=$false;code='ABCD-EFGH-JKLM-NPQR'}
    Install-RpRuntime $base
    foreach($n in 'cid_loja__client.luau','lib\cid_loja__meu-util.v2.luau','cid_loja\img\x.png'){Check ([IO.File]::Exists("$base\runtime\scripts\$n")) "Mod da cidade $n"}
    # Uma partida interrompida deixa os arquivos: a próxima abre e troca pelos atuais.
    [IO.File]::WriteAllText("$base\runtime\scripts\cid_velho__a.luau",'x')
    Install-RpRuntime $base
    Check (![IO.File]::Exists("$base\runtime\scripts\cid_velho__a.luau")) 'Sobra de outra cidade'
    Remove-RpRuntime $base
    Check (!(Test-Path "$base\runtime\scripts\cid_*") -and !(Test-Path "$base\runtime\scripts\lib\cid_*") -and [IO.File]::Exists("$base\runtime\scripts\meu.txt")) 'Mods da cidade saem com o jogo'
    $sha='a'*64
    foreach($bad in 'scripts/dimas_rp.luau','scripts/cid_x/../dimas_rp.luau','plugins/cid_x.asi','scripts/cid_x/a.exe','scripts/cid_x/a.dll','scripts/cid_x/con.txt','../cid_x.luau','C:/cid_x.luau','scripts/cid_X.luau','scripts/cid_x/b./a.png','scripts/lib/cid_x/../../a.png'){
        [IO.File]::WriteAllText("$base\RP\cidade\lista.txt","$sha 10 $bad`n")
        $ok=$false;try{[void](Read-MpMods $base)}catch{$ok=$true};Check $ok "Destino recusado: $bad"
    }
    [IO.File]::WriteAllText("$base\RP\cidade\lista.txt","$a scripts/cid_a__b.luau`n$b scripts/cid_a__b.luau`n")
    $ok=$false;try{[void](Read-MpMods $base)}catch{$ok=$true};Check $ok 'Destino repetido'
    [IO.File]::WriteAllText("$base\RP\cidade\lista.txt",$good2);[IO.File]::WriteAllText("$cache\$($a.Split(' ')[0])",'trocado')
    $ok=$false;try{Install-RpRuntime $base}catch{$ok=$true};Check $ok 'Mod alterado no cache'
    Remove-RpRuntime $base
    # O que a tela mostra enquanto baixa.
    [IO.File]::WriteAllText("$base\versao.txt",'1.0.22')
    function Say([string]$t){[IO.File]::WriteAllText("$base\RP\sala.txt",$t);return Get-MpStatus $base}
    $in="procurando`nachei`ndentro`nlobby 1|2Cidade|0Teste`n"
    $s=Say ($in+"cidade-versao 1.0.23`nmods 3 2097152`ndados`n");Check ($s.newer -ceq '1.0.23' -and $s.loading -and !$s.canReady -and $s.text -match '0 KB de 2,0 MB') "Baixando: $($s.text)"
    $s=Say ($in+"cidade-versao 1.0.22`nmods 3 2097152`nbaixando 1048576 2097152`ndados`nlobby 1|2Cidade|1Teste`n");Check (!$s.newer -and $s.got -eq 1MB -and !$s.canReady -and $s.text -match '1,0 MB de 2,0 MB') "Metade: $($s.text)"
    $s=Say ($in+"mods 3 0`nmods-prontos 3`ndados`n");Check ($s.canReady -and !$s.loading -and $s.text -match 'prontos') 'Prontos'
    $s=Say ($in+"sem-mods`ndados`n");Check ($s.canReady -and !$s.newer) 'Servidor antigo'
    $s=Say ($in+"mods 3 5`nmods-erro O disco está cheio.`ndados`n");Check (!$s.canReady -and $s.text -match 'disco está cheio') 'Erro contado'
    $s=Say ($in+"mods 0 0`nmods-prontos 0`ndados`ncaiu`n");Check (!$s.canReady -and $s.text -match 'caiu') 'Queda'
    $s=Say ($in+"mods 0 0`nmods-prontos 0`ndados`ncaiu`nachei`ndentro`nlobby 1|2Cidade|0Teste`n");Check (!$s.canReady) 'Voltou: confere de novo'
    # Depois de se atualizar, volta uma vez para a mesma cidade.
    Save-MpReturn $base;$r=Read-MpReturn $base;Check ($r.code -ceq 'ABCD-EFGH-JKLM-NPQR' -and !$r.own -and $r.name -ceq 'Teste' -and !(Read-MpReturn $base)) 'Volta à cidade'
    [IO.File]::WriteAllText("$base\RP\voltar.json",'{"own":false,"code":"ABCD-EFGH-JKLM-NPQR","name":"x","at":"1"}');Check (!(Read-MpReturn $base)) 'Volta vencida'
    [IO.File]::Delete("$base\RP\sala.txt");$script:room=$null
    # Meus servidores: criar, configurar, trazer uma pasta e tirar da lista sem apagar nada.
    function Get-MpHost {$script:hostNow}
    $script:hostNow=$null
    Check (!@(Get-MpCities $base).Count) 'Sem servidor ainda'
    $root="$base\meus";[void][IO.Directory]::CreateDirectory($root)
    $one=New-MpCity $base $root ([ordered]@{nome=' São João <RP> ';vagas='12';publica='sim'})
    Check ((Split-Path $one -Leaf) -ceq 'servidor-sao-joao-rp') "Pasta: $one"
    $cfg=[IO.File]::ReadAllText("$one\servidor.cfg");Check ($cfg -match '(?m)^nome = São João RP\r?$' -and $cfg -match '(?m)^vagas = 12\r?$' -and $cfg -match '(?m)^publica = sim\r?$' -and @([regex]::Matches($cfg,'(?m)^vagas')).Count -eq 1) 'Configuração nova'
    $two=New-MpCity $base $root ([ordered]@{nome='São João RP'});Check ($two -cne $one -and [IO.File]::ReadAllText("$two\servidor.cfg") -match '(?m)^publica = nao\r?$') 'Nome repetido usa outra pasta e nasce privado'
    $con=New-MpCity $base $root ([ordered]@{nome="CON`r`npublica = sim"});Check ((Read-MpConfig $con).publica -eq 'nao') 'Nome não vira configuração'
    foreach($bad in '','  ','---'){$ok=$false;try{[void](New-MpCity $base $root ([ordered]@{nome=$bad}))}catch{$ok=$true};Check $ok "Nome recusado: '$bad'"}
    [IO.File]::WriteAllText("$two\servidor.cfg","# meu comentário`r`nnome = A`r`nvaga_publica = 16 FE 1 2 3 4`r`nvagas = 6`r`n")
    Write-MpConfig $two ([ordered]@{pvp='nao';nome='B'})
    Check ([IO.File]::ReadAllText("$two\servidor.cfg") -ceq "# meu comentário`r`nnome = B`r`nvaga_publica = 16 FE 1 2 3 4`r`nvagas = 6`r`npvp = nao`r`n") 'Configurar preserva o resto'
    Select-MpCity $base $two;Check ((Get-MpServer $base) -eq $two -and @(Get-MpCities $base).Count -eq 3 -and !(Test-Path "$two\cidade.db")) 'Escolher não copia o banco de outro'
    [IO.File]::WriteAllText("$two\cidade.db",'banco');Remove-MpCity $base $two
    Check ((Get-MpServer $base) -eq $one -and @(Get-MpCities $base).Count -eq 2 -and [IO.File]::Exists("$two\cidade.db")) 'Tirar da lista não apaga'
    [void](Add-MpCity $base $two);[void](Add-MpCity $base $two);Check (@(Get-MpCities $base).Count -eq 3) 'Trazer de volta, uma vez só'
    $ok=$false;try{[void](Add-MpCity $base $root)}catch{$ok=$true};Check $ok 'Pasta sem servidor recusada'
    $script:hostNow=[pscustomobject]@{folder=$two};$ok=$false;try{Remove-MpCity $base $two}catch{$ok=$true};Check $ok 'Servidor aberto não sai da lista';$script:hostNow=$null
    # A lista: o que veio da internet é de estranhos.
    [IO.File]::WriteAllText("$one\codigo.txt",'AAAA-BBBB-CCCC-DDDD')
    Save-MpVisit $base 'eeeeffffgggghhhh' 'Da Maria';Save-MpVisit $base 'JJJJ-KKKK-LLLL-MMMM' 'Do Zé';Save-MpVisit $base 'EEEE-FFFF-GGGG-HHHH' 'Da Maria'
    Check ((@(Get-MpVisits $base).code -join ',') -ceq 'EEEE-FFFF-GGGG-HHHH,JJJJ-KKKK-LLLL-MMMM') 'Visitas sem repetir'
    $f=Read-MpSearch "servidor AAAA-BBBB-CCCC-DDDD 1 2 12 1.0.23 3 São João RP`r`nservidor JJJJ-KKKK-LLLL-MMMM 0 1 8 1.0.23 0 Do Zé`r`nservidor NNNN-PPPP-QQQQ-RRRR 1 5 8 - 0 Vice Total`r`nservidor SSSS-TTTT-UUUU-VVVV 0 5 8 - 0 Privada alheia`r`nservidor ruim 1 1 1 - 0 x`r`nservidor NNNN-PPPP-QQQQ-RRRR 1 5 8 - 0 Repetida`r`nvitrine WWWW-XXXX-YYYY-ZZZZ 1 1 8 1.0.27 0 Com cadeado`r`nfim 5`r`n"
    $l=Get-MpList $base $f
    Check ($f.online -and (@($l|ForEach-Object{"$($_.kind):$($_.name):$([int]$_.open)"}) -join '|') -ceq 'own:São João RP:0|own:CONpublica  sim:0|own:B:0|saved:Do Zé:1|public:Vice Total:1|locked:Com cadeado:1|saved:Da Maria:0' -and !@($l|Where-Object kind -eq 'locked')[0].code) "Lista: $(@($l|ForEach-Object{"$($_.kind):$($_.name):$([int]$_.open)"}) -join '|')"
    $x=Get-MpList $base $f 'vice';$y=Get-MpList $base $f 'nada disso'
    Check ($x.Count -eq 1 -and !(Read-MpSearch 'sem-avisos').online -and $y.Count -eq 0) 'Busca e internet fora'
    Remove-MpVisit $base 'JJJJ-KKKK-LLLL-MMMM';Check (@(Get-MpVisits $base).Count -eq 1) 'Tirar visita'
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
    # Cache vazio não pode prender a pessoa horas na abertura; cache pronto continua como estava.
    $t=[IO.File]::ReadAllText("$PSScriptRoot\..\Campanha.ps1");$i=$t.IndexOf('function Get-CacheDir');Invoke-Expression $t.Substring($i,$t.IndexOf('# A gravação direta',$i)-$i)
    $runner="$base\runtime";$rpEngine=[pscustomobject]@{EngineBuild=2;PipelineMode=0};Check (Test-Lazy $rpEngine) 'RP com cache vazio prepara sob demanda'
    for($i=0;$i -lt 256;$i+=16){$d="$runner\cache\shaders\$($i.ToString('x2'))";[void][IO.Directory]::CreateDirectory($d);for($k=0;$k -lt 79;$k++){[IO.File]::WriteAllText("$d\$k",'')}}
    Check (!(Test-Lazy $rpEngine)) 'RP com cache pronto não muda'
    Check (!(Test-Lazy ([pscustomobject]@{EngineBuild=0;PipelineMode=0})) -and (Test-Lazy ([pscustomobject]@{EngineBuild=1;PipelineMode=0})) -and !(Test-Lazy ([pscustomobject]@{EngineBuild=2;PipelineMode=3}))) 'Outros motores e modos não mudam'
    'GTA6 RP: peças, progresso, cópias e limpeza OK'
}finally{
    if([IO.Path]::GetFileName($base) -match '^DV-RP-[0-9a-f]{32}$' -and [IO.Directory]::Exists($base)){Remove-Item -LiteralPath $base -Recurse -Force}
}
