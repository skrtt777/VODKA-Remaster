param([switch]$Assinar)
$ErrorActionPreference='Stop'
. "$PSScriptRoot\Transacao.ps1"
. "$PSScriptRoot\Pacotes.ps1"
. "$PSScriptRoot\Catalogo.ps1"
Add-Type -AssemblyName System.IO.Compression.FileSystem
Add-Type -AssemblyName System.IO.Compression
$version=[IO.File]::ReadAllText("$PSScriptRoot\versao.txt").Trim()
$issues=[Collections.Generic.List[string]]::new()
$mods=Find-DataMods $PSScriptRoot $version $issues
if($issues.Count){throw ($issues -join '; ')}
$dir=Get-LocalPath $PSScriptRoot 'Catalogo'
[void][IO.Directory]::CreateDirectory($dir)
$packages=@(foreach($id in ($mods.Keys|Sort-Object)){
    $mod=$mods[$id]
    if(!$mod.Dir.StartsWith("$PSScriptRoot\Pacotes\",[StringComparison]::OrdinalIgnoreCase)){continue}
    $output=Join-Path $dir ($id.Replace('@','-')+'.zip')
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
        if([IO.File]::Exists($output)){
            if((Get-LocalHash $tmp) -ne (Get-LocalHash $output)){throw "Mude a versão antes de publicar conteúdo diferente para $id."}
        }else{[IO.File]::Move($tmp,$output)}
    }finally{if([IO.File]::Exists($tmp)){[IO.File]::Delete($tmp)}}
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
