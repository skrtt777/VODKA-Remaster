# Cópias locais da campanha principal. A lista de arquivos vem do disco e
# nunca do conteúdo de um manifesto. O manifesto só serve para comparação.
function Get-ProgressFolder([string]$base,[string]$id) {
    if($id -cnotmatch '^\d{8}-\d{6}-[a-f0-9]{10}$'){throw 'Cópia de progresso inválida.'}
    return Get-LocalPath $base "Backups/Progresso/$id"
}
function New-ProgressId {
    return (Get-Date -Format 'yyyyMMdd-HHmmss-')+[guid]::NewGuid().ToString('N').Substring(0,10)
}
function Get-ProgressTree([string]$root,[string]$copyTo) {
    if(![IO.Directory]::Exists($root) -or ([IO.File]::GetAttributes($root) -band [IO.FileAttributes]::ReparsePoint)){throw 'Pasta de progresso indisponível.'}
    $todo=[Collections.Generic.Queue[string]]::new()
    $items=[Collections.Generic.List[string]]::new()
    $bytes=[long]0
    foreach($key in 'saves','storage'){
        $dir=Get-LocalPath $root $key
        if([IO.File]::Exists($dir)){throw 'A pasta de progresso foi substituída por um arquivo.'}
        if([IO.Directory]::Exists($dir)){$todo.Enqueue($key)}
        if($copyTo){[void][IO.Directory]::CreateDirectory((Get-LocalPath $copyTo $key))}
    }
    while($todo.Count){
        $rel=$todo.Dequeue()
        $dir=[IO.DirectoryInfo]::new((Get-LocalPath $root $rel))
        foreach($entry in $dir.EnumerateFileSystemInfos()){
            if(($entry.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'A cópia não aceita links nem nomes especiais.'}
            $name="$rel/$($entry.Name)"
            $from=Get-LocalPath $root $name
            if($entry.Attributes -band [IO.FileAttributes]::Directory){
                $todo.Enqueue($name)
                if($copyTo){[void][IO.Directory]::CreateDirectory((Get-LocalPath $copyTo $name))}
                continue
            }
            $sum=Get-LocalHash $from
            if($sum -eq '-'){throw 'O progresso mudou durante a verificação.'}
            $bytes+=$entry.Length
            $items.Add("$sum`t$name")
            if($copyTo){[IO.File]::Copy($from,(Get-LocalPath $copyTo $name),$false)}
        }
    }
    $items.Sort([StringComparer]::Ordinal)
    return [pscustomobject]@{text=("Dimas-Saves-1`n"+[string]::Join("`n",$items.ToArray()));count=$items.Count;bytes=$bytes}
}
function Get-ProgressList([string]$base) {
    $folder=Get-LocalPath $base 'Backups/Progresso'
    if(![IO.Directory]::Exists($folder)){return}
    foreach($d in (Get-ChildItem -LiteralPath $folder -Directory |Sort-Object LastWriteTime,Name -Descending)){
        if($d.Name -cnotmatch '^\d{8}-\d{6}-[a-f0-9]{10}$' -or ($d.Attributes -band [IO.FileAttributes]::ReparsePoint)){continue}
        try{
            $path=Get-ProgressFolder $base $d.Name
            if(![IO.File]::Exists((Get-LocalPath $path 'indice.txt'))){continue}
            if(![IO.Directory]::Exists((Get-LocalPath $path 'saves')) -or ![IO.Directory]::Exists((Get-LocalPath $path 'storage'))){continue}
            $date=[datetime]::ParseExact($d.Name.Substring(0,15),'yyyyMMdd-HHmmss',[cultureinfo]::InvariantCulture)
            [pscustomobject]@{id=$d.Name;label=$date.ToString('dd/MM/yyyy   HH:mm:ss')+'   ·   '+$d.Name.Substring(16,5)}
        }catch{continue}
    }
}
function Test-ProgressMatch([string]$path,[string]$text) {
    $file=Get-LocalPath $path 'indice.txt'
    if(![IO.File]::Exists($file) -or [IO.FileInfo]::new($file).Length -ne [Text.Encoding]::UTF8.GetByteCount($text)){return $false}
    return [string]::Equals($text,[IO.File]::ReadAllText($file),[StringComparison]::Ordinal)
}
function Copy-ProgressTree([string]$source,[string]$dest,$expected) {
    if([IO.Directory]::Exists($dest) -or [IO.File]::Exists($dest)){throw 'Destino de cópia ocupado.'}
    [void][IO.Directory]::CreateDirectory($dest)
    $copied=Get-ProgressTree $source $dest
    if($expected.text -cne $copied.text -or (Get-ProgressTree $dest).text -cne $expected.text -or (Get-ProgressTree $source).text -cne $expected.text){
        throw 'O progresso mudou ou a cópia falhou. Feche o jogo antes de tentar de novo.'
    }
}
function New-ProgressBackup([string]$base,[switch]$IfChanged) {
    $live=Get-LocalPath $base 'runtime/data/7952987A'
    $state=Get-ProgressTree $live
    if(!$state.count){if($IfChanged){return};throw 'Ainda não há progresso para guardar.'}
    if($IfChanged){
        $recent=Get-ProgressList $base|Select-Object -First 1
        if($recent){
            $path=Get-ProgressFolder $base $recent.id
            if((Test-ProgressMatch $path $state.text) -and (Get-ProgressTree $path).text -ceq $state.text){return $recent.id}
        }
    }
    Assert-FreeSpace $base ($state.bytes+1MB)
    $id=New-ProgressId
    $dest=Get-ProgressFolder $base $id
    Copy-ProgressTree $live $dest $state
    Write-LocalText (Get-LocalPath $dest 'indice.txt') $state.text
    return $id
}
function Undo-ProgressSwap([string]$base) {
    $marker=Get-LocalPath $base 'Backups/Progresso/.troca'
    if(![IO.File]::Exists($marker)){return}
    $id=[IO.File]::ReadAllText($marker)
    $before=Get-ProgressFolder $base $id
    $stage=Get-LocalPath $base "Backups/Progresso/.nova-$id"
    $live=Get-LocalPath $base 'runtime/data/7952987A'
    if(![IO.Directory]::Exists($before) -or ![IO.Directory]::Exists($stage)){throw 'Cópia de recuperação incompleta. Preserve as pastas de progresso.'}
    foreach($dir in $before,$stage,$live){[void](Get-ProgressTree $dir)}
    foreach($key in 'storage','saves'){
        $active=Get-LocalPath $live $key
        $old=Get-LocalPath $before $key
        $new=Get-LocalPath $stage $key
        if([IO.Directory]::Exists($old)){
            if([IO.Directory]::Exists($active)){
                if([IO.Directory]::Exists($new)){throw 'O progresso foi alterado por outra janela. As duas cópias foram mantidas.'}
                [IO.Directory]::Move($active,$new)
            }
            [IO.Directory]::Move($old,$active)
        }
        if(![IO.Directory]::Exists($active)){throw 'Diretório de progresso ausente. Preserve as cópias.'}
    }
    [IO.File]::Delete($marker)
}
function Restore-ProgressBackup([string]$base,[string]$id) {
    $marker=Get-LocalPath $base 'Backups/Progresso/.troca'
    if([IO.File]::Exists($marker)){throw 'Reabra o painel para recuperar o progresso antes de continuar.'}
    $saved=Get-ProgressFolder $base $id
    $state=Get-ProgressTree $saved
    if(!$state.count -or !(Test-ProgressMatch $saved $state.text)){throw 'Não foi possível conferir a integridade da cópia. Escolha outra data.'}
    $live=Get-LocalPath $base 'runtime/data/7952987A'
    $original=Get-ProgressTree $live
    if($original.text -ceq $state.text){return}
    Assert-FreeSpace $base ($state.bytes+1MB)
    $preserve=New-ProgressId
    $before=Get-ProgressFolder $base $preserve
    $stage=Get-LocalPath $base "Backups/Progresso/.nova-$preserve"
    if([IO.Directory]::Exists($before)){throw 'Já existe uma cópia com este nome.'}
    Copy-ProgressTree $saved $stage $state
    [void][IO.Directory]::CreateDirectory($before)
    foreach($key in 'saves','storage'){[void][IO.Directory]::CreateDirectory((Get-LocalPath $live $key))}
    if((Get-ProgressTree $live).text -cne $original.text){throw 'O progresso mudou durante a preparação. Tente novamente.'}
    Write-LocalText $marker $preserve
    try{
        foreach($key in 'saves','storage'){
            $active=Get-LocalPath $live $key
            [IO.Directory]::Move($active,(Get-LocalPath $before $key))
            [IO.Directory]::Move((Get-LocalPath $stage $key),$active)
        }
        if((Get-ProgressTree $live).text -cne $state.text -or (Get-ProgressTree $before).text -cne $original.text){throw 'Falha ao conferir a restauração.'}
        if($original.count){Write-LocalText (Get-LocalPath $before 'indice.txt') $original.text}
        [IO.File]::Delete($marker)
    }catch{Undo-ProgressSwap $base;throw}
    try{[IO.Directory]::Delete($stage,$false)}catch{}
    return $preserve
}
function Invoke-ProgressAction([string]$base,[ValidateSet('save','restore','recover')][string]$action,[string]$id) {
    $up=$null;$lock=$null
    try{
        $up=Lock-Local $base 'update'
        $lock=Lock-Local $base
        if(Get-Process vodka,Painel -ErrorAction SilentlyContinue){throw 'Feche o jogo antes de mexer no progresso.'}
        Undo-ProgressSwap $base
        if($action -eq 'save'){New-ProgressBackup $base}
        elseif($action -eq 'restore'){Restore-ProgressBackup $base $id}
    }finally{
        if($lock){$lock.Dispose()}
        if($up){$up.Dispose()}
    }
}
