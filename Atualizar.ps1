param([string]$Instalar,[hashtable]$Progresso,[switch]$Beta,[switch]$CopiarProgresso,[switch]$TesteBeta)
$ErrorActionPreference='Stop'
$root=$PSScriptRoot
if(!$Progresso){$Progresso=@{total=0;received=0;installing=$false;cancel=$false}}
if($Instalar -and $Beta){throw 'Escolha um canal por vez.'}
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
function Read-Index {
    $ref=if($Beta){'beta'}else{'main'}
    $remote=Read-Remote "https://raw.githubusercontent.com/$repo/$ref/atualizacao.json"
    try{$envelope=[Text.Encoding]::UTF8.GetString($remote.ToArray())|ConvertFrom-Json}finally{$remote.Dispose()}
    $data=[Convert]::FromBase64String($envelope.data)
    $sig=[Convert]::FromBase64String($envelope.signature)
    $pub=[Convert]::FromBase64String([IO.File]::ReadAllText("$root\assinatura.pub"))
    $key=[Security.Cryptography.CngKey]::Import($pub,[Security.Cryptography.CngKeyBlobFormat]::GenericPublicBlob)
    $rsa=[Security.Cryptography.RSACng]::new($key)
    try{
        if(!$rsa.VerifyData($data,$sig,[Security.Cryptography.HashAlgorithmName]::SHA256,[Security.Cryptography.RSASignaturePadding]::Pkcs1)){throw 'Assinatura inválida.'}
    }finally{$rsa.Dispose();$key.Dispose()}
    $index=[Text.Encoding]::UTF8.GetString($data)|ConvertFrom-Json
    if($index.app -cne 'DimasVodka' -or $index.schema -ne 1 -or $index.version -notmatch '^\d+\.\d+\.\d+$'){throw 'Versão incompatível.'}
    if(($Beta -and $index.channel -cne 'beta') -or (!$Beta -and $index.channel -and $index.channel -cne 'main')){throw 'Canal de atualização incorreto.'}
    $seen=@{}
    foreach($f in $index.files){
        if($f.path -notmatch '^[A-Za-z0-9_][A-Za-z0-9_./ -]+$' -or $f.path -match '(^|/)\.{1,2}(/|$)|[. ](/|$)|//|^(Backups|Mods|resultados|runtime/(data|cache))/' -or
            $f.path -in 'jogo.txt','preferencias.json','runtime/bindings.ini','mods-ativos.txt','monitor.txt','velocimetro.txt' -or $seen.ContainsKey($f.path) -or
            $f.sha -notmatch '^[0-9a-f]{64}$' -or $f.length -le 0 -or $f.length -gt 256MB -or $f.size -gt 512MB -or $f.offset -lt 0 -or ($f.offset+$f.length) -gt $index.bytes){throw 'Índice de atualização inválido.'}
        $seen[$f.path]=$true
    }
    foreach($required in 'versao.txt','Menu.ps1','Campanha.ps1','Atualizar.ps1','assinatura.pub','motores/remaster.exe'){
        if(!$seen.ContainsKey($required)){throw "Pacote incompleto: $required"}
    }
    return $index
}
function Get-CurrentVersion {return [version]([IO.File]::ReadAllText("$root\versao.txt").Trim())}
function Ensure-Idle {
    if(Get-Process vodka,Painel -ErrorAction SilentlyContinue){throw 'Feche o jogo e o painel F4 para atualizar.'}
}
function Confirm-Path($relative){
    $target=[IO.Path]::GetFullPath((Join-Path $root $relative))
    if(!$target.StartsWith("$root\",[StringComparison]::OrdinalIgnoreCase)){throw 'Destino inválido.'}
    for($part=$target;$part -ne $root;$part=[IO.Path]::GetDirectoryName($part)){
        if((Test-Path -LiteralPath $part) -and ([IO.File]::GetAttributes($part) -band [IO.FileAttributes]::ReparsePoint)){throw 'Destino redirecionado. Instalação cancelada.'}
    }
    return $target
}
if($Beta){
    Ensure-Idle
    . "$root\CanalBeta.ps1"
    $index=Read-Index
    return Install-BetaChannel $index -CopyProgress:$CopiarProgresso -DryRun:$TesteBeta
}
$index=Read-Index
$current=Get-CurrentVersion
if(!$Instalar){
    return [pscustomobject]@{available=([version]$index.version -gt $current);version=$index.version}
}
if($Instalar -cne $index.version -or [version]$Instalar -le $current){throw 'A versão mudou. Verifique novamente.'}
Ensure-Idle
$lock=[IO.File]::Open("$root\.dimas-update.lock",'OpenOrCreate','ReadWrite','None')
$stage=Join-Path $root ('.dimas-'+[guid]::NewGuid().ToString('N'))
$backup=Join-Path $root ("Backups\Update-$current-"+(Get-Date -Format yyyyMMdd-HHmmss-fff))
$done=[Collections.Generic.List[string]]::new()
try{
    if((Get-CurrentVersion) -ne $current){throw 'Outra atualização terminou.'}
    $changes=@(foreach($f in $index.files){
        $target=Confirm-Path $f.path
        if(![IO.File]::Exists($target) -or (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash -ne $f.sha){$f}
    })
    $Progresso.total=($changes|Measure-Object length -Sum).Sum
    $url="https://github.com/$repo/releases/download/v$Instalar/Dimas-Vodka.exe"
    foreach($f in $changes){
        $path=Join-Path $stage $f.path
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($path))
        $raw=Read-Remote $url $f.offset $f.length $index.bytes
        $inflate=[IO.Compression.DeflateStream]::new($raw,[IO.Compression.CompressionMode]::Decompress)
        $output=[IO.File]::Create($path)
        try{$inflate.CopyTo($output)}finally{$output.Dispose();$inflate.Dispose();$raw.Dispose()}
        if((Get-Item -LiteralPath $path).Length -ne $f.size -or (Get-FileHash -LiteralPath $path).Hash -ne $f.sha){throw "Falha de integridade em $($f.path)."}
    }
    if([IO.File]::ReadAllText("$stage\versao.txt").Trim() -cne $Instalar){throw 'Versão inconsistente.'}
    Ensure-Idle
    $Progresso.installing=$true
    foreach($f in ($changes|Sort-Object @{Expression={if($_.path -eq 'versao.txt'){2}elseif($_.path -eq 'Menu.ps1'){1}else{0}}})){
        $target=Confirm-Path $f.path
        $old=Join-Path $backup $f.path
        $file=Join-Path $stage $f.path
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target))
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($old))
        if([IO.File]::Exists($target)){[IO.File]::Replace($file,$target,$old)}else{[IO.File]::Move($file,$target)}
        $done.Add($f.path)
    }
    [pscustomobject]@{version=$Instalar;count=$done.Count;bytes=$Progresso.received}
}catch{
    $failure=$_
    $failed=@()
    for($i=$done.Count-1;$i -ge 0;$i--){
        $path=Join-Path $root $done[$i]
        $old=Join-Path $backup $done[$i]
        try{
            if([IO.File]::Exists($old)){[IO.File]::Copy($old,$path,$true)}else{[IO.File]::Delete($path)}
        }catch{$failed+=$done[$i]}
    }
    if($failed.Count){throw "Falha na restauração. Backup em $backup"}
    throw $failure
}finally{
    $lock.Dispose()
    if([IO.Directory]::Exists($stage) -and [IO.Path]::GetDirectoryName($stage) -eq $root -and [IO.Path]::GetFileName($stage) -match '^\.dimas-[a-f0-9]{32}$'){
        Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue
    }
}
