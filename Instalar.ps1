param([string]$Destino="$env:LOCALAPPDATA\VODKA-Remaster",[string]$Vodka,[string]$Jogo,[switch]$Teste)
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
$files=@('Painel.exe','Campanha.ps1','Menu.ps1','VODKA Remaster.cmd','motores\remaster.exe','versao.txt','LICENSE','RX 7600 - AMD FG 2x.cmd','RX 7600 - Sem FG.cmd','Teste de estabilidade.cmd','Resumo RX.cmd','Resumo.ps1','AMD\amd_fidelityfx_framegeneration_dx12.dll','AMD\amd_fidelityfx_loader_dx12.dll','AMD\amd_fidelityfx_upscaler_dx12.dll','AMD\LICENSE.md')
$hashes=Get-Content "$PSScriptRoot\manifesto.json" -Raw -Encoding UTF8|ConvertFrom-Json
foreach($f in $files){
    if((Get-FileHash -LiteralPath "$payload\$f").Hash -ne $hashes.$f){throw "Arquivo incompleto ou modificado: $f"}
}
if(Get-Process vodka,Painel -ErrorAction SilentlyContinue){throw 'Feche o jogo e o painel antes de instalar.'}
$runtime="$Destino\runtime"
$first=!(Test-Path -LiteralPath "$Destino\versao.txt")
if($first){
    if(Test-Path -LiteralPath $Destino){
        if(Get-ChildItem -LiteralPath $Destino -Force){throw 'Pasta de destino ocupada por outra instalação.'}
    }
    if(!$Vodka){$Vodka=Escolher-Exe 'Escolha o vodka.exe da instalação que já roda a campanha' 'vodka.exe'}
    $base=Split-Path -LiteralPath $Vodka
    foreach($item in 'vodka.exe','bindings.ini','data\7952987A\settings.ini','D3D12\D3D12Core.dll','shader-replace'){
        if(!(Test-Path -LiteralPath "$base\$item")){throw "Falta $item. Use o VODKA 0.8.1 completo e abra a campanha uma vez antes de instalar."}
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
    if([version](Get-Content "$Destino\versao.txt" -Raw).Trim() -gt [version](Get-Content "$payload\versao.txt" -Raw).Trim()){throw 'Há uma versão mais recente instalada.'}
}
$stage="$Destino.tmp-$([guid]::NewGuid().ToString('N'))"
$backup="$Destino\Backups\$((Get-Date).ToString('yyyyMMdd-HHmmss-fff'))"
$done=@()
try{
    foreach($sub in 'AMD','motores','resultados','Mods'){[void][IO.Directory]::CreateDirectory("$stage\$sub")}
    if($first){
        [void][IO.Directory]::CreateDirectory("$stage\runtime\data\7952987A\saves")
        foreach($part in 'D3D12','fsr','dlss','licenses','streamline','shader-replace','bindings.ini','data\7952987A\settings.ini'){
            if(Test-Path -LiteralPath "$base\$part"){Copy-Item -LiteralPath "$base\$part" -Destination "$stage\runtime\$part" -Recurse}
        }
        Copy-Item -LiteralPath "$base\vodka.exe" -Destination "$stage\motores\referencia.exe"
        [IO.File]::WriteAllText("$stage\jogo.txt",$Jogo)
    }
    foreach($f in $files){[IO.File]::Copy("$payload\$f","$stage\$f")}
    if($first){
        if([IO.Directory]::Exists($Destino)){[IO.Directory]::Delete($Destino,$false)}
        [IO.Directory]::Move($stage,$Destino)
    }else{
        [void][IO.Directory]::CreateDirectory("$backup\motores")
        [void][IO.Directory]::CreateDirectory("$backup\AMD")
        [void][IO.Directory]::CreateDirectory("$Destino\AMD")
        foreach($f in $files){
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
    $link=(New-Object -ComObject WScript.Shell).CreateShortcut(([Environment]::GetFolderPath('Desktop')+'\VODKA Remaster.lnk'))
    $link.TargetPath="$Destino\VODKA Remaster.cmd"
    $link.WorkingDirectory=$Destino
    $link.IconLocation="$Destino\Painel.exe,0"
    $link.Save()
    foreach($name in 'RX 7600 - AMD FG 2x','RX 7600 - Sem FG','Resumo RX'){
        $link=(New-Object -ComObject WScript.Shell).CreateShortcut(([Environment]::GetFolderPath('Desktop')+"\$name.lnk"))
        $link.TargetPath="$Destino\$name.cmd"
        $link.WorkingDirectory=$Destino
        $link.Save()
    }
}
Write-Host "Remaster instalado em $Destino. Abra o atalho VODKA Remaster."

