param([switch]$Teste)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms
[Windows.Forms.Application]::EnableVisualStyles()
$title='VODKA Remaster | RX 7600'
function Find-Vodka {
    $roots=@("$env:USERPROFILE\Downloads",[Environment]::GetFolderPath('Desktop'),[Environment]::GetFolderPath('MyDocuments'))
    foreach($drive in Get-PSDrive -PSProvider FileSystem){$roots+=$drive.Root}
    $found=@(foreach($root in $roots){
        if(!$root){continue}
        foreach($sub in 'VODKA-0.8.1','VODKA-0.8.1-win64','VODKA-0.8.1-win64\VODKA-0.8.1','VODKA','GTAVI\VODKA','GTAVI\VODKA-0.8.1'){
            $dir=Join-Path $root $sub
            if([IO.File]::Exists("$dir\vodka.exe") -and [IO.File]::Exists("$dir\data\7952987A\settings.ini") -and [IO.File]::Exists("$dir\bindings.ini") -and [IO.File]::Exists("$dir\D3D12\D3D12Core.dll") -and [IO.Directory]::Exists("$dir\shader-replace")){"$dir\vodka.exe"}
        }
    })
    if($found.Count -eq 1){return $found[0]}
}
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
    $vodkaPath=$null
    $gamePath=$null
    if(![IO.File]::Exists("$dest\versao.txt")){
        $vodkaPath=Find-Vodka
        if(!$vodkaPath){$vodkaPath=Select-Program 'vodka.exe' 'Abra a pasta do VODKA 0.8.1 que você já usa. Selecione vodka.exe e clique em Abrir.'}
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
        & "$PSScriptRoot\Instalar.ps1" -Destino $dest -Vodka $vodkaPath -Jogo $gamePath -Teste
        if($Teste){& "$PSScriptRoot\Instalar.ps1" -Destino $dest -Teste}
    }finally{$status.Close()}
    $ps="$env:windir\System32\WindowsPowerShell\v1.0\powershell.exe"
    $shell=New-Object -ComObject WScript.Shell
    $link=$shell.CreateShortcut("$desktop\Jogar RX 7600.lnk")
    $link.TargetPath=$ps
    $link.Arguments='-NoProfile -STA -ExecutionPolicy RemoteSigned -File "'+$dest+'\Menu.ps1" -RX7600'
    $link.WorkingDirectory=$dest
    $link.WindowStyle=7
    $link.IconLocation="$dest\Painel.exe,0"
    $link.Save()
    if($Teste){
        $check=$shell.CreateShortcut("$desktop\Jogar RX 7600.lnk")
        if($check.Arguments -ne $link.Arguments -or ![IO.File]::Exists("$dest\AMD\amd_fidelityfx_framegeneration_dx12.dll")){throw 'Atalho ou AMD ausente'}
        & $ps -NoProfile -STA -File "$dest\Menu.ps1" -RX7600 -Teste
        if($LASTEXITCODE){throw 'Erro no perfil'}
        exit 0
    }
    if([Windows.Forms.MessageBox]::Show("Tudo pronto! Abrir o menu agora? Clique em Jogar campanha sem alterar as opções.$([Environment]::NewLine)$([Environment]::NewLine)Nas próximas vezes, use Jogar RX 7600 na Área de Trabalho.",$title,'YesNo') -eq 'Yes'){
        Start-Process -FilePath "$desktop\Jogar RX 7600.lnk" -WorkingDirectory $dest
    }
}catch{
    if($Teste){throw}
    [void][Windows.Forms.MessageBox]::Show("Não consegui terminar. Tire uma foto desta mensagem e peça ajuda.$([Environment]::NewLine)$($_.Exception.Message)",$title)
    exit 1
}
