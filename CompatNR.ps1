param([hashtable]$InstalarNR)

# DLSS 5 (renderização neural), opcional e baixado do autor. Nunca entra no pacote público.
# Mesmo pacote e mesmos hashes de launcher/src-tauri/src/runtimes.rs e nr/runtime/digest.rs da base.
function Get-NrPackage {
    [pscustomobject]@{
        version='0.10.11'
        url='https://github.com/ShyVortex/dlss-unlocked/releases/download/NR-v0.10.11/dlss-unlocked-standalone-NR-v0.10.11.zip'
        length=745405590L
        hash='ccdaeed76f8a1cf4247909b11635b79aa23a727012a7baf867c8b4796f7488e4'
        minutes=90
    }
}
# RTX 50 usa o modelo assinado pela NVIDIA. RTX 20, 30 e 40 usam o openNR, sem assinatura, fora das pastas do NGX.
function Get-NrModel([string]$gpu){
    if($gpu -match '\bNVIDIA\b.*\bGeForce\s+RTX\s*50(?!00)\d{2}(?!\d)'){
        return [pscustomobject]@{folder='runtime/dlss';member='OptiScaler/streamline/nvngx_dlssnr.dll';length=266424944L;signed=$true
            hash='2bc19bc09a7b89dd44f73e2ac0108fcc586e2154bdd0830f242f4f040e28789f'}
    }
    if($gpu -match '\bNVIDIA\b.*\bGeForce\s+RTX\s*(?:20|30|40)(?!00)\d{2}(?!\d)'){
        return [pscustomobject]@{folder='runtime/dlss-nr-compat';member='nvngx_dlssnr.dll';length=276162560L;signed=$false
            hash='cdfa6c1ec784867182164c7836f324f087b5c9f374d0c9fe46f54999feabf3ed'}
    }
}
function Get-NrPath([string]$base,[string]$gpu){
    return Get-LocalPath $base "$((Get-NrModel $gpu).folder)/nvngx_dlssnr.dll"
}
function Test-NrFile([string]$base,[string]$gpu){
    try{
        $model=Get-NrModel $gpu
        if(!$model){return $false}
        $p=[IO.FileInfo]::new((Get-NrPath $base $gpu))
        if(!$p.Exists -or ($p.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $p.Length -ne $model.length){return $false}
        if((Get-LocalHash $p.FullName) -ne $model.hash){return $false}
        if(!$model.signed){return $true}
        $signature=Get-AuthenticodeSignature -LiteralPath $p.FullName
        return $signature.Status -eq 'Valid' -and $signature.SignerCertificate.Subject -match '(^|, )O=NVIDIA Corporation(,|$)'
    }catch{return $false}
}
# 32.0.16.2147 é o driver 621.47. O motor exige 610.88.
function Test-NrDriver([string]$driver){
    if($driver -notmatch '\.(\d+)\.(\d{4})$'){return $true}
    $digits=$Matches[1]+$Matches[2]
    if($digits.Length -lt 5){return $true}
    return [int]$digits.Substring($digits.Length-5) -ge 61088
}
function Expand-NrArchive([string]$path,[string]$target,$model){
    $pkg=Get-NrPackage
    Add-Type -AssemblyName System.IO.Compression
    $stream=[IO.File]::Open($path,'Open','Read','Read')
    try{
        if($stream.Length -ne $pkg.length -or (Get-FileHash -InputStream $stream -Algorithm SHA256).Hash -ne $pkg.hash){throw 'Pacote do DLSS 5 não reconhecido.'}
        $stream.Position=0
        $zip=[IO.Compression.ZipArchive]::new($stream,[IO.Compression.ZipArchiveMode]::Read,$true)
        try{
            $member=$zip.GetEntry($model.member)
            if(!$member -or $member.Length -ne $model.length){throw 'Modelo do DLSS 5 inválido.'}
            $source=$member.Open()
            try{
                $output=[IO.File]::Open($target,'CreateNew','Write','None')
                try{$source.CopyTo($output)}finally{$output.Dispose()}
            }finally{$source.Dispose()}
        }finally{$zip.Dispose()}
    }finally{$stream.Dispose()}
    if((Get-LocalHash $target) -ne $model.hash){throw 'Modelo do DLSS 5 diferente do esperado.'}
}
function Install-NrPackage([string]$base,[hashtable]$state){
    $model=Get-NrModel $state.gpu
    if(!$model){throw 'Placa sem suporte.'}
    $dll=Get-NrPath $base $state.gpu
    $id=[guid]::NewGuid().ToString('N')
    $archive=Get-LocalPath $base "Componentes/NR/$id.tmp"
    $fresh=Get-LocalPath $base "Componentes/NR/$id.new"
    $lock=Lock-Local $base update
    try{
        Assert-FreeSpace $base 1200MB
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($archive))
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($dll))
        Read-RtxArchive $archive $state (Get-NrPackage)
        $state.percent=95
        if($state.cancel -or (Get-Process vodka,Painel -ErrorAction SilentlyContinue)){throw 'Instalação interrompida.'}
        Expand-NrArchive $archive $fresh $model
        if($state.cancel){throw 'Cancelado.'}
        if([IO.File]::Exists($dll)){[IO.File]::Delete($dll)}
        [IO.File]::Move($fresh,$dll)
        $state.percent=100
    }finally{
        $lock.Dispose()
        foreach($p in $archive,$fresh){if([IO.File]::Exists($p)){[IO.File]::Delete($p)}}
    }
}
if($InstalarNR){
    $ErrorActionPreference='Stop'
    . "$PSScriptRoot\Transacao.ps1"
    . "$PSScriptRoot\CompatRTX.ps1"
    Install-NrPackage $PSScriptRoot $InstalarNR
    'ok'
}

function Set-NrOption([string]$key,[string]$value){
    if($value -ceq $ui.saved[$key]){$script:edits.Remove($key)}else{$script:edits[$key]=$value}
}
# Cartão: caixa, opção, valores gravados e textos. O primeiro valor é o do motor quando a opção está em default.
$nrBoxes=@(
    @{box='NrStyle';key='neural_rendering_style';items=@('standard','natural','cinematic','photoreal');text=@('Estilo Original','Estilo Natural','Estilo Cinema','Estilo Fotorrealista');base='standard'}
    @{box='NrPower';key='neural_rendering_intensity';items=@('50%','75%','100%','125%','150%');text=@('Força 50%','Força 75%','Força 100%','Força 125%','Força 150%');base='100%'}
    @{box='NrScale';key='neural_rendering_scale';items=@('100%','75%','50%','25%');text=@('Qualidade 100%','Qualidade 75%','Qualidade 50%','Qualidade 25%');base='100%'}
)
function Set-NrEnabled([bool]$on){
    Set-NrOption 'neural_rendering' $(if($on){'on'}else{'off'})
    if($on -and (Get-OptValue 'neural_rendering_scale') -eq 'default'){Set-NrOption 'neural_rendering_scale' '50%'}
    if($on -and (Get-OptValue 'neural_rendering_style') -eq 'default'){Set-NrOption 'neural_rendering_style' 'photoreal'}
    Show-Options
    Request-Forecast
}
function Update-NrCard {
    $gpu=$script:graphics.GPU.Name
    if(!(Get-NrModel $gpu)){return}
    $action=$win.FindName('NrAction')
    $label=$win.FindName('NrStatus')
    $win.FindName('NrCard').Visibility='Visible'
    $win.FindName('NrProgress').Visibility='Collapsed'
    $ready=$script:optionalGraphics.neural_rendering
    $on=$ready -and (Get-OptValue 'neural_rendering') -eq 'on'
    $action.IsEnabled=!$inGame
    $script:nrLoading=$true
    try{
        foreach($row in $nrBoxes){
            $combo=$win.FindName($row.box)
            $combo.IsEnabled=!$inGame
            $combo.Visibility=if($on){'Visible'}else{'Collapsed'}
            $value=Get-OptValue $row.key
            if($value -cnotin $row.items){$value=$row.base}
            $combo.SelectedIndex=[array]::IndexOf($row.items,$value)
        }
    }finally{$script:nrLoading=$false}
    if(!(Test-NrDriver $script:graphics.GPU.Driver)){
        $action.IsEnabled=$on;$action.Content=if($on){'Desligar'}else{'Baixar'};$action.Tag=if($on){'disable'}else{'download'}
        $label.Text='Atualize o driver da NVIDIA para o 610.88 ou mais novo. Com o driver atual, o DLSS 5 não liga.'
    }elseif($on){
        $action.Content='Desligar';$action.Tag='disable'
        $label.Text='Ligado para a próxima partida. Se o jogo ficar pesado, diminua a qualidade. Durante o jogo, compare os estilos no F10, em Experimental.'
        if($win.FindName('EngineBuild').SelectedIndex -eq 1){$label.Text+=' O motor antigo usa só o estilo original.'}
    }elseif($ready){
        $action.Content='Ligar';$action.Tag='enable'
        $label.Text='Pronto e desligado. Ligue para ver a imagem com a luz e os detalhes refeitos por IA.'
    }else{
        $action.Content='Baixar';$action.Tag='download'
        $label.Text='A IA da NVIDIA refaz a luz e os detalhes da imagem. É opcional, usa mais memória de vídeo e pode diminuir os FPS.'
    }
    if($inGame){$label.Text+=' Feche o jogo para alterar.'}
    $win.FindName('GraphicsNeural').Text=if($on){'Ligado para a próxima partida.'}elseif($ready){'Pronto e desligado.'}else{'Opcional. Baixe em Recursos da placa.'}
}
function Get-NrNotice {
    $signed=(Get-NrModel $script:graphics.GPU.Name).signed
    $lines=@(
        $(if($signed){'Teste experimental. Nesta placa, o DLSS 5 usa o modelo assinado pela NVIDIA.'}else{'Teste experimental. A NVIDIA oferece o DLSS 5 só para as RTX 50. Nesta placa ele roda com o openNR, uma versão modificada pela comunidade e sem assinatura digital.'})
        'O painel vai baixar 710 MB do GitHub de ShyVortex e guardar só o modelo, com cerca de 270 MB. O GitHub recebe seu IP. O painel e o jogo conferem o arquivo por SHA-256. Conferir o arquivo não garante segurança. Se o antivírus bloquear, não desligue a proteção.'
        'O DLSS 5 não aumenta os FPS. Ele muda a imagem, usa mais memória de vídeo e precisa de DLSS, DLAA, FSR ou XeSS na imagem. Se a placa ficar sem memória, o jogo o pausa sozinho.'
        'Com o Universal MFG em 3× ou 4×, o DLSS 5 fica pausado, porque os dois juntos podem travar a placa.'
        'Deseja baixar?'
    )
    return $lines -join ([Environment]::NewLine+[Environment]::NewLine)
}
function Initialize-NrOptions{
    if(!(Get-NrModel $script:graphics.GPU.Name)){return}
    $script:nrLoading=$true
    foreach($row in $nrBoxes){$win.FindName($row.box).Tag=$row;$win.FindName($row.box).ItemsSource=$row.text}
    $script:nrLoading=$false
    Update-NrCard
    # A mesma tarefa dos outros componentes impede duas operações ao mesmo tempo.
    if(!$script:rtxTask){$script:rtxTask=@{job=$null;handle=$null;state=$null}}
    $script:nrTimer=[Windows.Threading.DispatcherTimer]::new()
    $script:nrTimer.Interval=[timespan]::FromMilliseconds(180)
    $script:nrTimer.Add_Tick({
        $task=$script:rtxTask
        if(!$task.job){return}
        $value=$task.state.percent
        $win.FindName('NrProgress').Value=$value
        $label=$win.FindName('NrStatus')
        $label.Text=if($task.state.cancel){'Cancelando…'}elseif($value -gt 90){'Conferindo o arquivo…'}else{"Baixando o DLSS 5 pelo GitHub…  $value% de 710 MB"}
        if(!$task.handle.IsCompleted){return}
        $script:nrTimer.Stop()
        $failed=$false
        try{
            $result=$task.job.EndInvoke($task.handle)
            $failed=$task.job.HadErrors -or $result.Count -ne 1 -or $result[0] -cne 'ok'
        }catch{$failed=$true}
        finally{
            $task.job.Dispose()
            $task.job=$null
            $task.handle=$null
            $updateButton.IsEnabled=!$updateState.busy -and !$modTask.busy
        }
        if(!$failed){
            $script:optionalGraphics=Get-OptionalGraphics $script:graphics.GPU.Name
            if($script:optionalGraphics.neural_rendering){Set-NrEnabled $true}else{$failed=$true}
        }
        Update-NrCard
        if($failed){
            $label.Text=if($task.state.cancel){'Download cancelado. Nada foi alterado.'}else{'Não foi possível instalar. Confira a conexão, 1,2 GB livres e se o antivírus bloqueou o arquivo.'}
        }
    })
    foreach($row in $nrBoxes){$win.FindName($row.box).Add_SelectionChanged({
        if($script:nrLoading -or $this.SelectedIndex -lt 0){return}
        Set-NrOption $this.Tag.key $this.Tag.items[$this.SelectedIndex]
        Show-Options
    })}
    $win.FindName('NrAction').Add_Click({
        $task=$script:rtxTask
        $label=$win.FindName('NrStatus')
        if($task.job){if($script:nrTimer.IsEnabled){$task.state.cancel=$true}else{$label.Text='Aguarde o outro download terminar.'};return}
        if($modTask.busy -or $updateState.install -or $script:prep){$label.Text='Aguarde a outra operação terminar e tente de novo.';return}
        if(Get-Process vodka,Painel -ErrorAction SilentlyContinue){$label.Text='Feche o jogo e o F4 antes de alterar.';return}
        try{
            if($this.Tag -in 'enable','disable'){Set-NrEnabled ($this.Tag -eq 'enable');Update-NrCard;return}
            if($this.Tag -ne 'download'){return}
            if([Windows.MessageBox]::Show($win,(Get-NrNotice),'Dimas Vodka • DLSS 5','YesNo','Warning','No') -ne 'Yes'){return}
            $task.state=[hashtable]::Synchronized(@{cancel=$false;percent=0;gpu=$script:graphics.GPU.Name})
            $task.job=[PowerShell]::Create()
            [void]$task.job.AddCommand("$PSScriptRoot\CompatNR.ps1").AddParameter('InstalarNR',$task.state)
            $task.handle=$task.job.BeginInvoke()
            $updateButton.IsEnabled=$false
            $this.Content='Cancelar'
            $win.FindName('NrProgress').Value=0
            $win.FindName('NrProgress').Visibility='Visible'
            $script:nrTimer.Start()
        }catch{
            if($task.job){$task.job.Dispose();$task.job=$null}
            $updateButton.IsEnabled=!$updateState.busy -and !$modTask.busy
            Update-NrCard
            $label.Text='Não foi possível alterar o DLSS 5. Feche outras janelas do painel e confira a pasta da instalação.'
        }
    })
    $win.Add_Closing({param($s,$e)
        if($script:rtxTask.job){$e.Cancel=$true;$script:rtxTask.state.cancel=$true}
    })
    $win.Add_Closed({$script:nrTimer.Stop()})
}
