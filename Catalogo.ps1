# Catálogo de dados. Os endereços são fixos e cada pacote é validado antes da instalação.
function Get-ModBytes([string]$relative,[int]$limit){
    if($relative -cnotmatch '^(indice\.json|[a-z0-9-]+-\d+\.\d+\.\d+\.zip)$'){throw 'Caminho inválido no catálogo.'}
    if($ghToken){return ,(Read-GhContent $ghToken "Catalogo/$relative" $limit)}
    $url="https://raw.githubusercontent.com/skrtt777/VODKA-Remaster/beta/Catalogo/$relative"
    [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
    $request=[Net.HttpWebRequest]::Create($url)
    $request.Timeout=12000;$request.ReadWriteTimeout=15000
    $request.UserAgent='DimasVodka-Mods/1'
    $request.AllowAutoRedirect=$false
    $request.CachePolicy=[Net.Cache.RequestCachePolicy]::new([Net.Cache.RequestCacheLevel]::NoCacheNoStore)
    $resp=$request.GetResponse()
    try{
        if([int]$resp.StatusCode -ne 200 -or $resp.ContentLength -gt $limit){throw 'Resposta inválida do catálogo.'}
        $data=[IO.MemoryStream]::new()
        try{
            $buf=[byte[]]::new(16384)
            $stream=$resp.GetResponseStream()
            while(($n=$stream.Read($buf,0,$buf.Length)) -gt 0){
                if($data.Length+$n -gt $limit){throw 'Pacote maior que o limite.'}
                $data.Write($buf,0,$n)
            }
            return ,$data.ToArray()
        }finally{$data.Dispose()}
    }finally{$resp.Dispose()}
}
function Read-SignedMods([byte[]]$bytes,[string]$publicPath){
    if(!$bytes.Length -or $bytes.Length -gt 512KB){throw 'Catálogo ausente ou muito grande.'}
    $outer=[Text.Encoding]::UTF8.GetString($bytes)|ConvertFrom-Json -ErrorAction Stop
    $data=[Convert]::FromBase64String($outer.data)
    $sig=[Convert]::FromBase64String($outer.signature)
    $key=[Security.Cryptography.CngKey]::Import([Convert]::FromBase64String([IO.File]::ReadAllText($publicPath)),[Security.Cryptography.CngKeyBlobFormat]::GenericPublicBlob)
    $rsa=[Security.Cryptography.RSACng]::new($key)
    try{
        if(!$rsa.VerifyData($data,$sig,[Security.Cryptography.HashAlgorithmName]::SHA256,[Security.Cryptography.RSASignaturePadding]::Pkcs1)){throw 'Assinatura inválida no catálogo de mods.'}
    }finally{$rsa.Dispose();$key.Dispose()}
    $doc=[Text.Encoding]::UTF8.GetString($data)|ConvertFrom-Json -ErrorAction Stop
    if($doc.app -cne 'DimasVodka.Mods' -or $doc.schema -ne 1 -or $doc.packages -isnot [array] -or $doc.packages.Count -gt 150){throw 'Formato de catálogo incompatível.'}
    $seen=@{}
    foreach($pack in $doc.packages){
        if(!(Test-ModId $pack.id) -or !(Test-ModVersion $pack.version) -or $pack.name -isnot [string] -or $pack.name.Length -gt 55 -or $pack.bytes -isnot [int] -or $pack.bytes -gt 128KB -or $pack.bytes -lt 1 -or $pack.sha256 -notmatch '^[0-9a-f]{64}$'){throw 'Pacote inválido no catálogo.'}
        $key=$pack.id+'@'+$pack.version
        if($seen[$key]){throw 'Versão duplicada no catálogo.'}
        $seen[$key]=$true
    }
    return $doc
}
function Expand-DataPackage([string]$path,[string]$stage,[string]$version){
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $file=Get-Item -LiteralPath $path -ErrorAction Stop
    if($file.Length -gt 128KB -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Pacote acima do limite ou link simbólico.'}
    if([IO.Directory]::Exists($stage)){throw 'Destino temporário ocupado.'}
    [void][IO.Directory]::CreateDirectory($stage)
    $zip=[IO.Compression.ZipFile]::OpenRead($file.FullName)
    try{
        if($zip.Entries.Count -ne 2){throw 'Esperados somente mod.json e dados.json.'}
        $seen=@{}
        foreach($entry in $zip.Entries){
            if($entry.FullName -cnotin 'mod.json','dados.json' -or $seen[$entry.FullName] -or $entry.Length -le 0 -or $entry.Length -gt 32KB -or (($entry.ExternalAttributes -shr 16) -band 0xF000) -eq 0xA000){throw 'Arquivo desconhecido, repetido ou inválido no pacote.'}
            $seen[$entry.FullName]=$true
            $source=$entry.Open()
            $dest=[IO.File]::Open((Get-LocalPath $stage $entry.FullName),'CreateNew','Write','None')
            try{
                $buf=[byte[]]::new(8192)
                while(($n=$source.Read($buf,0,$buf.Length)) -gt 0){
                    if($dest.Length+$n -gt $entry.Length){throw 'Conteúdo excede o tamanho declarado.'}
                    $dest.Write($buf,0,$n)
                }
                if($dest.Length -ne $entry.Length){throw 'Pacote incompleto.'}
            }finally{$source.Dispose();$dest.Dispose()}
        }
    }finally{$zip.Dispose()}
    $p=Read-DataMod $stage $version
    if(!$p.Compatible){throw 'Versão incompatível com este painel ou motor.'}
    return $p
}
function Install-DataPackages([string]$base,[string]$version,$packages,[string]$localFile='',[switch]$ActivateUpdates){
    if((Get-Process vodka,Painel -ErrorAction SilentlyContinue)){throw 'Feche o jogo antes de alterar os mods.'}
    $temp=Get-LocalPath $base ('.dimas-mods-'+[guid]::NewGuid().ToString('N'))
    $updateLock=Lock-Local $base update
    $settingsLock=$null
    try{
        $settingsLock=Lock-Local $base
        if([IO.File]::ReadAllText("$base\versao.txt").Trim() -ne $version){throw 'Reabra o painel antes de atualizar os mods.'}
        $plan=Read-ModPlan $base $version
        if($plan.invalid){throw 'Limpe ou corrija a seleção de mods antes de instalar.'}
        $entries=@($packages)
        if($localFile){$entries=@(@{id='local'})}
        if(!$entries.Count -or $entries.Count -gt 32){throw 'Selecione de 1 a 32 mods.'}
        Assert-FreeSpace $base (256KB*$entries.Count)
        [void][IO.Directory]::CreateDirectory($temp)
        $files=@()
        $add=@{}
        $modified=$false
        $i=0
        foreach($entry in $entries){
            $i++
            $package=$localFile
            if(!$localFile){
                $package="$temp\$i.zip"
                $bytes=Get-ModBytes "$($entry.id)-$($entry.version).zip" $entry.bytes
                if($bytes.Length -ne $entry.bytes){throw 'Tamanho diferente do catálogo.'}
                [IO.File]::WriteAllBytes($package,$bytes)
                if((Get-LocalHash $package) -ne $entry.sha256){throw 'O arquivo não corresponde ao catálogo assinado.'}
            }
            $m=Expand-DataPackage $package "$temp\entrada-$i" $version
            if(!$localFile -and ($m.Id -cne $entry.id -or $m.Version -cne $entry.version)){throw 'Versão diferente do catálogo.'}
            if($add[$m.Id]){throw 'Selecione apenas uma versão por mod.'}
            $key=$m.id+'@'+$m.version
            if($plan.index[$key]){throw "O pacote $key já está instalado."}
            $rel="Mods/pacotes/$($m.id)/$($m.version)"
            if([IO.Directory]::Exists((Get-LocalPath $base $rel))){throw 'A pasta do mod já existe. Repare a cópia local primeiro.'}
            [void][IO.Directory]::CreateDirectory("$temp\Mods\pacotes\$($m.Id)")
            [IO.Directory]::Move("$temp\entrada-$i","$temp\$rel")
            $files+="$rel/mod.json","$rel/dados.json"
            $add[$m.Id]=$m
            if($ActivateUpdates -and $plan.data[$m.Id]){
                if($plan.pins[$m.Id]){throw "Versão fixada: $($m.Id)"}
                if([version]$m.Version -le [version]$plan.data[$m.Id].Version){throw 'Versão igual ou anterior. Use o seletor para voltar.'}
                $plan.data[$m.Id]=$m
                $modified=$true
            }
        }
        # Validar o conjunto antes de mover o primeiro arquivo.
        $trial=$plan.data.Clone()
        foreach($k in $add.Keys){$trial[$k]=$add[$k]}
        [void](Resolve-ModOrder $trial.Values)
        if($modified){
            $items=@(foreach($item in (Resolve-ModOrder $plan.data.Values)){
                @{id=$item.Id;version=$item.Version;sha256=$item.Hash;pinned=[bool]$plan.pins[$item.Id]}
            })
            Write-LocalText "$temp\Mods\selecionados.json" (@{schema=1;items=$items}|ConvertTo-Json -Depth 5 -Compress)
            $files+='Mods/selecionados.json'
        }
        if((Get-Process vodka,Painel -ErrorAction SilentlyContinue)){throw 'Feche a partida antes de aplicar.'}
        Start-LocalWrite $base $temp 'mods' $files
        [pscustomobject]@{Installed=$entries.Count;Updated=$modified}
    }finally{
        if($settingsLock){$settingsLock.Dispose()}
        $updateLock.Dispose()
        if([IO.Directory]::Exists($temp) -and [IO.Path]::GetDirectoryName($temp) -eq $base -and [IO.Path]::GetFileName($temp) -match '^\.dimas-mods-[0-9a-f]{32}$'){
            Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}


# Criador local de pacotes declarativos. O arquivo pode ser compartilhado sem dados da máquina.
function Export-ColorMod([string]$rgb,[string]$path){
    if($rgb -cnotmatch '\A[0-9A-Fa-f]{6}\z' -or [IO.Path]::GetExtension($path) -ine '.zip'){throw 'Informe uma cor RGB e escolha um arquivo ZIP.'}
    if([IO.File]::Exists($path) -and ([IO.File]::GetAttributes($path) -band [IO.FileAttributes]::ReparsePoint)){throw 'Escolha outro arquivo ZIP.'}
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    Add-Type -AssemblyName System.IO.Compression
    $rgb=$rgb.ToUpperInvariant()
    $data=[Text.Encoding]::UTF8.GetBytes((@{hudTheme="#$rgb"} | ConvertTo-Json -Compress))
    $sha=[Security.Cryptography.SHA256]::Create()
    try{$digest=[BitConverter]::ToString($sha.ComputeHash($data)).Replace('-','').ToLowerInvariant()}finally{$sha.Dispose()}
    $meta=[ordered]@{
        id='tema-'+$rgb.ToLowerInvariant()
        name="Tema $rgb"
        description="Personaliza os realces e cartões do F4 com a cor #$rgb. Use um tema por vez."
        kind='data';version='1.0.0';apiVersion=1
        panel=[ordered]@{min='0.9.0';max='1.0.99'}
        engine=[ordered]@{min='0.9.0';max='1.0.99'}
        order=10;dependencies=@();conflicts=@()
        files=@([ordered]@{path='dados.json';sha256=$digest})
    }
    $entries=[ordered]@{'mod.json'=[Text.Encoding]::UTF8.GetBytes(($meta|ConvertTo-Json -Depth 5 -Compress));'dados.json'=$data}
    $temp=$path+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
    try{
        $archive=[IO.Compression.ZipFile]::Open($temp,[IO.Compression.ZipArchiveMode]::Create)
        try{
            foreach($name in $entries.Keys){
                $e=$archive.CreateEntry($name,[IO.Compression.CompressionLevel]::Optimal)
                $e.LastWriteTime=[DateTimeOffset]::new(2026,1,1,0,0,0,[timespan]::Zero)
                $stream=$e.Open()
                try{$stream.Write($entries[$name],0,$entries[$name].Length)}finally{$stream.Dispose()}
            }
        }finally{$archive.Dispose()}
        if([IO.File]::Exists($path)){[IO.File]::Replace($temp,$path,[NullString]::Value)}else{[IO.File]::Move($temp,$path)}
    }finally{if([IO.File]::Exists($temp)){[IO.File]::Delete($temp)}}
}
