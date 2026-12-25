. "$PSScriptRoot\Pacotes.ps1"
. "$PSScriptRoot\Catalogo.ps1"
$script:modPlan=Read-ModPlan $PSScriptRoot $appVersion
$modTask=@{busy=$false;job=$null;handle=$null;install=$false;catalog=$null;wanted=@{}}
function Set-ModNotice([string]$text,[bool]$problem=$false){
    $note=$win.FindName('ModNotice')
    $note.Text=$text;$note.ToolTip=$text
    $note.Foreground=if($problem){'#FFBD97'}else{'#BFE8E9'}
}
function Update-ModNotice {
    if($ui.pc -and $debounce){Request-Forecast}
    $p=$script:modPlan
    if($p.problems.Count){Set-ModNotice ($p.problems -join ' · ') $true;return}
    $n=$p.data.Count+$p.native.Count
    $enabled=if($win.FindName('SkipMods').IsChecked){'Ignorados ao iniciar'}else{'Ativos na próxima partida'}
    $msg=if($p.dirty){'Clique em Salvar para guardar a seleção.'}else{'Marque os desejados e clique em Salvar ou Jogar.'}
    Set-ModNotice "$n selecionados   ·   $enabled`n$msg"
}
function Change-ModRow($box){
    if($ui.modLoading){return}
    $p=$script:modPlan
    try{
        if($p.invalid){throw 'Use Limpar seleção e salve antes de selecionar novamente.'}
        $t=$box.Tag
        if($t.kind -eq 'native'){
            if($box.IsChecked){
                $file=Get-LocalPath $PSScriptRoot "Mods/$($t.name)"
                $hash=Get-LocalHash $file
                if($hash -eq '-'){throw 'Arquivo não encontrado.'}
                $notice="Ativar $($t.name)?`n`nEste módulo executa código com os seus privilégios. Só confirme se você conhece a origem e verificou o arquivo.`n`nSHA-256`n$hash"
                if($Teste -or [Windows.MessageBox]::Show($win,$notice,'Confirmar módulo nativo','YesNo','Warning','No') -ne 'Yes'){$box.IsChecked=$false;return}
                if((Get-LocalHash $file) -ne $hash){throw 'O módulo mudou durante a confirmação.'}
                $p.native[$t.name]=$hash
            }else{$p.native.Remove($t.name)}
        }elseif($t.kind -eq 'data'){
            if($box.IsChecked){
                $p.data[$t.id]=$p.index[$t.id+'@'+$t.list.SelectedItem]
                $p.pins[$t.id]=[bool]$t.pin.IsChecked
            }else{$p.data.Remove($t.id);$p.pins.Remove($t.id)}
            $t.pin.IsEnabled=[bool]$box.IsChecked
        }elseif($t.kind -eq 'pin'){$p.pins[$t.id]=[bool]$box.IsChecked}
        if($box.IsChecked){$win.FindName('SkipMods').IsChecked=$false}
        $p.dirty=$true
        Update-ModNotice
    }catch{
        Show-ModRows
        Set-ModNotice $_.Exception.Message $true
    }
}
function Get-LocalDataSelection {
    $p=$script:modPlan
    if($p.invalid -or $win.FindName('SkipMods').IsChecked){return}
    foreach($m in (Resolve-ModOrder $p.data.Values)){
        [ordered]@{id=$m.Id;version=$m.Version;sha256=$m.Hash;pinned=[bool]$p.pins[$m.Id]}
    }
}
function Restore-ProfileData($items){
    $p=$script:modPlan
    if(!$items -or $p.invalid){return}
    $data=@{};$pins=@{}
    foreach($item in $items){
        if(!(Test-ModId $item.id) -or !(Test-ModVersion $item.version)){throw 'ID de pacote inválido.'}
        $key=$item.id+'@'+$item.version
        $match=$p.index[$key]
        if(!$match -or $item.sha256 -ne $match.Hash){throw "Perfil carregado sem mods. Instale ou confira $key."}
        $data[$item.id]=$match
        $pins[$item.id]=[bool]$item.pinned
    }
    [void](Resolve-ModOrder $data.Values)
    if($p.native.Count){
        $win.FindName('SkipMods').IsChecked=$true
        throw 'Perfil carregado sem mods. Há módulos nativos na sua seleção. Confira a aba Mods antes de ativar.'
    }
    $p.data=$data
    $p.pins=$pins
    $p.dirty=$true
    $win.FindName('SkipMods').IsChecked=$false
    Show-ModRows
}
function Remove-ModVersion([string]$id,[string]$version){
    if(!(Test-ModId $id) -or !(Test-ModVersion $version)){throw 'Pacote inválido.'}
    $p=$script:modPlan
    if($p.dirty -or $p.invalid -or $script:settingsStamp -ne (Get-SettingsStamp)){throw 'Salve ou recarregue a seleção antes de remover.'}
    if($p.data[$id] -and $p.data[$id].Version -eq $version){throw 'Desmarque este mod e salve antes de remover esta versão.'}
    $m=$p.index[$id+'@'+$version]
    if(!$m){throw 'Pacote não encontrado.'}
    if(!$Teste -and [Windows.MessageBox]::Show($win,"Remover $($m.Name) $version? A cópia ficará em Backups\Mods. Um pacote incluído no instalador poderá voltar em uma atualização.",'Remover mod','YesNo','Question','No') -ne 'Yes'){return}
    $gate=Lock-Local $PSScriptRoot update
    try{
        $sl=Lock-Local $PSScriptRoot
        try{
            if((Get-Process vodka,Painel -ErrorAction SilentlyContinue) -or $script:settingsStamp -ne (Get-SettingsStamp)){throw 'Feche a partida e recarregue o painel.'}
            $src=[IO.Path]::GetFullPath($m.Dir)
            $bundled=Get-LocalPath $PSScriptRoot "Pacotes/$id/$version"
            $installed=Get-LocalPath $PSScriptRoot "Mods/pacotes/$id/$version"
            if($src -notin $bundled,$installed -or !(Test-Path -LiteralPath $src -PathType Container)){throw 'Pasta fora da instalação.'}
            if(@(Get-ChildItem -LiteralPath $src -Force | Where-Object {$_.Name -notin 'mod.json','dados.json' -or $_.PSIsContainer -or ($_.Attributes -band [IO.FileAttributes]::ReparsePoint)}).Count){throw 'Há arquivos pessoais na pasta do mod.'}
            $dest=Get-LocalPath $PSScriptRoot ("Backups/Mods/$id-$version-"+[guid]::NewGuid().ToString('N'))
            [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($dest))
            [IO.Directory]::Move($src,$dest)
        }finally{$sl.Dispose()}
    }finally{$gate.Dispose()}
    Reset-ModRows
    Set-ModNotice "$id desinstalado. A cópia anterior fica em Backups\Mods."
}

function New-ModText([string]$text){
    $b=[Windows.Controls.TextBlock]::new()
    $b.Text=$text;$b.TextWrapping='Wrap';$b.FontSize=13;$b.Foreground='#C9C0D9';$b.Margin='0,7,0,3'
    return $b
}
function New-ModCheck([string]$title,$tag,[bool]$checked){
    $c=[Windows.Controls.CheckBox]::new()
    $c.VerticalAlignment='Center';$c.Content=$title;$c.Foreground='#F6F2FC';$c.FontWeight='SemiBold'
    $c.FontSize=14;$c.IsChecked=$checked;$c.Tag=$tag
    $c.Add_Click({Change-ModRow $this})
    return $c
}
function Show-ModRows {
    $ui.modLoading=$true
    try{
        $p=$script:modPlan
        $rows=$win.FindName('ModRows');$rows.Children.Clear()
        $local=$win.FindName('NativeRows');$local.Children.Clear()
        foreach($group in ($p.index.Values|Sort-Object Order,Id|Group-Object Id)){
            $id=$group.Name
            $variants=@($group.Group | Where-Object Compatible | Sort-Object {[version]$_.Version} -Descending)
            if(!$variants.Count){[void]$rows.Children.Add((New-ModText "$id   ·   Nenhuma versão compatível"));continue}
            $selected=$p.data[$id]
            $m=if($selected){$selected}else{$variants[0]}
            $card=[Windows.Controls.Border]::new()
            $card.CornerRadius=9;$card.Background='#111428';$card.Margin='0,0,0,9';$card.Padding='15,10'
            $stack=[Windows.Controls.StackPanel]::new()
            $line=[Windows.Controls.DockPanel]::new()
            $versions=[Windows.Controls.ComboBox]::new()
            $versions.Width=106;$versions.Height=32;$versions.FontSize=13
            $versions.ItemsSource=@($variants|ForEach-Object Version)
            $versions.SelectedItem=$m.Version
            $versions.ToolTip='Escolha uma versão instalada para reverter.'
            $versions.Tag=$id
            $versions.Add_SelectionChanged({
                if($ui.modLoading -or !$this.SelectedItem){return}
                $id=$this.Tag
                if($script:modPlan.data[$id]){
                    $script:modPlan.data[$id]=$script:modPlan.index[$id+'@'+$this.SelectedItem]
                    $script:modPlan.dirty=$true
                    Update-ModNotice
                }
            })
            $pin=New-ModCheck 'Fixar' @{kind='pin';id=$id} ([bool]$p.pins[$id])
            $pin.Margin='9,0,0,0';$pin.FontSize=12;$pin.Foreground='#96EAEB'
            $pin.ToolTip='Manter esta versão ao atualizar os outros mods.'
            $pin.IsEnabled=[bool]$selected
            $enabled=New-ModCheck $m.Name @{kind='data';id=$id;list=$versions;pin=$pin} ([bool]$selected)
            $enabled.ToolTip="$($m.Id)   ·   $($m.Hash)"
            $remove=[Windows.Controls.Button]::new()
            $remove.Content='×';$remove.Width=26;$remove.Height=26;$remove.Padding=0
            $remove.FontSize=17;$remove.Margin='8,0,0,0';$remove.Background='#1C2140';$remove.Foreground='#FFACD5'
            $remove.ToolTip='Remover esta versão'
            $remove.Tag=@{id=$id;combo=$versions}
            $remove.Add_Click({
                try{Remove-ModVersion $this.Tag.id $this.Tag.combo.SelectedItem}
                catch{Set-ModNotice $_.Exception.Message $true}
            })
            foreach($control in $remove,$pin,$versions){[Windows.Controls.DockPanel]::SetDock($control,'Right');[void]$line.Children.Add($control)}
            [void]$line.Children.Add($enabled)
            [void]$stack.Children.Add($line)
            [void]$stack.Children.Add((New-ModText $m.Description))
            $card.Child=$stack
            [void]$rows.Children.Add($card)
        }
        if(!$p.files.Count){[void]$local.Children.Add((New-ModText 'Nenhum módulo local encontrado.'))}
        foreach($name in ($p.files.Keys|Sort-Object)){
            $box=New-ModCheck $name @{kind='native';name=$name} ([bool]$p.native[$name])
            $box.Margin='0,5,0,6';$box.ToolTip=$name
            [void]$local.Children.Add($box)
        }
        Update-ModNotice
    }finally{$ui.modLoading=$false}
}
function Reset-ModRows {
    $script:modPlan=Read-ModPlan $PSScriptRoot $appVersion
    Show-ModRows
    if($modTask.catalog){Show-ModCatalog}
}
function Show-ModCatalog {
    $p=$script:modPlan
    $target=$win.FindName('NewMods')
    $target.Children.Clear()
    $modTask.wanted=@{}
    $latest=@{}
    foreach($item in $modTask.catalog.packages){
        if(!$latest[$item.id] -or [version]$item.version -gt [version]$latest[$item.id].version){$latest[$item.id]=$item}
    }
    foreach($item in ($latest.Values|Sort-Object id)){
        $id=$item.id
        if($p.index[$id+'@'+$item.version] -or $p.pins[$id]){continue}
        if($p.data[$id] -and [version]$p.data[$id].Version -ge [version]$item.version){continue}
        $check=[Windows.Controls.CheckBox]::new()
        $check.Content="$($item.name)   ·   $($item.version)   ·   $($item.bytes) bytes"
        $check.ToolTip=$item.description;$check.Foreground='#69F0EB';$check.FontSize=14;$check.Margin='0,12,0,6'
        $check.Tag=$item
        [void]$target.Children.Add($check)
        $modTask.wanted[$id]=$check
    }
    if($modTask.wanted.Count){
        $btn=[Windows.Controls.Button]::new()
        $btn.Content='Instalar selecionados';$btn.Height=36;$btn.Background='#762055';$btn.Margin='0,10,0,10'
        $btn.Add_Click({Start-ModTask 'downloads'})
        [void]$target.Children.Add($btn)
        Set-ModNotice 'Há novidades no final da lista. Novos mods ficam desativados até você selecioná-los.'
        $target.BringIntoView()
    }elseif(!$p.problems.Count){Set-ModNotice 'Catálogo verificado. Nenhuma atualização disponível para os mods sem versão fixada.'}
}
$modPoll=[Windows.Threading.DispatcherTimer]::new()
$modPoll.Interval=[timespan]::FromMilliseconds(200)
function Lock-ModUI([bool]$on) {
    foreach($name in 'Mods','Hud'){$win.FindName($name).IsEnabled=!$on}
    foreach($id in 'Reset','Save','Play','UpdateButton'){
        $win.FindName($id).IsEnabled=!$on -and ((!$inGame -and !$script:prep) -or $id -notin 'Save','Play') -and !($id -eq 'UpdateButton' -and $updateState.busy)
    }
}
function Start-ModTask([string]$kind,[string]$createdFile=''){
    if($modTask.busy -or $updateState.install -or $script:rtxTask.job){return}
    try{
        $local=''
        $selected=@()
        if($kind -ne 'query'){
            if($inGame -or (Get-Process vodka,Painel -ErrorAction SilentlyContinue)){throw 'Feche a partida antes de instalar mods.'}
            if($script:modPlan.dirty -or $script:settingsStamp -ne (Get-SettingsStamp)){throw 'Salve a seleção de mods ou recarregue antes de instalar.'}
            if($kind -eq 'zip' -and $createdFile){$local=$createdFile}
            elseif($kind -eq 'zip'){
                $picker=[Microsoft.Win32.OpenFileDialog]::new()
                $picker.Filter='Pacote de dados Dimas (*.zip)|*.zip'
                if(!$picker.ShowDialog($win)){return}
                $local=$picker.FileName
            }else{
                $selected=@($modTask.wanted.Values|Where-Object IsChecked|ForEach-Object Tag)
                if(!$selected.Count){throw 'Marque as novidades desejadas.'}
                if([Windows.MessageBox]::Show($win,"Instalar $($selected.Count) pacotes? As versões anteriores ficam disponíveis para reverter.",'Dimas Vodka','YesNo','Question') -ne 'Yes'){return}
            }
        }
        $job=[PowerShell]::Create()
        [void]$job.AddScript({
            param($base,$version,$op,$chosen,$zipPath)
            $ErrorActionPreference='Stop'
            . "$base\Transacao.ps1"
            . "$base\Pacotes.ps1"
            . "$base\Catalogo.ps1"
            . "$base\Conta.ps1"
            $ghToken=if($zipPath){''}else{Get-GhToken $base}
            if($op -eq 'query'){Read-SignedMods (Get-ModBytes 'indice.json' 512KB) "$base\assinatura.pub"}
            else{Install-DataPackages $base $version $chosen $zipPath -ActivateUpdates:($op -eq 'downloads')}
        }).AddArgument($PSScriptRoot).AddArgument($appVersion).AddArgument($kind).AddArgument($selected).AddArgument($local)
        $modTask.install=$kind -ne 'query'
        $modTask.job=$job
        $modTask.handle=$job.BeginInvoke()
        $modTask.busy=$true
        Lock-ModUI $true
        Set-ModNotice $(if($modTask.install){'Conferindo arquivos e compatibilidade…'}else{'Consultando o catálogo assinado no GitHub…'})
        $modPoll.Start()
    }catch{Set-ModNotice $_.Exception.Message $true}
}
$modPoll.Add_Tick({
    if(!$modTask.handle.IsCompleted){return}
    $modPoll.Stop()
    try{
        $res=$modTask.job.EndInvoke($modTask.handle)
        if(!$res.Count -or $modTask.job.HadErrors){throw 'Não foi possível conferir os mods.'}
        if($modTask.install){
            $script:settingsStamp=Get-SettingsStamp
            Reset-ModRows
            Set-ModNotice "$($res[0].Installed) pacotes instalados. Ative os desejados e salve a seleção."
        }else{
            $modTask.catalog=$res[0]
            Show-ModCatalog
        }
    }catch{Set-ModNotice ("Mods locais preservados. "+$_.Exception.GetBaseException().Message) $true}
    finally{
        $modTask.job.Dispose();$modTask.busy=$false;$modTask.install=$false
        Lock-ModUI $false
    }
})
$win.Add_Closing({param($s,$e) if($modTask.busy -and $modTask.install){$e.Cancel=$true}})
$win.Add_Closed({$modPoll.Stop();if($modTask.busy){[void]$modTask.job.BeginStop($null,$null)}})
$win.FindName('MakeTheme').Add_Click({
    try{
        Add-Type -AssemblyName System.Windows.Forms
        $color=[Windows.Forms.ColorDialog]::new()
        try{
            $color.FullOpen=$true
            $color.Color=[Drawing.Color]::FromArgb(213,23,125)
            if($color.ShowDialog() -ne [Windows.Forms.DialogResult]::OK){return}
            $rgb=($color.Color.ToArgb() -band 0xffffff).ToString('X6')
        }finally{$color.Dispose()}
        $target=[Microsoft.Win32.SaveFileDialog]::new()
        $target.Title='Guardar meu tema do F4'
        $target.FileName='tema-'+$rgb.ToLowerInvariant()+'-1.0.0.zip'
        $target.Filter='Tema Dimas Vodka (*.zip)|*.zip'
        if(!$target.ShowDialog($win)){return}
        Export-ColorMod $rgb $target.FileName
        Set-ModNotice "Tema $rgb criado. Você já pode compartilhar o ZIP."
        if([Windows.MessageBox]::Show($win,"Instalar o tema $rgb agora? Depois, selecione apenas um tema e clique em Salvar.",'Dimas Vodka','YesNo','Question') -eq 'Yes'){
            Start-ModTask 'zip' $target.FileName
        }
    }catch{Set-ModNotice $_.Exception.Message $true}
})
$win.FindName('CheckMods').Add_Click({Start-ModTask 'query'})
$win.FindName('ImportMod').Add_Click({Start-ModTask 'zip'})
$win.FindName('SkipMods').Add_Click({Update-ModNotice})
$win.FindName('BrowseMods').Add_Click({
    try{
        $folder=Get-LocalPath $PSScriptRoot 'Mods'
        [void][IO.Directory]::CreateDirectory($folder)
        Start-Process -FilePath "$env:windir\explorer.exe" -ArgumentList ('"'+$folder+'"')
    }catch{Set-ModNotice $_.Exception.Message $true}
})
$win.FindName('VerifyMods').Add_Click({
    try{
        if($script:modPlan.dirty){Test-ModPlan;Set-ModNotice 'Arquivos e dependências conferidos. Salve a seleção.'}
        else{Reset-ModRows;if(!$script:modPlan.problems.Count){Set-ModNotice 'Arquivos e dependências conferidos.'}}
    }catch{Set-ModNotice $_.Exception.Message $true}
})
$win.FindName('ClearMods').Add_Click({
    $p=$script:modPlan
    $p.data=@{};$p.native=@{};$p.pins=@{};$p.dirty=$true;$p.invalid=$false;$p.problems.Clear()
    $win.FindName('SkipMods').IsChecked=$true
    Show-ModRows
})
$win.FindName('OnceClean').IsEnabled=!$inGame
$win.FindName('OnceClean').Add_Click({
    if($script:modPlan.dirty){Set-ModNotice 'Salve ou recarregue a seleção antes de iniciar uma sessão sem mods.' $true;return}
    $script:onceClean=$true
    try{Invoke-Options $false}finally{$script:onceClean=$false}
})
$win.FindName('Reset').Add_Click({Reset-ModRows})
Show-ModRows
