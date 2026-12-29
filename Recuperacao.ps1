function Get-SettingsStamp {
    $values=foreach($name in 'runtime/data/7952987A/settings.ini','preferencias.json','mods-ativos.txt','Mods/selecionados.json','versao.txt'){
        Get-LocalHash (Get-LocalPath $PSScriptRoot $name)
    }
    return ($values -join '|')
}
function Read-Preferences {
    if(![IO.File]::Exists($prefs)){return}
    try{
        $old=[IO.File]::ReadAllText($prefs)|ConvertFrom-Json -ErrorAction Stop
        if($old -isnot [pscustomobject] -or $old -is [array]){throw 'Formato de perfil inválido.'}
        foreach($k in $fields.Keys){
            if($null -ne $old.$k -and ("$($old.$k)" -notmatch '^\d{1,2}$' -or [int]$old.$k -ge $fields[$k])){throw 'Escolha inválida.'}
        }
        return (Convert-EngineChoice $old)
    }catch{$script:profileInvalid=$true}
}
function Get-ProfileRecoveryNote([string]$session,[bool]$invalid,[bool]$missing){
    # O aviso sobre a partida tem prioridade mesmo se as preferências estiverem incompletas.
    if($session -like 'Falha de gravação*' -or $session -like 'Falha gráfica.*'){return $session}
    if($missing){$session='O arquivo de opções está incompleto. O modo seguro recria os ajustes ao salvar.'}
    elseif($invalid){$session='Preferências inválidas. Uma cópia será preservada ao salvar.'}
    if($session){return "$session Escolha Modo seguro ou recupere o último perfil."}
}
function Get-RecoveryState {
    $id=Get-SessionId $PSScriptRoot
    if(!$id){return}
    $marker=Get-LocalPath $PSScriptRoot "resultados/$id.pending"
    if(![IO.File]::Exists($marker) -or (Get-Process vodka -ErrorAction SilentlyContinue)){return}
    $log="$PSScriptRoot\jogo.log"
    $state=@{exit='pendente';drained=$false}
    $prefix=Get-LocalPath $PSScriptRoot "resultados/$id"
    if([IO.File]::Exists($log)){
        # Check the whole log before promoting the profile. A clean last line
        # does not cancel an earlier failed write or a lost device.
        foreach($entry in (Select-String -LiteralPath $log -Encoding UTF8 -Pattern $script:sessionEndPattern)){
            Update-SessionEnd $state $entry.Line
            if($state.exit -eq 'gravacao'){return 'Falha de gravação. Preserve uma cópia dos saves em Progresso da campanha e confira a última data antes de jogar.'}
        }
        $meta=$null
        $invalidMeta=$false
        if([IO.File]::Exists("$prefix.json")){
            try{$meta=[IO.File]::ReadAllText("$prefix.json")|ConvertFrom-Json -ErrorAction Stop}
            catch{$invalidMeta=$true}
        }
        Confirm-SessionExit $prefix $meta $state
        if($state.gpuFailure){return Get-DeviceExitNote}
        if($invalidMeta){return 'Os dados da última partida estão incompletos.'}
        if($state.exit -in 'concluida','prazo'){
            $data=Get-LocalPath $PSScriptRoot "resultados/$id.ini"
            $scene=if($meta.tracking -eq 2){'(?=.* focus=active\b)(?=.* gameplay=playing\b)'}else{''}
            if([IO.File]::Exists($data) -and [IO.File]::Exists("$PSScriptRoot\resultados\$id.prefs") -and (Select-String -LiteralPath $log -Quiet -Pattern ('DIMAS_GPU_V1 '+$scene+'.* min_draws=(?:[3-9]\d{3}|\d{5,})(?:\.\d+)? dropped=0 making=0 '))){
                Write-LocalText (Get-LocalPath $PSScriptRoot 'Backups/ultimo-perfil.txt') $id
            }
            [IO.File]::Delete($marker)
            return
        }
    }else{
        Confirm-SessionExit $prefix $null $state
        if($state.gpuFailure){return Get-DeviceExitNote}
    }
    return 'Não foi possível confirmar o encerramento da última partida.'
}
function Get-LastGood {
    $record=Get-LocalPath $PSScriptRoot 'Backups/ultimo-perfil.txt'
    if(![IO.File]::Exists($record)){return}
    $id=[IO.File]::ReadAllText($record).Trim()
    if($id -notmatch '^\d{8}-\d{6}-\d{3}-modo[0-3]$'){return}
    $file=Get-LocalPath $PSScriptRoot "resultados/$id.ini"
    $profile=Get-LocalPath $PSScriptRoot "resultados/$id.prefs"
    if([IO.File]::Exists($file) -and [IO.File]::Exists($profile)){
        return @{ini=(Read-IniMap $file);profile=([IO.File]::ReadAllText($profile)|ConvertFrom-Json)}
    }
}
function Save-LocalProfile($o,$settings){
    $stage=Join-Path $PSScriptRoot ('.dimas-profile-'+[guid]::NewGuid().ToString('N'))
    try{
        $o.Engine=$script:mode
        $o.EngineSet=2
        $o.Record=$script:record
        $o.SkipMods=if($script:onceClean){[bool]$win.FindName('SkipMods').IsChecked}else{$script:skipNativeMods}
        $o.Adapter=$script:graphics.GPU.Name
        $new=Set-VideoOptions $settings
        Write-LocalText "$stage\runtime\data\7952987A\settings.ini" $new
        Write-LocalText "$stage\preferencias.json" ($o | ConvertTo-Json -Compress)
        $files=@('runtime/data/7952987A/settings.ini','preferencias.json')
        if($script:modPlan -and !$script:onceClean){
            $files+=@(Stage-ModSelection $stage)
        }
        if($script:settingsStamp -and $script:settingsStamp -ne (Get-SettingsStamp)){
            throw 'As opções foram alteradas em outra janela ou no F4. Clique em Descartar e revise seus ajustes.'
        }
        Start-LocalWrite $PSScriptRoot $stage 'settings' $files
        $script:settingsStamp=Get-SettingsStamp
    }finally{
        if([IO.Directory]::Exists($stage) -and [IO.Path]::GetDirectoryName($stage) -eq $PSScriptRoot -and [IO.Path]::GetFileName($stage) -match '^\.dimas-profile-[a-f0-9]{32}$'){
            Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}
