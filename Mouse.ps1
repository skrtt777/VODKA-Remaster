# Only the local mouse setting belongs here. Gamepad axes and the user's other
# bindings must survive both updates and manual changes byte for byte.
function Get-DimasMousePath([string]$root,[string]$part='runtime'){
    if($part -notin 'runtime','Padrao'){throw 'Pasta de controles inválida.'}
    $dir=Join-Path $root $part
    $file=Join-Path $dir 'bindings.ini'
    foreach($path in @($root,$dir,$file)){
        if([IO.File]::GetAttributes($path) -band [IO.FileAttributes]::ReparsePoint){throw 'Arquivo de controles redirecionado.'}
    }
    if([IO.FileInfo]::new($file).Length -gt 256KB){throw 'Arquivo de controles muito grande.'}
    $file
}
function Read-DimasMouse([string]$root){
    $file=Get-DimasMousePath $root
    $bytes=[IO.File]::ReadAllBytes($file)
    if(!$bytes.Length -or $bytes.Length -gt 256KB){throw 'Arquivo de controles inválido.'}
    $s=[Text.Encoding]::ASCII.GetString($bytes)
    if($s.Contains([char]0)){throw 'Codificação de controles incompatível.'}
    $pos=if($bytes.Length -ge 3 -and $bytes[0] -eq 239 -and $bytes[1] -eq 187 -and $bytes[2] -eq 191){3}else{0}
    $body=$s.Substring($pos)
    if([regex]::Matches($body,'(?im)^[ \t]*InvertY[ \t]*=').Count -ne 1){throw 'Confira a opção InvertY em bindings.ini.'}
    $m=[regex]::Match($body,'(?im)^[ \t]*InvertY[ \t]*=[ \t]*(0|1|on|off|true|false)[ \t]*(?:[#;][^\r\n]*)?\r?$')
    if(!$m.Success){throw 'Valor de InvertY incompatível.'}
    $value=$m.Groups[1]
    [pscustomobject]@{file=$file;bytes=$bytes;offset=($pos+$value.Index);size=$value.Length;inverted=($value.Value -in '1','true','on')}
}
function Write-DimasMouse($data,[bool]$inverted){
    if($data.inverted -eq $inverted){return}
    $bin=[byte[]]::new($data.bytes.Length-$data.size+1)
    [Array]::Copy($data.bytes,0,$bin,0,$data.offset)
    $bin[$data.offset]=if($inverted){49}else{48}
    [Array]::Copy($data.bytes,$data.offset+$data.size,$bin,$data.offset+1,$bin.Length-$data.offset-1)
    $path=$data.file
    $temp=$path+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
    try{
        $stream=[IO.File]::Open($temp,'CreateNew','Write','None')
        try{$stream.Write($bin,0,$bin.Length);$stream.Flush($true)}finally{$stream.Dispose()}
        if(([IO.File]::GetAttributes($path) -band [IO.FileAttributes]::ReparsePoint) -or
           ![Collections.StructuralComparisons]::StructuralEqualityComparer.Equals([IO.File]::ReadAllBytes($path),$data.bytes)){
            throw 'Os controles mudaram enquanto o painel estava aberto. Reabra o painel.'
        }
        [IO.File]::Replace($temp,$path,[NullString]::Value)
    }finally{if([IO.File]::Exists($temp)){[IO.File]::Delete($temp)}}
}
function Initialize-DimasMouse([string]$root){
    $data=Read-DimasMouse $root
    $marker=Join-Path $root '.dimas-mouse'
    if([IO.File]::Exists($marker) -or [IO.Directory]::Exists($marker)){return $data.inverted}
    if($data.inverted){
        # Only replace an exact copy of the original factory preset. Existing
        # customized files keep the choice visible in Ajustes and F4.
        $factory=[IO.File]::ReadAllText((Get-DimasMousePath $root Padrao)).Replace("`r`n","`n")
        $prior=$factory.Replace('InvertY = 0','InvertY = 1')
        $current=[Text.UTF8Encoding]::new($false,$true).GetString($data.bytes).TrimStart([char]0xfeff).Replace("`r`n","`n")
        if($factory -cne $prior -and $current -ceq $prior){
            Write-DimasMouse $data $false
            $data=Read-DimasMouse $root
        }
    }
    $mark=[IO.File]::Open($marker,'CreateNew','Write','None')
    try{$mark.WriteByte(49)}finally{$mark.Dispose()}
    $data.inverted
}
function Show-DimasMouseState([bool]$inverted){
    $win.FindName('MouseY').IsChecked=$inverted
    $win.FindName('MouseYSense').Text=if($inverted){'Mouse para cima olha para baixo'}else{'Mouse para cima olha para cima'}
}
function Set-DimasMouseControl([string]$folder,[bool]$dry,[bool]$busy){
    $script:dimasMouseFolder=$folder
    $box=$win.FindName('MouseY')
    try{
        $v=if($dry -or $busy){(Read-DimasMouse $folder).inverted}else{Initialize-DimasMouse $folder}
        Show-DimasMouseState $v
        if($busy){
            $box.IsEnabled=$false
            $win.FindName('MouseYSense').Text='Na partida, use F4 → Câmera'
        }
    }catch{
        $box.IsEnabled=$false
        $win.FindName('MouseYSense').Text='Confira os controles no F4'
        $box.ToolTip='Não foi possível ler ou atualizar os controles. Confira runtime\bindings.ini.'
        return
    }
    $box.Add_Click({
        try{
            if(Get-Process vodka -ErrorAction SilentlyContinue){throw 'Durante a partida, use F4 → Câmera para ajustar o mouse.'}
            $record=Read-DimasMouse $script:dimasMouseFolder
            Write-DimasMouse $record ([bool]$this.IsChecked)
            Show-DimasMouseState (Read-DimasMouse $script:dimasMouseFolder).inverted
        }catch{
            $this.IsChecked=!$this.IsChecked
            if($Teste){throw}
            [void][Windows.MessageBox]::Show($win,$_.Exception.Message,'Mouse')
        }
    })
}
