$updateButton=$win.FindName('UpdateButton')
$updateState=@{busy=$false;install=$false;next='';job=$null;handle=$null;progress=$null;login=$false;city='';note=''}
$updateTimer=[Windows.Threading.DispatcherTimer]::new()
$updateTimer.Interval=[timespan]::FromMilliseconds(200)
function Set-UpdateLock([bool]$locked){
    foreach($p in $pages.Keys){$win.FindName($p).IsEnabled=!$locked}
    foreach($name in 'Replay','Play','Reset','SkipMods','Save','RpTab','ModsNav','SettingsNav','PerfNav'+@($pages.Keys|ForEach-Object {$_+'Tab'})){
        $win.FindName($name).IsEnabled=!$locked -and (!$inGame -or $name -notin 'Play','Save')
    }
}
function Reset-UpdateButton{
    $updateState.next='';$updateState.login=$false
    $updateButton.Content='Verificar atualização'
    $updateButton.ToolTip='Procurar uma versão nova'
    $updateButton.ClearValue([Windows.Controls.Control]::BackgroundProperty)
    $updateButton.ClearValue([Windows.Controls.Control]::ForegroundProperty)
}
# Atualização pedida por uma cidade. O programa vem sempre da versão oficial assinada, nunca do servidor.
function Start-CityUpdate([string]$version){
    $updateState.city='';$updateState.note=''
    if(Test-UnsavedSettings){$updateState.note="A cidade usa a versão $version. Salve ou descarte seus ajustes e entre de novo para atualizar.";return}
    if($updateState.busy -and $updateState.install){return}
    $updateState.city=$version
    # Uma verificação já em curso serve: a resposta dela segue para cá.
    if(!$updateState.busy){Start-UpdateCheck $false}
    if(!$updateState.busy){$updateState.city='';$updateState.note="A cidade usa a versão $version. Espere os mods terminarem de gravar e entre de novo."}
}
function Get-CityUpdate {
    $p=$updateState.progress
    if(!$updateState.city){return [pscustomobject]@{busy=$false;percent=0;text=$updateState.note}}
    $n=if($p -and $p.total){[Math]::Min(100,[int](100*$p.received/$p.total))}else{0}
    $text=if($p -and $p.installing){'Instalando a atualização. O painel reabre sozinho nesta cidade.'}
        elseif($p -and $p.total){"Atualizando o Dimas Vodka para a versão desta cidade: $n%"}
        else{"A cidade usa a versão $($updateState.city). Procurando a atualização..."}
    return [pscustomobject]@{busy=$true;percent=$n;text=$text}
}
function Test-UnsavedSettings {
    if($script:modPlan -and $script:modPlan.dirty){return $true}
    # Ajustes antigos que o próprio painel converte para o padrão não contam.
    return [bool]($script:edits -and @($script:edits.Values|Where-Object{$_ -cne 'default'}).Count)
}
function Start-UpdateCheck([bool]$install){
    if($updateState.busy -or $modTask.busy -or $script:rtxTask.job){return}
    if($install){
        if(Get-Process vodka,Painel,dimas-online -ErrorAction SilentlyContinue){
            if($updateState.city){$updateState.note="A cidade usa a versão $($updateState.city). Feche o jogo e entre de novo para atualizar.";$updateState.city=''}
            else{[void][Windows.MessageBox]::Show('Feche o jogo, o painel F4 e o Dimas Vodka Online antes de atualizar.','Dimas Vodka')}
            return
        }
        if(!$updateState.city){
        $notice="Instalar a versão $($updateState.next) agora? O painel vai reiniciar. Salve antes se tiver ajustes pendentes. Seus saves, mods e configurações salvas serão mantidos."
        if([Windows.MessageBox]::Show($win,$notice,'Dimas Vodka','YesNo','Question') -ne 'Yes'){return}
        }
        if($driveState.playing){Close-Drive}
        Set-UpdateLock $true
    }
    $updateState.install=$install
    $updateState.login=$false
    $updateState.busy=$true
    $updateButton.IsEnabled=$false
    $updateButton.Content=if($install){'Comparando…'}else{'Verificando…'}
    $updateState.progress=[hashtable]::Synchronized(@{total=0;received=0;installing=$false})
    $job=[PowerShell]::Create()
    [void]$job.AddCommand("$PSScriptRoot\Atualizar.ps1")
    if($install){[void]$job.AddParameter('Instalar',$updateState.next).AddParameter('Progresso',$updateState.progress)}
    $updateState.job=$job
    $updateState.handle=$job.BeginInvoke()
    $updateTimer.Start()
}
$updateTimer.Add_Tick({
    $p=$updateState.progress
    if(!$updateState.handle.IsCompleted){
        if($p.installing){$updateButton.Content='Instalando…'}
        elseif($p.total){$updateButton.Content="Baixando $([int](100*$p.received/$p.total))%"}
        return
    }
    $updateTimer.Stop()
    $installed=$false
    try{
        $response=$updateState.job.EndInvoke($updateState.handle)
        if($updateState.job.HadErrors -or !$response.Count){throw 'A consulta não retornou uma versão válida.'}
        $result=$response[0]
        if($updateState.install){
            $installed=$true
        }elseif($result.available){
            $updateState.next=$result.version
            $updateButton.Content="Atualizar · $($result.version)"
            $updateButton.Background='#AD146C'
            $updateButton.Foreground='White'
            $updateButton.ToolTip='Baixar somente as alterações e reiniciar o painel'
        }elseif($result.login){
            $updateState.next='';$updateState.login=$true
            $updateButton.Content='Entrar no GitHub'
            $updateButton.ToolTip='Entre uma vez para receber as versões de teste'
        }else{
            $updateState.next=''
            $updateButton.Content='✓ Atualizado'
            $updateButton.ToolTip='Verificar novamente'
        }
    }catch{
        $updateState.next=''
        $updateButton.Content='Verificar de novo'
        $updateButton.ToolTip="$($_.Exception.GetBaseException().Message) Clique para tentar de novo."
        Update-GhCard
        if($updateState.city){
            $updateState.note="Não consegui atualizar para a versão desta cidade. $($_.Exception.GetBaseException().Message)"
            $updateState.city=''
        }elseif($updateState.install){
            [void][Windows.MessageBox]::Show($win,"A atualização não foi concluída. $($_.Exception.GetBaseException().Message)",'Dimas Vodka')
        }
    }finally{
        $updateState.job.Dispose()
        $updateState.busy=$false
        $updateButton.IsEnabled=!$modTask.busy -and !$script:rtxTask.job
        if($updateState.install){Set-UpdateLock $false}
        $updateState.install=$false
    }
    if($updateState.city -and !$installed){
        if($updateState.next -and [version]$updateState.next -ge [version]$updateState.city){Start-UpdateCheck $true}
        else{
            $updateState.note=if($updateState.login){'A cidade usa uma versão mais nova. Entre no GitHub pelo botão do painel para receber.'}
                else{"A cidade usa a versão $($updateState.city), que ainda não foi publicada. Você pode entrar assim mesmo."}
            $updateState.city=''
        }
    }
    if($installed){
        if($updateState.city){
            try{Save-MpReturn $PSScriptRoot}catch{}
            if($script:rpUi -and $script:rpUi.win.IsVisible){$script:rpUi.win.Close()}
        }
        try{
            $psExe="$env:windir\System32\WindowsPowerShell\v1.0\powershell.exe"
            Start-Process -FilePath $psExe -WorkingDirectory $PSScriptRoot -WindowStyle Hidden -ArgumentList ('-NoProfile -STA -ExecutionPolicy RemoteSigned -File "'+$PSScriptRoot+'\Menu.ps1"')
        }catch{[void][Windows.MessageBox]::Show('Atualização instalada. Abra o Dimas Vodka novamente pelo atalho.','Dimas Vodka')}
        $win.Close()
    }
})
$updateButton.Add_Click({
    if($updateState.login -and !$updateState.busy){if(Show-GhLogin){Start-UpdateCheck $false};return}
    Start-UpdateCheck ([bool]$updateState.next)
})
$win.Add_Closing({param($sender,$eventArgs) if($updateState.install){$eventArgs.Cancel=$true}})
$win.Add_Closed({
    $updateTimer.Stop()
    if($updateState.busy){[void]$updateState.job.BeginStop($null,$null)}
})
if(!$Teste){$win.Add_Loaded({Start-UpdateCheck $false})}
