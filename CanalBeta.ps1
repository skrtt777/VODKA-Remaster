# A 0.5.7 cria a beta em uma nova pasta. O canal atual permanece separado.
# Funções chamadas só depois da validação do índice em Atualizar.ps1.
function Test-BetaEntry($entry,$index){
    if(!$entry -or $entry.sha -cnotmatch '^[a-f0-9]{64}$' -or
        $entry.offset -lt 0 -or $entry.length -lt 1 -or $entry.length -gt 256MB -or
        $entry.size -lt 0 -or $entry.size -gt 512MB -or
        ([long]$entry.offset+[long]$entry.length) -gt $index.bytes){
        throw 'Trecho inválido no índice da beta.'
    }
}
function Save-BetaEntry($entry,[string]$file,[string]$url,$index){
    if($Progresso.cancel){throw 'Instalação da beta cancelada.'}
    $raw=Read-Remote $url $entry.offset $entry.length $index.bytes
    try{
        $inflate=[IO.Compression.DeflateStream]::new($raw,[IO.Compression.CompressionMode]::Decompress)
        try{
            $stream=[IO.File]::Open($file,'CreateNew','Write','None')
            try{
                $buffer=[byte[]]::new(65536)
                while(($n=$inflate.Read($buffer,0,$buffer.Length)) -gt 0){
                    if($Progresso.cancel){throw 'Instalação da beta cancelada.'}
                    if($stream.Length+$n -gt $entry.size){throw 'Dados maiores que o esperado.'}
                    $stream.Write($buffer,0,$n)
                }
            }finally{$stream.Dispose()}
        }finally{$inflate.Dispose()}
    }finally{$raw.Dispose()}
    if((Get-Item -LiteralPath $file).Length -ne $entry.size -or (Get-FileHash -LiteralPath $file).Hash -ne $entry.sha){
        throw 'Não foi possível validar o download. Tente de novo.'
    }
}
function Install-BetaChannel($index,[switch]$CopyProgress,[switch]$DryRun){
    Ensure-Idle
    if($index.channel -cne 'beta' -or [version]$index.version -lt [version]'0.9.0' -or
        $index.installer.path -cne 'Instalar.ps1' -or $index.installer.size -gt 1MB -or $index.files.Count -gt 4096){
        throw 'O índice da beta não oferece uma instalação compatível.'
    }
    Test-BetaEntry $index.installer $index
    $parent=[IO.Path]::GetFullPath($env:LOCALAPPDATA).TrimEnd('\')
    $destination=Join-Path $parent 'VODKA-Remaster-Beta'
    if(Test-Path -LiteralPath $destination){throw 'A pasta da beta já existe. Use o atalho Dimas Vodka Beta e atualize por ele.'}
    $config=Confirm-Path 'jogo.txt'
    if(![IO.File]::Exists($config)){throw 'Abra o jogo ao menos uma vez pelo painel antes de testar a beta.'}
    $titlePath=[IO.File]::ReadAllText($config).Trim()
    if([IO.Path]::GetFileName($titlePath) -ine 'game_scarlett_master.exe' -or ![IO.File]::Exists($titlePath)){
        throw 'Localize o jogo com o instalador da beta. O caminho desta instalação não foi encontrado.'
    }
    $dir=Join-Path $parent ('.dimas-beta-'+[guid]::NewGuid().ToString('N'))
    $lock=[IO.File]::Open((Confirm-Path '.dimas-update.lock'),'OpenOrCreate','ReadWrite','None')
    try{
        [void][IO.Directory]::CreateDirectory($dir)
        $files=Join-Path $dir 'Arquivos'
        $manifest=[ordered]@{}
        $download=@()
        $source=[ordered]@{}
        $size=0L
        foreach($entry in $index.files){
            Test-BetaEntry $entry $index
            if($entry.path -match '(^|/)(CON|AUX|NUL|PRN|COM[0-9]|LPT[0-9])([./]|$)' -or
                $entry.path -notmatch '^(?:(?:AMD|Padrao|Pacotes|motores|runtime/(?:D3D12|sdl3|dlss|streamline|fsr|licenses|shader-replace))/.+|[a-z0-9_ .-]+)$'){
                throw 'A beta contém um caminho não permitido.'
            }
            $size+=[long]$entry.size
            $name=$entry.path.Replace('/','\')
            $manifest[$name]=$entry.sha
            $existing=Confirm-Path $name
            if([IO.File]::Exists($existing) -and (Get-FileHash -LiteralPath $existing).Hash -eq $entry.sha){
                $source[$name]=$existing
            }else{$download+=$entry}
        }
        $drive=[IO.DriveInfo]::new([IO.Path]::GetPathRoot($dir))
        if($size -gt 2GB -or $drive.AvailableFreeSpace -lt $size*2+128MB){throw 'Falta espaço para montar a beta. Libere espaço na unidade do Windows.'}
        $url="https://github.com/$repo/releases/download/v$($index.version)-beta/Dimas-Vodka.exe"
        $Progresso.total=[long]($download|Measure-Object length -Sum).Sum+$index.installer.length
        foreach($name in $manifest.Keys){
            $file=Join-Path $files $name
            [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($file))
            if($source.Contains($name)){[IO.File]::Copy($source[$name],$file)}
        }
        foreach($entry in $download){
            Save-BetaEntry $entry (Join-Path $files $entry.path) $url $index
        }
        $setup=Join-Path $dir 'Instalar.ps1'
        Save-BetaEntry $index.installer $setup $url $index
        [IO.File]::WriteAllText((Join-Path $dir 'manifesto.json'),($manifest|ConvertTo-Json -Compress))
        if([IO.File]::ReadAllText("$files\versao.txt").Trim() -cne $index.version){throw 'A versão montada não corresponde à beta solicitada.'}
        Ensure-Idle
        if($Progresso.cancel){throw 'Instalação da beta cancelada.'}
        $Progresso.installing=$true
        $options=@{Destino=$destination;Jogo=$titlePath;SomenteNova=$true;Teste=[bool]$DryRun}
        if($CopyProgress){$options.ImportarDe=$root}
        # O instalador referenciado pelo índice assinado valida também todos os
        # arquivos reaproveitados. Só depois publica a pasta de destino.
        & $setup @options |Out-Null
        [pscustomobject]@{version=$index.version;bytes=$Progresso.received;copied=$source.Count;downloaded=$download.Count;folder=$destination}
    }finally{
        $lock.Dispose()
        if([IO.Directory]::Exists($dir) -and [IO.Path]::GetDirectoryName($dir) -eq $parent -and
            [IO.Path]::GetFileName($dir) -match '^\.dimas-beta-[a-f0-9]{32}$' -and
            !([IO.File]::GetAttributes($dir) -band [IO.FileAttributes]::ReparsePoint)){
            Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}
