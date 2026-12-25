# Todas as gravações ficam dentro da instalação e no mesmo volume.
function Get-LocalPath([string]$base,[string]$relative){
    if(!$relative -or $relative -match '(^[/\\]|[<>:"|?*\x00-\x1f]|[/\\]{2}|[. ]([/\\]|$)|(^|[/\\])(CON|PRN|AUX|NUL|COM[0-9]|LPT[0-9])([./\\]|$))'){throw 'Nome de arquivo inválido.'}
    $base=[IO.Path]::GetFullPath($base).TrimEnd('\')
    $path=[IO.Path]::GetFullPath([IO.Path]::Combine($base,$relative))
    if(!$path.StartsWith($base+'\',[StringComparison]::OrdinalIgnoreCase)){throw 'Destino fora da instalação.'}
    for($part=$path;$part -and $part -ne $base;$part=[IO.Path]::GetDirectoryName($part)){
        if(([IO.File]::Exists($part) -or [IO.Directory]::Exists($part)) -and ([IO.File]::GetAttributes($part) -band [IO.FileAttributes]::ReparsePoint)){throw 'A pasta contém um redirecionamento. Escolha uma pasta local.'}
    }
    return $path
}
function Write-LocalText([string]$path,[string]$text){
    [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($path))
    $tmp=$path+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
    try{
        $stream=[IO.File]::Open($tmp,'CreateNew','Write','None')
        try{
            $bytes=[Text.Encoding]::UTF8.GetBytes($text)
            $stream.Write($bytes,0,$bytes.Length)
            $stream.Flush($true)
        }finally{$stream.Dispose()}
        if([IO.File]::Exists($path)){[IO.File]::Replace($tmp,$path,[NullString]::Value)}else{[IO.File]::Move($tmp,$path)}
    }finally{if([IO.File]::Exists($tmp)){[IO.File]::Delete($tmp)}}
}
function Get-LocalHash([string]$path){
    if(![IO.File]::Exists($path)){return '-'}
    return (Get-FileHash -LiteralPath $path -Algorithm SHA256 -ErrorAction Stop).Hash
}
function Assert-FreeSpace([string]$base,[long]$need){
    $drive=[IO.DriveInfo]::new([IO.Path]::GetPathRoot([IO.Path]::GetFullPath($base)))
    if($drive.AvailableFreeSpace -lt ($need+8MB)){throw "Espaço insuficiente. Libere pelo menos $([math]::Ceiling(($need+8MB)/1MB)) MB na unidade $($drive.Name)."}
}
function Lock-Local([string]$base,[string]$purpose='settings'){
    if($purpose -notin 'settings','update','boot'){throw 'Trava desconhecida.'}
    $path=Get-LocalPath $base ".dimas-$purpose.lock"
    try{return [IO.File]::Open($path,'OpenOrCreate','ReadWrite','None')}
    catch{throw 'Outra janela está gravando alterações. Aguarde e clique em Descartar.'}
}
function Assert-ManagedPath([string]$kind,[string]$path){
    if($path -notmatch '^[a-z0-9_][a-z0-9_. /-]*$'){throw 'Destino inválido.'}
    switch($kind){
        'settings' {
            if($path -notin 'preferencias.json','runtime/data/7952987A/settings.ini','mods-ativos.txt','Mods/selecionados.json'){throw "Arquivo fora do perfil: $path"}
        }
        'package' {
            if($path -notmatch '^(AMD|Padrao|Pacotes|motores|runtime/(D3D12|sdl3|dlss|streamline|fsr|licenses|shader-replace))/.+|^[a-z0-9_ .-]+$' -or $path -in 'conta.dat','jogo.txt','preferencias.json','mods-ativos.txt','monitor.txt','velocimetro.txt','ultima.txt','jogo.log','saida.log','painel.log','favoritos.json'){throw "Destino reservado: $path"}
        }
        'mods' {
            if($path -notmatch '^Mods/(selecionados\.json|pacotes/[a-z0-9.-]+/\d+\.\d+\.\d+/(mod|dados)\.json)$'){throw 'Destino de mod inválido.'}
        }
        default {throw 'Transação desconhecida.'}
    }
}
function Get-PendingWrite([string]$base){
    $path=Get-LocalPath $base '.dimas-transaction.json'
    if(![IO.File]::Exists($path)){return}
    $doc=[IO.File]::ReadAllText($path)|ConvertFrom-Json -ErrorAction Stop
    if($doc.id -cnotmatch '^[a-f0-9]{32}$' -or $doc.state -notin 'writing','checking','opening' -or !$doc.files.Count){throw 'Registro de recuperação inválido. Repare a instalação.'}
    foreach($f in $doc.files){
        Assert-ManagedPath $doc.kind $f.path
        if($f.before -notmatch '^(-|[A-F0-9]{64})$' -or $f.after -notmatch '^[A-F0-9]{64}$'){throw 'Registro de recuperação incompleto.'}
        [void](Get-LocalPath $base $f.path)
    }
    return $doc
}
function Undo-PendingWrite([string]$base){
    $doc=Get-PendingWrite $base
    if(!$doc){return}
    for($i=$doc.files.Count-1;$i -ge 0;$i--){
        $f=$doc.files[$i]
        $target=Get-LocalPath $base $f.path
        $hash=Get-LocalHash $target
        if($hash -eq $f.before){continue}
        if($hash -ne $f.after -and $hash -ne '-'){throw "O arquivo $($f.path) mudou após a falha. A cópia anterior está em Backups\$($doc.id)."}
        if($f.before -eq '-'){[IO.File]::Delete($target);continue}
        $old=Get-LocalPath $base "Backups/$($doc.id)/$($f.path)"
        if((Get-LocalHash $old) -ne $f.before){throw "Backup inválido de $($f.path)."}
        $tmp=$target+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
        try{
            [IO.File]::Copy($old,$tmp)
            if([IO.File]::Exists($target)){[IO.File]::Replace($tmp,$target,[NullString]::Value)}else{[IO.File]::Move($tmp,$target)}
        }finally{if([IO.File]::Exists($tmp)){[IO.File]::Delete($tmp)}}
    }
    [IO.File]::Delete((Get-LocalPath $base '.dimas-transaction.json'))
}
function Start-LocalWrite([string]$base,[string]$stage,[string]$kind,[string[]]$files,[switch]$WaitForOpen) {
    # O chamador possui a trava de gravação. Arquivos que não mudaram são ignorados.
    $journal=Get-LocalPath $base '.dimas-transaction.json'
    if([IO.File]::Exists($journal)){throw 'Reabra o painel para concluir a recuperação antes de gravar.'}
    $id=[guid]::NewGuid().ToString('N')
    $seen=@{}
    $items=@(foreach($name in $files){
        $relative=$name.Replace('\','/')
        Assert-ManagedPath $kind $relative
        if($seen[$relative]){throw "Arquivo repetido: $relative"}
        $seen[$relative]=$true
        $src=Get-LocalPath $stage $relative
        $dst=Get-LocalPath $base $relative
        $before=Get-LocalHash $dst
        $after=Get-LocalHash $src
        if($after -eq '-'){throw "Ausente: $relative"}
        if($before -ne $after){[pscustomobject]@{path=$relative;before=$before;after=$after}}
    })
    if(!$items.Count){return}
    $doc=@{kind=$kind;state='writing';id=$id;files=$items}
    Assert-FreeSpace $base 0
    Write-LocalText $journal ($doc | ConvertTo-Json -Depth 5 -Compress)
    try{
        foreach($f in $items){
            $dst=Get-LocalPath $base $f.path
            $src=Get-LocalPath $stage $f.path
            $old=Get-LocalPath $base "Backups/$id/$($f.path)"
            [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($dst))
            [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($old))
            if((Get-LocalHash $dst) -ne $f.before){throw 'O arquivo mudou durante a gravação.'}
            if($f.before -eq '-') {[IO.File]::Move($src,$dst)}else{[IO.File]::Replace($src,$dst,$old)}
            if((Get-LocalHash $dst) -ne $f.after){throw "Falha ao confirmar $($f.path)."}
        }
        if($WaitForOpen){
            $doc.state='checking'
            Write-LocalText $journal ($doc | ConvertTo-Json -Depth 5 -Compress)
        }else{[IO.File]::Delete($journal)}
    }catch{
        $failure=$_
        Undo-PendingWrite $base
        throw $failure
    }
}
function Resume-LocalWrite([string]$base){
    $journal=Get-LocalPath $base '.dimas-transaction.json'
    if(![IO.File]::Exists($journal)){return 'clean'}
    $gate=Lock-Local $base 'update'
    try{
        $lock=Lock-Local $base
        try{
            $doc=Get-PendingWrite $base
            if(!$doc){return 'clean'}
            if($doc.kind -eq 'package' -and $doc.state -eq 'checking'){
                $ok=$true
                foreach($f in $doc.files){if((Get-LocalHash (Get-LocalPath $base $f.path)) -ne $f.after){$ok=$false;break}}
                if($ok){
                    $doc.state='opening'
                    Write-LocalText $journal ($doc|ConvertTo-Json -Depth 5 -Compress)
                    return 'opening'
                }
            }
            Undo-PendingWrite $base
            return 'restored'
        }finally{$lock.Dispose()}
    }finally{$gate.Dispose()}
}
# O usuário escolheu sair antes do primeiro acesso. O próximo início
# precisa conferir a atualização de novo, sem tratá-lo como falha de abertura.
# O chamador ainda detém a trava de abertura.
function Defer-LocalOpen([string]$base){
    $gate=Lock-Local $base 'update'
    try{
        $lock=Lock-Local $base
        try{
            $doc=Get-PendingWrite $base
            if(!$doc -or $doc.kind -ne 'package' -or $doc.state -ne 'opening'){throw 'Não há uma atualização aguardando abertura.'}
            $doc.state='checking'
            Write-LocalText (Get-LocalPath $base '.dimas-transaction.json') ($doc|ConvertTo-Json -Depth 5 -Compress)
        }finally{$lock.Dispose()}
    }finally{$gate.Dispose()}
}
function Complete-LocalWrite([string]$base){
    $doc=Get-PendingWrite $base
    if($doc -and $doc.state -eq 'opening'){[IO.File]::Delete((Get-LocalPath $base '.dimas-transaction.json'))}
}
