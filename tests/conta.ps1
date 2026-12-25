# Conta do GitHub com um servidor simulado: entrada, recusas, cifra, renovação única e download privado. Sem rede.
# -Real usa o acesso do gh deste PC, só leitura, para provar os endereços do repositório privado.
param([switch]$Real)
$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
. "$repo\Transacao.ps1"
. "$repo\Conta.ps1"
function Check($ok,[string]$msg){if(!$ok){throw $msg}}
function Reject([scriptblock]$action,[string]$like){try{& $action}catch{if($_.Exception.Message -notlike $like){throw "Mensagem inesperada: $_"};return};throw "Aceitou: $like"}
$base=Join-Path ([IO.Path]::GetTempPath()) ('DV-Conta-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($base)
try{
    if($Real){
        $t="$(gh auth token)".Trim()
        $bytes=Read-GhContent $t 'atualizacao.json'
        Check (([Text.Encoding]::UTF8.GetString($bytes)|ConvertFrom-Json).signature) 'Índice privado'
        Check ((Read-GhContent $t 'Catalogo/indice.json' 512KB).Length -gt 100) 'Catálogo privado'
        $link=Get-GhAssetLink $t 'v1.0.10-beta' 'Dimas-Vodka.exe'
        $rq=[Net.HttpWebRequest]::Create($link);$rq.AddRange(0,1);$rs=$rq.GetResponse()
        try{$two=Read-GhStream $rs 2;Check ([int]$rs.StatusCode -eq 206 -and $two[0] -eq 77 -and $two[1] -eq 90) 'Arquivo privado'}finally{$rs.Dispose()}
        Reject {Read-GhContent $t 'nao-existe.json'} '*ainda não tem acesso*'
        Reject {Read-GhContent 'invalido' 'atualizacao.json'} '*Entre no GitHub de novo*'
        # Instalação de teste: sem conta oferece a entrada; com conta, atualiza baixando do repositório privado.
        foreach($f in 'Atualizar.ps1','Transacao.ps1','assinatura.pub'){Copy-Item "$repo\$f" $base}
        $ghClient='Iv23liTesteTeste1234'
        $code=[regex]::Replace([IO.File]::ReadAllText("$repo\Conta.ps1"),"(?m)^\`$ghClient='[^']*'","`$ghClient='$ghClient'")
        [IO.File]::WriteAllText("$base\Conta.ps1",$code,[Text.UTF8Encoding]::new($true))
        Write-LocalText "$base\versao.txt" '0.5.6'
        $r=& "$base\Atualizar.ps1"
        Check ($r.login -and !$r.available) 'Oferta de entrada'
        Save-GhAccount $base ([pscustomobject]@{access_token=$t;refresh_token='';expires_in=28800}) 'dono'
        $r=& "$base\Atualizar.ps1"
        Check ($r.available -and $r.version) 'Versão privada'
        $done=& "$base\Atualizar.ps1" -Instalar $r.version -Progresso @{total=0;received=0;installing=$false}
        Check ($done.version -eq $r.version -and [IO.File]::ReadAllText("$base\versao.txt").Trim() -eq $r.version -and [IO.File]::Exists("$base\conta.dat")) 'Atualização privada'
        "Atualizou para $($done.version): $($done.count) arquivos, $([int]($done.bytes/1MB)) MB"
        'Repositório privado de verdade: índice, catálogo, arquivo e recusas OK'
        return
    }
    $ghClient=''
    Check ((Get-GhToken $base) -eq '') 'Sem aplicativo'
    Reject {Connect-GhAccount $base @{}} '*não foi configurada*'
    $ghClient='Iv23liTesteTeste1234'
    Check (Test-GhReady) 'Formato do aplicativo'
    $script:calls=@();$script:queue=[Collections.Queue]::new();$script:denied=$false
    function Start-Sleep{}
    function Send-GhForm([string]$path,[hashtable]$fields){
        $script:calls+=,@{path=$path;fields=$fields}
        if($path -eq 'device/code'){return [pscustomobject]@{user_code='ABCD-1234';device_code='segredo-do-aparelho';interval=5;expires_in=900}}
        return $script:queue.Dequeue()
    }
    function Read-GhApi([string]$token,[string]$path,[string]$accept,[long]$limit){
        if($path -eq 'user'){return @{bytes=[Text.Encoding]::UTF8.GetBytes('{"login":"testador-1"}');link=''}}
        if($script:denied){throw 'Sua conta do GitHub ainda não tem acesso. Aceite o convite.'}
        if($path -like '*releases/tags/*'){return @{bytes=[Text.Encoding]::UTF8.GetBytes('{"assets":[{"name":"Dimas-Vodka.exe","id":42},{"name":"outro.zip","id":7}]}');link=''}}
        if($path -like '*assets/42'){return @{bytes=$null;link=$script:link}}
        return @{bytes=[Text.Encoding]::UTF8.GetBytes('{}');link=''}
    }
    # A espera real entre consultas é de 5 s; aqui a resposta vem na primeira.
    $ok=[pscustomobject]@{access_token='ghu_ACESSO1';refresh_token='ghr_RENOVA1';expires_in=28800}
    $queue.Enqueue([pscustomobject]@{error='authorization_pending'});$queue.Enqueue($ok)
    $s=@{code='';login='';access=$false;note='';error='';cancel=$false}
    Connect-GhAccount $base $s
    Check ($s.code -eq 'ABCD-1234' -and $s.login -eq 'testador-1' -and $s.access) 'Entrada'
    Check (!($calls|Where-Object {$_.fields.ContainsKey('client_secret')})) 'Segredo enviado'
    $raw=[IO.File]::ReadAllText("$base\conta.dat")
    Check ($raw -notmatch 'ghu_|ghr_' -and [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($raw)) -notmatch 'ACESSO1|RENOVA1|testador') 'Acesso em texto aberto'
    $n=$calls.Count
    Check ((Get-GhToken $base) -ceq 'ghu_ACESSO1' -and $calls.Count -eq $n) 'Acesso ainda válido'
    # Vencido: renova uma vez, guarda o par novo e mantém o nome.
    Save-GhAccount $base ([pscustomobject]@{access_token='ghu_VELHO';refresh_token='ghr_VELHO';expires_in=10}) 'testador-1'
    $queue.Enqueue([pscustomobject]@{access_token='ghu_NOVO';refresh_token='ghr_NOVO';expires_in=28800})
    Check ((Get-GhToken $base) -ceq 'ghu_NOVO' -and (Get-GhToken $base) -ceq 'ghu_NOVO') 'Renovação'
    Check ($calls.Count -eq $n+1 -and $calls[-1].fields.refresh_token -ceq 'ghr_VELHO' -and (Read-GhAccount $base).refresh -ceq 'ghr_NOVO' -and (Read-GhAccount $base).login -eq 'testador-1') 'Par renovado'
    # Falha passageira não apaga a conta; renovação recusada apaga.
    Save-GhAccount $base ([pscustomobject]@{access_token='a';refresh_token='b';expires_in=10}) 'testador-1'
    $queue.Enqueue([pscustomobject]@{error='server_error'});Reject {Get-GhToken $base} '*não renovou*';Check ([IO.File]::Exists("$base\conta.dat")) 'Conta perdida'
    $queue.Enqueue([pscustomobject]@{error='bad_refresh_token'});Reject {Get-GhToken $base} '*de novo*';Check (![IO.File]::Exists("$base\conta.dat")) 'Conta recusada'
    foreach($bad in '','lixo',[Convert]::ToBase64String([byte[]](1..64))){[IO.File]::WriteAllText("$base\conta.dat",$bad);Check ((Get-GhToken $base) -eq '') 'Arquivo danificado'}
    Remove-GhAccount $base;Remove-GhAccount $base
    # Sem convite aceito a conta fica, com o motivo.
    $denied=$true;$queue.Enqueue($ok);$s=@{cancel=$false};Connect-GhAccount $base $s
    Check ($s.login -and !$s.access -and $s.note -like '*convite*') 'Sem convite';$script:denied=$false
    $queue.Enqueue([pscustomobject]@{error='access_denied'});Reject {Connect-GhAccount $base @{cancel=$false}} '*cancelada*'
    $n=$calls.Count;Connect-GhAccount $base @{cancel=$true};Check ($calls.Count -eq $n+1) 'Cancelar'
    $script:link='https://release-assets.githubusercontent.com/x?sig=1';Check ((Get-GhAssetLink 't' 'v9' 'Dimas-Vodka.exe') -ceq $link) 'Endereço do arquivo'
    foreach($bad in 'http://release-assets.githubusercontent.com/x','https://exemplo.com/x','https://release-assets.githubusercontent.com.exemplo.com/x',''){$script:link=$bad;Reject {Get-GhAssetLink 't' 'v9' 'Dimas-Vodka.exe'} '*Origem inesperada*'}
    Reject {Get-GhAssetLink 't' 'v9' 'falta.exe'} '*ainda não tem o arquivo*'
    Reject {Assert-ManagedPath 'package' 'conta.dat'} '*'
    'Conta do GitHub: entrada, recusas, cifra, renovação e origem do download OK'
}finally{
    if([IO.Path]::GetFileName($base) -match '^DV-Conta-[0-9a-f]{32}$'){Remove-Item -LiteralPath $base -Recurse -Force}
}
