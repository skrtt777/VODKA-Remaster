# GTA6 RP: põe o VISE e o mod do RP no runtime só durante a partida.
# O progresso do RP fica em pastas próprias. O save da campanha é apenas lido, uma vez,
# para o RP começar de onde o jogador está.
$rpParts='Pacotes/rp'
$rpDllNames='vise_core.dll','xinput1_4.dll'
$rpEnvNames='LARP_DEVKIT','LARP_DEVKIT_NAMES','LARP_CAR_BODY','LARP_CAR_LIGHTS','DIMAS_MP','DIMAS_ENTRADA'
function Read-RpList([string]$base){
    $file=Get-LocalPath $base "$rpParts/lista.json"
    if(![IO.File]::Exists($file)){throw 'As peças do GTA6 RP não estão na pasta. Reinstale a beta.'}
    $doc=[IO.File]::ReadAllText($file)|ConvertFrom-Json -ErrorAction Stop
    $list=[ordered]@{}
    foreach($p in $doc.PSObject.Properties){
        if($p.Name -notmatch '^(xinput1_4\.dll|vise_core\.dll|vise\.ini|(profiles|plugins|scripts)/[a-z0-9_./-]+)$' -or $p.Value -notmatch '^[A-Fa-f0-9]{64}$'){throw 'Lista de peças do GTA6 RP inválida.'}
        [void](Get-LocalPath "$base\runtime" $p.Name)
        $list[$p.Name]=$p.Value.ToUpperInvariant()
    }
    foreach($n in $rpDllNames+'plugins/vise-luau.asi','plugins/dimas-mouse.asi','scripts/dimas_rp.luau'){if(!$list[$n]){throw "Falta $n no GTA6 RP."}}
    return $list
}
# Só as DLLs do próprio pacote são toleradas no runtime.
function Test-RpDll([string]$base,[string]$name){
    if($name -notin $rpDllNames){return $false}
    try{return (Get-LocalHash "$base\runtime\$name") -eq (Read-RpList $base)[$name]}catch{return $false}
}
function Copy-RpFolder([string]$from,[string]$to){
    # Copia para uma pasta nova, confere e só então troca de nome.
    if([IO.Directory]::Exists($to)){throw 'O destino da cópia do RP já existe.'}
    $tmp=$to+'.novo'
    if([IO.Directory]::Exists($tmp)){[IO.Directory]::Delete($tmp,$true)}
    [void][IO.Directory]::CreateDirectory($tmp)
    $root=[IO.Path]::GetFullPath($from).TrimEnd('\')
    foreach($item in Get-ChildItem -LiteralPath $root -Recurse -Force){
        if($item.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Há um redirecionamento no progresso. Confira a pasta antes de continuar.'}
        $target=$tmp+$item.FullName.Substring($root.Length)
        if($item.PSIsContainer){[void][IO.Directory]::CreateDirectory($target);continue}
        [IO.File]::Copy($item.FullName,$target)
        $f=[IO.File]::Open($target,'Open','ReadWrite');try{$f.Flush($true)}finally{$f.Dispose()}
        if((Get-LocalHash $item.FullName) -ne (Get-LocalHash $target)){throw 'A cópia do progresso do RP não conferiu.'}
    }
    [IO.Directory]::Move($tmp,$to)
}
function Get-RpDigest([string]$folder){
    if(![IO.Directory]::Exists($folder)){return ''}
    $root=[IO.Path]::GetFullPath($folder).TrimEnd('\')
    return (@(Get-ChildItem -LiteralPath $root -Recurse -Force -File|ForEach-Object{$_.FullName.Substring($root.Length)+'='+(Get-LocalHash $_.FullName)}|Sort-Object) -join "`n")
}
# Uma queda do PC pode deixar o arquivo com o tamanho certo e só zeros no fim.
function Test-RpSave([string]$folder){
    if(![IO.Directory]::Exists($folder)){return $false}
    $found=$false
    foreach($m in Get-ChildItem -LiteralPath $folder -Recurse -Force -File -Filter manifest){
        if($m.FullName -match '\\SARC0015[^\\]*\\v\d+\\manifest$'){$found=$true}
        foreach($name in 'manifest','blobs','0','1'){
            $f=[IO.FileInfo]::new((Join-Path $m.DirectoryName $name))
            if(!$f.Exists -or !$f.Length){return $false}
            $s=$f.OpenRead()
            try{$n=[int][Math]::Min(4096,$f.Length);[void]$s.Seek(-$n,'End');$b=[byte[]]::new($n);[void]$s.Read($b,0,$n)}finally{$s.Dispose()}
            if(!($b -ne 0)){return $false}
        }
    }
    return $found
}
# No servidor, o progresso fica em pastas próprias: o RP de jogar sozinho não muda.
function Test-RpCity([string]$base){return [IO.File]::Exists("$base\RP\no-servidor.txt")}
function Set-RpCity([string]$base,[bool]$on){
    $f=Get-LocalPath $base 'RP/no-servidor.txt'
    if($on){[void][IO.Directory]::CreateDirectory("$base\RP");Write-LocalText $f '1'}elseif([IO.File]::Exists($f)){[IO.File]::Delete($f)}
}
function Get-RpFolders([string]$base,[bool]$city=(Test-RpCity $base)){
    $g=if($city){'Campanha-servidor'}else{'Campanha-alternativa'}
    $d=if($city){'RP/servidor-local'}else{'RP'}
    return @{
        game=(Get-LocalPath $base $g)
        title=(Get-LocalPath $base "$g/7952987A")
        saves=(Get-LocalPath $base "$g/7952987A/saves")
        data=(Get-LocalPath $base "$d/dados")
        copies=(Get-LocalPath $base "$d/copias")
        extras=(Get-LocalPath $base 'RP/extras')
        session=(Get-LocalPath $base "$d/sessao.txt")
    }
}
function Get-RpCopies([string]$base){
    $dir=(Get-RpFolders $base).copies
    if(![IO.Directory]::Exists($dir)){return @()}
    return @(Get-ChildItem -LiteralPath $dir -Directory|Where-Object Name -match '^\d{8}-\d{6}-\d{3}$'|Sort-Object Name -Descending)
}
# Guarda save e dados do personagem juntos. Mantém as dez cópias mais novas.
function Backup-RpProgress([string]$base){
    $p=Get-RpFolders $base
    if(!(Test-RpSave $p.saves)){return $false}
    $last=@(Get-RpCopies $base)[0]
    if($last -and (Get-RpDigest "$($last.FullName)\saves") -ceq (Get-RpDigest $p.saves) -and (Get-RpDigest "$($last.FullName)\dados") -ceq (Get-RpDigest $p.data)){return $false}
    $size=(Get-ChildItem -LiteralPath $p.saves -Recurse -Force -File|Measure-Object Length -Sum).Sum
    Assert-FreeSpace $base $size
    $target=Join-Path $p.copies (Get-Date -Format yyyyMMdd-HHmmss-fff)
    $work=$target+'.montando'
    [void][IO.Directory]::CreateDirectory($work)
    Copy-RpFolder $p.saves "$work\saves"
    if([IO.Directory]::Exists($p.data)){Copy-RpFolder $p.data "$work\dados"}
    [IO.Directory]::Move($work,$target)
    foreach($old in @(Get-RpCopies $base|Select-Object -Skip 10)){Remove-Item -LiteralPath $old.FullName -Recurse -Force}
    return $true
}
function Restore-RpProgress([string]$base,[string]$name){
    if($name -notmatch '^\d{8}-\d{6}-\d{3}$'){throw 'Cópia do RP inválida.'}
    if(Get-Process vodka -ErrorAction SilentlyContinue){throw 'Feche o jogo antes de voltar uma cópia do RP.'}
    $p=Get-RpFolders $base
    $copy=Get-LocalPath $base "RP/copias/$name"
    if(!(Test-RpSave "$copy\saves")){throw 'Esta cópia do RP está incompleta. Escolha outra.'}
    $stamp=Get-Date -Format yyyyMMdd-HHmmss-fff
    # A cópia nova fica pronta ao lado antes de sair a atual, que é guardada e não apagada.
    Copy-RpFolder "$copy\saves" "$($p.saves).volta-$stamp"
    if([IO.Directory]::Exists("$copy\dados")){Copy-RpFolder "$copy\dados" "$($p.data).volta-$stamp"}
    foreach($pair in @($p.saves,'saves'),@($p.data,'dados')){
        if(![IO.Directory]::Exists("$($pair[0]).volta-$stamp")){continue}
        if([IO.Directory]::Exists($pair[0])){
            [void][IO.Directory]::CreateDirectory("$base\RP\trocados\$stamp")
            [IO.Directory]::Move($pair[0],"$base\RP\trocados\$stamp\$($pair[1])")
        }
        [IO.Directory]::Move("$($pair[0]).volta-$stamp",$pair[0])
    }
}
# Prepara o progresso próprio. Na primeira vez, parte da campanha do jogador.
function Open-RpProgress([string]$base){
    $p=Get-RpFolders $base
    foreach($d in $p.title,$p.data,$p.copies,$p.extras){[void][IO.Directory]::CreateDirectory($d)}
    $live=Get-LocalPath $base 'runtime/data/7952987A'
    if(![IO.Directory]::Exists($p.saves)){
        if([IO.Directory]::Exists("$live\storage") -and ![IO.Directory]::Exists("$($p.title)\storage")){Copy-RpFolder "$live\storage" "$($p.title)\storage"}
        # O save do servidor nasce do RP, se houver um bom; senão, da campanha.
        $solo=(Get-RpFolders $base $false).saves
        if((Test-RpCity $base) -and (Test-RpSave $solo)){Copy-RpFolder $solo $p.saves}
        elseif([IO.Directory]::Exists("$live\saves")){Copy-RpFolder "$live\saves" $p.saves}else{[void][IO.Directory]::CreateDirectory($p.saves)}
    }elseif(@(Get-RpCopies $base).Count -and !(Test-RpSave $p.saves)){
        $good=@(Get-RpCopies $base|Where-Object{Test-RpSave "$($_.FullName)\saves"})[0]
        if(!$good){throw 'O save do RP está com defeito e não há cópia boa. Nada foi trocado.'}
        Restore-RpProgress $base $good.Name
    }
    [void](Backup-RpProgress $base)
    [IO.File]::Copy("$live\settings.ini","$($p.title)\settings.ini",$true)
    Write-LocalText $p.session (Get-LocalHash "$live\settings.ini")
}
# Ajustes feitos no F4 ou F10 durante o RP voltam para o painel, se ele não mudou nesse meio-tempo.
function Close-RpProgress([string]$base){
    $p=Get-RpFolders $base
    if(![IO.File]::Exists($p.session)){return}
    $before=[IO.File]::ReadAllText($p.session).Trim()
    $live=Get-LocalPath $base 'runtime/data/7952987A/settings.ini'
    $used="$($p.title)\settings.ini"
    if([IO.File]::Exists($used) -and (Get-LocalHash $live) -eq $before -and (Get-LocalHash $used) -ne $before){Write-LocalText $live ([IO.File]::ReadAllText($used))}
    [IO.File]::Delete($p.session)
}
function Save-RpScriptData([string]$base){
    $from="$base\runtime\scripts\.data"
    if(![IO.Directory]::Exists($from)){return}
    $to=(Get-RpFolders $base).data
    [void][IO.Directory]::CreateDirectory($to)
    foreach($f in Get-ChildItem -LiteralPath $from -File -Force){
        # Arquivo vazio ou zerado por uma queda não substitui o anterior.
        $bytes=[IO.File]::ReadAllBytes($f.FullName)
        if(!$bytes.Length -or !($bytes -ne 0)){continue}
        [IO.File]::Copy($f.FullName,"$to\$($f.Name)",$true)
        if((Get-LocalHash $f.FullName) -ne (Get-LocalHash "$to\$($f.Name)")){throw 'Os dados do personagem não foram guardados.'}
    }
}
# Mods da cidade: dimas-sala.exe baixa do servidor para RP\cidade e confere cada um. Aqui a lista é conferida de novo.
# Só entram scripts do VISE, imagens, sons e dados, sempre com o prefixo cid_. Programas nunca vêm de um servidor.
function Read-MpMods([string]$base){
    $file=Get-LocalPath $base 'RP/cidade/lista.txt'
    if(![IO.File]::Exists($file)){return @()}
    $seen=@{}
    return @(foreach($l in [IO.File]::ReadAllLines($file)){
        if(!$l){continue}
        if($l -cnotmatch '^([0-9a-f]{64}) (\d{1,9}) (scripts/(?:(?:lib/)?cid_[a-z0-9_]+__[a-z0-9_.-]+\.luau|cid_[a-z0-9_]+/[a-z0-9_./-]+\.(?:png|jpg|json|txt|csv|wav|ogg|mp3)))$' -or $seen[$matches[3]]){throw 'A lista de mods da cidade veio com defeito. Saia da cidade e entre de novo.'}
        $seen[$matches[3]]=$true
        [void](Get-LocalPath "$base\runtime" $matches[3])
        [pscustomobject]@{sha=$matches[1];size=[long]$matches[2];path=$matches[3]}
    })
}
function Remove-MpMods([string]$base){
    foreach($d in 'scripts/lib','scripts'){
        $dir=Get-LocalPath "$base\runtime" $d
        if(![IO.Directory]::Exists($dir)){continue}
        foreach($f in Get-ChildItem -LiteralPath $dir -Force -Filter 'cid_*'){
            if($f.PSIsContainer){[IO.Directory]::Delete($f.FullName,$true)}else{[IO.File]::Delete($f.FullName)}
        }
    }
}
function Install-MpMods([string]$base){
    if(!(Get-MpRoom $base)){return}
    foreach($m in Read-MpMods $base){
        $from=Get-LocalPath $base "RP/cidade/cache/$($m.sha)"
        $target=Get-LocalPath "$base\runtime" $m.path
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target))
        if([IO.File]::Exists($from)){[IO.File]::Copy($from,$target,$true)}
        if((Get-LocalHash $target) -ne $m.sha){throw 'Um mod da cidade está incompleto. Saia da cidade e entre de novo para baixar outra vez.'}
    }
}
function Install-RpRuntime([string]$base){
    $list=Read-RpList $base
    Remove-MpMods $base
    foreach($n in $rpDllNames){
        if([IO.File]::Exists("$base\runtime\$n") -and !(Test-RpDll $base $n)){throw "Verifique o arquivo extra $n na pasta do VODKA."}
    }
    foreach($n in $list.Keys){
        if((Get-LocalHash (Get-LocalPath $base "$rpParts/runtime/$n")) -ne $list[$n]){throw "Peça do GTA6 RP ausente ou alterada: $n. Reinstale a beta."}
    }
    # Um plugin que não veio no pacote seria carregado junto.
    foreach($d in 'plugins','scripts'){
        if([IO.Directory]::Exists("$base\runtime\$d")){
            foreach($f in Get-ChildItem -LiteralPath "$base\runtime\$d" -File -Force|Where-Object Extension -in '.asi','.dll','.luau'){
                if(!$list["$d/$($f.Name)"]){throw "Retire $($f.Name) de runtime\$d antes de abrir o GTA6 RP."}
            }
        }
    }
    foreach($n in $list.Keys){
        $target=Get-LocalPath "$base\runtime" $n
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target))
        if((Get-LocalHash $target) -ne $list[$n]){[IO.File]::Copy((Get-LocalPath $base "$rpParts/runtime/$n"),$target,$true)}
        if((Get-LocalHash $target) -ne $list[$n]){throw "Não consegui preparar $n."}
    }
    Install-MpMods $base
    $data=(Get-RpFolders $base).data
    if([IO.Directory]::Exists($data)){
        [void][IO.Directory]::CreateDirectory("$base\runtime\scripts\.data")
        foreach($f in Get-ChildItem -LiteralPath $data -File -Force){[IO.File]::Copy($f.FullName,"$base\runtime\scripts\.data\$($f.Name)",$true)}
    }
}
# Retira apenas os arquivos da lista. O que não veio no pacote fica onde está.
function Remove-RpRuntime([string]$base){
    if(![IO.File]::Exists("$base\$rpParts\lista.json")){return}
    $run="$base\runtime"
    if(![IO.File]::Exists("$run\vise_core.dll") -and ![IO.File]::Exists("$run\xinput1_4.dll") -and ![IO.Directory]::Exists("$run\scripts")){return}
    $list=Read-RpList $base
    foreach($n in $rpDllNames){if([IO.File]::Exists("$run\$n") -and !(Test-RpDll $base $n)){return}}
    Save-RpScriptData $base
    Remove-MpMods $base
    # As DLLs saem primeiro: sem elas, o jogo normal já abre limpo.
    foreach($n in $list.Keys){
        $target=Get-LocalPath $run $n
        if([IO.File]::Exists($target)){[IO.File]::Delete($target)}
    }
    if([IO.File]::Exists("$run\vise.log")){[IO.File]::Copy("$run\vise.log","$base\RP\vise.log",$true);[IO.File]::Delete("$run\vise.log")}
    if([IO.Directory]::Exists("$run\scripts\.data")){[IO.Directory]::Delete("$run\scripts\.data",$true)}
    foreach($d in 'profiles','plugins','scripts'){
        if(![IO.Directory]::Exists("$run\$d")){continue}
        $all=@(Get-ChildItem -LiteralPath "$run\$d" -Recurse -Directory -Force|ForEach-Object FullName)+"$run\$d"
        foreach($x in $all|Sort-Object Length -Descending){if(![IO.Directory]::EnumerateFileSystemEntries($x).GetEnumerator().MoveNext()){[IO.Directory]::Delete($x)}}
    }
}
function Get-RpCar([string]$base){
    foreach($dir in (Get-RpFolders $base).extras,"$base\Pacotes\uno"){if([IO.File]::Exists("$dir\corpo-uno.bin")){return $dir}}
}
function Get-RpEnvironment([string]$base){
    $x=(Get-RpFolders $base).extras
    $set=[ordered]@{LARP_DEVKIT='1';LARP_DEVKIT_NAMES="$x\nomes-modelos.txt"}
    # O modelo do Uno é uma peça opcional: só acompanha o instalador dos testadores.
    $car=Get-RpCar $base
    if($car){
        $set.LARP_CAR_BODY="$car\corpo-uno.bin"
        if([IO.File]::Exists("$car\luzes-uno.bin")){$set.LARP_CAR_LIGHTS="$car\luzes-uno.bin"}
    }
    $room=Get-MpRoom $base
    if($room){$set.DIMAS_MP="entrar $(if($room.mode -eq 'criar'){47660}else{47661}) $(Get-MpLook $base) $($room.name)"}
    # A tela com a logo e a música cobre o carregamento da cidade; o jogo de sempre abre como sempre.
    $intro="$base\Pacotes\rp\entrada"
    if($room -and [IO.File]::Exists("$intro\entrada.img") -and [IO.File]::Exists("$intro\entrada.opus")){$set.DIMAS_ENTRADA=$intro}
    return $set
}
# O que a janela do RP mostra antes de jogar.
function Get-RpStatus([string]$base){
    $p=Get-RpFolders $base
    $s=[ordered]@{engine=[IO.File]::Exists("$base\motores\remaster.exe");parts=$false;partsNote='';own=$false;ownDate=$null;campaign=$false;name='';uno=[bool](Get-RpCar $base);names=[IO.File]::Exists("$($p.extras)\nomes-modelos.txt");copies=@(Get-RpCopies $base).Count}
    try{
        $list=Read-RpList $base
        foreach($n in $list.Keys){if(![IO.File]::Exists((Get-LocalPath $base "$rpParts/runtime/$n"))){throw "Falta $n. Reinstale a beta."}}
        $s.parts=$true
    }catch{$s.partsNote=$_.Exception.Message}
    $s.campaign=Test-RpSave "$base\runtime\data\7952987A\saves"
    $s.own=Test-RpSave $p.saves
    if($s.own){$s.ownDate=(Get-ChildItem -LiteralPath $p.saves -Recurse -Force -File|Sort-Object LastWriteTime -Descending|Select-Object -First 1).LastWriteTime}
    try{
        $doc=[IO.File]::ReadAllText("$($p.data)\dimas_rp.json")|ConvertFrom-Json
        $name=[string]$doc.cidadao.nome
        if($name.Length -in 1..60){$s.name=$name}
    }catch{}
    return [pscustomobject]$s
}

# Personagens do servidor, na mesma ordem de dimas_mp.luau.
$mpLooks=@(
    'Grandão de camiseta preta',
    'Xerife de farda verde',
    'Moça de blusa amarela',
    'Policial de farda preta',
    'Executiva de branco',
    'Roqueiro de colete jeans',
    'Senhor de camisa listrada',
    'Moça de regata branca',
    'Garota de cabelo azul',
    'Rapaz de jaqueta jeans',
    'Corredor de moletom camuflado',
    'Rapaz de camisa laranja',
    'Empresário de paletó azul',
    'Enfermeira de azul',
    'DJ de camisa preta',
    'Atleta de top azul'
)
function Get-MpLook([string]$base){
    $n=-1
    try{$n=[int][IO.File]::ReadAllText("$base\RP\personagem.txt").Trim()}catch{}
    # Na primeira vez sorteia, para os amigos não começarem iguais.
    if($n -lt 0 -or $n -ge $mpLooks.Count){$n=Get-Random -Maximum $mpLooks.Count;try{Set-MpLook $base $n}catch{}}
    return $n
}
function Set-MpLook([string]$base,[int]$n){[void][IO.Directory]::CreateDirectory("$base\RP");Write-LocalText (Get-LocalPath $base 'RP/personagem.txt') ([string]$n)}
# Pasta do banco de dados. Só existe no PC de quem é o servidor.
function Get-MpServer([string]$base){
    try{$f=[IO.File]::ReadAllText("$base\RP\servidor.txt").Trim();if([IO.Path]::IsPathRooted($f)){return $f}}catch{}
    return (Get-LocalPath $base 'RP/servidor')
}
# Meus servidores: cada um é uma pasta com servidor.cfg e o banco. A escolhida é a que Start-MpHost abre.
function Read-MpJson([string]$base,[string]$file){
    try{return @([IO.File]::ReadAllText((Get-LocalPath $base $file))|ConvertFrom-Json|ForEach-Object{$_})}catch{return @()}
}
function Write-MpJson([string]$base,[string]$file,$items){
    [void][IO.Directory]::CreateDirectory("$base\RP")
    Write-LocalText (Get-LocalPath $base $file) (ConvertTo-Json @($items) -Compress -Depth 4)
}
function Test-MpFolder([string]$dir){return [IO.File]::Exists("$dir\cidade.db") -or [IO.File]::Exists("$dir\servidor.cfg") -or [IO.File]::Exists("$dir\server.cfg")}
function Get-MpConfigFile([string]$dir){
    if(![IO.File]::Exists("$dir\servidor.cfg") -and [IO.File]::Exists("$dir\server.cfg")){return "$dir\server.cfg"}
    return "$dir\servidor.cfg"
}
function Read-MpConfig([string]$dir){
    $c=@{}
    try{foreach($l in [IO.File]::ReadAllLines((Get-MpConfigFile $dir))){if($l -match '^\s*([a-z_]+)\s*=\s*(.*?)\s*$'){$c[$matches[1]]=$matches[2]}}}catch{}
    return $c
}
# Muda só as linhas pedidas. Comentários e o resto do arquivo ficam.
function Write-MpConfig([string]$dir,$set){
    $file=Get-MpConfigFile $dir
    $lines=[Collections.Generic.List[string]]::new()
    if([IO.File]::Exists($file)){$lines.AddRange([string[]][IO.File]::ReadAllLines($file))}
    foreach($k in $set.Keys){
        $v=([string]$set[$k]) -replace '[\r\n]',' ';$at=-1
        for($n=0;$n -lt $lines.Count;$n++){if($lines[$n] -match "^\s*$k\s*="){$at=$n}}
        if($at -ge 0){$lines[$at]="$k = $v"}else{$lines.Add("$k = $v")}
    }
    Write-LocalText $file (($lines -join "`r`n")+"`r`n")
}
function Get-MpCities([string]$base){
    $now=Get-MpServer $base;$open=Get-MpHost $base;$seen=@{}
    $all=@(Read-MpJson $base 'RP/servidores.json'|ForEach-Object{[string]$_.folder})
    if($all -notcontains $now){$all=@($now)+$all}
    return @(foreach($d in $all){
        if(!$d -or $seen[$d] -or !(Test-MpFolder $d)){continue}
        $seen[$d]=$true;$c=Read-MpConfig $d
        $n=0;$seats=if([int]::TryParse([string]$c.vagas,[ref]$n) -and $n -in 1..12){$n}else{8}
        $on=$open -and $open.folder -eq $d
        # O código da última vez que abriu é o mesmo de sempre.
        $code='';try{$code=[IO.File]::ReadAllText("$d\codigo.txt").Trim()}catch{}
        [pscustomobject]@{folder=$d;name=(ConvertTo-MpName $(if($c.nome){$c.nome}else{'Minha cidade'}));seats=$seats;public=($c.publica -in 'sim','convite');look=$(if($c.publica -in 'sim','convite'){$c.publica}else{'nao'});open=$on;code=$(if(Test-MpCode $code){$code}else{''})}
    })
}
function Add-MpCity([string]$base,[string]$dir){
    $dir=[IO.Path]::GetFullPath($dir).TrimEnd('\')
    if($dir.Length -le 2 -or !(Test-MpFolder $dir)){throw 'Essa pasta não tem um servidor do Dimas Vodka.'}
    # A pasta em uso só estava na lista por ser a escolhida: guarda também.
    $list=@(Get-MpCities $base|ForEach-Object folder)
    if($list -notcontains $dir){$list+=$dir}
    Write-MpJson $base 'RP/servidores.json' @($list|ForEach-Object{@{folder=$_}})
    return $dir
}
# Sai da lista. A pasta, com o banco e as cópias, fica onde está.
function Remove-MpCity([string]$base,[string]$dir){
    $open=Get-MpHost $base
    if($open -and $open.folder -eq $dir){throw 'Feche o servidor antes de tirar da lista.'}
    $list=@(Get-MpCities $base|ForEach-Object folder|Where-Object{$_ -ne $dir})
    Write-MpJson $base 'RP/servidores.json' @($list|ForEach-Object{@{folder=$_}})
    if((Get-MpServer $base) -eq $dir){
        Write-LocalText (Get-LocalPath $base 'RP/servidor.txt') $(if($list.Count){$list[0]}else{Get-LocalPath $base 'RP/servidores/nenhum'})
    }
}
function Select-MpCity([string]$base,[string]$dir){
    if(!(Test-MpFolder $dir)){throw 'A pasta deste servidor não foi encontrada. O disco dela está ligado?'}
    [void](Add-MpCity $base $dir)
    Write-LocalText (Get-LocalPath $base 'RP/servidor.txt') $dir
}
# Servidor novo nasce vazio, em pasta própria. Nunca escreve por cima de outro.
function New-MpCity([string]$base,[string]$root,$set){
    $name=([string]$set.nome).Trim()
    if(!($name -replace '[^\p{L}\p{Nd}]','')){throw 'Escolha um nome para o servidor.'}
    $set.nome=ConvertTo-MpName $name
    $slug=($set.nome.Normalize('FormD') -replace '\p{Mn}','' -replace '[^A-Za-z0-9]+','-').Trim('-').ToLowerInvariant()
    if(!$slug){$slug='cidade'}
    if(!$root){$root=Get-LocalPath $base 'RP/servidores'}
    if(![IO.Path]::IsPathRooted($root)){throw 'Escolha a pasta do servidor.'}
    $dir=[IO.Path]::GetFullPath((Join-Path $root "servidor-$slug"));$n=2
    while([IO.Directory]::Exists($dir) -or [IO.File]::Exists($dir)){$dir=[IO.Path]::GetFullPath((Join-Path $root "servidor-$slug-$n"));$n++}
    try{[void][IO.Directory]::CreateDirectory($dir)}catch{throw 'Não consegui criar a pasta do servidor. Escolha outra.'}
    Write-LocalText "$dir\servidor.cfg" "# Servidor do Dimas Vodka. Mude, salve e abra o servidor de novo.`r`n"
    Write-MpConfig $dir ([ordered]@{nome=$set.nome;vagas=8;publica='nao';minutos_por_dia=120;clima='automatico';pvp='sim';carros_andando=0;carros_parados=0;pedestres=0;populacao_total=0})
    Write-MpConfig $dir $set
    return (Add-MpCity $base $dir)
}
# Cidades de amigos em que já entrei: o código fica só neste PC.
function Save-MpVisit([string]$base,[string]$code,[string]$name){
    if(!(Test-MpCode $code) -or !$name){return}
    $code=Format-MpCode $code;$name=ConvertTo-MpName $name
    $list=@(Get-MpVisits $base)
    if($list.Count -and $list[0].code -ceq $code -and $list[0].name -ceq $name){return}
    Write-MpJson $base 'RP/visitadas.json' @(@([pscustomobject]@{code=$code;name=$name})+@($list|Where-Object{$_.code -cne $code})|Select-Object -First 20)
}
function Get-MpVisits([string]$base){
    return @(Read-MpJson $base 'RP/visitadas.json'|Where-Object{Test-MpCode $_.code}|ForEach-Object{[pscustomobject]@{code=(Format-MpCode $_.code);name=(ConvertTo-MpName $_.name)}})
}
function Remove-MpVisit([string]$base,[string]$code){Write-MpJson $base 'RP/visitadas.json' @(Get-MpVisits $base|Where-Object{$_.code -cne $code})}
function Format-MpCode([string]$code){$c=($code -replace '[\s-]','').ToUpperInvariant();return ($c -replace '(.{4})(?=.)','$1-')}
# Pergunta ao quadro de avisos quem está aberto. Roda à parte e termina sozinho.
function Start-MpSearch([string]$base){
    $run=Copy-MpExe $base
    $list=@('servidores')+$mpNet[0..1]
    $codes=@(@(Get-MpVisits $base|ForEach-Object code)+@(Get-MpCities $base|Where-Object code|ForEach-Object code)|Select-Object -Unique -First 24)
    foreach($c in $codes){$list+='--codigo',$c}
    return Start-Process -FilePath $run -WorkingDirectory $base -ArgumentList $list -RedirectStandardOutput "$base\RP\servidores.txt" -PassThru
}
# O que veio da internet foi escrito por estranhos: só passa o que tem a forma certa.
function Read-MpSearch([string]$text){
    $seen=@{};$online=$text -match '(?m)^fim \d+\r?$'
    $rows=@(foreach($l in $text -split "\r?\n"){
        if($l -cmatch '^(?:servidor|vitrine) ([A-HJ-NP-Z2-9]{4}(?:-[A-HJ-NP-Z2-9]{4}){3}) ([01]) (\d{1,2}) (\d{1,2}) (\d{1,4}\.\d{1,4}\.\d{1,4}|-) (\d{1,3}) (.{1,24})$' -and !$seen[$matches[1]] -and $seen.Count -lt 224){
            $seen[$matches[1]]=$true
            [pscustomobject]@{code=$matches[1];locked=($l -clike 'vitrine *');public=($matches[2] -eq '1');players=[int]$matches[3];seats=[int]$matches[4];version=$matches[5];mods=[int]$matches[6];name=(ConvertTo-MpName $matches[7])}
        }
    })
    return [pscustomobject]@{online=$online;rows=$rows}
}
# Junta tudo numa lista só, sem repetir: os meus, os que visitei e os públicos.
function Get-MpList([string]$base,$found,[string]$find=''){
    $by=@{};foreach($f in $found.rows){$by[$f.code]=$f}
    $used=@{}
    $all=@(
        foreach($c in Get-MpCities $base){
            if($c.code){$used[$c.code]=$true};$f=if($c.code){$by[$c.code]}
            [pscustomobject]@{kind='own';name=$c.name;code=$c.code;folder=$c.folder;public=$c.public;look=$c.look;open=$c.open;players=$(if($f){$f.players});seats=$c.seats;mods=$(if($f){$f.mods}else{0});version=''}
        }
        foreach($v in Get-MpVisits $base){
            if($used[$v.code]){continue};$used[$v.code]=$true;$f=$by[$v.code]
            [pscustomobject]@{kind='saved';name=$(if($f){$f.name}else{$v.name});code=$v.code;folder='';public=[bool]($f -and $f.public);open=[bool]$f;players=$(if($f){$f.players});seats=$(if($f){$f.seats});mods=$(if($f){$f.mods}else{0});version=$(if($f){$f.version}else{''})}
        }
        foreach($f in $found.rows){
            if($used[$f.code] -or !$f.public){continue}
            # Com cadeado: o que veio não é o código, é só um número da vitrine.
            [pscustomobject]@{kind=$(if($f.locked){'locked'}else{'public'});name=$f.name;code=$(if($f.locked){''}else{$f.code});show=$(if($f.locked){$f.code}else{''});folder='';public=$true;open=$true;players=$f.players;seats=$f.seats;mods=$f.mods;version=$f.version}
        }
    )
    # Os meus primeiro; depois os que estão abertos.
    $all=@($all|Where-Object kind -eq 'own')+@($all|Where-Object{$_.kind -ne 'own' -and $_.open})+@($all|Where-Object{$_.kind -ne 'own' -and !$_.open})
    $find=$find.Trim()
    if($find){$all=@($all|Where-Object{$_.name.IndexOf($find,[StringComparison]::CurrentCultureIgnoreCase) -ge 0})}
    return ,$all
}
# Outro código: quem só tem o antigo não entra mais. Os personagens continuam.
function Reset-MpCode([string]$base){
    Stop-MpRoom $base;Stop-MpHost $base
    $out=& (Copy-MpExe $base) trocar-codigo --banco (Get-MpServer $base)|Out-String
    if($out -notmatch '^codigo (\S+)'){throw "Não consegui trocar o código. $($out.Trim())"}
    Write-LocalText "$(Get-MpServer $base)\codigo.txt" $matches[1]
}
# Sala para jogar com amigos. dimas-sala.exe leva os pacotes cifrados; o jogo só conversa com este PC.
$mpExe='Pacotes/rp/dimas-sala.exe'
# Quadro de avisos e STUN públicos: só veem o endereço de internet e texto cifrado.
$mpNet=@('--avisos','https://ntfy.sh','--stun','stun.cloudflare.com:3478','--stun','stun.l.google.com:19302')
# O servidor já usa os mesmos por conta própria.
$mpHostNet=@()
function ConvertTo-MpName([string]$name){
    $n=($name -replace '[^\p{L}\p{Nd} _-]','').Trim()
    if($n.Length -gt 24){$n=$n.Substring(0,24).Trim()}
    if($n){return $n}
    return 'Jogador'
}
function Test-MpCode([string]$code){return ($code -replace '[\s-]','') -match '^[A-HJ-NP-Z2-9]{16}$'}
function Get-MpRoom([string]$base){
    try{
        $r=[IO.File]::ReadAllText((Get-LocalPath $base 'RP/sala.json'))|ConvertFrom-Json
        $p=[Diagnostics.Process]::GetProcessById([int]$r.id)
        if($p.ProcessName -ne 'dimas-sala' -or $p.HasExited -or $p.StartTime.Ticks.ToString() -ne $r.start -or $r.mode -notin 'criar','entrar'){return}
        return [pscustomobject]@{id=$p.Id;mode=$r.mode;name=(ConvertTo-MpName $r.name);own=[bool]$r.own;code=[string]$r.code}
    }catch{}
}
# Servidor dedicado: roda na pasta dele, com janela própria, e continua aberto quando o jogo e este painel fecham.
function Get-MpHost([string]$base){
    try{
        $r=[IO.File]::ReadAllText((Get-LocalPath $base 'RP/servidor-aberto.json'))|ConvertFrom-Json
        $p=[Diagnostics.Process]::GetProcessById([int]$r.id)
        if($p.ProcessName -ne 'dimas-servidor' -or $p.HasExited -or $p.StartTime.Ticks.ToString() -ne $r.start){return}
        $code='';try{$code=[IO.File]::ReadAllText("$($r.folder)\codigo.txt").Trim()}catch{}
        return [pscustomobject]@{id=$p.Id;folder=[string]$r.folder;hash=[string]$r.hash;code=$code}
    }catch{}
}
function Stop-MpHost([string]$base){
    $r=Get-MpHost $base
    # Fecha com calma: o servidor grava, avisa a lista que saiu e termina. Só insiste se ele não responder.
    if($r){try{
        $p=[Diagnostics.Process]::GetProcessById($r.id)
        try{[IO.File]::WriteAllText("$($r.folder)\fechar.txt",'1');[void]$p.WaitForExit(6000)}catch{}
        if(!$p.HasExited){$p.Kill();[void]$p.WaitForExit(3000)}
    }catch{}}
    try{[IO.File]::Delete("$base\RP\servidor-aberto.json")}catch{}
}
function Start-MpHost([string]$base){
    $exe=Get-LocalPath $base 'Pacotes/rp/dimas-servidor.exe'
    $sum=Get-LocalPath $base 'Pacotes/rp/dimas-servidor.sha256'
    $hash=Get-LocalHash $exe
    if(!$hash -or ![IO.File]::Exists($sum) -or $hash -ne [IO.File]::ReadAllText($sum).Trim()){throw 'Falta a peça do servidor. Reinstale a beta.'}
    $dir=Get-MpServer $base
    if(!(Test-MpFolder $dir)){throw 'Crie um servidor primeiro.'}
    $r=Get-MpHost $base
    # Uma atualizacao local passa a valer na proxima abertura da cidade. Quem entra nao derruba a sessao atual.
    if($r){if($r.folder -eq $dir){return $r};Stop-MpHost $base}
    [void][IO.Directory]::CreateDirectory($dir)
    $run="$dir\dimas-servidor.exe"
    if((Get-LocalHash $run) -ne $hash){try{[IO.File]::Copy($exe,$run,$true)}catch{throw 'Já existe um servidor aberto nessa pasta. Feche a janela dele e tente de novo.'}}
    try{[IO.File]::Delete("$dir\codigo.txt")}catch{}
    $names="$base\RP\extras\nomes-modelos.txt"
    $go=@{FilePath=$run;WorkingDirectory=$dir;WindowStyle='Minimized';PassThru=$true}
    $list=@($mpHostNet);if([IO.File]::Exists($names)){$list+='--nomes',"`"$names`""}
    if($list.Count){$go.ArgumentList=$list}
    $p=Start-Process @go
    [void][IO.Directory]::CreateDirectory("$base\RP")
    Write-LocalText (Get-LocalPath $base 'RP/servidor-aberto.json') (@{id=$p.Id;start=$p.StartTime.Ticks.ToString();folder=$dir;hash=$hash}|ConvertTo-Json -Compress)
    foreach($i in 1..200){
        $r=Get-MpHost $base
        if($r -and (Test-MpCode $r.code)){return $r}
        if($p.HasExited){break}
        $last='';try{if([IO.File]::GetLastWriteTime("$dir\registro.txt") -gt $p.StartTime){$last=[string]([IO.File]::ReadAllLines("$dir\registro.txt"))[-1]}}catch{}
        if($last -match 'Já existe um servidor'){break}
        Start-Sleep -Milliseconds 50
    }
    $code=if($p.HasExited){$p.ExitCode}else{5}
    Stop-MpHost $base
    if($code -eq 4){throw "Não consegui abrir o banco de dados em $dir. As cópias ficam na pasta copias."}
    if($code -eq 5){throw 'Já existe um servidor ou um jogo aberto neste PC. Feche-o e tente de novo.'}
    throw 'O servidor não abriu. Tente de novo.'
}
# Roda de uma cópia, para uma sala aberta não travar a atualização do pacote.
function Copy-MpExe([string]$base){
    $exe=Get-LocalPath $base $mpExe
    $sum=Get-LocalPath $base 'Pacotes/rp/dimas-sala.sha256'
    if(![IO.File]::Exists($exe) -or ![IO.File]::Exists($sum) -or (Get-LocalHash $exe) -ne [IO.File]::ReadAllText($sum).Trim()){throw 'Falta a peça de jogar com amigos. Reinstale a beta.'}
    [void][IO.Directory]::CreateDirectory("$base\RP")
    $run=Get-LocalPath $base 'RP/dimas-sala.exe'
    if((Get-LocalHash $run) -ne (Get-LocalHash $exe)){[IO.File]::Copy($exe,$run,$true)}
    return $run
}
function Get-MpVersion([string]$base){
    try{$v=[IO.File]::ReadAllText("$base\versao.txt").Trim();if($v -match '^\d{1,4}\.\d{1,4}\.\d{1,4}$'){return $v}}catch{}
    return '0.0.0'
}
# Depois de se atualizar, o painel volta sozinho para a mesma cidade. Vale uma vez, por 15 minutos.
function Save-MpReturn([string]$base){
    $r=Get-MpRoom $base
    if(!$r -or (!$r.own -and !$r.code)){return}
    Write-LocalText (Get-LocalPath $base 'RP/voltar.json') (@{own=$r.own;code=$r.code;name=$r.name;at=[datetime]::UtcNow.Ticks.ToString()}|ConvertTo-Json -Compress)
}
function Read-MpReturn([string]$base){
    $f=Get-LocalPath $base 'RP/voltar.json'
    if(![IO.File]::Exists($f)){return}
    try{
        $r=[IO.File]::ReadAllText($f)|ConvertFrom-Json
        $age=[datetime]::UtcNow.Ticks-[long]$r.at
        if($age -ge 0 -and $age -lt [timespan]::FromMinutes(15).Ticks -and ($r.own -eq $true -or (Test-MpCode $r.code))){
            return [pscustomobject]@{own=($r.own -eq $true);code=[string]$r.code;name=(ConvertTo-MpName $r.name)}
        }
    }catch{}finally{[IO.File]::Delete($f)}
}
# O mundo da cidade carrega a partir de um save da campanha. Sem nenhum, o jogo para nos avisos legais por trás da abertura.
function Assert-MpSave([string]$base){
    foreach($d in (Get-RpFolders $base $true).saves,(Get-RpFolders $base $false).saves,"$base\runtime\data\7952987A\saves"){if(Test-RpSave $d){return}}
    throw 'Este PC ainda não tem um save do jogo. Abra o painel Dimas Vodka, jogue a campanha até o primeiro salvamento e entre de novo.'
}
function Start-MpRoom([string]$base,[string]$mode,[string]$name,[string]$code=''){
    if($mode -notin 'criar','entrar'){throw 'Escolha criar ou entrar.'}
    if($mode -eq 'entrar' -and !(Test-MpCode $code)){throw 'Confira o código. Ele tem 16 letras e números, como ABCD-EFGH-JKLM-NPQR.'}
    Stop-MpRoom $base
    # O dono também entra pelo código: a cidade não depende do jogo dele.
    $own=$mode -eq 'criar'
    if($own){$code=(Start-MpHost $base).code;$mode='entrar'}
    $run=Copy-MpExe $base
    $name=ConvertTo-MpName $name
    Write-LocalText (Get-LocalPath $base 'RP/sala-pedido.txt') "0 $name"
    $list=@($mode,($code -replace '[\s-]','').ToUpperInvariant())
    $list+='--segredo','"RP\jogador.txt"','--dados','"RP\servidor-local\dados"','--vivo','"runtime\scripts\.data\dimas_rp.json"','--nomes','"RP\extras\nomes-modelos.txt"'
    # A lista pronta é sempre a da cidade em que se está entrando.
    try{[IO.File]::Delete((Get-LocalPath $base 'RP/cidade/lista.txt'))}catch{}
    $list+='--mods','"RP\cidade"','--versao',(Get-MpVersion $base)
    $p=Start-Process -FilePath $run -WorkingDirectory $base -ArgumentList ($list+$mpNet+'--pedido','"RP\sala-pedido.txt"') -RedirectStandardOutput "$base\RP\sala.txt" -PassThru
    Write-LocalText (Get-LocalPath $base 'RP/sala.json') (@{id=$p.Id;start=$p.StartTime.Ticks.ToString();mode=$mode;name=$name;own=$own;code=$code}|ConvertTo-Json -Compress)
    # Se não abriu, a tela precisa dizer por quê.
    foreach($i in 1..30){
        $out='';try{$f=[IO.File]::Open("$base\RP\sala.txt",'Open','Read','ReadWrite');try{$out=[IO.StreamReader]::new($f).ReadToEnd()}finally{$f.Dispose()}}catch{}
        if($out -match '(?m)^(codigo|procurando)'){return}
        if($p.HasExited){
            Stop-MpRoom $base
            throw 'A ligação com a cidade não abriu. Feche o jogo e tente de novo.'
        }
        Start-Sleep -Milliseconds 50
    }
}
function Stop-MpRoom([string]$base){
    $r=Get-MpRoom $base
    if($r){try{$p=[Diagnostics.Process]::GetProcessById($r.id);$p.Kill();[void]$p.WaitForExit(3000)}catch{}}
    foreach($n in 'sala.json','sala.txt','sala-pedido.txt'){try{[IO.File]::Delete("$base\RP\$n")}catch{}}
}
# 0 no lobby, 1 pronto, 2 jogando. A sala lê este arquivo; sem painel nem partida por 10 minutos, ela se fecha.
function Set-MpReady([string]$base,[int]$state){
    $r=Get-MpRoom $base
    if($r){Write-LocalText (Get-LocalPath $base 'RP/sala-pedido.txt') "$state $($r.name)"}
}
function Format-MpSize([long]$n){
    if($n -lt 1MB){return "$([math]::Ceiling($n/1KB)) KB"}
    return ($n/1MB).ToString('0.0',[Globalization.CultureInfo]::GetCultureInfo('pt-BR'))+' MB'
}
function Get-MpStatus([string]$base){
    $r=Get-MpRoom $base
    if(!$r){
        # Expulso ou banido: a ligação terminou e deixou o motivo.
        $why='';try{if([IO.File]::ReadAllText((Get-LocalPath $base 'RP/sala.txt')) -match '(?m)^fora ([^\r\n]{1,160})'){$why=$matches[1].Trim()}}catch{}
        return [pscustomobject]@{on=$false;mode='';own=$false;city='';code='';text=$why;people=@();go=0;ready=$false;canReady=$false;alone=$false;newer='';loading=$false;got=0;total=0}
    }
    $lines=@()
    try{$f=[IO.File]::Open("$base\RP\sala.txt",'Open','Read','ReadWrite');try{$lines=@([IO.StreamReader]::new($f).ReadToEnd() -split "\r?\n"|Where-Object{$_})}finally{$f.Dispose()}}catch{}
    $last=if($lines.Count){[string]$lines[-1]}else{''}
    $code='';$go=0;$people=@();$newer='';$mods='';$count=0;$got=0;$total=0;$modsBad=''
    foreach($l in $lines){
        if($l -match '^codigo ([A-Z2-9-]{19})$'){$code=$matches[1]}
        # Cada ligação confere os mods de novo.
        elseif($l -eq 'dentro'){$mods='';$got=0;$total=0;$modsBad=''}
        elseif($l -match '^cidade-versao (\d{1,4}\.\d{1,4}\.\d{1,4})$'){$newer=if([version]$matches[1] -gt [version](Get-MpVersion $base)){$matches[1]}else{''}}
        elseif($l -match '^mods (\d{1,4}) (\d{1,10})$'){$mods='wait';$count=[int]$matches[1];$total=[long]$matches[2];$got=0;$modsBad=''}
        elseif($l -match '^baixando (\d{1,10}) (\d{1,10})$'){$mods='wait';$got=[long]$matches[1];$total=[long]$matches[2]}
        elseif($l -match '^mods-prontos (\d{1,4})$'){$mods='ok';$count=[int]$matches[1];$modsBad=''}
        elseif($l -eq 'sem-mods'){$mods='ok';$count=0}
        elseif($l -match '^mods-erro (.{1,200})$'){$mods='bad';$modsBad=$matches[1]}
        elseif($l -match '^iniciar (\d{1,9})$'){$go++}
        elseif($l -match '^lobby (\d)\|(.+)$'){
            $me=[int]$matches[1];$i=0
            $people=@(foreach($x in $matches[2].Split('|')){if($x -match '^([0-2])(.{1,24})$'){[pscustomobject]@{state=[int]$matches[1];name=$matches[2];me=($i -eq $me)}};$i++})
        }
    }
    $last=[string]@($lines|Where-Object{$_ -notmatch '^((lobby|iniciar|codigo|banco-erro|cidade-versao|mods|baixando|mods-prontos|mods-erro) |dados$|sem-dados$|sem-mods$|nomes$|entrou$|saiu$)'})[-1]
    $in=$last -eq 'dentro'
    # O personagem guardado no servidor precisa chegar antes de jogar.
    $data=[bool]@($lines|Where-Object{$_ -eq 'dados'}).Count
    $bad=''
    # O primeiro da lista é a própria cidade.
    $city=if($in -and $people.Count){$people[0].name}else{''}
    $people=@(if($in){$people|Select-Object -Skip 1})
    if($r.own){$h=Get-MpHost $base;$code=if($h){$h.code}else{''}}
    if($in){
        $text=if($people.Count -lt 2){if($r.own){'Mande o código para seus amigos. Você já pode entrar.'}else{'Ninguém mais por aqui ainda. Você já pode entrar.'}}else{"$($people.Count) na cidade. Entre quando quiser."}
    }else{
        $text=switch -Wildcard ($last){'achei'{'Cidade encontrada. Ligando os PCs...'}'cheia'{'A cidade está cheia. Tentando de novo.'}'ninguem'{'Ninguém respondeu. Confira o código e se a cidade está aberta.'}'sem-caminho'{'A cidade existe, mas a internet de um dos dois bloqueia a ligação direta.'}'caiu'{'A ligação caiu. Tentando voltar.'}'sem-avisos*'{'Sem acesso à internet. Tentando de novo.'}default{'Procurando a cidade...'}}
        if($r.own -and !(Get-MpHost $base)){$text='Sua cidade foi fechada. Saia e abra de novo.'}
    }
    if($in -and !$data){$text='Buscando o seu personagem no servidor...'}
    elseif($in -and $mods -eq 'wait'){$text=if($total){"Baixando os mods da cidade: $(Format-MpSize $got) de $(Format-MpSize $total)"}else{'Conferindo os mods da cidade...'}}
    elseif($in -and $mods -eq 'bad'){$text="Os mods da cidade não chegaram. $modsBad"}
    elseif($in -and $mods -eq 'ok' -and $count){$text+=" Mods da cidade prontos."}
    if($bad){$text="O banco de dados não gravou ($($bad.Substring(11))). Confira o espaço no disco."}
    return [pscustomobject]@{on=$true;mode=$r.mode;own=$r.own;city=$city;code=$code;text=$text;people=$people;go=$go;ready=[bool]@($people|Where-Object{$_.me -and $_.state -eq 1}).Count;canReady=($data -and $mods -eq 'ok' -and $people.Count -gt 0);alone=($people.Count -eq 1);newer=$(if($in){$newer}else{''});loading=($in -and $mods -eq 'wait');got=$got;total=$total}
}
# O aplicativo dos servidores tem atalho próprio na área de trabalho.
function Add-MpShortcut([string]$base,[string]$desk=[Environment]::GetFolderPath('Desktop')){
    $exe="$base\dimas-online.exe";if(![IO.File]::Exists($exe)){return}
    $link=(New-Object -ComObject WScript.Shell).CreateShortcut("$desk\Dimas Vodka Online.lnk")
    $link.TargetPath=$exe;$link.WorkingDirectory=$base;$link.IconLocation="$exe,0";$link.Save()
}
