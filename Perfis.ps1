# Perfis exportáveis contêm somente valores conhecidos, nunca caminhos, módulos ou comandos.
function Get-FormProfile {
    $o=[ordered]@{Campaign=0;ConsoleModel=(Get-ConsoleChoice)}
    foreach($k in $fields.Keys){
        $idx=$win.FindName($k).SelectedIndex
        if($idx -lt 0){throw "Escolha um valor para $k."}
        $o[$k]=if($k -in 'Scale','Generation'){$mapping[$k][$idx]}else{$idx}
    }
    $o.Engine=$engine.SelectedIndex+1
    $o.EngineSet=2
    $o.Record=[bool]$win.FindName('Record').IsChecked
    $o.SkipMods=[bool]$win.FindName('SkipMods').IsChecked
    $o.AntiLag=[bool]$win.FindName('AntiLag').IsChecked
    return $o
}
function Get-ExportProfile {
    $o=Get-FormProfile
    $advanced=[ordered]@{}
    foreach($key in $catalog.Keys){
        $v=Get-OptValue $key
        if($v -cin $catalog[$key].items){$advanced[$key]=$v}
    }
    if($o.Scale -eq 5 -or $o.Generation -eq 2){throw 'Escolha um ampliador e uma geração específicos para guardar um perfil portátil.'}
    $o.Remove('SkipMods')
    return [ordered]@{app='DimasVodka.Profile';schema=1;profile=$o;advanced=$advanced}
}
function Read-PortableProfile([string]$path){
    $item=Get-Item -LiteralPath $path -ErrorAction Stop
    if($item.Length -gt 64KB -or $item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Perfil muito grande ou inválido.'}
    $p=[IO.File]::ReadAllText($path)|ConvertFrom-Json -ErrorAction Stop
    if($p.app -cne 'DimasVodka.Profile' -or $p.schema -ne 1 -or $p -is [array] -or $p.advanced -isnot [pscustomobject]){throw 'Formato de perfil incompatível.'}
    $o=$p.profile
    if($o.ConsoleModel -cnotin 'series-s','series-x' -or $o.ConsoleModel -isnot [string] -or $o.Engine -isnot [int] -or $o.Engine -notin 1,2,3 -or $o.Record -isnot [bool] -or $o.AntiLag -isnot [bool]){throw 'Perfil geral inválido.'}
    # Perfis anteriores à 1.0.3 não escolhem motor. A escolha atual continua.
    if(!$o.PSObject.Properties['EngineBuild']){$o|Add-Member -NotePropertyName EngineBuild -NotePropertyValue ([int]$win.FindName('EngineBuild').SelectedIndex)}
    else{$o=Convert-EngineChoice $o}
    foreach($k in $optionalSelectors){
        if(!$o.PSObject.Properties[$k]){$o|Add-Member -NotePropertyName $k -NotePropertyValue 0}
    }
    foreach($k in $fields.Keys){
        if($o.$k -isnot [int] -or $o.$k -lt 0 -or $o.$k -ge $fields[$k]){throw "Escolha inválida em $k."}
    }
    if($o.Scale -eq 5 -or $o.Generation -eq 2){throw 'Perfil depende das configurações de outro PC.'}
    $adv=@{}
    foreach($entry in $p.advanced.PSObject.Properties){
        if(!$catalog.Contains($entry.Name) -or $entry.Value -isnot [string] -or $entry.Value -cnotin $catalog[$entry.Name].items){throw "Opção desconhecida ou incompatível: $($entry.Name)"}
        $adv[$entry.Name]=$entry.Value
    }
    return @{profile=$o;ini=$adv;dataMods=$p.dataMods}
}
function Set-FormProfile($o,$advanced,[string]$kind='custom'){
    $ui.settingProfile=$true
    try{
        $script:restoreDefaults=$kind -in 'safe','base','quality','fg','city','citydetail','cityfg','native','nativefull','sim3060','sim3060fg','recommended'
        Read-Advanced
        foreach($key in $catalog.Keys){
            if($advanced -and $advanced.ContainsKey($key) -and $advanced[$key] -cin $catalog[$key].items -and $advanced[$key] -cne $ui.saved[$key]){
                $script:edits[$key]=$advanced[$key]
            }
        }
        foreach($k in $fields.Keys){
            if($k -eq 'EngineBuild'){
                $choice[$k]=if($kind -eq 'safe'){0}elseif("$($o.$k)" -match '^[012]$'){[int]$o.$k}else{[int]$win.FindName($k).SelectedIndex}
                continue
            }
            if($k -in $optionalSelectors -and $null -eq $o.$k){$choice[$k]=0;continue}
            if("$($o.$k)" -notmatch '^\d{1,2}$' -or [int]$o.$k -ge $fields[$k]){throw 'Configuração incompatível.'}
            $choice[$k]=[int]$o.$k
        }
        $choice.ConsoleModel=$o.ConsoleModel
        Set-ConsoleChoice $choice
        Sync-Brand
        foreach($k in 'Resolution','Display','Frames','CardBudget','StreamBudget','PadBackend','PadTouch','PadTriggers','PipelineMode','FsrVersion','FsrPacing','FsrNativeS','CoreSpread','HudMeter','HudWarnings','HudTrip','HudRevs','HudSprint','HudHost','EngineBuild'){$win.FindName($k).SelectedIndex=$choice[$k]}
        $engine.SelectedIndex=if($o.Engine -in 1,2,3){[int]$o.Engine-1}else{0}
        $win.FindName('Record').IsChecked=[bool]$o.Record
        $win.FindName('SkipMods').IsChecked=$true
        $win.FindName('AntiLag').IsChecked=[bool]$o.AntiLag -and $win.FindName('AntiLag').IsEnabled
        if($kind -in 'safe','base','quality','fg','city','citydetail','cityfg','native','nativefull','sim3060','sim3060fg'){
            foreach($key in 'frame_warp','reflex','neural_rendering','ray_reconstruction','hdr'){
                if('off' -cin $catalog[$key].items){$script:edits[$key]='off'}
            }
        }
        if($kind -eq 'cityfg'){$script:edits['reflex']=$advanced.reflex}
        $script:scenario=$kind
        Open-Page 'General'
        Update-OutputHint
        Request-Forecast
        $win.FindName('ProfileNote').Text='Perfil preparado. Salve ou jogue para aplicar. Descartar desfaz a escolha.'
    }finally{$ui.settingProfile=$false}
}
function Get-ProfileChanges {
    $o=Get-FormProfile
    $old=Read-MenuOptions
    $fieldsText=@{EngineBuild='Motor';CoreSpread='Núcleos do processador';HudMeter='Velocímetro no HUD';HudWarnings='Avisos no HUD';HudTrip='Hodômetro no HUD';HudRevs='Marcha e giro no HUD';HudSprint='0 a 100 no HUD';HudHost='Tela do HUD';FsrNativeS='FSR nativo no Series S';FsrPacing='Cadência da geração FSR';FsrVersion='Versão da imagem FSR';PipelineMode='Carregamento';PadBackend='Controles';PadTriggers='Gatilhos';PadTouch='Touchpad';CardBudget='Limite de VRAM';StreamBudget='Texturas e geometria';Frames='Limite';Resolution='Resolução';Scale='Imagem';Generation='Geração';Display='Janela'}
    if($o.ConsoleModel -ne $old.ConsoleModel){"Console   $($old.ConsoleModel) → $($o.ConsoleModel)"}
    foreach($k in $fields.Keys){
        if($o.$k -ne $old.$k){"$($fieldsText[$k])   $($labels[$k][$old.$k]) → $($labels[$k][$o.$k])"}
    }
    $prior=Read-Preferences
    if($o.Engine -ne $prior.Engine){"Uso do processador   $($engine.Items[$o.Engine-1])"}
    if($o.Record -ne [bool]$prior.Record){"Diagnóstico   $(if($o.Record){'Ligado'}else{'Desligado'})"}
    if($o.AntiLag -ne [bool]$prior.AntiLag){"Anti-Lag 2   $(if($o.AntiLag){'Ligado'}else{'Desligado'})"}
    if($o.SkipMods -ne [bool]$prior.SkipMods){"Mods   $(if($o.SkipMods){'Ignorar'}else{'Usar seleção'})"}
    if($script:restoreDefaults){'As opções avançadas partem dos valores de fábrica.'}
    $disk=Read-IniMap "$runner\data\7952987A\settings.ini"
    foreach($k in $catalog.Keys){
        $v=Get-OptValue $k
        if($k -in $newOptions -and !$disk.ContainsKey($k)){$disk[$k]='default'}
        if($v -cne $disk[$k]){"$($catalog[$k].label)   $($disk[$k]) → $v"}
    }
}
function Show-Review {
    $lines=@(Get-ProfileChanges)
    if(!$lines.Count){$lines=@('Não há ajustes gráficos pendentes.')}
    $popup=[Windows.Window]::new()
    $popup.Title='Dimas Vodka • Comparação'
    $popup.Owner=$win
    $popup.WindowStartupLocation='CenterOwner'
    $popup.Width=[math]::Min(530,$win.ActualWidth)
    $popup.Height=[math]::Min(410,$win.ActualHeight)
    $box=[Windows.Controls.TextBox]::new()
    $box.IsReadOnly=$true
    $box.Background='#0F1224'
    $box.Foreground='#D8F8FC'
    $box.BorderThickness=0
    $box.FontSize=15
    $box.Padding=20
    $box.TextWrapping='Wrap'
    $box.VerticalScrollBarVisibility='Auto'
    $box.Text=$lines -join "`r`n`r`n"
    $popup.Content=$box
    [void]$popup.ShowDialog()
}
function Update-ProfileList {
    $dir=Get-LocalPath $PSScriptRoot 'Perfis'
    $ui.profilePaths=@()
    $titles=@()
    if([IO.Directory]::Exists($dir)){
        foreach($file in (Get-ChildItem -LiteralPath $dir -File -Filter '*.json' | Sort-Object LastWriteTime -Descending)){
            try{
                $p=Read-PortableProfile $file.FullName
                $titles+="$($file.BaseName)   ·   $($p.profile.ConsoleModel)   ·   $($res[$p.profile.Resolution])"
                $ui.profilePaths+=$file.FullName
            }catch{continue}
        }
    }
    $count=$titles.Count
    if(!$count){$titles=@('Nenhum perfil guardado')}
    $win.FindName('SavedProfiles').ItemsSource=$titles
    $win.FindName('SavedProfiles').SelectedIndex=0
    foreach($name in 'LoadProfile','RemoveProfile','SavedProfiles'){$win.FindName($name).IsEnabled=($count -gt 0)}
}
function Invoke-ProfileAction([string]$action){
    try{
        switch($action){
            {$_ -in 'native','nativefull'} {
                $full=$action -eq 'nativefull'
                $plan=Get-NativeFramePlan $script:graphics.GPU -FullCity:$full
                if(!$plan.profile){throw $plan.note}
                Set-FormProfile $plan.profile $plan.ini $action
                $label=if($full){'Cidade a 100%'}else{'Cidade leve'}
                $win.FindName('ProfileNote').Text="$label   ·   $($plan.note)   ·   Salve ou jogue para aplicar."
                break
            }
            {$_ -in 'sim3060','sim3060fg'} {
                $plan=Get-GeForce3060Plan $script:graphics.GPU -WithFG:($action -eq 'sim3060fg')
                if(!$plan){throw 'Esta simulação requer uma RTX com os componentes de imagem e geração selecionados.'}
                Set-FormProfile $plan.profile $plan.ini $plan.kind
                $win.FindName('ProfileNote').Text=$plan.note+'   ·   Os FPS medidos são da placa instalada.'
                break
            }
            'cityfg' {
                $plan=Get-CityFramePlan $script:graphics.GPU
                Set-FormProfile $plan.profile $plan.ini 'cityfg'
                $win.FindName('ProfileNote').Text=$plan.note+'   ·   Sem mods. Salve ou jogue para aplicar.'
            }
            'LastGood' {
                $p=Get-LastGood
                if(!$p){throw 'Ainda não há uma partida encerrada com ajustes recuperáveis.'}
                Set-FormProfile $p.profile $p.ini
            }
            'Compare' {Show-Review}
            'LoadProfile' {
                $path=$ui.profilePaths[$win.FindName('SavedProfiles').SelectedIndex]
                $p=Read-PortableProfile $path
                Set-FormProfile $p.profile $p.ini
                Restore-ProfileData $p.dataMods
            }
            'RemoveProfile' {
                $path=$ui.profilePaths[$win.FindName('SavedProfiles').SelectedIndex]
                $backup=Get-LocalPath $PSScriptRoot ('Backups/Perfis/'+[guid]::NewGuid().ToString('N')+'-'+[IO.Path]::GetFileName($path))
                [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($backup))
                [IO.File]::Move($path,$backup)
                Update-ProfileList
                $win.FindName('ProfileNote').Text='Perfil arquivado na pasta Backups\Perfis.'
            }
            'StoreProfile' {
                $name=$win.FindName('ProfileName').Text.Trim()
                if($name -notmatch '^[\p{L}0-9][\p{L}0-9 _.-]{0,39}$' -or $name.EndsWith('.')){throw 'Digite um nome de até 40 caracteres, sem barras.'}
                $file=Get-LocalPath $PSScriptRoot "Perfis/$name.json"
                if([IO.File]::Exists($file) -and [Windows.MessageBox]::Show($win,"Substituir o perfil $name?",'Dimas Vodka','YesNo','Question') -ne 'Yes'){return}
                $saved=Get-ExportProfile
                $saved.dataMods=@(Get-LocalDataSelection)
                Write-LocalText $file ($saved|ConvertTo-Json -Depth 5)
                Update-ProfileList
                $win.FindName('ProfileNote').Text="Perfil $name guardado. Use Salvar para aplicar à próxima partida."
            }
            'ExportProfile' {
                $p=Get-ExportProfile
                $dialog=[Microsoft.Win32.SaveFileDialog]::new()
                $dialog.Filter='Perfil Dimas Vodka (*.json)|*.json'
                $dialog.FileName='Dimas-perfil.json'
                if($dialog.ShowDialog($win)){Write-LocalText $dialog.FileName ($p|ConvertTo-Json -Depth 5)}
            }
            'ImportProfile' {
                $dialog=[Microsoft.Win32.OpenFileDialog]::new()
                $dialog.Filter='Perfil Dimas Vodka (*.json)|*.json'
                if($dialog.ShowDialog($win)){
                    $p=Read-PortableProfile $dialog.FileName
                    Set-FormProfile $p.profile $p.ini
                    Show-Review
                }
            }
            default {Set-FormProfile (Get-SessionPlan $action $script:graphics.GPU.Name) (Get-CityOptions $action) $action}
        }
    }catch{
        if($Teste){throw}
        [void][Windows.MessageBox]::Show($win,$_.Exception.Message,'Perfis')
    }
}
foreach($name in 'Suggested','SafeMode','StandardTest','QualityTest','GenerationTest','CityLight','CityDetail','NativeTest','NativeLight','GuideNative','Sim3060Native','Sim3060FG','CityFG','GuideCityFG','GuideCity','GuideUse','GuideUseFG','GuideSafe'){
    $win.FindName($name).Add_Click({Invoke-ProfileAction $this.Tag})
}
foreach($name in 'LastGood','Compare','LoadProfile','RemoveProfile','StoreProfile','ExportProfile','ImportProfile'){
    $win.FindName($name).Add_Click({Invoke-ProfileAction $this.Name})
}
$win.FindName('ProfileGPU').Text=$script:graphics.GPU.Name
Update-ProfileList
$win.FindName('AutoBackup').Add_Click({
    try{
        Set-AutoProgress $PSScriptRoot ([bool]$this.IsChecked)
        $win.FindName('SaveCopyNote').Text=if($this.IsChecked){'Cópias automáticas ativadas neste PC.'}else{'Modo manual. Lembre-se de criar cópias do seu progresso.'}
    }catch{
        $this.IsChecked=!$this.IsChecked
        $win.FindName('SaveCopyNote').Text='Não foi possível salvar a preferência. Tente de novo.'
    }
})
function Update-ProgressList([string]$selection) {
    try{$win.FindName('AutoBackup').IsChecked=Test-AutoProgress $PSScriptRoot}catch{$win.FindName('AutoBackup').IsChecked=$true}
    $list=$win.FindName('SaveCopies')
    $rows=@()
    try{$rows=@(Get-ProgressList $PSScriptRoot)}catch{$win.FindName('SaveCopyNote').Text='Confira a pasta de cópias antes de restaurar.'}
    $script:progressCopies=$rows
    if($rows.Count){
        $list.ItemsSource=[string[]]@($rows|ForEach-Object {$_.label})
        $list.SelectedIndex=0
        if($selection){for($n=0;$n -lt $rows.Count;$n++){if($rows[$n].id -ceq $selection){$list.SelectedIndex=$n;break}}}
    }else{
        $list.ItemsSource=[string[]]@('Sem cópias de progresso')
        $list.SelectedIndex=0
    }
    $list.IsEnabled=[bool]$rows.Count
    $win.FindName('RestoreSave').IsEnabled=[bool]$rows.Count
}
function Invoke-ProgressUI([bool]$restore) {
    $note=$win.FindName('SaveCopyNote')
    try{
        if($restore){
            $n=$win.FindName('SaveCopies').SelectedIndex
            if($n -lt 0 -or $n -ge $script:progressCopies.Count){throw 'Escolha uma data primeiro.'}
            $selected=$script:progressCopies[$n]
            if(!$selected.id){throw 'Escolha uma cópia primeiro.'}
            $text="Restaurar a campanha de $($selected.label)? O painel guardará o progresso atual antes da troca. As opções e os mods serão mantidos."
            if($Teste -or [Windows.MessageBox]::Show($win,$text,'Restaurar progresso','YesNo','Question','No') -ne 'Yes'){return}
            $preserved=Invoke-ProgressAction $PSScriptRoot restore $selected.id
            $note.Text=if($preserved){'Progresso restaurado. Para desfazer, restaure a cópia selecionada.'}else{'Sua campanha já usa este progresso.'}
            Update-ProgressList $preserved
            $win.FindName('SaveDate').Text="Último save da campanha    $(Get-LastSave 0)"
        }else{
            $id=Invoke-ProgressAction $PSScriptRoot save
            Update-ProgressList $id
            $note.Text='Cópia verificada e guardada em Backups\Progresso.'
        }
    }catch{
        $note.Text=$_.Exception.Message
        if($Teste){throw}
    }
}
$win.FindName('BackupSave').Add_Click({Invoke-ProgressUI $false})
$win.FindName('RestoreSave').Add_Click({Invoke-ProgressUI $true})
Update-ProgressList
# Fica no fim: abrir a página Perfis usa as funções definidas acima.
if(!$Teste -and !$inGame){
    $known=Read-IniMap "$runner\data\7952987A\settings.ini"
    $missingSettings=@($catalog.Keys | Where-Object {$_ -notin $newOptions -and !$known.ContainsKey($_)}).Count -gt 0
    $recovery=Get-ProfileRecoveryNote (Get-RecoveryState) ([bool]$script:profileInvalid) $missingSettings
    if($recovery){
        $win.FindName('ProfileNote').Text=$recovery
        $win.FindName('ProfileNote').Foreground='#FFCA8F'
        Open-Page 'Profiles'
    }
}
