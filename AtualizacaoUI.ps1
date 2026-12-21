$updateButton=$win.FindName('UpdateButton')
$testBetaButton=$win.FindName('TestarBeta')
$updateState=@{beta=$false;busy=$false;install=$false;next='';job=$null;handle=$null;progress=$null}
$updateTimer=[Windows.Threading.DispatcherTimer]::new()
$updateTimer.Interval=[timespan]::FromMilliseconds(200)
function Set-UpdateLock([bool]$locked){
    $win.FindName('General').IsEnabled=!$locked
    $win.FindName('Advanced').IsEnabled=!$locked
    foreach($name in 'Replay','Play','Reset','SkipMods','Save','GeneralTab','AdvancedTab','PcTab'){
        $win.FindName($name).IsEnabled=!$locked -and (!$inGame -or $name -notin 'Play','Save')
    }
}
function Start-UpdateCheck([bool]$install,[switch]$Trial){
    if($updateState.busy){return}
    if($install){
        if(Get-Process vodka,Painel -ErrorAction SilentlyContinue){
            [void][Windows.MessageBox]::Show('Feche o jogo e o painel F4 antes de atualizar.','Dimas Vodka')
            return
        }
        if($Trial){
            if(Test-Path -LiteralPath "$env:LOCALAPPDATA\VODKA-Remaster-Beta"){
                [void][Windows.MessageBox]::Show($win,'A pasta da beta já existe. Abra Dimas Vodka Beta pelo atalho na Área de Trabalho para jogar e atualizar.','Dimas Vodka')
                return
            }
            $notice="Instalar a beta experimental em uma pasta separada?`n`nEla tem perfis, mods e testes de FPS. Vamos aproveitar arquivos que você já tem e baixar as diferenças pelo GitHub. Esta versão e seus saves ficam onde estão."
            if([Windows.MessageBox]::Show($win,$notice,'Testar a beta','YesNo','Question','No') -ne 'Yes'){return}
            $copy=[Windows.MessageBox]::Show($win,"Copiar seu progresso atual para a beta?`n`nA cópia acontece uma vez. Cada versão passa a ter seus próprios saves. Clique em Não se preferir começar do zero.",'Progresso da campanha','YesNoCancel','Question','Yes')
            if($copy -eq 'Cancel'){return}
        }else{
            $notice="Instalar a versão $($updateState.next) agora? O painel vai reiniciar. Salve antes se tiver ajustes pendentes. Seus saves, mods e configurações salvas serão mantidos."
            if([Windows.MessageBox]::Show($win,$notice,'Dimas Vodka','YesNo','Question') -ne 'Yes'){return}
        }
        if($driveState.playing){Close-Drive}
        Set-UpdateLock $true
    }
    $updateState.beta=[bool]$Trial
    $testBetaButton.IsEnabled=$false
    $updateState.install=$install
    $updateState.busy=$true
    $updateButton.IsEnabled=$false
    if($Trial){$testBetaButton.Content='Preparando…'}
    else{$updateButton.Content=if($install){'Comparando…'}else{'Verificando…'}}
    $updateState.progress=[hashtable]::Synchronized(@{total=0;received=0;installing=$false})
    $job=[PowerShell]::Create()
    [void]$job.AddCommand("$PSScriptRoot\Atualizar.ps1")
    if($Trial){
        [void]$job.AddParameter('Beta',$true).AddParameter('CopiarProgresso',($copy -eq 'Yes')).AddParameter('Progresso',$updateState.progress)
    }elseif($install){[void]$job.AddParameter('Instalar',$updateState.next).AddParameter('Progresso',$updateState.progress)}
    $updateState.job=$job
    $updateState.handle=$job.BeginInvoke()
    $updateTimer.Start()
}
$updateTimer.Add_Tick({
    $p=$updateState.progress
    if(!$updateState.handle.IsCompleted){
        if($updateState.beta){
            if($p.installing){$testBetaButton.Content='Instalando…'}
            elseif($p.total){$testBetaButton.Content="Beta $([int](100*$p.received/$p.total))%"}
            return
        }
        if($p.installing){$updateButton.Content='Instalando…'}
        elseif($p.total){$updateButton.Content="Baixando $([int](100*$p.received/$p.total))%"}
        return
    }
    $updateTimer.Stop()
    $installed=$false
    $newBeta=$null
    try{
        $response=$updateState.job.EndInvoke($updateState.handle)
        if($updateState.job.HadErrors -or !$response.Count){throw 'A consulta não retornou uma versão válida.'}
        $result=$response[0]
        if($updateState.beta){
            if($result.folder -ine "$env:LOCALAPPDATA\VODKA-Remaster-Beta"){throw 'Pasta da beta incorreta.'}
            $newBeta=$result.folder
        }elseif($updateState.install){
            $installed=$true
        }elseif($result.available){
            $updateState.next=$result.version
            $updateButton.Content="Atualizar · $($result.version)"
            $updateButton.Background='#AD146C'
            $updateButton.Foreground='White'
            $updateButton.ToolTip='Baixar somente as alterações e reiniciar o painel'
        }else{
            $updateState.next=''
            $updateButton.Content='✓ Atualizado'
            $updateButton.ToolTip='Verificar novamente'
        }
    }catch{
        if($updateState.beta){
            [void][Windows.MessageBox]::Show($win,"Não foi possível concluir a instalação da beta. $($_.Exception.GetBaseException().Message)",'Dimas Vodka')
        }else{
            $updateState.next=''
            $updateButton.Content='Verificar de novo'
            $updateButton.ToolTip='Não foi possível verificar a atualização. Clique para tentar de novo.'
            if($updateState.install){
                [void][Windows.MessageBox]::Show($win,"A atualização não foi concluída. $($_.Exception.GetBaseException().Message)",'Dimas Vodka')
            }
        }
    }finally{
        $updateState.job.Dispose()
        $updateState.busy=$false
        $updateButton.IsEnabled=$true
        if($updateState.install){Set-UpdateLock $false}
        $updateState.install=$false
        $updateState.beta=$false
        $testBetaButton.Content='Testar beta'
        $testBetaButton.IsEnabled=$true
    }
    if($newBeta){
        $notice="A beta já tem um atalho próprio na Área de Trabalho. Quer abrir Dimas Vodka Beta agora?`n`nO painel atual continuará aberto para você poder salvar seus ajustes."
        if([Windows.MessageBox]::Show($win,$notice,'Beta instalada','YesNo','Question') -eq 'Yes'){
            try{
                Start-Process -FilePath "$env:windir\System32\WindowsPowerShell\v1.0\powershell.exe" -WorkingDirectory $newBeta -WindowStyle Hidden -ArgumentList ('-NoProfile -STA -ExecutionPolicy RemoteSigned -File "'+$newBeta+'\Menu.ps1"')
            }catch{[void][Windows.MessageBox]::Show($win,'Abra Dimas Vodka Beta pelo atalho.','Dimas Vodka')}
        }
    }
    if($installed){
        try{
            $psExe="$env:windir\System32\WindowsPowerShell\v1.0\powershell.exe"
            Start-Process -FilePath $psExe -WorkingDirectory $PSScriptRoot -WindowStyle Hidden -ArgumentList ('-NoProfile -STA -ExecutionPolicy RemoteSigned -File "'+$PSScriptRoot+'\Menu.ps1"')
        }catch{[void][Windows.MessageBox]::Show('Atualização instalada. Abra o Dimas Vodka novamente pelo atalho.','Dimas Vodka')}
        $win.Close()
    }
})
$testBetaButton.Add_Click({Start-UpdateCheck $true -Trial})
$updateButton.Add_Click({Start-UpdateCheck ([bool]$updateState.next)})
$win.Add_Closing({param($sender,$eventArgs) if($updateState.install){$eventArgs.Cancel=$true}})
$win.Add_Closed({
    $updateTimer.Stop()
    if($updateState.busy){[void]$updateState.job.BeginStop($null,$null)}
})
if(!$Teste){$win.Add_Loaded({Start-UpdateCheck $false})}
