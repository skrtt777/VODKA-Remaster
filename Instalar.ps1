param([string]$Destino="$env:LOCALAPPDATA\VODKA-Remaster",[string]$Jogo,[switch]$Teste)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms
function Escolher-Exe([string]$titulo,[string]$nome){
    $d=New-Object Windows.Forms.OpenFileDialog
    $d.Title=$titulo
    $d.Filter="$nome|$nome"
    if($d.ShowDialog() -ne 'OK'){throw 'Seleção cancelada.'}
    return $d.FileName
}
$payload=Join-Path $PSScriptRoot 'Arquivos'
$hashes=Get-Content "$PSScriptRoot\manifesto.json" -Raw -Encoding UTF8|ConvertFrom-Json
$files=@($hashes.psobject.Properties.Name)
foreach($required in 'Aviso.ps1','Mouse.ps1','AMD\amd_fidelityfx_framegeneration_dx12.dll','AMD\amd_fidelityfx_upscaler_dx12.dll','AMD\amd_fidelityfx_loader_dx12.dll','runtime\dlss\nvngx_dlss.dll','runtime\streamline\sl.interposer.dll','runtime\streamline\nvngx_dlssg.dll','runtime\streamline\sl.dlss_g.dll','motores\remaster.exe','runtime\D3D12\D3D12Core.dll','NightDrive.mp4','Menu.ps1','CanalBeta.ps1','Atualizar.ps1','AtualizacaoUI.ps1','assinatura.pub','Campanha.ps1','Hardware.ps1','Previsao.ps1','Personalizar.ps1','opcoes.json','versao.txt','Padrao\bindings.ini','Padrao\settings.ini'){
    if($files -notcontains $required){throw "Pacote incompleto. Falta $required"}
}
foreach($f in $files){
    if($f -notmatch '^[A-Za-z0-9_. \-\\]+$' -or $f -match '(^\\|(^|\\)\.{1,2}(\\|$)|^runtime\\(data|cache)\\)'){throw "Caminho inválido no pacote."}
    if((Get-FileHash -LiteralPath "$payload\$f").Hash -ne $hashes.$f){throw "Arquivo incompleto ou modificado: $f"}
}
if(Get-Process vodka,Painel -ErrorAction SilentlyContinue){throw 'Feche o jogo e o painel antes de instalar.'}
if(!$Teste){
    . "$payload\Aviso.ps1"
    if(!(Show-DiagnosticNotice Instalar)){return}
}
$runtime="$Destino\runtime"
$versionFile=Join-Path $Destino 'versao.txt'
$previous=$null
$known=[IO.File]::Exists($versionFile) -and ([IO.FileInfo]::new($versionFile).Length -le 96) -and
    [version]::TryParse([IO.File]::ReadAllText($versionFile).Trim(),[ref]$previous)
$first=!$known
if(!$known -and [IO.Directory]::Exists($Destino)){
    # Só recuperar uma versão ilegível se o painel e a chave ainda forem desta edição.
    $same=[IO.File]::Exists("$Destino\jogo.txt")
    foreach($f in 'Menu.ps1','assinatura.pub'){
        if(![IO.File]::Exists("$Destino\$f") -or ([IO.File]::GetAttributes("$Destino\$f") -band [IO.FileAttributes]::ReparsePoint) -or
            (Get-FileHash -LiteralPath "$Destino\$f").Hash -ne $hashes.$f){$same=$false;break}
    }
    if($same){$first=$false}
    elseif([IO.File]::Exists($versionFile)){throw 'Versão ilegível. Use o instalador da mesma edição do painel. Seus dados foram preservados.'}
}
if($first){
    if(Test-Path -LiteralPath $Destino){
        if(Get-ChildItem -LiteralPath $Destino -Force){throw 'Pasta de destino ocupada por outra instalação.'}
    }
    if(!$Jogo){
        foreach($drive in Get-PSDrive -PSProvider FileSystem){
            $candidate=Join-Path $drive.Root 'GTAVI\Game\game\game_scarlett_master.exe'
            if(Test-Path -LiteralPath $candidate -PathType Leaf){$Jogo=$candidate;break}
        }
        if(!$Jogo){$Jogo=Escolher-Exe 'Escolha o executável da campanha' 'game_scarlett_master.exe'}
    }
    if([IO.Path]::GetFileName($Jogo) -ne 'game_scarlett_master.exe' -or ![IO.File]::Exists($Jogo)){throw 'Executável do jogo inválido.'}
    $Jogo=(Get-Item -LiteralPath $Jogo).FullName
}else{
    if($known -and $previous -gt [version]([IO.File]::ReadAllText("$payload\versao.txt").Trim())){throw 'Há uma versão mais recente instalada.'}
}
$stage="$Destino.tmp-$([guid]::NewGuid().ToString('N'))"
$backup="$Destino\Backups\$((Get-Date).ToString('yyyyMMdd-HHmmss-fff'))"
$done=@()
try{
    foreach($sub in 'AMD','motores','resultados','Mods'){[void][IO.Directory]::CreateDirectory("$stage\$sub")}
    if($first){
        [void][IO.Directory]::CreateDirectory("$stage\runtime\data\7952987A\saves")
        [IO.File]::WriteAllText("$stage\jogo.txt",$Jogo)
    }
    foreach($f in $files){
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName("$stage\$f"))
        [IO.File]::Copy("$payload\$f","$stage\$f")
    }
    if($first){
        [IO.File]::Copy("$stage\Padrao\settings.ini","$stage\runtime\data\7952987A\settings.ini")
        [IO.File]::Copy("$stage\Padrao\bindings.ini","$stage\runtime\bindings.ini")
    }
    if($first){
        if([IO.Directory]::Exists($Destino)){[IO.Directory]::Delete($Destino,$false)}
        [IO.Directory]::Move($stage,$Destino)
    }else{
        [void][IO.Directory]::CreateDirectory("$backup\motores")
        [void][IO.Directory]::CreateDirectory("$backup\AMD")
        [void][IO.Directory]::CreateDirectory("$Destino\AMD")
        foreach($f in $files){
            foreach($folder in $Destino,$backup){[void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName("$folder\$f"))}
            if([IO.File]::Exists("$Destino\$f")){[IO.File]::Replace("$stage\$f","$Destino\$f","$backup\$f")}
            else{[IO.File]::Move("$stage\$f","$Destino\$f")}
            $done+=$f
        }
    }
}catch{
    foreach($f in $done){
        if([IO.File]::Exists("$backup\$f")){[IO.File]::Copy("$backup\$f","$Destino\$f",$true)}
        else{[IO.File]::Delete("$Destino\$f")}
    }
    throw
}finally{
    if([IO.Directory]::Exists($stage) -and [IO.Path]::GetFullPath($stage).StartsWith([IO.Path]::GetFullPath($Destino)+'.tmp-')){
        Remove-Item -LiteralPath $stage -Recurse -Force
    }
}
if(!$Teste){
    $link=(New-Object -ComObject WScript.Shell).CreateShortcut(([Environment]::GetFolderPath('Desktop')+'\Dimas Vodka.lnk'))
    $link.TargetPath=Join-Path ([Environment]::SystemDirectory) 'WindowsPowerShell\v1.0\powershell.exe'
    $link.Arguments='-NoProfile -STA -ExecutionPolicy RemoteSigned -WindowStyle Hidden -File "'+(Join-Path $Destino 'Menu.ps1')+'"'
    $link.WorkingDirectory=$Destino
    $link.IconLocation="$Destino\logo.ico,0"
    $link.Save()
    Save-DiagnosticNotice $Destino

}
Write-Host "Dimas Vodka instalado em $Destino. Abra o atalho Dimas Vodka."
