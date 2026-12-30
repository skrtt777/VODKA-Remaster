param([string]$Instalar,[hashtable]$Progresso)
$ErrorActionPreference='Stop'
$root=$PSScriptRoot
. "$root\Transacao.ps1"
. "$root\Conta.ps1"
if(!$Progresso){$Progresso=@{total=0;received=0;installing=$false}}
$repo='skrtt777/VODKA-Remaster'
[Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
function Read-Remote([string]$url,[long]$start=-1,[long]$count=0,[long]$total=0){
    $request=[Net.HttpWebRequest]::Create($url)
    $request.UserAgent='DimasVodka-Updater/1'
    $request.Timeout=15000
    $request.CachePolicy=[Net.Cache.RequestCachePolicy]::new([Net.Cache.RequestCacheLevel]::NoCacheNoStore)
    $request.ReadWriteTimeout=30000
    $request.MaximumAutomaticRedirections=5
    if($start -ge 0){$end=$start+$count-1;$request.AddRange($start,$end)}
    $response=$request.GetResponse()
    try{
        if($response.ResponseUri.Scheme -ne 'https'){throw 'Conexão insegura.'}
        if($start -ge 0){
            if([int]$response.StatusCode -ne 206 -or $response.Headers['Content-Range'] -ne "bytes $start-$end/$total"){throw 'O servidor não entregou o trecho solicitado.'}
            $limit=$count
        }else{$limit=1048576}
        if($response.ContentLength -gt $limit){throw 'Resposta maior que a esperada.'}
        $source=$response.GetResponseStream()
        $stream=[IO.MemoryStream]::new()
        $chunk=[byte[]]::new(65536)
        while(($n=$source.Read($chunk,0,$chunk.Length)) -gt 0){
            if($stream.Length+$n -gt $limit){throw 'Tamanho inválido.'}
            $stream.Write($chunk,0,$n)
            if($start -ge 0 -and $Progresso){$Progresso.received+=$n}
        }
        if($start -ge 0 -and $stream.Length -ne $count){throw 'Transferência incompleta.'}
        $stream.Position=0
        return $stream
    }finally{$response.Dispose()}
}
function Read-Index([string]$ref="beta") {
    if($ghToken){$text=[Text.Encoding]::UTF8.GetString((Read-GhContent $ghToken 'atualizacao.json'))}
    else{
        $remote=Read-Remote "https://raw.githubusercontent.com/$repo/$ref/atualizacao.json"
        try{$text=[Text.Encoding]::UTF8.GetString($remote.ToArray())}finally{$remote.Dispose()}
    }
    $envelope=$text|ConvertFrom-Json
    $data=[Convert]::FromBase64String($envelope.data)
    $sig=[Convert]::FromBase64String($envelope.signature)
    $pub=[Convert]::FromBase64String([IO.File]::ReadAllText("$root\assinatura.pub"))
    $key=[Security.Cryptography.CngKey]::Import($pub,[Security.Cryptography.CngKeyBlobFormat]::GenericPublicBlob)
    $rsa=[Security.Cryptography.RSACng]::new($key)
    try{
        if(!$rsa.VerifyData($data,$sig,[Security.Cryptography.HashAlgorithmName]::SHA256,[Security.Cryptography.RSASignaturePadding]::Pkcs1)){throw 'Assinatura inválida.'}
    }finally{$rsa.Dispose();$key.Dispose()}
    $index=[Text.Encoding]::UTF8.GetString($data)|ConvertFrom-Json
    if($index.channel -cne 'beta' -or $index.app -cne 'DimasVodka' -or $index.schema -ne 1 -or $index.version -notmatch '^\d+\.\d+\.\d+$'){throw 'Versão incompatível.'}
    $seen=@{}
    foreach($f in $index.files){
        if($f.path -notmatch '^[A-Za-z0-9_][A-Za-z0-9_./ -]+$' -or $f.path -match '(^|/)\.{1,2}(/|$)|[. ](/|$)|//|^(Backups|Mods|resultados|runtime/(data|cache))/' -or
            $f.path -in 'conta.dat','jogo.txt','preferencias.json','runtime/bindings.ini','mods-ativos.txt','monitor.txt','velocimetro.txt' -or $seen.ContainsKey($f.path) -or
            $f.sha -notmatch '^[0-9a-f]{64}$' -or $f.length -le 0 -or $f.length -gt 256MB -or $f.size -gt 512MB -or $f.offset -lt 0 -or ($f.offset+$f.length) -gt $index.bytes){throw 'Índice de atualização inválido.'}
        Assert-ManagedPath 'package' $f.path
        $seen[$f.path]=$true
    }
    foreach($required in 'versao.txt','Menu.ps1','Campanha.ps1','Progresso.ps1','Transacao.ps1','Diagnostico.ps1','Atualizar.ps1','assinatura.pub','motores/remaster.exe'){
        if(!$seen.ContainsKey($required)){throw "Pacote incompleto: $required"}
    }
    if([version]$index.version -ge [version]'0.9.1' -and !$seen['Estabilidade.ps1']){throw 'O pacote não contém o verificador de partidas.'}
    if([version]$index.version -ge [version]'1.0.3' -and !$seen['motores/novo.exe']){throw 'O pacote não contém o motor novo.'}
    if([version]$index.version -ge [version]'1.0.4' -and !$seen['CompatMFG.ps1']){throw 'O pacote não contém o módulo de geração.'}
    if([version]$index.version -ge [version]'1.0.8' -and (!$seen['RP.ps1'] -or !$seen['RPFim.ps1'] -or !$seen['RPUI.ps1'] -or !$seen['Pacotes/rp/lista.json'])){throw 'O pacote não contém o GTA6 RP.'}
    if([version]$index.version -ge [version]'1.0.10' -and (!$seen['Assistente.ps1'] -or !$seen['Resultado.ps1'] -or !$seen['Fim.ps1'])){throw 'O pacote não contém o assistente.'}
    if([version]$index.version -ge [version]'1.0.11' -and (!$seen['CompatNR.ps1'] -or !$seen['Conta.ps1'] -or !$seen['ContaUI.ps1'])){throw 'O pacote não contém o módulo do DLSS 5.'}
    if([version]$index.version -ge [version]'1.0.27' -and (!$seen['Ponte.ps1'] -or !$seen['dimas-online.exe'])){throw 'O pacote não contém o Dimas Vodka Online.'}
    return $index
}
function Get-CurrentVersion {return [version]([IO.File]::ReadAllText("$root\versao.txt").Trim())}
function Ensure-Idle {
    if(Get-Process vodka,Painel,dimas-online -ErrorAction SilentlyContinue){throw 'Feche o jogo, o painel F4 e o Dimas Vodka Online para atualizar.'}
}
$current=Get-CurrentVersion
$ghToken=Get-GhToken $root
try{$index=Read-Index}catch{
    # Repositório privado e nenhuma conta neste painel: a janela oferece a entrada.
    $web=$_.Exception.GetBaseException() -as [Net.WebException]
    if(!$Instalar -and !$ghToken -and (Test-GhReady) -and $web -and $web.Response -and [int]$web.Response.StatusCode -eq 404){
        return [pscustomobject]@{available=$false;version='';login=$true}
    }
    throw
}
if([version]$index.version -le $current -or ($Instalar -and $index.version -ne $Instalar)){
    try{
        $fresh=Read-Index 'refs/heads/beta'
        if([version]$fresh.version -gt [version]$index.version){$index=$fresh}
    }catch{if($Instalar -or [version]$index.version -lt $current){throw}}
}
if([version]$index.version -lt $current){throw 'O índice recebido é anterior à versão instalada.'}
if(!$Instalar){
    return [pscustomobject]@{available=([version]$index.version -gt $current);version=$index.version}
}
if($Instalar -cne $index.version -or [version]$Instalar -le $current){throw 'A versão mudou. Verifique novamente.'}
Ensure-Idle
$lock=[IO.File]::Open("$root\.dimas-update.lock",'OpenOrCreate','ReadWrite','None')
$stage=Join-Path $root ('.dimas-'+[guid]::NewGuid().ToString('N'))
$saveLock=$null
try{
    $saveLock=Lock-Local $root
    if((Get-CurrentVersion) -ne $current){throw 'Outra atualização terminou.'}
    $changes=@(foreach($f in $index.files){
        $target=Get-LocalPath $root $f.path
        if(![IO.File]::Exists($target) -or (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash -ne $f.sha){$f}
    })
    $Progresso.total=($changes|Measure-Object length -Sum).Sum
    Assert-FreeSpace $root (($changes | Measure-Object size -Sum).Sum)
    $url="https://github.com/$repo/releases/download/v$Instalar-beta/Dimas-Vodka.exe"
    $linkAge=[Diagnostics.Stopwatch]::StartNew()
    if($ghToken){$url=Get-GhAssetLink $ghToken "v$Instalar-beta" 'Dimas-Vodka.exe'}
    foreach($f in $changes){
        $path=Join-Path $stage $f.path
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($path))
        if($ghToken -and $linkAge.Elapsed.TotalMinutes -gt 3){$url=Get-GhAssetLink $ghToken "v$Instalar-beta" 'Dimas-Vodka.exe';$linkAge.Restart()}
        $raw=Read-Remote $url $f.offset $f.length $index.bytes
        $inflate=[IO.Compression.DeflateStream]::new($raw,[IO.Compression.CompressionMode]::Decompress)
        $output=[IO.File]::Create($path)
        try{
            $buffer=[byte[]]::new(65536)
            while(($n=$inflate.Read($buffer,0,$buffer.Length)) -gt 0){
                if($output.Length+$n -gt $f.size){throw 'Arquivo maior do que a descrição assinada.'}
                $output.Write($buffer,0,$n)
            }
        }finally{$output.Dispose();$inflate.Dispose();$raw.Dispose()}
        if((Get-Item -LiteralPath $path).Length -ne $f.size -or (Get-FileHash -LiteralPath $path).Hash -ne $f.sha){throw "Falha de integridade em $($f.path)."}
    }
    if([IO.File]::ReadAllText("$stage\versao.txt").Trim() -cne $Instalar){throw 'Versão inconsistente.'}
    Ensure-Idle
    $Progresso.installing=$true
    $paths=@($changes | Sort-Object @{Expression={if($_.path -eq 'versao.txt'){2}elseif($_.path -eq 'Menu.ps1'){1}else{0}}} | ForEach-Object path)
    Start-LocalWrite $root $stage 'package' $paths -WaitForOpen
    [pscustomobject]@{version=$Instalar;count=$paths.Count;bytes=$Progresso.received}
}finally{
    if($saveLock){$saveLock.Dispose()}
    $lock.Dispose()
    if([IO.Directory]::Exists($stage) -and [IO.Path]::GetDirectoryName($stage) -eq $root -and [IO.Path]::GetFileName($stage) -match '^\.dimas-[a-f0-9]{32}$'){
        Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue
    }
}
