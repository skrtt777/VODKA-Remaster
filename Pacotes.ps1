# API de mods de dados v1. Somente dois campos declarativos podem chegar ao F4.
function Test-ModId($id){return ($id -is [string] -and $id -cmatch '^[a-z][a-z0-9-]{1,45}[a-z0-9]$' -and $id -notmatch '^(con|prn|aux|nul|com\d|lpt\d)$')}
function Test-ModVersion($v){return ($v -is [string] -and $v -cmatch '^(0|[1-9][0-9]{0,4})(\.(0|[1-9][0-9]{0,4})){2}$')}
function Read-ModJson([string]$path,[int]$limit=32768){
    $file=Get-Item -LiteralPath $path -ErrorAction Stop
    if($file.PSIsContainer -or !$file.Length -or $file.Length -gt $limit -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Arquivo de mod inválido.'}
    $raw=[IO.File]::ReadAllText($path,[Text.UTF8Encoding]::new($false,$true))
    if(!$raw.TrimStart().StartsWith('{')){throw 'Era esperado um objeto JSON.'}
    $obj=$raw | ConvertFrom-Json -ErrorAction Stop
    if($obj -isnot [pscustomobject] -or $obj -is [array]){throw 'Estrutura inválida.'}
    return $obj
}
function Read-DataMod([string]$dir,[string]$version){
    $path=Get-LocalPath $dir 'mod.json'
    $payload=Get-LocalPath $dir 'dados.json'
    $m=Read-ModJson $path
    if($m.apiVersion -isnot [int] -or $m.apiVersion -ne 1 -or $m.kind -cne 'data' -or !(Test-ModId $m.id) -or !(Test-ModVersion $m.version)){throw 'ID, tipo ou versão do mod inválido.'}
    if($m.name -isnot [string] -or $m.name -notmatch '^[\p{L}\p{N} ._×+-]{2,55}$' -or $m.description -isnot [string] -or $m.description.Length -gt 300 -or $m.description -match '[\x00-\x1f]'){throw 'Título ou descrição inválida.'}
    if($m.order -isnot [int] -or $m.order -lt 0 -or $m.order -gt 999){throw 'Ordem inválida.'}
    $compatible=$true
    foreach($k in 'panel','engine'){
        $range=$m.$k
        if(!(Test-ModVersion $range.min) -or !(Test-ModVersion $range.max) -or [version]$range.min -gt [version]$range.max){throw 'Intervalo de compatibilidade inválido.'}
        if([version]$version -lt [version]$range.min -or [version]$version -gt [version]$range.max){$compatible=$false}
    }
    $seen=@{}
    foreach($group in 'dependencies','conflicts'){
        if($m.$group -isnot [array] -or $m.$group.Count -gt 32){throw 'Lista de dependências inválida.'}
        foreach($dep in $m.$group){
            if(!(Test-ModId $dep) -or $dep -eq $m.id -or $seen[$dep]){throw 'ID de dependência repetido ou inválido.'}
            $seen[$dep]=$true
        }
    }
    if($m.files -isnot [array] -or $m.files.Count -ne 1 -or $m.files[0].path -cne 'dados.json' -or $m.files[0].sha256 -notmatch '^[0-9a-f]{64}$'){throw 'A API v1 aceita somente dados.json.'}
    $d=Read-ModJson $payload
    if((Get-LocalHash $payload) -ne $m.files[0].sha256){throw "Conteúdo alterado em $($m.id)."}
    if(@($d.PSObject.Properties.Name).Count -ne 1 -or !(
        ($d.PSObject.Properties.Name -ccontains 'hudTheme' -and $d.hudTheme -is [string] -and $d.hudTheme -cmatch '\A(cyan|#[A-F0-9]{6})\z') -or
        ($d.PSObject.Properties.Name -ccontains 'diagnostics' -and $d.diagnostics -is [bool] -and $d.diagnostics)
    )){throw 'Ação desconhecida para a API de dados v1.'}
    [pscustomobject]@{Id=$m.id;Version=$m.version;Name=$m.name;Description=$m.description;Order=$m.order;Dependencies=$m.dependencies;Conflicts=$m.conflicts;Compatible=$compatible;Hash=(Get-LocalHash $path);Data=$d;Dir=$dir}
}
function Resolve-ModOrder($selected){
    $byId=@{}
    foreach($m in @($selected)){
        if(!$m){continue}
        if(!$m.Compatible){throw "$($m.Name) é incompatível com esta versão do painel."}
        if($byId[$m.Id]){throw "Duas versões de $($m.Id) foram selecionadas."}
        $byId[$m.Id]=$m
    }
    $flags=@{}
    foreach($m in $byId.Values){
        foreach($k in $m.Conflicts){if($byId[$k]){throw "Conflito entre $($m.Id) e $k."}}
        foreach($k in $m.Dependencies){if(!$byId[$k]){throw "$($m.Id) depende de $k."}}
        foreach($k in $m.Data.PSObject.Properties.Name){if($flags[$k]){
            if($k -eq 'hudTheme'){throw 'Escolha apenas um tema do F4 por vez.'}
            throw "Dois mods alteram $k."
        };$flags[$k]=$true}
    }
    $done=@{}
    while($done.Count -lt $byId.Count){
        $available=@(foreach($m in $byId.Values){
            if($done[$m.Id]){continue}
            if(!@($m.Dependencies|Where-Object {!$done[$_]}).Count){$m}
        })
        if(!$available.Count){throw 'As dependências dos mods formam um ciclo.'}
        $next=$available|Sort-Object Order,Id|Select-Object -First 1
        $done[$next.Id]=$true
        $next
    }
}
function Find-DataMods([string]$base,[string]$version,$problems){
    $index=@{}
    foreach($source in 'Pacotes','Mods/pacotes'){
        $root=Get-LocalPath $base $source
        if(![IO.Directory]::Exists($root)){continue}
        foreach($folder in (Get-ChildItem -LiteralPath $root -Directory)){
            if(!(Test-ModId $folder.Name) -or ($folder.Attributes -band [IO.FileAttributes]::ReparsePoint)){continue}
            foreach($item in (Get-ChildItem -LiteralPath $folder.FullName -Directory)){
                if(!(Test-ModVersion $item.Name) -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)){continue}
                try{
                    $m=Read-DataMod $item.FullName $version
                    if($m.Id -cne $folder.Name -or $m.Version -ne $item.Name){throw 'A pasta não corresponde ao manifesto.'}
                    $key=$m.Id+'@'+$m.Version
                    if($index[$key] -and $index[$key].Hash -ne $m.Hash){throw 'Versão duplicada com conteúdo diferente.'}
                    if(!$index[$key]){$index[$key]=$m}
                }catch{[void]$problems.Add("$($folder.Name)  $($item.Name)  ·  $($_.Exception.Message)")}
            }
        }
    }
    return $index
}
function Read-ModPlan([string]$base,[string]$version){
    $issues=[Collections.Generic.List[string]]::new()
    $plan=@{index=@{};data=@{};pins=@{};native=@{};files=@{};problems=$issues;dirty=$false;invalid=$false;catalog=@{};version=$version}
    try{
        $plan.index=Find-DataMods $base $version $issues
        $path=Get-LocalPath $base 'Mods/selecionados.json'
        if([IO.File]::Exists($path)){
            $settings=Read-ModJson $path
            if($settings.schema -ne 1 -or $settings.items -isnot [array]){throw 'Seleção de pacotes inválida.'}
            foreach($entry in $settings.items){
                if(!(Test-ModId $entry.id) -or !(Test-ModVersion $entry.version) -or $plan.data[$entry.id] -or $entry.pinned -isnot [bool]){throw 'Seleção de pacotes inválida.'}
                $key=$entry.id+'@'+$entry.version
                $p=$plan.index[$key]
                if(!$p -or $p.Hash -ne $entry.sha256 -or !$p.Compatible){throw "Reveja a seleção de $key antes de jogar com mods."}
                $plan.data[$entry.id]=$p
                $plan.pins[$entry.id]=$entry.pinned
            }
            [void](Resolve-ModOrder $plan.data.Values)
        }
        $mods=Get-LocalPath $base 'Mods'
        if([IO.Directory]::Exists($mods)){
            foreach($f in (Get-ChildItem -LiteralPath $mods -File | Where-Object Extension -in '.dll','.asi')){
                if($f.Attributes -band [IO.FileAttributes]::ReparsePoint){continue}
                $plan.files[$f.Name]=$f.FullName
            }
        }
        $list=Get-LocalPath $base 'mods-ativos.txt'
        if([IO.File]::Exists($list)){
            foreach($line in [IO.File]::ReadAllLines($list)){
                if(!$line){continue}
                if($line -notmatch '^([a-fA-F0-9]{64})\t([^\t/\\]+\.(dll|asi))$'){throw 'Lista de módulos inválida.'}
                $name=$Matches[2];$hash=$Matches[1]
                if(!$plan.files[$name] -or $plan.native[$name] -or (Get-LocalHash $plan.files[$name]) -ne $hash){throw "Módulo ausente, repetido ou alterado: $name."}
                $plan.native[$name]=$hash
            }
        }
    }catch{
        $plan.invalid=$true
        [void]$issues.Add($_.Exception.Message)
        $plan.data=@{};$plan.native=@{}
    }
    return $plan
}
function Test-ModPlan {
    if($script:modPlan.invalid){throw 'Há uma seleção de mods inválida. Inicie sem mods ou limpe a seleção na aba Mods.'}
    foreach($m in $script:modPlan.data.Values){
        $verified=Read-DataMod $m.Dir $script:modPlan.version
        if($verified.Hash -ne $m.Hash){throw 'O mod mudou. Recarregue a seleção antes de jogar.'}
    }
    [void](Resolve-ModOrder $script:modPlan.data.Values)
    foreach($name in $script:modPlan.native.Keys){
        $file=Get-LocalPath $PSScriptRoot "Mods/$name"
        if((Get-LocalHash $file) -ne $script:modPlan.native[$name]){throw "O arquivo $name mudou. Confirme a nova versão."}
    }
}
function Stage-ModSelection([string]$stage){
    $p=$script:modPlan
    if(!$p.dirty){return}
    Test-ModPlan
    $chosen=@(foreach($m in (Resolve-ModOrder $p.data.Values)){
        @{id=$m.Id;version=$m.Version;sha256=$m.Hash;pinned=[bool]$p.pins[$m.Id]}
    })
    Write-LocalText "$stage\Mods\selecionados.json" (@{schema=1;items=$chosen}|ConvertTo-Json -Depth 5 -Compress)
    $lines=@(foreach($name in ($p.native.Keys|Sort-Object)){"$($p.native[$name])`t$name"})
    Write-LocalText "$stage\mods-ativos.txt" ($lines -join "`n")
    'Mods/selecionados.json'
    'mods-ativos.txt'
}
function Set-SessionDataMods([bool]$skip){
    $script:hasDataMods=$false
    foreach($name in 'REMASTER_HUD_THEME','REMASTER_DIAGNOSTICS'){[Environment]::SetEnvironmentVariable($name,$null,'Process')}
    if($skip){return}
    Test-ModPlan
    foreach($m in (Resolve-ModOrder $script:modPlan.data.Values)){
        if($m.Data.hudTheme){$env:REMASTER_HUD_THEME=[string]$m.Data.hudTheme}
        if($m.Data.diagnostics){$env:REMASTER_DIAGNOSTICS='1'}
        $script:hasDataMods=$true
    }
}
