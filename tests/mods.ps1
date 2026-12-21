$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
. "$repo\Transacao.ps1"
. "$repo\Pacotes.ps1"
. "$repo\Catalogo.ps1"
Add-Type -AssemblyName System.IO.Compression.FileSystem
Add-Type -AssemblyName System.IO.Compression
function Check($ok,[string]$label){if(!$ok){throw $label}}
function Reject([scriptblock]$act,[string]$label){
    try{& $act}catch{return}
    throw "Aceitou $label"
}
function New-BadOrUpdated([string]$path,[string]$kind){
    $src="$repo\Pacotes\dimas-ciano\1.0.0"
    $m=Read-ModJson "$src\mod.json"
    $m.version='1.0.1'
    $m.name='Teste de atualização'
    if($kind -eq 'invalid'){$m.files[0].sha256='0'*64}
    if($kind -in 'incompatible','engine-later'){
        $current=[version]$version
        $next='{0}.{1}.{2}' -f $current.Major,$current.Minor,($current.Build+1)
        $range=if($kind -eq 'incompatible'){$m.panel}else{$m.engine}
        $range.min=$next
        $range.max=$next
    }
    if($kind -eq 'panel-earlier'){$m.panel.min='0.8.0';$m.panel.max='0.8.99'}
    if($kind -eq 'engine-earlier'){$m.engine.min='0.8.0';$m.engine.max='0.8.99'}
    if($kind -eq 'ok'){
        foreach($range in $m.panel,$m.engine){$range.min=$version;$range.max=$version}
    }
    if($kind -eq 'dependencies'){$m.dependencies=@('dimas-ausente')}
    if($kind -eq 'conflicts'){$m.conflicts=@('dimas-telemetria')}
    $z=[IO.Compression.ZipFile]::Open($path,[IO.Compression.ZipArchiveMode]::Create)
    try{
        $entry=$z.CreateEntry('mod.json')
        $stream=$entry.Open()
        $txt=[Text.Encoding]::UTF8.GetBytes(($m|ConvertTo-Json -Depth 5))
        try{$stream.Write($txt,0,$txt.Length)}finally{$stream.Dispose()}
        $name=switch($kind){'traversal'{'../dados.json'}'duplicate'{'mod.json'}'binary'{'teste.dll'}default{'dados.json'}}
        [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($z,"$src\dados.json",$name)
    }finally{$z.Dispose()}
}
$base=Join-Path ([IO.Path]::GetTempPath()) ('DV-Mods-'+[guid]::NewGuid().ToString('N'))
try{
    $version=[IO.File]::ReadAllText("$repo\versao.txt").Trim()
    Write-LocalText "$base\versao.txt" $version
    $bytes=[IO.File]::ReadAllBytes("$repo\Catalogo\indice.json")
    $doc=Read-SignedMods $bytes "$repo\assinatura.pub"
    Check ($doc.packages.Count -ge 2) 'Índice incompleto'
    $invalid=[Text.Encoding]::UTF8.GetString($bytes)|ConvertFrom-Json
    $invalid.data=[Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes('{}'))
    Reject {Read-SignedMods ([Text.Encoding]::UTF8.GetBytes(($invalid |ConvertTo-Json))) "$repo\assinatura.pub"} 'catálogo adulterado'
    function Get-ModBytes([string]$relative,[int]$limit){
        if($relative -eq 'dimas-ciano-1.0.1.zip'){return ,([IO.File]::ReadAllBytes("$base\update.zip"))}
        return ,([IO.File]::ReadAllBytes("$repo\Catalogo\$relative"))
    }
    $check=Install-DataPackages $base $version $doc.packages
    Check ($check.Installed -eq 2) 'Instalação simultânea'
    $p=Read-ModPlan $base $version
    Check ($p.index.Count -eq 2) 'Descoberta'
    $c=$p.index['dimas-ciano@1.0.0']
    $d=$p.index['dimas-telemetria@1.0.0']
    $c.Dependencies=@($d.Id)
    Check (@(Resolve-ModOrder @($c,$d))[0].Id -eq $d.Id) 'Ordem de dependência'
    $d.Dependencies=@($c.Id)
    Reject {Resolve-ModOrder @($c,$d)} 'ciclo'
    $d.Dependencies=@();$c.Dependencies=@()
    function Select-TestMods($a,$b,[bool]$pinned){
        $list=@(@{id=$a.Id;version=$a.Version;sha256=$a.Hash;pinned=$pinned},@{id=$b.Id;version=$b.Version;sha256=$b.Hash;pinned=$false})
        Write-LocalText "$base\Mods\selecionados.json" (@{schema=1;items=$list}|ConvertTo-Json -Depth 5)
    }
    Select-TestMods $c $d $true
    foreach($mode in 'traversal','duplicate','binary','invalid','incompatible','engine-later','panel-earlier','engine-earlier','dependencies','conflicts'){
        New-BadOrUpdated "$base\$mode.zip" $mode
        Reject {Install-DataPackages $base $version @() "$base\$mode.zip"} $mode
    }
    New-BadOrUpdated "$base\update.zip" 'ok'
    $update=@{id=$c.Id;version='1.0.1';sha256=(Get-LocalHash "$base\update.zip");bytes=(Get-Item "$base\update.zip").Length}
    Reject {Install-DataPackages $base $version @($update) -ActivateUpdates} 'mudar versão fixada'
    Select-TestMods $c $d $false
    $changed=Install-DataPackages $base $version @($update) -ActivateUpdates
    $plan=Read-ModPlan $base $version
    Check ($changed.Updated -and $plan.data[$c.Id].Version -eq '1.0.1' -and $plan.data[$d.Id].Hash -eq $d.Hash) 'Atualização seletiva'
    Select-TestMods $c $d $true
    Check ((Read-ModPlan $base $version).data[$c.Id].Version -eq '1.0.0') 'Reverter'
    Write-LocalText "$base\Mods\teste.asi" 'exemplo inerte'
    Write-LocalText "$base\mods-ativos.txt" "$(Get-LocalHash "$base\Mods\teste.asi")`tteste.asi"
    Check ((Read-ModPlan $base $version).native.Count -eq 1) 'Leitura de módulo selecionado'
    Write-LocalText "$base\Mods\teste.asi" 'alterado'
    Check ((Read-ModPlan $base $version).invalid) 'Revalidar módulo nativo'
    'Catálogo, instalação, versões, dependências, conflitos, assinatura e arquivos inválidos OK'
}finally{
    if([IO.Directory]::Exists($base) -and [IO.Path]::GetFileName($base) -match '^DV-Mods-[0-9a-f]{32}$'){Remove-Item -LiteralPath $base -Recurse -Force}
}
