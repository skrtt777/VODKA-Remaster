# Preparação local opcional. Os registros de preparação não substituem jogo.log.
function Read-PreparationTail([string]$path){
    if(![IO.File]::Exists($path)){return ''}
    $stream=[IO.File]::Open($path,'Open','Read',([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete))
    try{
        $stream.Position=[math]::Max([long]0,$stream.Length-32768)
        $reader=[IO.StreamReader]::new($stream)
        try{return $reader.ReadToEnd()}finally{$reader.Dispose()}
    }finally{$stream.Dispose()}
}
function Get-PreparationProgress([string]$text,[string]$log,[bool]$done,[int]$code=0,[bool]$cancelled=$false){
    $status=@{percent=0;message='Procurando shaders nos arquivos locais…';kind='running'}
    $lines=[regex]::Matches($text,'(?m)^PROGRESS (\d{1,9})/(\d{1,9})\s*$')
    if($lines.Count){
        $row=$lines[$lines.Count-1]
        $count=[int]$row.Groups[1].Value
        $total=[int]$row.Groups[2].Value
        if($total -gt 0 -and $count -le $total){
            $status.percent=[math]::Min(99,[int][math]::Floor(100.0*$count/$total))
            $status.message="$count de $total shaders   ·   $($status.percent)%"
            if($count -eq $total){$status.message='Conferindo o cache…'}
        }
    }elseif($text -match 'containers\s+scanning'){
        $status.message='Lendo arquivos. A primeira verificação pode demorar.'
        $read=[regex]::Matches($text,'(?m)^containers\s+scanning for shaders \(files scanned: (\d{1,9}), unique shaders: (\d{1,9}), processed: (\d{1,9})\)\s*$')
        if($read.Count){
            $last=$read[$read.Count-1].Groups
            $status.files=[int]$last[1].Value
            $status.found=[int]$last[2].Value
            $status.processed=[int]$last[3].Value
            if($status.processed -le $status.found){
                $status.message=('Busca em andamento   ·   {0:N0} arquivos   ·   {1:N0} shaders encontrados   ·   {2:N0} processados' -f $status.files,$status.found,$status.processed)
            }
        }
    }
    if(!$done){return $status}
    if($cancelled){$status.kind='cancelled';$status.message='Preparação interrompida. Inicie novamente para aproveitar o cache compatível.';return $status}
    if($code -ne 0 -or $text -notmatch '(?m)^prepared\s+(\d{1,9})/(\d{1,9}) shaders'){
        $status.kind='failed'
        $status.message="Não foi possível confirmar a preparação. Código $code. Confira os arquivos e o driver ou tente o modo rápido."
        return $status
    }
    $good=[int]$Matches[1];$total=[int]$Matches[2]
    if(!$total -or !$good -or $good -gt $total){
        $status.kind='failed';$status.message='Nenhum shader utilizável confirmado. Confira a pasta do jogo em Desempenho.'
    }elseif($good -ne $total -or $log -match 'pipeline checks (failed|deferred|unsupported)|shader cache errors|replacement refused'){
        $status.kind='partial'
        $status.percent=[math]::Min(99,[int][math]::Floor(100.0*$good/$total))
        $status.message=if($good -lt $total){"Análise encerrada   ·   $good preparados   ·   $($total-$good) ignorados. Os itens válidos foram mantidos."}else{"$good shaders preparados. O driver pode compilar etapas adicionais durante a partida."}
    }else{
        $status.percent=100;$status.kind='ok'
        $status.message="Preparação concluída   ·   $good shaders   ·   100%"
    }
    if($status.kind -in 'ok','partial'){
        $details=@()
        if($text -match '(?m)^timing\s+wall_ms=(\d{1,10}) scan_ms=(\d{1,10})(?:\s|$)'){
            $status.wallMs=[long]$Matches[1]
            $status.scanMs=[long]$Matches[2]
            $details+=('Busca em {0:N1} s' -f ($status.scanMs/1000.0))
        }
        if($text -match '(?m)^scan_cache\s+reused=(\d{1,9}) bytes=(\d{1,18}) indexed=\d+ refresh=(true|false) saved=(true|false)\s*$'){
            $status.reused=[long]$Matches[1]
            $status.readSaved=[long]$Matches[2]
            $status.refresh=$Matches[3] -eq 'true'
            $status.indexSaved=$Matches[4] -eq 'true'
            if($status.reused -gt 0){$details+=('{0:N2} GiB de leitura evitada' -f ($status.readSaved/1GB))}
            elseif($status.refresh){$details+='Releitura solicitada'}
            if(!$status.indexSaved){$details+='Índice não salvo'}
        }
        if($text -match '(?m)^prepared\s+\d+/\d+ shaders \((\d{1,9}) cached, (\d{1,9}) newly translated,'){
            $status.cached=[long]$Matches[1]
            $status.newShaders=[long]$Matches[2]
            $details+=('{0:N0} em cache' -f $status.cached)
            if($status.newShaders){$details+=('{0:N0} novos' -f $status.newShaders)}
        }
        if($text -match '(?m)^pipeline_reuse\s+same_run=(\d{1,9}) previous=(\d{1,9}) state=(forced|empty|warm|sampling|cold|unavailable)\s*$'){
            $same=[long]$Matches[1]
            $previous=[long]$Matches[2]
            $state=$Matches[3]
            if($text -match '(?m)^pipelines\s+(\d{1,9}) reused, (\d{1,9}) created\s*$' -and
               [long]$Matches[1] -eq ($same+$previous) -and ($same+$previous+[long]$Matches[2]) -le $total -and
               (!$previous -or $state -eq 'warm') -and (!$same -or $state -notin 'forced','unavailable')){
                $status.duplicates=$same
                $status.previous=$previous
                $status.created=[long]$Matches[2]
                $status.driverState=$state
                if($same+$previous){$details+=('{0:N0} verificações no driver evitadas' -f ($same+$previous))}
                elseif($state -eq 'forced'){$details+='Driver verificado sem reaproveitamento'}
            }
        }
        if($details.Count){$status.message+=[Environment]::NewLine+($details -join '   ·   ')}
    }
    return $status
}
function Get-PreparationArguments([string]$path,[string]$model,[string]$mode,[int]$jobs){
    if($model -cnotin 'series-s','series-x' -or $mode -cnotin 'fast','balanced','full' -or $jobs -lt 1 -or $jobs -gt 8){throw 'Opção de preparação inválida.'}
    if([IO.Path]::GetFileName($path) -ine 'game_scarlett_master.exe' -or ![IO.File]::Exists($path)){throw 'Localize a campanha em Desempenho.'}
    $folder=[IO.Path]::GetDirectoryName([IO.Path]::GetFullPath($path))
    return 'prepare-shaders "'+$folder+'" --console '+$model+' --prepare-mode '+$mode+' --jobs '+$jobs
}
function Start-ShaderJob($o,[string]$mode,[bool]$recheck=$false,[bool]$verifyDriver=$false){
    $lock=Lock-Local $PSScriptRoot update
    $saveLock=$null
    try{
        $saveLock=Lock-Local $PSScriptRoot
        if(Get-Process vodka,Painel -ErrorAction SilentlyContinue){throw 'Feche o jogo e o F4 antes de preparar os shaders.'}
        if($script:settingsStamp -ne (Get-SettingsStamp)){throw 'As opções mudaram. Recarregue e tente novamente.'}
        $jobs=[math]::Min(6,[int][math]::Max(1,[math]::Floor([Environment]::ProcessorCount/2)))
        $argsForJob=Get-PreparationArguments (Read-GamePath) $o.ConsoleModel $mode $jobs
        Sync-EngineFile $o
        $settings=Get-LaunchSettings $o
        foreach($k in 'LARP_FRAME_GENERATION','LARP_FRAME_GENERATOR','LARP_DISPLAY_MODE','LARP_UPSCALER_SCALE','LARP_UPSCALER','REMASTER_PANEL_DIR','REMASTER_FRAME_CSV','LARP_MODS_DIR','LARP_MODS'){$settings[$k]=$null}
        if($settings.LARP_FRAME_RATE -ne '1000'){$settings.LARP_FRAME_RATE=$null}
        $settings.LARP_NO_MODS='1'
        $settings.REMASTER_SCAN_RECHECK=if($recheck){'1'}else{$null}
        if($verifyDriver -and $mode -ne 'fast'){$settings.LARP_PREPARE_FORCE_PIPELINES='1'}
        $outFile=Get-LocalPath $PSScriptRoot 'resultados/preparo.txt'
        $logFile=Get-LocalPath $PSScriptRoot 'resultados/preparo.log'
        $before=@{}
        try{
            foreach($k in $settings.Keys){
                $before[$k]=[Environment]::GetEnvironmentVariable($k,'Process')
                [Environment]::SetEnvironmentVariable($k,$settings[$k],'Process')
            }
            $proc=Start-Process -FilePath $exe -WorkingDirectory $runner -ArgumentList $argsForJob -RedirectStandardOutput $outFile -RedirectStandardError $logFile -PassThru -WindowStyle Hidden
            # Windows PowerShell needs the handle before exit to keep the exit code available.
            [void]$proc.Handle
            return @{process=$proc;out=$outFile;log=$logFile;cancelled=$false;started=[datetime]::UtcNow;model=$o.ConsoleModel}
        }finally{
            foreach($k in $before.Keys){[Environment]::SetEnvironmentVariable($k,$before[$k],'Process')}
        }
    }finally{
        if($saveLock){$saveLock.Dispose()}
        $lock.Dispose()
    }
}
function Save-PreparationOptions {
    Confirm-GraphicsReady $script:graphics
    [void](Invoke-Options $true)
    return $script:saveSucceeded
}
function Initialize-ShaderControls {
    $script:prep=$null
    $script:prepButton=$win.FindName('Prepare')
    $script:prepNote=$win.FindName('PrepareNote')
    $script:prepBar=$win.FindName('PrepareBar')
    $script:prepMode=$win.FindName('PrepareMode')
    $script:prepRecheck=$win.FindName('PrepareRecheck')
    $script:prepDriver=$win.FindName('PrepareDriver')
    $prepMode.Add_SelectionChanged({
        $prepDriver.IsEnabled=(!$script:prep -and $prepMode.SelectedIndex -gt 0)
        if($prepMode.SelectedIndex -le 0){$prepDriver.IsChecked=$false}
    })
    $script:prepTimer=[Windows.Threading.DispatcherTimer]::new()
    $prepTimer.Interval=[timespan]::FromMilliseconds(850)
    $prepMode.ItemsSource=@('Rápida','Equilibrada','Completa')
    $prepMode.SelectedIndex=1
    $prepButton.IsEnabled=!$inGame
    $prepTimer.Add_Tick({
        if(!$script:prep){$prepTimer.Stop();return}
        try{
            $job=$script:prep
            $done=$job.process.HasExited
            $exit=0;$log=''
            if($done){
                $job.process.WaitForExit()
                $job.process.Refresh()
                $exit=$job.process.ExitCode
                $log=Read-PreparationTail $job.log
            }
            $info=Get-PreparationProgress (Read-PreparationTail $job.out) $log $done $exit $job.cancelled
            $elapsed=([datetime]::UtcNow-$job.started).ToString('hh\:mm\:ss')
            $prepNote.Text="$elapsed   ·   $($info.message)"
            $prepBar.IsIndeterminate=(!$done -and !$info.percent)
            $prepBar.Value=$info.percent
            if($done){
                $prepTimer.Stop()
                $job.process.Dispose()
                $script:prep=$null
                $prepButton.Content='Salvar e preparar'
                $prepButton.IsEnabled=$true
                $prepMode.IsEnabled=$true
                $prepRecheck.IsEnabled=$true
                $prepDriver.IsEnabled=($prepMode.SelectedIndex -gt 0)
                foreach($id in 'Play','Save','OnceClean','BrowseGame'){$win.FindName($id).IsEnabled=$true}
                $win.FindName('Play').Content='Jogar campanha   ›'
                if($info.kind -eq 'failed'){$prepNote.Foreground='#FFBA8D'}else{$prepNote.Foreground='#B8F0EE'}
            }elseif($info.percent){
                $win.FindName('Play').Content="Shaders   $($info.percent)%"
            }else{$win.FindName('Play').Content='Buscando shaders…'}
        }catch{$prepNote.Text="Preparando. Não foi possível ler o andamento. $($_.Exception.Message)"}
    })
    $prepButton.Add_Click({
        try{
            if($script:prep){
                if($prep.process.HasExited -or $prep.cancelled){return}
                if([Windows.MessageBox]::Show($win,'Interromper apenas esta preparação? Alguns shaders poderão precisar de uma nova verificação.','Dimas Vodka','YesNo','Question','No') -eq 'Yes'){
                    if(!$prep.process.HasExited -and $prep.process.MainModule.FileName -eq $exe){
                        $prep.process.Kill()
                        $prep.cancelled=$true
                        $prepButton.IsEnabled=$false
                    }
                }
                return
            }
            if($modTask.busy -or $updateState.install -or $script:rtxTask.job){throw 'Aguarde a verificação de arquivos.'}
            if(![IO.File]::Exists((Read-GamePath)) -and !(Select-GameFile)){return}
            $mode=@('fast','balanced','full')[$prepMode.SelectedIndex]
            $text='Salvar os ajustes atuais e preparar os shaders deste perfil? A preparação pode demorar e usar bastante CPU e disco. É possível minimizar o painel. O jogo ficará indisponível até o fim ou a interrupção.'
            if([Windows.MessageBox]::Show($win,$text,'Dimas Vodka','YesNo','Question') -ne 'Yes'){return}
            if(!(Save-PreparationOptions)){return}
            $script:prep=Start-ShaderJob (Get-FormProfile) $mode ([bool]$prepRecheck.IsChecked) ([bool]$prepDriver.IsChecked)
            $prepTimer.Start()
            $prepButton.Content='Interromper'
            $prepMode.IsEnabled=$false
            $prepRecheck.IsEnabled=$false
            $prepDriver.IsEnabled=$false
            $prepNote.Foreground='#B8F0EE'
            $prepNote.Text='Iniciando a preparação…'
            $prepBar.IsIndeterminate=$true
            foreach($id in 'Play','Save','OnceClean','BrowseGame'){$win.FindName($id).IsEnabled=$false}
            $win.FindName('Play').Content='Preparando…'
        }catch{[void][Windows.MessageBox]::Show($win,$_.Exception.Message,'Dimas Vodka')}
    })
    $win.Add_Closing({
        param($source,$eventArgs)
        if($script:prep -and !$script:prep.process.HasExited){
            $eventArgs.Cancel=$true
            [void][Windows.MessageBox]::Show($win,'A preparação ainda está em andamento. Minimize o painel ou use Interromper em Perfis antes de fechar.','Dimas Vodka')
        }
    })
    $win.Add_Closed({$prepTimer.Stop()})
}
