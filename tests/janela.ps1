if([IO.Path]::GetFileName($PSScriptRoot) -notmatch '^DV-Start-[0-9a-f]{32}$'){throw 'Use tests\abertura.ps1'}
$envtest=[IO.File]::ReadAllText("$PSScriptRoot\caso.txt").Trim()
$win.WindowStartupLocation='Manual'
$win.ShowActivated=$false
$win.ShowInTaskbar=$false
$win.Left=[Windows.SystemParameters]::VirtualScreenLeft-3000
$win.Top=[Windows.SystemParameters]::VirtualScreenTop-1500
$testStatus=@{opened=$false;failed=$false;end=$false;progress=$false;step=0;error='';tries=0}
$drive.Add_MediaOpened({$testStatus.opened=$true})
$drive.Add_MediaEnded({$testStatus.end=$true})
$drive.Add_MediaFailed({$testStatus.failed=$true})
$timerTest=[Windows.Threading.DispatcherTimer]::new()
$timerTest.Interval=[timespan]::FromMilliseconds(230)
$timerTest.Add_Tick({
    $testStatus.tries++
    try{
        if($testStatus.tries -gt 110){throw 'Inicialização não concluiu.'}
        if(!$driveState.started){return}
        if($percent.Text -match '^([1-9][0-9]?)%$'){$testStatus.progress=$true}
        if(!$ui.pc -or $updateState.busy -or $driveState.playing -or $percent.Text -ne '100%' -or $testStatus.tries -lt 5){return}
        if($updateButton.Content -ne 'Verificar de novo'){throw 'Falha offline não tratada.'}
        if($motionState.Enabled -and $envtest -eq 'video' -and (!$testStatus.opened -or !$testStatus.end)){throw 'Não reproduziu a abertura completa.'}
        if($envtest -eq 'pausado' -and ($motionState.Active -or $testStatus.opened)){throw 'Movimento não foi respeitado.'}
        if($envtest -eq 'sem-video' -and $replay.Visibility -ne 'Collapsed'){throw 'Reprodução sem vídeo.'}
        if($envtest -eq 'corrompido' -and $testStatus.opened){throw 'Abriu mídia inválida.'}
        if($envtest -eq 'interrompida' -and $testStatus.step -eq 0 -and ($ui.stage -ne 'Profiles' -or $win.FindName('ProfileNote').Text -notlike '*encerramento da última partida*')){throw 'Aviso de recuperação não apareceu.'}
        if($testStatus.step -lt 7){
            $page=@('Advanced','Profiles','Mods','Pc','Guide','General','Home')[$testStatus.step]
            $sizes=@(0.51,0.60,0.75,0.9,0.55,1.0,0.7)
            $win.Width=1176*$sizes[$testStatus.step]
            $win.Height=679*$sizes[$testStatus.step]
            Open-Page $page
            $win.UpdateLayout()
            if($ui.stage -ne $page -or !$win.FindName($page).IsVisible -or $win.FindName($page).ActualWidth -lt 300){throw "Aba $page"}
            if($page -eq 'Profiles'){
                $win.FindName('CardBudget').SelectedIndex=2
                $win.FindName('StreamBudget').SelectedIndex=3
                $win.FindName('PadTouch').SelectedIndex=2
                $win.FindName('PadTriggers').SelectedIndex=1
                $win.FindName('PipelineMode').SelectedIndex=2
                $selected=Get-FormProfile
                if($selected.PipelineMode -ne 2){throw 'Carregamento sob demanda'}
                $win.FindName('PipelineMode').SelectedIndex=3
                if((Get-FormProfile).PipelineMode -ne 3){throw 'Carregamento seletivo'}
                $pad=Get-InputSettings $selected $runner
                if($pad.LARP_DS_TOUCHPAD -ne 'split' -or $pad.LARP_DS_TRIGGERS -ne 'off' -or $pad.LARP_SDL -ne '0'){throw 'Controles e fallback sem SDL3'}
                if((Get-RunArguments $selected) -notmatch ' --card-budget 7168 --stream-budget 4096$'){throw 'Limites de memória'}
                $safe=Get-SessionPlan safe $script:graphics.GPU.Name
                Set-FormProfile $safe @{} safe
                if((Get-FormProfile).PipelineMode -ne 0 -or (Get-RunArguments (Get-FormProfile)) -match 'budget'){throw 'Limites deveriam estar em automático'}
            }
            $testStatus.step++
            return
        }
    }catch{$testStatus.error=$_.Exception.Message}
    $timerTest.Stop()
    $win.Close()
})
$timerTest.Start()
[void]$win.ShowDialog()
if($testStatus.error){throw $testStatus.error}
if($testStatus.step -ne 7){throw 'Janela fechou antes do teste.'}
"Janela $envtest • sem rede • $($testStatus.step) abas • vídeo aberto=$($testStatus.opened) concluído=$($testStatus.end) falha=$($testStatus.failed) animação=$($testStatus.progress)"
