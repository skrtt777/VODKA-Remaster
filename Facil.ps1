param([switch]$Teste)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms
[Windows.Forms.Application]::EnableVisualStyles()
$title='Dimas Vodka | RX 7600'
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
    $dest=Join-Path $env:LOCALAPPDATA 'VODKA-Remaster'
    $desktop=[Environment]::GetFolderPath('Desktop')
    if($Teste){
        $dest="$PSScriptRoot\Teste local"
        $desktop=$PSScriptRoot
    }
    $gamePath=$null
    if(![IO.File]::Exists("$dest\versao.txt")){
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
        if($Teste){& "$PSScriptRoot\Instalar.ps1" -Destino $dest -Teste}
    }finally{$status.Close()}
    $ps="$env:windir\System32\WindowsPowerShell\v1.0\powershell.exe"
    $shell=New-Object -ComObject WScript.Shell
    $link=$shell.CreateShortcut("$desktop\Dimas Vodka - RX 7600.lnk")
    $link.TargetPath=$ps
    $link.Arguments='-NoProfile -STA -ExecutionPolicy RemoteSigned -File "'+$dest+'\Menu.ps1" -RX7600'
    $link.WorkingDirectory=$dest
    $link.WindowStyle=7
    $link.IconLocation="$dest\logo.ico,0"
    $link.Save()
    if($Teste){
        $check=$shell.CreateShortcut("$desktop\Dimas Vodka - RX 7600.lnk")
        if($check.Arguments -ne $link.Arguments -or ![IO.File]::Exists("$dest\AMD\amd_fidelityfx_framegeneration_dx12.dll")){throw 'Atalho ou AMD ausente'}
        & $ps -NoProfile -STA -File "$dest\Menu.ps1" -RX7600 -Teste
        if($LASTEXITCODE){throw 'Erro no perfil'}
        exit 0
    }
    if([Windows.Forms.MessageBox]::Show("Tudo pronto! Abrir o menu agora? Clique em Jogar campanha sem alterar as opções.$([Environment]::NewLine)$([Environment]::NewLine)Nas próximas vezes, use Dimas Vodka - RX 7600 na Área de Trabalho.",$title,'YesNo') -eq 'Yes'){
        Start-Process -FilePath "$desktop\Dimas Vodka - RX 7600.lnk" -WorkingDirectory $dest
    }
}catch{
    if($Teste){throw}
    [void][Windows.Forms.MessageBox]::Show("Não consegui terminar. Tire uma foto desta mensagem e peça ajuda.$([Environment]::NewLine)$($_.Exception.Message)",$title)
    exit 1
}
