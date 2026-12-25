param([hashtable]$InstalarRTX)

# Opção local da campanha. Nunca entra em um perfil portátil ou no pacote público.
# Mesma revisão e mesmos hashes de launcher/src-tauri/src/runtimes.rs da base.
function Get-RtxPackage {
    [pscustomobject]@{
        version='0.4.3-bugfix2'
        url='https://github.com/sdli1995/dlssg_for_sm86/releases/download/0.4.3-bugfix2/dlssg-release-0.4.3-bugfix2-x64.zip'
        length=145644848L
        hash='032735c063d372d52961ca4583d449fa2f800be74d5d6373da3ee9b574bc0860'
        # Só os componentes de geração. O motor usa um diretório privado e
        # deixa a ampliação e a reconstrução de raios nas bibliotecas originais.
        files=[ordered]@{
            'LICENSE.md'='7537220f50c6430d953eda8bff01f0817014e604cb3607f3b62c786d070d8570'
            'THIRD_PARTY_NOTICES.txt'='4963071aad4988b4b2323a35eb36ae0fbb23faba3d50be03cf0d85313f5206b9'
            'dlssg_sm86.dll'='898190fe1521027cd6b3a2a881a2558a993be7dbf9c94ec90c6128e36f634a56'
            'dlssg_sm86/backend/sm86_backend.dll'='2e73ff16db16cf75bd9aecfdbe918520c112db4595572602bab0be311e472fdb'
            'dlssg_sm86/kernels/fg_kernels.dll'='1b98a185873edefbfac0fbc2874b1da85289b84c963d340f87c7cc5e7eaff7b3'
            'dlssg_sm86/runtime/nvngx_dlssg.dll'='cadee1aa6db3907babdc3285da2aebc4553d92b89c38ba3eae8abd8bba1bea72'
        }
    }
}
function Get-RtxSelection([string]$base){
    $p=[IO.FileInfo]::new((Get-LocalPath $base 'Componentes/RTX/escolha.txt'))
    if(!$p.Exists){return}
    if($p.Length -gt 96){throw 'Preferência RTX inválida.'}
    $line=[IO.File]::ReadAllText($p.FullName)
    if($line -cnotmatch '\A([a-z0-9.\-]+)\|(on|off)\|([a-f0-9]{32})\z'){throw 'Preferência RTX inválida.'}
    $version=$Matches[1];$on=$Matches[2] -ceq 'on';$id=$Matches[3]
    if($version -cne (Get-RtxPackage).version){return}
    [pscustomobject]@{version=$version;enabled=$on;id=$id;path=(Get-LocalPath $base "Componentes/RTX/$id")}
}
function Test-RtxFiles([string]$folder){
    try{
        if(![IO.Directory]::Exists($folder) -or ([IO.File]::GetAttributes($folder) -band [IO.FileAttributes]::ReparsePoint)){return $false}
        $files=(Get-RtxPackage).files
        foreach($key in $files.Keys){
            $p=Get-LocalPath $folder $key
            if((Get-LocalHash $p) -ne $files[$key]){return $false}
        }
        # Recusar arquivos extras e redirecionamentos, inclusive do INI regravado pelo motor.
        $todo=[Collections.Generic.Queue[string]]::new()
        $todo.Enqueue($folder)
        while($todo.Count){
            $dir=$todo.Dequeue()
            foreach($p in [IO.Directory]::EnumerateFileSystemEntries($dir)){
                $name=$p.Substring($folder.Length+1).Replace('\','/')
                $attr=[IO.File]::GetAttributes($p)
                if($attr -band [IO.FileAttributes]::ReparsePoint){return $false}
                if($attr -band [IO.FileAttributes]::Directory){
                    if($name -cnotin 'dlssg_sm86','dlssg_sm86/backend','dlssg_sm86/kernels','dlssg_sm86/runtime','dlssg_sm86/logs'){return $false}
                    $todo.Enqueue($p)
                }elseif(!$files.Contains($name) -and $name -cne 'dlssg_sm86.ini' -and $name -cnotmatch '\Adlssg_sm86/logs/[a-zA-Z0-9._-]{1,90}\.log\z'){return $false}
            }
        }
        return $true
    }catch{return $false}
}
function Set-RtxSelection([string]$base,[string]$id,[bool]$enabled){
    if($id -cnotmatch '\A[a-f0-9]{32}\z'){throw 'Componente RTX inválido.'}
    if($enabled -and !(Test-RtxFiles (Get-LocalPath $base "Componentes/RTX/$id"))){throw 'Repare a instalação do componente RTX.'}
    if($enabled -and (Get-Command Test-MfgEnabled -ErrorAction SilentlyContinue) -and (Test-MfgEnabled $base)){Set-MfgSelection $base $false}
    $mode=if($enabled){'on'}else{'off'}
    Write-LocalText (Get-LocalPath $base 'Componentes/RTX/escolha.txt') "$((Get-RtxPackage).version)|$mode|$id"
}
function Test-OldRtxDriver([string]$driver){
    if($driver -match '^(\d{3})\.\d{2}$'){return [int]$Matches[1] -lt 580}
    if($driver -match '^\d{1,3}\.\d+\.\d{1,2}(\d)\.(\d{2})\d{2}$'){return [int]($Matches[1]+$Matches[2]) -lt 580}
    # Do not infer an unsupported version from an unknown driver format.
    return $false
}
function Get-RtxLaunch([string]$base,[string]$gpu,$cfg,[string]$driver=''){
    if(Test-OldRtxDriver $driver){return}
    $single=$cfg.frame_generation -ceq '2x' -and $cfg.frame_generator -cin 'dlss','default'
    $multiple=$cfg.frame_generation -cin '3x','4x' -and $cfg.frame_generator -ceq 'dlss' -and (Test-DimasMultiTrial $gpu)
    if(!(Test-OlderGeForce $gpu) -or !($single -or $multiple) -or $cfg.upscaler -ne 'dlss'){return}
    try{
        $selected=Get-RtxSelection $base
        if(!$selected -or !$selected.enabled){return}
        if(Test-RtxFiles $selected.path){
            # Substituição atômica evita reutilizar um INI antigo ligado a outro arquivo.
            Write-LocalText (Get-LocalPath $selected.path 'dlssg_sm86.ini') ''
            return @{LARP_DLSS_INT8='fg-only';LARP_DLSS_INT8_DIR=$selected.path;LARP_DLSS_INT8_FG='1'}
        }
    }catch{}
    # Falha isolada. Deixar a API normal escolher o gerador suportado.
    Write-Warning 'Componente RTX ignorado. Confira a integridade em Desempenho.'
}
function Read-RtxArchive([string]$path,[hashtable]$state,$pkg=(Get-RtxPackage)){
    $link=[uri]$pkg.url
    $response=$null
    $start=[Diagnostics.Stopwatch]::StartNew()
    $limit=if($pkg.minutes){$pkg.minutes}else{15}
    for($hop=0;$hop -lt 5;$hop++){
        if($link.Scheme -cne 'https' -or $link.Port -ne 443 -or $link.UserInfo -or
            $link.Host -notin 'github.com','release-assets.githubusercontent.com','objects.githubusercontent.com'){throw 'Origem inesperada no download.'}
        if($state.cancel){throw 'Cancelado.'}
        $req=[Net.HttpWebRequest]::Create($link)
        $req.AllowAutoRedirect=$false
        $req.UserAgent='DimasVodka-Componentes'
        $req.Timeout=20000
        $req.ReadWriteTimeout=20000
        $response=$req.GetResponse()
        if([int]$response.StatusCode -eq 200){break}
        try{
            if([int]$response.StatusCode -notin 301,302,303,307,308 -or !$response.Headers['Location']){throw 'Resposta inesperada do GitHub.'}
            $link=[uri]::new($link,$response.Headers['Location'])
        }finally{$response.Dispose();$response=$null}
    }
    if(!$response){throw 'Origem do componente indisponível.'}
    try{
        if($response.ContentLength -ge 0 -and $response.ContentLength -ne $pkg.length){throw 'Tamanho do download mudou.'}
        $source=$response.GetResponseStream()
        $dest=[IO.File]::Open($path,'CreateNew','Write','None')
        try{
            $buf=[byte[]]::new(128KB)
            while(($n=$source.Read($buf,0,$buf.Length)) -gt 0){
                if($state.cancel -or $start.Elapsed.TotalMinutes -gt $limit){throw 'Download interrompido.'}
                if($dest.Length+$n -gt $pkg.length){throw 'Pacote maior que a versão esperada.'}
                $dest.Write($buf,0,$n)
                $state.percent=[int](90*$dest.Length/$pkg.length)
            }
            if($dest.Length -ne $pkg.length){throw 'Download incompleto.'}
        }finally{$dest.Dispose()}
    }finally{$response.Dispose()}
}
function Expand-RtxArchive([string]$path,[string]$target,[hashtable]$state){
    $pkg=Get-RtxPackage
    Add-Type -AssemblyName System.IO.Compression
    $state.percent=92
    $stream=[IO.File]::Open($path,'Open','Read','Read')
    try{
        if($stream.Length -ne $pkg.length -or (Get-FileHash -InputStream $stream -Algorithm SHA256).Hash -ne $pkg.hash){throw 'Pacote RTX não reconhecido.'}
        $stream.Position=0
        $zip=[IO.Compression.ZipArchive]::new($stream,[IO.Compression.ZipArchiveMode]::Read,$true)
        try{
            $state.percent=95
            foreach($file in $pkg.files.Keys){
                if($state.cancel){throw 'Cancelado.'}
                $from=if($file -ceq 'dlssg_sm86.dll'){'version.dll'}else{$file}
                $member=$zip.GetEntry($from)
                if(!$member -or $member.Length -lt 1 -or $member.Length -gt 160MB){throw 'Componente RTX inválido.'}
                $dst=Get-LocalPath $target $file
                [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($dst))
                $source=$member.Open()
                try{
                    $output=[IO.File]::Open($dst,'CreateNew','Write','None')
                    try{$source.CopyTo($output)}finally{$output.Dispose()}
                }finally{$source.Dispose()}
            }
        }finally{$zip.Dispose()}
    }finally{$stream.Dispose()}
    if(!(Test-RtxFiles $target)){throw 'Conferência do componente RTX falhou.'}
}
function Install-RtxPackage([string]$base,[hashtable]$state){
    $id=[guid]::NewGuid().ToString('N')
    $folder=Get-LocalPath $base "Componentes/RTX/$id"
    $archive=Get-LocalPath $base "Componentes/RTX/$id.tmp"
    $ready=$false;$created=$false
    $lock=Lock-Local $base update
    try{
        Assert-FreeSpace $base 450MB
        if([IO.Directory]::Exists($folder) -or [IO.File]::Exists($archive)){throw 'Pasta ocupada.'}
        [void][IO.Directory]::CreateDirectory($folder)
        $created=$true
        Read-RtxArchive $archive $state
        Expand-RtxArchive $archive $folder $state
        if($state.cancel -or (Get-Process vodka,Painel -ErrorAction SilentlyContinue)){throw 'Instalação interrompida.'}
        Set-RtxSelection $base $id $true
        $ready=$true
        $state.percent=100
    }finally{
        $lock.Dispose()
        if($created -and [IO.File]::Exists($archive)){[IO.File]::Delete($archive)}
        if($created -and !$ready){
            # Nunca remover um diretório recursivamente ou dados não reconhecidos.
            foreach($name in (Get-RtxPackage).files.Keys){
                $p=Get-LocalPath $base "Componentes/RTX/$id/$name"
                if([IO.File]::Exists($p)){[IO.File]::Delete($p)}
            }
            foreach($name in 'dlssg_sm86/runtime','dlssg_sm86/kernels','dlssg_sm86/backend','dlssg_sm86',''){
                $dir=Get-LocalPath $base ("Componentes/RTX/$id/"+$name).TrimEnd('/')
                if([IO.Directory]::Exists($dir) -and ![IO.Directory]::GetFileSystemEntries($dir).Count){[IO.Directory]::Delete($dir,$false)}
            }
        }
    }
}
if($InstalarRTX){
    $ErrorActionPreference='Stop'
    . "$PSScriptRoot\Transacao.ps1"
    . "$PSScriptRoot\CompatMFG.ps1"
    Install-RtxPackage $PSScriptRoot $InstalarRTX
    'ok'
}


function Update-RtxCard {
    if(!$support.OlderRtx){return}
    $action=$win.FindName('RtxAction')
    $label=$win.FindName('RtxStatus')
    $win.FindName('RtxCard').Visibility='Visible'
    $win.FindName('RtxProgress').Visibility='Collapsed'
    $action.IsEnabled=!$inGame -and $support.TrialFG
    $action.Content='Ver opção'
    $action.Tag='download'
    $label.Text='Componente de terceiros opcional e experimental. Sem ele, o modo NVIDIA primeiro normalmente usa FSR 2×.'
    if(!$support.TrialFG){
        $label.Text='Repare a instalação do painel para recuperar os componentes da NVIDIA.'
    }
    try{
        $item=Get-RtxSelection $PSScriptRoot
        if($item -and $item.enabled){
            $action.Content='Desativar'
            $action.Tag='disable'
            $action.IsEnabled=!$inGame
            $label.Text=if(Test-RtxFiles $item.path){
                'Componente ativado para a próxima campanha com imagem e geração DLSS. Confira a saída em Última partida.'
            }else{'Arquivos diferentes dos esperados. O componente não será carregado. Desative e baixe de novo.'}
        }elseif($item -and (Test-RtxFiles $item.path)){
            $action.Content='Reativar'
            $action.Tag='enable'
            $label.Text='Componente de terceiros desativado. Você pode reativá-lo sem baixar de novo.'
        }
    }catch{$label.Text='Componente desativado. Confira a pasta Componentes da instalação antes de tentar de novo.'}
    if(Test-OldRtxDriver $script:graphics.GPU.Driver){
        $label.Text='Este componente exige driver NVIDIA R580 ou superior. Até atualizar o driver, use FSR 2×.'
        if($action.Tag -ne 'disable'){$action.IsEnabled=$false}
    }
    if($inGame){$label.Text+=' Feche o jogo para alterar.'}
}
function Get-RtxNotice([bool]$download){
    $lines=@(
        'Teste experimental em GeForce RTX 20 e 30. Requer driver NVIDIA R580 ou superior. A NVIDIA não oferece suporte oficial a DLSS-G nessas placas.'
        $(if($download){'O painel vai baixar 146 MB do GitHub de sdli1995. O GitHub recebe seu IP. O painel confere o pacote, as quatro DLLs e os avisos de licença por SHA-256.'}else{'O painel vai conferir e reativar os arquivos que estão neste PC.'})
        'O DLSSG for SM86 0.4.3-bugfix2 executa código dentro do jogo. A DLL da NVIDIA tem assinatura válida. As outras três usam certificados próprios sem confiança reconhecida pelo Windows. Conferir os arquivos não garante segurança.'
        'Use só na campanha local. Pode haver falhas e defeitos na imagem. O painel pede ao componente que não grave registros, mas o autor pode adotar práticas próprias.'
        'Use imagem DLSS e NVIDIA primeiro ou Só DLSS 2×. Na RTX 30, os testes DLSS 3× e 4× também usam este componente se ativado. O driver pode recusar ou limitar o pedido. Para jogar sem o componente, desative-o em Desempenho, escolha FSR ou use Modo seguro.'
        'Deseja continuar?'
    )
    return $lines -join ([Environment]::NewLine+[Environment]::NewLine)
}
# A escolha é deste PC. Vale tanto na preparação de shaders quanto na partida.
function Get-NvidiaProfileOption([string]$base){
    try{
        $f=[IO.FileInfo]::new((Get-LocalPath $base 'Componentes/NVIDIA/perfil.txt'))
        if(!$f.Exists){return '1'}
        if($f.Length -eq 1 -and [IO.File]::ReadAllText($f.FullName) -ceq '1'){return '1'}
    }catch{}
    return '0'
}
function Initialize-NvidiaProfile {
    if($script:graphics.GPU.Name -notmatch '\bNVIDIA\b'){return}
    $win.FindName('NvidiaProfileCard').Visibility='Visible'
    $check=$win.FindName('NvidiaProfile')
    $check.IsChecked=(Get-NvidiaProfileOption $PSScriptRoot) -ceq '1'
    $check.Add_Click({
        try{
            $lock=Lock-Local $PSScriptRoot settings
            try{
                $value=if($this.IsChecked){'1'}else{'0'}
                Write-LocalText (Get-LocalPath $PSScriptRoot 'Componentes/NVIDIA/perfil.txt') $value
            }finally{$lock.Dispose()}
        }catch{
            $this.IsChecked=(Get-NvidiaProfileOption $PSScriptRoot) -ceq '1'
            [void][Windows.MessageBox]::Show($win,'Feche as outras janelas do painel e confira a pasta da instalação. A escolha anterior foi mantida.','Dimas Vodka • Perfil NVIDIA','OK','Warning')
        }
    })
}
function Initialize-RtxOptions{
    Initialize-NvidiaProfile
    if(!$support.OlderRtx){return}
    Update-RtxCard
    $script:rtxTask=@{job=$null;handle=$null;state=$null}
    $script:rtxTimer=[Windows.Threading.DispatcherTimer]::new()
    $script:rtxTimer.Interval=[timespan]::FromMilliseconds(180)
    $script:rtxTimer.Add_Tick({
        $task=$script:rtxTask
        if(!$task.job){return}
        $value=$task.state.percent
        $win.FindName('RtxProgress').Value=$value
        $label=$win.FindName('RtxStatus')
        $label.Text=if($task.state.cancel){'Cancelando…'}elseif($value -gt 90){'Conferindo os arquivos…'}else{"Baixando o componente de terceiros pelo GitHub…  $value%"}
        if(!$task.handle.IsCompleted){return}
        $script:rtxTimer.Stop()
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
            Update-RtxCard
            Update-MfgCard
        }
        if($failed){
            $label.Text=if($task.state.cancel){'Download cancelado. A seleção anterior foi preservada.'}else{'Não foi possível instalar. Confira a conexão e o espaço livre. Se a versão mudou, atualize o painel.'}
        }
    })
    $win.FindName('RtxAction').Add_Click({
        $task=$script:rtxTask
        $label=$win.FindName('RtxStatus')
        if($task.job){$task.state.cancel=$true;return}
        if($modTask.busy -or $updateState.install -or $script:prep){$label.Text='Aguarde a outra operação terminar e tente de novo.';return}
        if(Get-Process vodka,Painel -ErrorAction SilentlyContinue){$label.Text='Feche o jogo e o F4 antes de alterar o componente.';return}
        try{
            $kind=$this.Tag
            if($kind -notin 'download','enable','disable'){return}
            if($kind -ne 'disable'){
                $answer=[Windows.MessageBox]::Show($win,(Get-RtxNotice ($kind -eq 'download')),'Dimas Vodka • Componente RTX opcional','YesNo','Warning','No')
                if($answer -ne 'Yes'){return}
            }
            if($kind -ne 'download'){
                $lock=Lock-Local $PSScriptRoot update
                try{
                    $item=Get-RtxSelection $PSScriptRoot
                    if($item){Set-RtxSelection $PSScriptRoot $item.id ($kind -eq 'enable')}
                }finally{$lock.Dispose()}
                Update-RtxCard
                Update-MfgCard
                return
            }
            $task.state=[hashtable]::Synchronized(@{cancel=$false;percent=0})
            $task.job=[PowerShell]::Create()
            [void]$task.job.AddCommand("$PSScriptRoot\CompatRTX.ps1").AddParameter('InstalarRTX',$task.state)
            $task.handle=$task.job.BeginInvoke()
            $updateButton.IsEnabled=$false
            $this.Content='Cancelar'
            $win.FindName('RtxProgress').Value=0
            $win.FindName('RtxProgress').Visibility='Visible'
            $script:rtxTimer.Start()
        }catch{
            if($task.job){$task.job.Dispose();$task.job=$null}
            $updateButton.IsEnabled=!$updateState.busy -and !$modTask.busy
            Update-RtxCard
            $label.Text='Não foi possível alterar o componente. Feche outras janelas do painel e confira a pasta da instalação.'
        }
    })
    $win.Add_Closing({param($s,$e)
        if($script:rtxTask.job){$e.Cancel=$true;$script:rtxTask.state.cancel=$true}
    })
    $win.Add_Closed({$script:rtxTimer.Stop()})
}
