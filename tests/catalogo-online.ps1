# Teste opcional após publicar a ramificação beta. Trabalha apenas em uma pasta temporária.
$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
. "$repo\Transacao.ps1"
. "$repo\Pacotes.ps1"
. "$repo\Catalogo.ps1"
if(Get-Process vodka,Painel -ErrorAction SilentlyContinue){throw 'Feche o jogo e o F4 para testar a instalação.'}
$version=[IO.File]::ReadAllText("$repo\versao.txt").Trim()
$tmp=[IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$base=Join-Path $tmp ('DV-Online-'+[guid]::NewGuid().ToString('N'))
try{
    [void][IO.Directory]::CreateDirectory("$base\Mods")
    Copy-Item "$repo\versao.txt","$repo\assinatura.pub","$repo\Transacao.ps1","$repo\Pacotes.ps1","$repo\Catalogo.ps1" $base
    $docs=Read-SignedMods (Get-ModBytes 'indice.json' 512KB) "$base\assinatura.pub"
    $chosen=@($docs.packages|Where-Object {$_.id -cin 'dimas-ciano','dimas-telemetria' -and $_.version -ceq '1.0.0'})
    if($chosen.Count -ne 2){throw 'O catálogo publicado não tem os dois exemplos esperados.'}
    foreach($p in $chosen){
        $name="$($p.id)-$($p.version).zip"
        if($p.sha256 -ine (Get-LocalHash "$repo\Catalogo\$name")){throw 'O exemplo publicado difere da versão local.'}
    }
    $job=[PowerShell]::Create()
    try{
        [void]$job.AddScript({
            param($root,$version,$packages)
            $ErrorActionPreference='Stop'
            . "$root\Transacao.ps1"
            . "$root\Pacotes.ps1"
            . "$root\Catalogo.ps1"
            Install-DataPackages $root $version $packages -ActivateUpdates
        }).AddArgument($base).AddArgument($version).AddArgument($chosen)
        $handle=$job.BeginInvoke()
        $result=$job.EndInvoke($handle)
        if($job.HadErrors -or $result.Count -ne 1 -or $result[0].Installed -ne 2){throw "Falha na instalação. $($job.Streams.Error)"}
    }finally{$job.Dispose()}
    $plan=Read-ModPlan $base $version
    $set=@(Resolve-ModOrder @($plan.index.Values))
    if($set.Count -ne 2 -or $set[0].Id -cne 'dimas-ciano' -or $set[1].Id -cne 'dimas-telemetria'){throw 'Conjunto final incorreto.'}
    foreach($item in $set){
        if($item.Hash -ine (Get-LocalHash "$repo\Pacotes\$($item.Id)\$($item.Version)\mod.json")){throw 'Manifesto divergente.'}
    }
    if([IO.File]::Exists("$base\Mods\selecionados.json")){throw 'O teste não autorizou ativação inicial.'}
    'Catálogo online • índice assinado, dois downloads, conteúdo, instalação e combinação conferidos'
}finally{
    if([IO.Directory]::Exists($base) -and [IO.Path]::GetDirectoryName($base) -eq $tmp.TrimEnd('\') -and
       [IO.Path]::GetFileName($base) -match '^DV-Online-[0-9a-f]{32}$' -and !([IO.File]::GetAttributes($base) -band [IO.FileAttributes]::ReparsePoint)){
        Remove-Item -LiteralPath $base -Recurse -Force
    }
}
