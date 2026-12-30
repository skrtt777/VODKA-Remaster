param([switch]$Teste)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms
[Windows.Forms.Application]::EnableVisualStyles()
$title='Dimas Vodka Beta'
function Select-Program($name,$hint){
    if($Teste){throw "Não localizado automaticamente: $name"}
    [void][Windows.Forms.MessageBox]::Show($hint,$title)
    $picker=New-Object Windows.Forms.OpenFileDialog
    $picker.Title="Selecione $name e clique em Abrir"
    $picker.Filter="$name|$name"
    if($picker.ShowDialog() -ne 'OK'){exit 0}
    return $picker.FileName
}
try{
    . "$PSScriptRoot\Arquivos\Aviso.ps1"
    if(!$Teste -and !(Show-DiagnosticNotice Instalar)){return}
    $dest=Join-Path $env:LOCALAPPDATA 'VODKA-Remaster-Beta'
    $desktop=[Environment]::GetFolderPath('Desktop')
    if($Teste){
        $dest="$PSScriptRoot\Teste local"
        $desktop=$PSScriptRoot
    }
    $gamePath=$null
    if($Teste){
        $gamePath="$PSScriptRoot\Jogo de teste\game_scarlett_master.exe"
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($gamePath))
        [IO.File]::WriteAllText($gamePath,'Marcador de teste. Nunca executado.')
    }
    $stable=Join-Path $env:LOCALAPPDATA 'VODKA-Remaster'
    if(!$Teste -and ![IO.File]::Exists("$stable\jogo.txt")){
        $portable=Join-Path $env:USERPROFILE 'VODKA-Remaster'
        if([IO.File]::Exists("$portable\versao.txt") -and [IO.File]::Exists("$portable\Menu.ps1")){$stable=$portable}
    }
    if(!$Teste -and [IO.File]::Exists("$stable\jogo.txt")){
        $candidate=[IO.File]::ReadAllText("$stable\jogo.txt").Trim()
        if([IO.File]::Exists($candidate) -and [IO.Path]::GetFileName($candidate) -eq 'game_scarlett_master.exe'){$gamePath=$candidate}
    }
    if(!$gamePath -and ![IO.File]::Exists("$dest\versao.txt")){
        foreach($drive in Get-PSDrive -PSProvider FileSystem){
            $candidate=Join-Path $drive.Root 'GTAVI\Game\game\game_scarlett_master.exe'
            if([IO.File]::Exists($candidate)){$gamePath=$candidate;break}
        }
        if(!$gamePath){$gamePath=Select-Program 'game_scarlett_master.exe' 'Abra a pasta do jogo. Procure em GTAVI > Game > game. Selecione game_scarlett_master.exe e clique em Abrir.'}
    }
    $import=$false
    if(!$Teste -and ![IO.File]::Exists("$dest\versao.txt") -and [IO.Directory]::Exists("$stable\runtime\data\7952987A\saves")){
        $import=[Windows.Forms.MessageBox]::Show("A versão anterior foi encontrada. Copiar os saves para a beta? O progresso das duas instalações ficará separado. A original será preservada.",$title,'YesNo','Question') -eq 'Yes'
    }
    $status=New-Object Windows.Forms.Form
    $status.Text=$title
    $status.StartPosition='CenterScreen'
    $status.ControlBox=$false
    $status.Width=420
    $status.Height=110
    $msg=New-Object Windows.Forms.Label
    $msg.Dock='Fill'
    $msg.TextAlign='MiddleCenter'
    $msg.Text='Preparando o jogo e o atalho. Aguarde um instante…'
    $status.Controls.Add($msg)
    if(!$Teste){$status.Show();$status.Refresh()}
    try{
        $prior=''
        if($import){$prior=$stable}
        if($Teste){
            $prior="$PSScriptRoot\Estavel teste"
            foreach($sub in 'saves','storage'){
                [void][IO.Directory]::CreateDirectory("$prior\runtime\data\7952987A\$sub\origem")
                [IO.File]::WriteAllText("$prior\runtime\data\7952987A\$sub\origem\progresso",'anterior')
            }
            [IO.File]::WriteAllText("$prior\runtime\data\7952987A\settings.ini",'ignorar')
        }
        & "$PSScriptRoot\Instalar.ps1" -Destino $dest -Jogo $gamePath -ImportarDe $prior -Teste
        if($Teste){
            if([IO.File]::ReadAllText("$dest\runtime\data\7952987A\settings.ini") -eq 'ignorar'){throw 'O perfil antigo não deve ser importado'}
            foreach($sub in 'saves','storage'){
                $rel="runtime\data\7952987A\$sub\origem\progresso"
                if([IO.File]::ReadAllText("$dest\$rel") -ne 'anterior'){throw "Importação de $sub"}
                [IO.File]::WriteAllText("$dest\$rel",'novo')
            }
            [IO.File]::Delete("$dest\versao.txt")
            & "$PSScriptRoot\Instalar.ps1" -Destino $dest -Teste
            if([IO.File]::ReadAllText("$dest\versao.txt").Trim() -cne '1.0.27'){throw 'Reparo da versão'}
            foreach($sub in 'saves','storage'){
                $rel="runtime\data\7952987A\$sub\origem\progresso"
                if([IO.File]::ReadAllText("$dest\$rel") -ne 'novo' -or [IO.File]::ReadAllText("$prior\$rel") -ne 'anterior'){throw "Reinstalação alterou $sub"}
            }
            Write-Host 'Progresso importado e separado por instalação'
        }
    }finally{$status.Close()}
    $ps="$env:windir\System32\WindowsPowerShell\v1.0\powershell.exe"
    $shell=New-Object -ComObject WScript.Shell
    # Archive only shortcuts created by previous versions for this exact destination.
    foreach($oldName in 'Dimas Vodka - RX 7600','Jogar RX 7600','RX 7600 - AMD FG 2x','RX 7600 - Sem FG','VODKA Remaster','Resumo RX'){
        $oldPath=Join-Path $desktop "$oldName.lnk"
        if(![IO.File]::Exists($oldPath)){continue}
        $old=$shell.CreateShortcut($oldPath)
        $known=($old.TargetPath -eq $ps -and $old.Arguments -eq ('-NoProfile -STA -ExecutionPolicy RemoteSigned -File "'+$dest+'\Menu.ps1" -RX7600')) -or $old.TargetPath -eq "$dest\$oldName.cmd"
        if($known -and $old.WorkingDirectory -eq $dest){
            $archive=Join-Path $dest 'Backups\Atalhos'
            [void][IO.Directory]::CreateDirectory($archive)
            $backupLink=Join-Path $archive "$oldName.lnk"
            if(![IO.File]::Exists($backupLink)){Move-Item -LiteralPath $oldPath -Destination $backupLink -ErrorAction SilentlyContinue}
        }
    }
    $link=$shell.CreateShortcut("$desktop\Dimas Vodka Beta.lnk")
    $link.TargetPath=$ps
    $link.Arguments='-NoProfile -STA -ExecutionPolicy RemoteSigned -File "'+$dest+'\Menu.ps1"'
    $link.WorkingDirectory=$dest
    $link.WindowStyle=7
    $link.IconLocation="$dest\logo.ico,0"
    $link.Save()
    . "$dest\RP.ps1"
    Add-MpShortcut $dest $desktop
    if(!$Teste){
        . "$PSScriptRoot\Arquivos\Transacao.ps1"
        Save-DiagnosticNotice $dest
    }
    if($Teste){
        $check=$shell.CreateShortcut("$desktop\Dimas Vodka Beta.lnk")
        if($check.Arguments -ne $link.Arguments -or ![IO.File]::Exists("$dest\AMD\amd_fidelityfx_framegeneration_dx12.dll")){throw 'Atalho ou AMD ausente'}
        if($shell.CreateShortcut("$desktop\Dimas Vodka Online.lnk").TargetPath -ne "$dest\dimas-online.exe" -or ![IO.File]::Exists("$dest\dimas-online.exe")){throw 'Dimas Vodka Online ausente'}
        if($check.Arguments -match 'RX7600' -or !(Test-Path "$dest\runtime\dlss\nvngx_dlss.dll") -or !(Test-Path "$dest\runtime\streamline\nvngx_dlssg.dll")){throw 'Atalho ou NVIDIA ausente'}
        & $ps -NoProfile -STA -File "$dest\Menu.ps1" -Teste
        if($LASTEXITCODE){throw 'Erro no perfil'}
        exit 0
    }
    if([Windows.Forms.MessageBox]::Show("Tudo pronto! Abrir o menu agora? Confira a tecnologia gráfica e clique em Jogar campanha.$([Environment]::NewLine)$([Environment]::NewLine)Nas próximas vezes, use Dimas Vodka Beta na Área de Trabalho.",$title,'YesNo') -eq 'Yes'){
        Start-Process -FilePath "$desktop\Dimas Vodka Beta.lnk" -WorkingDirectory $dest
    }
}catch{
    if($Teste){throw}
    [void][Windows.Forms.MessageBox]::Show("Não consegui terminar. Tire uma foto desta mensagem e peça ajuda.$([Environment]::NewLine)$($_.Exception.Message)",$title)
    exit 1
}
