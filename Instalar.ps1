param([string]$Destino="$env:LOCALAPPDATA\VODKA-Remaster-Beta",[string]$Jogo,[switch]$Teste,[string]$ImportarDe,[switch]$SomenteNova)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms
# A cópia é preparada antes da troca de diretório. Um erro deixa o destino intacto.
function Copy-InitialProgress([string]$origin,[string]$to){
    if(![IO.Directory]::Exists($origin) -or ([IO.File]::GetAttributes($origin) -band [IO.FileAttributes]::ReparsePoint)){
        throw 'A instalação de origem precisa estar em uma pasta local.'
    }
    foreach($sub in 'saves','storage'){
        $dir="runtime/data/7952987A/$sub"
        if(![IO.Directory]::Exists((Get-LocalPath $origin $dir))){continue}
        $queue=[Collections.Generic.Queue[string]]::new()
        $queue.Enqueue($dir)
        while($queue.Count){
            $subdir=$queue.Dequeue()
            foreach($item in (Get-ChildItem -LiteralPath (Get-LocalPath $origin $subdir) -Force)){
                if($item.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Há um redirecionamento nos saves. Verifique a origem ou instale sem importar o progresso.'}
                $rel="$subdir/$($item.Name)"
                if($item.PSIsContainer){$queue.Enqueue($rel);continue}
                $target=Get-LocalPath $to $rel
                [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target))
                [IO.File]::Copy($item.FullName,$target,$false)
                if((Get-LocalHash $item.FullName) -ne (Get-LocalHash $target)){throw 'O save mudou durante a cópia. Feche o jogo e tente novamente.'}
            }
        }
    }
}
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
foreach($required in 'Pacotes\dimas-ciano\1.0.0\mod.json','Pacotes\dimas-ciano\1.0.0\dados.json','Pacotes\dimas-telemetria\1.0.0\mod.json','Pacotes\dimas-telemetria\1.0.0\dados.json','AMD\amd_fidelityfx_framegeneration_dx12.dll','AMD\amd_fidelityfx_upscaler_dx12.dll','AMD\amd_fidelityfx_loader_dx12.dll','runtime\dlss\nvngx_dlss.dll','runtime\streamline\sl.interposer.dll','runtime\streamline\nvngx_dlssg.dll','runtime\streamline\sl.dlss_g.dll','motores\remaster.exe','motores\novo.exe','runtime\sdl3\SDL3.dll','runtime\sdl3\sdl3-license.txt','runtime\D3D12\D3D12Core.dll','Aviso.ps1','Mouse.ps1','CompatRTX.ps1','Progresso.ps1','Estabilidade.ps1','Shaders.ps1','Pacotes.ps1','Catalogo.ps1','ModsUI.ps1','Controles.ps1','Perfis.ps1','Transacao.ps1','Recuperacao.ps1','Graficos.ps1','Diagnostico.ps1','NightDrive.mp4','Menu.ps1','Atualizar.ps1','AtualizacaoUI.ps1','assinatura.pub','Campanha.ps1','RP.ps1','RPFim.ps1','RPUI.ps1','Ponte.ps1','dimas-online.exe','Pacotes\rp\lista.json','Pacotes\rp\runtime\vise_core.dll','Pacotes\rp\runtime\xinput1_4.dll','Hardware.ps1','Previsao.ps1','Personalizar.ps1','opcoes.json','versao.txt','Padrao\bindings.ini','Padrao\settings.ini'){
    if($files -notcontains $required){throw "Pacote incompleto. Falta $required"}
}
foreach($f in $files){
    if($f -notmatch '^[A-Za-z0-9_. \-\\]+$' -or $f -match '(^\\|(^|\\)\.{1,2}(\\|$)|^runtime\\(data|cache)\\)'){throw "Caminho inválido no pacote."}
    if((Get-FileHash -LiteralPath "$payload\$f").Hash -ne $hashes.$f){throw "Arquivo incompleto ou modificado: $f"}
}
. "$payload\Transacao.ps1"
foreach($f in $files){Assert-ManagedPath 'package' $f.Replace('\','/')}
if(Get-Process vodka,Painel,dimas-online -ErrorAction SilentlyContinue){throw 'Feche o jogo e o painel antes de instalar.'}
if($SomenteNova -and (Test-Path -LiteralPath $Destino)){throw 'A pasta da beta já existe. Abra a beta pelo atalho próprio.'}
if(!$Teste){
    . "$payload\Aviso.ps1"
    if(!(Show-DiagnosticNotice Instalar)){
        if($SomenteNova){throw 'Instalação cancelada antes de copiar os arquivos. A versão principal foi preservada.'}
        return
    }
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
if($SomenteNova -and !$first){throw 'Outra instalação da beta foi detectada. Abra o atalho da beta.'}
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
$upgradeLock=$null
$saveLock=$null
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
        if($ImportarDe){Copy-InitialProgress $ImportarDe $stage}
        if(Get-Process vodka,Painel,dimas-online -ErrorAction SilentlyContinue){throw 'Feche a partida antes de instalar.'}
        if(!$SomenteNova -and [IO.Directory]::Exists($Destino)){[IO.Directory]::Delete($Destino,$false)}
        [IO.Directory]::Move($stage,$Destino)
    }else{
        $upgradeLock=Lock-Local $Destino 'update'
        $saveLock=Lock-Local $Destino
        if(Get-Process vodka,Painel,dimas-online -ErrorAction SilentlyContinue){throw 'Feche a partida antes de atualizar.'}
        if(Get-PendingWrite $Destino){Undo-PendingWrite $Destino}
        $ordered=@($files|Sort-Object @{Expression={if($_ -eq 'versao.txt'){2}elseif($_ -eq 'Menu.ps1'){1}else{0}}})
        Start-LocalWrite $Destino $stage package $ordered -WaitForOpen
    }
}finally{
    if($saveLock){$saveLock.Dispose()}
    if($upgradeLock){$upgradeLock.Dispose()}
    if([IO.Directory]::Exists($stage) -and [IO.Path]::GetFullPath($stage).StartsWith([IO.Path]::GetFullPath($Destino)+'.tmp-')){
        Remove-Item -LiteralPath $stage -Recurse -Force
    }
}
if(!$Teste){
    $link=(New-Object -ComObject WScript.Shell).CreateShortcut(([Environment]::GetFolderPath('Desktop')+'\Dimas Vodka Beta.lnk'))
    $link.TargetPath=Join-Path ([Environment]::SystemDirectory) 'WindowsPowerShell\v1.0\powershell.exe'
    $link.Arguments='-NoProfile -STA -ExecutionPolicy RemoteSigned -WindowStyle Hidden -File "'+(Join-Path $Destino 'Menu.ps1')+'"'
    $link.WorkingDirectory=$Destino
    $link.IconLocation="$Destino\logo.ico,0"
    $link.Save()
    . "$Destino\RP.ps1"
    Add-MpShortcut $Destino
    Save-DiagnosticNotice $Destino

}
Write-Host "Dimas Vodka instalado em $Destino. Abra o atalho Dimas Vodka Beta."
