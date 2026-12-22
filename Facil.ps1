param([switch]$Teste)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms
[Windows.Forms.Application]::EnableVisualStyles()
$title='Dimas Vodka'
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
    $dest=Join-Path $env:LOCALAPPDATA 'VODKA-Remaster'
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
    if(!$gamePath -and ![IO.File]::Exists("$dest\versao.txt")){
        foreach($drive in Get-PSDrive -PSProvider FileSystem){
            $candidate=Join-Path $drive.Root 'GTAVI\Game\game\game_scarlett_master.exe'
            if([IO.File]::Exists($candidate)){$gamePath=$candidate;break}
        }
        if(!$gamePath){$gamePath=Select-Program 'game_scarlett_master.exe' 'Abra a pasta do jogo. Procure em GTAVI > Game > game. Selecione game_scarlett_master.exe e clique em Abrir.'}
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
        & "$PSScriptRoot\Instalar.ps1" -Destino $dest -Jogo $gamePath -Teste
        if($Teste){
            [IO.File]::WriteAllText("$dest\versao.txt",'corrompida')
            & "$PSScriptRoot\Instalar.ps1" -Destino $dest -Teste
            if([IO.File]::ReadAllText("$dest\versao.txt").Trim() -cne '0.5.10'){throw 'Reparo da versão'}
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
    $link=$shell.CreateShortcut("$desktop\Dimas Vodka.lnk")
    $link.TargetPath=$ps
    $link.Arguments='-NoProfile -STA -ExecutionPolicy RemoteSigned -File "'+$dest+'\Menu.ps1"'
    $link.WorkingDirectory=$dest
    $link.WindowStyle=7
    $link.IconLocation="$dest\logo.ico,0"
    $link.Save()
    if(!$Teste){Save-DiagnosticNotice $dest}
    if($Teste){
        $check=$shell.CreateShortcut("$desktop\Dimas Vodka.lnk")
        if($check.Arguments -ne $link.Arguments -or ![IO.File]::Exists("$dest\AMD\amd_fidelityfx_framegeneration_dx12.dll")){throw 'Atalho ou AMD ausente'}
        if($check.Arguments -match 'RX7600' -or !(Test-Path "$dest\runtime\dlss\nvngx_dlss.dll") -or !(Test-Path "$dest\runtime\streamline\nvngx_dlssg.dll")){throw 'Atalho ou NVIDIA ausente'}
        & $ps -NoProfile -STA -File "$dest\Menu.ps1" -Teste
        if($LASTEXITCODE){throw 'Erro no perfil'}
        exit 0
    }
    if([Windows.Forms.MessageBox]::Show("Tudo pronto! Abrir o menu agora? Confira a tecnologia gráfica e clique em Jogar campanha.$([Environment]::NewLine)$([Environment]::NewLine)Nas próximas vezes, use Dimas Vodka na Área de Trabalho.",$title,'YesNo') -eq 'Yes'){
        Start-Process -FilePath "$desktop\Dimas Vodka.lnk" -WorkingDirectory $dest
    }
}catch{
    if($Teste){throw}
    [void][Windows.Forms.MessageBox]::Show("Não consegui terminar. Tire uma foto desta mensagem e peça ajuda.$([Environment]::NewLine)$($_.Exception.Message)",$title)
    exit 1
}
