$updateButton=$win.FindName('UpdateButton')
$updateState=@{busy=$false;install=$false;next='';job=$null;handle=$null;progress=$null;login=$false}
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
function Start-UpdateCheck([bool]$install){
    if($updateState.busy -or $modTask.busy -or $script:rtxTask.job){return}
    if($install){
        if(Get-Process vodka,Painel -ErrorAction SilentlyContinue){
            [void][Windows.MessageBox]::Show('Feche o jogo e o painel F4 antes de atualizar.','Dimas Vodka')
            return
        }
        $notice="Instalar a versão $($updateState.next) agora? O painel vai reiniciar. Salve antes se tiver ajustes pendentes. Seus saves, mods e configurações salvas serão mantidos."
        if([Windows.MessageBox]::Show($win,$notice,'Dimas Vodka','YesNo','Question') -ne 'Yes'){return}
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
        if($updateState.install){
            [void][Windows.MessageBox]::Show($win,"A atualização não foi concluída. $($_.Exception.GetBaseException().Message)",'Dimas Vodka')
        }
    }finally{
        $updateState.job.Dispose()
        $updateState.busy=$false
        $updateButton.IsEnabled=!$modTask.busy -and !$script:rtxTask.job
        if($updateState.install){Set-UpdateLock $false}
        $updateState.install=$false
    }
    if($installed){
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
