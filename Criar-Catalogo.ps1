[CmdletBinding(DefaultParameterSetName='Catalogo')]
param(
    [Parameter(ParameterSetName='Catalogo')][switch]$Assinar,
    [Parameter(Mandatory,ParameterSetName='Local')][string]$Pasta,
    [Parameter(Mandatory,ParameterSetName='Local')][string]$Destino
)
$ErrorActionPreference='Stop'
. "$PSScriptRoot\Transacao.ps1"
. "$PSScriptRoot\Pacotes.ps1"
. "$PSScriptRoot\Catalogo.ps1"
Add-Type -AssemblyName System.IO.Compression.FileSystem
Add-Type -AssemblyName System.IO.Compression
$version=[IO.File]::ReadAllText("$PSScriptRoot\versao.txt").Trim()
function New-CatalogZip($mod,[string]$dir,[switch]$Conferir){
    $id=$mod.Id+'@'+$mod.Version
    $output=Get-LocalPath $dir ($id.Replace('@','-')+'.zip')
    $tmp=$output+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
    try{
        $zip=[IO.Compression.ZipFile]::Open($tmp,[IO.Compression.ZipArchiveMode]::Create)
        try{
            foreach($name in 'mod.json','dados.json'){
                $item=$zip.CreateEntry($name,[IO.Compression.CompressionLevel]::Optimal)
                $item.LastWriteTime=[DateTimeOffset]::new(2026,1,1,0,0,0,[timespan]::Zero)
                $buf=[IO.File]::ReadAllBytes((Join-Path $mod.Dir $name))
                $stream=$item.Open()
                try{$stream.Write($buf,0,$buf.Length)}finally{$stream.Dispose()}
            }
        }finally{$zip.Dispose()}
        if($Conferir){
            $extracted=Expand-DataPackage $tmp (Join-Path $mod.Dir 'conferencia') $version
            if($extracted.Hash -cne $mod.Hash){throw 'O manifesto mudou durante a compactação.'}
        }
        if([IO.File]::Exists($output)){
            if((Get-LocalHash $tmp) -ne (Get-LocalHash $output)){throw "Mude a versão antes de publicar conteúdo diferente para $id."}
        }else{[IO.File]::Move($tmp,$output)}
    }finally{if([IO.File]::Exists($tmp)){[IO.File]::Delete($tmp)}}
    return $output
}
if($PSCmdlet.ParameterSetName -eq 'Local'){
    # Produz o ZIP sem reescrever os originais ou usar a chave do catálogo.
    $src=(Resolve-Path -LiteralPath $Pasta).ProviderPath
    $dest=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Destino)
    if(![IO.Directory]::Exists($src) -or ([IO.File]::GetAttributes($src) -band [IO.FileAttributes]::ReparsePoint)){throw 'A pasta de origem deve ser local.'}
    $meta=Read-ModJson (Get-LocalPath $src 'mod.json')
    if($meta.files -isnot [array] -or $meta.files.Count -ne 1 -or $meta.files[0].path -cne 'dados.json'){throw 'Liste apenas dados.json em files.'}
    $data=Get-LocalPath $src 'dados.json'
    [void](Read-ModJson $data)
    $temp=[IO.Path]::GetFullPath([IO.Path]::GetTempPath())
    $work=Join-Path $temp ('DV-ModBuild-'+[guid]::NewGuid().ToString('N'))
    try{
        [void][IO.Directory]::CreateDirectory($work)
        [IO.File]::Copy($data,"$work\dados.json")
        $sha=(Get-LocalHash "$work\dados.json").ToLowerInvariant()
        if($meta.files[0].sha256 -ceq $sha){[IO.File]::Copy((Get-LocalPath $src 'mod.json'),"$work\mod.json")}
        else{
            $meta.files=@([ordered]@{path='dados.json';sha256=$sha})
            Write-LocalText "$work\mod.json" ($meta|ConvertTo-Json -Depth 8)
        }
        $mod=Read-DataMod $work $version
        if(!$mod.Compatible){throw 'O mod exige outra versão do painel ou do motor.'}
        [void][IO.Directory]::CreateDirectory($dest)
        if([IO.File]::GetAttributes($dest) -band [IO.FileAttributes]::ReparsePoint){throw 'Destino de pacote redirecionado.'}
        $output=New-CatalogZip $mod $dest -Conferir
        [pscustomobject]@{arquivo=$output;bytes=(Get-Item -LiteralPath $output).Length;sha256=(Get-LocalHash $output)}
    }finally{
        if([IO.Directory]::Exists($work) -and [IO.Path]::GetDirectoryName($work) -eq $temp.TrimEnd('\') -and
           [IO.Path]::GetFileName($work) -match '^DV-ModBuild-[0-9a-f]{32}$' -and
           !([IO.File]::GetAttributes($work) -band [IO.FileAttributes]::ReparsePoint)){
            Remove-Item -LiteralPath $work -Recurse -Force
        }
    }
    return
}
$issues=[Collections.Generic.List[string]]::new()
$mods=Find-DataMods $PSScriptRoot $version $issues
if($issues.Count){throw ($issues -join '; ')}
$dir=Get-LocalPath $PSScriptRoot 'Catalogo'
[void][IO.Directory]::CreateDirectory($dir)
$packages=@(foreach($id in ($mods.Keys|Sort-Object)){
    $mod=$mods[$id]
    if(!$mod.Dir.StartsWith("$PSScriptRoot\Pacotes\",[StringComparison]::OrdinalIgnoreCase)){continue}
    $output=New-CatalogZip $mod $dir
    [ordered]@{id=$mod.Id;version=$mod.Version;name=$mod.Name;description=$mod.Description;bytes=(Get-Item $output).Length;sha256=(Get-LocalHash $output)}
})
if(!$packages.Count){throw 'Nenhum mod encontrado.'}
if($Assinar){
    $signer=[Security.Cryptography.CngKey]::Open('DimasVodka.Update.1')
    try{
        $public=[Convert]::ToBase64String($signer.Export([Security.Cryptography.CngKeyBlobFormat]::GenericPublicBlob))
        if($public -cne [IO.File]::ReadAllText("$PSScriptRoot\assinatura.pub").Trim()){throw 'Chave de publicação diferente.'}
        $rsa=[Security.Cryptography.RSACng]::new($signer)
        $body=[ordered]@{app='DimasVodka.Mods';schema=1;packages=$packages}
        $bytes=[Text.Encoding]::UTF8.GetBytes(($body|ConvertTo-Json -Depth 6 -Compress))
        $sig=$rsa.SignData($bytes,[Security.Cryptography.HashAlgorithmName]::SHA256,[Security.Cryptography.RSASignaturePadding]::Pkcs1)
        $envelope=[ordered]@{data=[Convert]::ToBase64String($bytes);signature=[Convert]::ToBase64String($sig)}
        $txt=$envelope|ConvertTo-Json -Compress
        [void](Read-SignedMods ([Text.Encoding]::UTF8.GetBytes($txt)) "$PSScriptRoot\assinatura.pub")
        Write-LocalText "$dir\indice.json" $txt
    }finally{if($rsa){$rsa.Dispose()};$signer.Dispose()}
}
$packages | ForEach-Object {"$($_.id) $($_.version) · $($_.bytes) bytes"}
