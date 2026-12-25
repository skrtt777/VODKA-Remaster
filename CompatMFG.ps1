param([hashtable]$InstalarMFG)

# Universal MFG Unlocker, opcional e baixado do autor. Nunca entra no pacote público.
# Mesma versão e mesmos hashes de launcher/src-tauri/src/runtimes.rs da base.
function Get-MfgPackage {
    [pscustomobject]@{
        version='1.7.3'
        url='https://github.com/dashdogy/MFG-Unlocker/releases/download/v1.7.3/MFGUnlocker-v1.7.3.zip'
        length=5365303L
        hash='004a22747fd00aa0ea906b5d9a6f2f7ef35578631b7f3849da73cba811cd1222'
        dll='ae31d1d40ad47c017e7a61c94b40ee828475ebc544bf4a84711c70b7fa46db7c'
    }
}
function Test-MfgGpu([string]$gpu){
    return $gpu -match '\bNVIDIA\b.*\bGeForce\s+RTX\s*(?:20|30|40)(?!00)\d{2}(?!\d)'
}
function Get-MfgPath([string]$base){
    return Get-LocalPath $base "Componentes/MFG/$((Get-MfgPackage).version)/MFGUnlocker.dll"
}
function Test-MfgFile([string]$base){
    try{
        $p=[IO.FileInfo]::new((Get-MfgPath $base))
        return $p.Exists -and !($p.Attributes -band [IO.FileAttributes]::ReparsePoint) -and (Get-LocalHash $p.FullName) -eq (Get-MfgPackage).dll
    }catch{return $false}
}
function Test-MfgEnabled([string]$base){
    try{
        $p=[IO.FileInfo]::new((Get-LocalPath $base 'Componentes/MFG/escolha.txt'))
        return $p.Exists -and $p.Length -le 32 -and [IO.File]::ReadAllText($p.FullName) -ceq "$((Get-MfgPackage).version)|on"
    }catch{return $false}
}
# Os dois componentes travam juntos. Ativar um sempre desativa o outro.
function Set-MfgSelection([string]$base,[bool]$enabled){
    if($enabled){
        if(!(Test-MfgFile $base)){throw 'Baixe o Universal MFG de novo.'}
        $other=Get-RtxSelection $base
        if($other -and $other.enabled){Set-RtxSelection $base $other.id $false}
    }
    $mode=if($enabled){'on'}else{'off'}
    Write-LocalText (Get-LocalPath $base 'Componentes/MFG/escolha.txt') "$((Get-MfgPackage).version)|$mode"
}
function Get-MfgLaunch([string]$base,[string]$gpu,$cfg){
    if(!(Test-MfgGpu $gpu) -or $cfg.upscaler -cne 'dlss' -or !(Test-MfgEnabled $base)){return}
    # A RTX 40 já faz 2× sem componente. As RTX 20 e 30 precisam dele também em 2×.
    $single=$cfg.frame_generation -ceq '2x' -and $cfg.frame_generator -cin 'dlss','default' -and (Test-OlderGeForce $gpu)
    $multiple=$cfg.frame_generation -cin '3x','4x' -and $cfg.frame_generator -ceq 'dlss' -and (Test-DimasMultiTrial $gpu)
    if(!$single -and !$multiple){return}
    if(Test-MfgFile $base){return @{LARP_MFG_UNLOCKER=(Get-MfgPath $base)}}
    Write-Warning 'Universal MFG ignorado. Confira o componente em Desempenho.'
}
# O menu do componente abriria sobre o jogo na primeira partida. Backspace continua abrindo.
function Set-MfgMenuSeen([string]$runner){
    try{
        $p=Join-Path $runner 'RTX40MFG-UI.ini'
        $text=if([IO.File]::Exists($p)){[IO.File]::ReadAllText($p)}else{''}
        if($text -match '(?mi)^\s*FirstLaunchMenuShown\s*=\s*1\s*$'){return}
        $text=[regex]::Replace($text,'(?mi)^\s*FirstLaunchMenuShown\s*=.*\r?\n?','')
        $line="[Overlay]`r`nFirstLaunchMenuShown=1`r`n"
        $text=if($text -match '(?mi)^\s*\[Overlay\]\s*$'){[regex]::new('(?mi)^\s*\[Overlay\][^\S\r\n]*\r?\n?').Replace($text,$line,1)}else{$line+$text}
        [IO.File]::WriteAllText($p,$text)
    }catch{Write-Warning 'O menu do Universal MFG pode abrir na primeira partida.'}
}
function Expand-MfgArchive([string]$path,[string]$target){
    $pkg=Get-MfgPackage
    Add-Type -AssemblyName System.IO.Compression
    $stream=[IO.File]::Open($path,'Open','Read','Read')
    try{
        if($stream.Length -ne $pkg.length -or (Get-FileHash -InputStream $stream -Algorithm SHA256).Hash -ne $pkg.hash){throw 'Pacote do Universal MFG não reconhecido.'}
        $stream.Position=0
        $zip=[IO.Compression.ZipArchive]::new($stream,[IO.Compression.ZipArchiveMode]::Read,$true)
        try{
            $member=$zip.GetEntry('MFGUnlocker.dll')
            if(!$member -or $member.Length -lt 1 -or $member.Length -gt 64MB){throw 'Universal MFG inválido.'}
            $source=$member.Open()
            try{
                $output=[IO.File]::Open($target,'Create','Write','None')
                try{$source.CopyTo($output)}finally{$output.Dispose()}
            }finally{$source.Dispose()}
        }finally{$zip.Dispose()}
    }finally{$stream.Dispose()}
}
function Install-MfgPackage([string]$base,[hashtable]$state){
    $dll=Get-MfgPath $base
    $archive=Get-LocalPath $base "Componentes/MFG/$([guid]::NewGuid().ToString('N')).tmp"
    $lock=Lock-Local $base update
    try{
        Assert-FreeSpace $base 60MB
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($dll))
        Read-RtxArchive $archive $state (Get-MfgPackage)
        $state.percent=95
        if($state.cancel -or (Get-Process vodka,Painel -ErrorAction SilentlyContinue)){throw 'Instalação interrompida.'}
        Expand-MfgArchive $archive $dll
        Set-MfgSelection $base $true
        $state.percent=100
    }finally{
        $lock.Dispose()
        if([IO.File]::Exists($archive)){[IO.File]::Delete($archive)}
    }
}
if($InstalarMFG){
    $ErrorActionPreference='Stop'
    . "$PSScriptRoot\Transacao.ps1"
    . "$PSScriptRoot\CompatRTX.ps1"
    Install-MfgPackage $PSScriptRoot $InstalarMFG
    'ok'
}

function Update-MfgCard {
    $gpu=$script:graphics.GPU.Name
    if(!(Test-MfgGpu $gpu)){return}
    $action=$win.FindName('MfgAction')
    $label=$win.FindName('MfgStatus')
    $win.FindName('MfgCard').Visibility='Visible'
    $win.FindName('MfgProgress').Visibility='Collapsed'
    $action.IsEnabled=!$inGame
    if(Test-MfgEnabled $PSScriptRoot){
        $action.Content='Desativar';$action.Tag='disable'
        $label.Text=if(!(Test-MfgFile $PSScriptRoot)){'Arquivo diferente do esperado. O componente não será carregado. Desative e baixe de novo.'}
            elseif(Test-OlderGeForce $gpu){'Ativado. Em Ajustes, use imagem DLSS e geração DLSS. Comece com 2×. Se a partida falhar, desative aqui.'}
            else{'Ativado. Em Ajustes, use imagem DLSS e escolha Testar DLSS 3× ou 4×. O 2× desta placa não precisa dele.'}
    }elseif(Test-MfgFile $PSScriptRoot){
        $action.Content='Reativar';$action.Tag='enable'
        $label.Text='Desativado. Você pode reativá-lo sem baixar de novo.'
    }else{
        $action.Content='Ver opção';$action.Tag='download'
        $label.Text='Componente de terceiros, opcional e experimental, para testar a geração de quadros da NVIDIA nesta placa. Cria quadros extras. Não aumenta os FPS reais.'
    }
    if($inGame){$label.Text+=' Feche o jogo para alterar.'}
}
function Get-MfgNotice([bool]$download){
    $lines=@(
        'Teste experimental em GeForce RTX 20, 30 e 40. A NVIDIA não oferece suporte oficial, e o autor do componente não dá suporte a este jogo.'
        $(if($download){'O painel vai baixar 5 MB do GitHub de dashdogy. O GitHub recebe seu IP. O painel confere o pacote e a DLL por SHA-256.'}else{'O painel vai conferir e reativar o arquivo que está neste PC.'})
        'O Universal MFG Unlocker 1.7.3 executa código dentro do jogo e não tem assinatura digital. Conferir o arquivo não garante segurança. Se o antivírus bloquear, não desligue a proteção: use FSR 2×.'
        'Pode haver falhas e defeitos na imagem. Use só na campanha local. Durante o jogo, Backspace abre o menu do componente. Ele grava ajustes e registros na pasta runtime.'
        'O outro componente de geração da NVIDIA fica desativado, porque os dois travam juntos.'
        'Deseja continuar?'
    )
    return $lines -join ([Environment]::NewLine+[Environment]::NewLine)
}
function Initialize-MfgOptions{
    if(!(Test-MfgGpu $script:graphics.GPU.Name)){return}
    Update-MfgCard
    # A mesma tarefa do componente RTX impede duas operações ao mesmo tempo.
    if(!$script:rtxTask){$script:rtxTask=@{job=$null;handle=$null;state=$null}}
    $script:mfgTimer=[Windows.Threading.DispatcherTimer]::new()
    $script:mfgTimer.Interval=[timespan]::FromMilliseconds(180)
    $script:mfgTimer.Add_Tick({
        $task=$script:rtxTask
        if(!$task.job){return}
        $value=$task.state.percent
        $win.FindName('MfgProgress').Value=$value
        $label=$win.FindName('MfgStatus')
        $label.Text=if($task.state.cancel){'Cancelando…'}elseif($value -gt 90){'Conferindo o arquivo…'}else{"Baixando o Universal MFG pelo GitHub…  $value%"}
        if(!$task.handle.IsCompleted){return}
        $script:mfgTimer.Stop()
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
            Update-MfgCard
            Update-RtxCard
        }
        if($failed){
            $label.Text=if($task.state.cancel){'Download cancelado. A seleção anterior foi preservada.'}else{'Não foi possível instalar. Confira a conexão, o espaço livre e se o antivírus bloqueou o arquivo.'}
        }
    })
    $win.FindName('MfgAction').Add_Click({
        $task=$script:rtxTask
        $label=$win.FindName('MfgStatus')
        if($task.job){$task.state.cancel=$true;return}
        if($modTask.busy -or $updateState.install -or $script:prep){$label.Text='Aguarde a outra operação terminar e tente de novo.';return}
        if(Get-Process vodka,Painel -ErrorAction SilentlyContinue){$label.Text='Feche o jogo e o F4 antes de alterar o componente.';return}
        try{
            $kind=$this.Tag
            if($kind -notin 'download','enable','disable'){return}
            if($kind -ne 'disable'){
                $answer=[Windows.MessageBox]::Show($win,(Get-MfgNotice ($kind -eq 'download')),'Dimas Vodka • Universal MFG','YesNo','Warning','No')
                if($answer -ne 'Yes'){return}
            }
            if($kind -ne 'download'){
                $lock=Lock-Local $PSScriptRoot update
                try{Set-MfgSelection $PSScriptRoot ($kind -eq 'enable')}finally{$lock.Dispose()}
                Update-MfgCard
                Update-RtxCard
                return
            }
            $task.state=[hashtable]::Synchronized(@{cancel=$false;percent=0})
            $task.job=[PowerShell]::Create()
            [void]$task.job.AddCommand("$PSScriptRoot\CompatMFG.ps1").AddParameter('InstalarMFG',$task.state)
            $task.handle=$task.job.BeginInvoke()
            $updateButton.IsEnabled=$false
            $this.Content='Cancelar'
            $win.FindName('MfgProgress').Value=0
            $win.FindName('MfgProgress').Visibility='Visible'
            $script:mfgTimer.Start()
        }catch{
            if($task.job){$task.job.Dispose();$task.job=$null}
            $updateButton.IsEnabled=!$updateState.busy -and !$modTask.busy
            Update-MfgCard
            $label.Text='Não foi possível alterar o componente. Feche outras janelas do painel e confira a pasta da instalação.'
        }
    })
    $win.Add_Closing({param($s,$e)
        if($script:rtxTask.job){$e.Cancel=$true;$script:rtxTask.state.cancel=$true}
    })
    $win.Add_Closed({$script:mfgTimer.Stop()})
}
