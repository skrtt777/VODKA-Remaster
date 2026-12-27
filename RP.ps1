# GTA6 RP: põe o VISE e o mod do RP no runtime só durante a partida.
# O progresso do RP fica em pastas próprias. O save da campanha é apenas lido, uma vez,
# para o RP começar de onde o jogador está.
$rpParts='Pacotes/rp'
$rpDllNames='vise_core.dll','xinput1_4.dll'
$rpEnvNames='LARP_DEVKIT','LARP_DEVKIT_NAMES','LARP_CAR_BODY','LARP_CAR_LIGHTS','DIMAS_MP'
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
function Install-RpRuntime([string]$base){
    $list=Read-RpList $base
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
    return $set
}
# O que a janela do RP mostra antes de jogar.
function Get-RpStatus([string]$base){
    $p=Get-RpFolders $base
    $s=[ordered]@{engine=[IO.File]::Exists("$base\motores\novo.exe");parts=$false;partsNote='';own=$false;ownDate=$null;campaign=$false;name='';uno=[bool](Get-RpCar $base);names=[IO.File]::Exists("$($p.extras)\nomes-modelos.txt");copies=@(Get-RpCopies $base).Count}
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
# Leva o banco junto. O antigo fica onde está.
function Set-MpServer([string]$base,[string]$to){
    if((Get-MpHost $base) -or (Get-MpRoom $base)){throw 'Feche a cidade antes de mudar a pasta.'}
    $to=[IO.Path]::GetFullPath($to).TrimEnd('\')
    if($to.Length -le 2){throw 'Escolha uma pasta, não o disco inteiro.'}
    $from=Get-MpServer $base
    if($to -eq $from){return}
    [void][IO.Directory]::CreateDirectory($to)
    if(![IO.File]::Exists("$to\cidade.db")){
        foreach($n in 'cidade.db-wal','cidade.db'){if([IO.File]::Exists("$from\$n")){[IO.File]::Copy("$from\$n","$to\$n",$true)}}
    }
    Write-LocalText (Get-LocalPath $base 'RP/servidor.txt') $to
}
# Outro código: quem só tem o antigo não entra mais. Os personagens continuam.
function Reset-MpCode([string]$base){
    Stop-MpRoom $base;Stop-MpHost $base
    $out=& (Copy-MpExe $base) trocar-codigo --banco (Get-MpServer $base)|Out-String
    if($out -notmatch '^codigo '){throw "Não consegui trocar o código. $($out.Trim())"}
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
        return [pscustomobject]@{id=$p.Id;mode=$r.mode;name=(ConvertTo-MpName $r.name);own=[bool]$r.own}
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
    if($r){try{$p=[Diagnostics.Process]::GetProcessById($r.id);$p.Kill();[void]$p.WaitForExit(3000)}catch{}}
    try{[IO.File]::Delete("$base\RP\servidor-aberto.json")}catch{}
}
function Start-MpHost([string]$base){
    $exe=Get-LocalPath $base 'Pacotes/rp/dimas-servidor.exe'
    $sum=Get-LocalPath $base 'Pacotes/rp/dimas-servidor.sha256'
    $hash=Get-LocalHash $exe
    if(!$hash -or ![IO.File]::Exists($sum) -or $hash -ne [IO.File]::ReadAllText($sum).Trim()){throw 'Falta a peça do servidor. Reinstale a beta.'}
    $dir=Get-MpServer $base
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
    $p=Start-Process -FilePath $run -WorkingDirectory $base -ArgumentList ($list+$mpNet+'--pedido','"RP\sala-pedido.txt"') -RedirectStandardOutput "$base\RP\sala.txt" -PassThru
    Write-LocalText (Get-LocalPath $base 'RP/sala.json') (@{id=$p.Id;start=$p.StartTime.Ticks.ToString();mode=$mode;name=$name;own=$own}|ConvertTo-Json -Compress)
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
function Get-MpStatus([string]$base){
    $r=Get-MpRoom $base
    if(!$r){
        # Expulso ou banido: a ligação terminou e deixou o motivo.
        $why='';try{if([IO.File]::ReadAllText((Get-LocalPath $base 'RP/sala.txt')) -match '(?m)^fora ([^\r\n]{1,160})'){$why=$matches[1].Trim()}}catch{}
        return [pscustomobject]@{on=$false;mode='';own=$false;city='';code='';text=$why;people=@();go=0;ready=$false;canReady=$false;alone=$false}
    }
    $lines=@()
    try{$f=[IO.File]::Open("$base\RP\sala.txt",'Open','Read','ReadWrite');try{$lines=@([IO.StreamReader]::new($f).ReadToEnd() -split "\r?\n"|Where-Object{$_})}finally{$f.Dispose()}}catch{}
    $last=if($lines.Count){[string]$lines[-1]}else{''}
    $code='';$go=0;$people=@()
    foreach($l in $lines){
        if($l -match '^codigo ([A-Z2-9-]{19})$'){$code=$matches[1]}
        elseif($l -match '^iniciar (\d{1,9})$'){$go++}
        elseif($l -match '^lobby (\d)\|(.+)$'){
            $me=[int]$matches[1];$i=0
            $people=@(foreach($x in $matches[2].Split('|')){if($x -match '^([0-2])(.{1,24})$'){[pscustomobject]@{state=[int]$matches[1];name=$matches[2];me=($i -eq $me)}};$i++})
        }
    }
    $last=[string]@($lines|Where-Object{$_ -notmatch '^((lobby|iniciar|codigo|banco-erro) |dados$|sem-dados$|nomes$|entrou$|saiu$)'})[-1]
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
    if($bad){$text="O banco de dados não gravou ($($bad.Substring(11))). Confira o espaço no disco."}
    return [pscustomobject]@{on=$true;mode=$r.mode;own=$r.own;city=$city;code=$code;text=$text;people=$people;go=$go;ready=[bool]@($people|Where-Object{$_.me -and $_.state -eq 1}).Count;canReady=($data -and $people.Count -gt 0);alone=($people.Count -eq 1)}
}
