# Offline por padrão. -Arquivo permite repetir a verificação sem executar as DLLs.
param([string]$Arquivo,[switch]$Online)
$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
. "$repo\Transacao.ps1"
. "$repo\Graficos.ps1"
. "$repo\CompatRTX.ps1"
function Check($ok,[string]$reason){if(!$ok){throw $reason}}
function Check-Failure([scriptblock]$test,[string]$reason){
    $failed=$false
    try{& $test}catch{$failed=$true}
    Check $failed $reason
}
$base=Join-Path ([IO.Path]::GetTempPath()) ('DV-RTX-'+[guid]::NewGuid().ToString('N'))
try{
    [void][IO.Directory]::CreateDirectory($base)
    $profileFile=Get-LocalPath $base 'Componentes/NVIDIA/perfil.txt'
    Check ((Get-NvidiaProfileOption $base) -ceq '1' -and ![IO.File]::Exists($profileFile)) 'A consulta não deve alterar o perfil local'
    foreach($value in '0','1','extra',' ',''){
        Write-LocalText $profileFile $value
        Check (((Get-NvidiaProfileOption $base) -ceq '1') -eq ($value -ceq '1')) 'Ajuste de memória local'
    }
    $pkg=Get-RtxPackage
    $name='NVIDIA GeForce RTX 3060 Ti'
    $id=[guid]::NewGuid().ToString('N')
    $target=Get-LocalPath $base "Componentes/RTX/$id"
    $file=Get-LocalPath $base 'Componentes/RTX/escolha.txt'
    $auto=@{upscaler='dlss';frame_generator='default';frame_generation='2x'}
    $state=@{percent=0;cancel=$false}
    Check ((Test-OldRtxDriver '576.01') -and (Test-OldRtxDriver '32.0.15.7999') -and !(Test-OldRtxDriver '580.00') -and !(Test-OldRtxDriver '32.0.15.8000') -and !(Test-OldRtxDriver '32.0.16.2147') -and !(Test-OldRtxDriver '—')) 'Interpretação do driver NVIDIA'
    Check (!(Get-RtxLaunch $base $name $auto) -and ![IO.File]::Exists($file)) 'Ativação sem escolha local'
    Check ($pkg.url.StartsWith('https://github.com/sdli1995/dlssg_for_sm86/releases/download/') -and $pkg.files.Count -eq 6 -and $pkg.length -eq 145644848L) 'Pacote inesperado'
    Check ((Get-RtxNotice $true) -match 'GitHub.*IP' -and (Get-RtxNotice $false) -match 'certificados' -and (Get-RtxNotice $true) -match 'campanha local') 'Confirmação incompleta'
    foreach($line in '0.4.3-bugfix2|on|../outro',"$($pkg.version)|ON|$id","$($pkg.version)|on|$id ","$($pkg.version)|on|$id`n",'on',''){
        Write-LocalText $file $line
        Check-Failure {Get-RtxSelection $base} 'Marcador aceito sem conferência'
    }
    Write-LocalText $file "0.0.0|on|$id"
    Check (!(Get-RtxSelection $base)) 'Componente de outra revisão'
    [void][IO.Directory]::CreateDirectory($target)
    $bad=Join-Path $base 'invalid.zip'
    [IO.File]::WriteAllText($bad,'invalid')
    Check-Failure {Expand-RtxArchive $bad $target $state} 'Arquivo sem integridade'
    Check (![IO.Directory]::GetFileSystemEntries($target).Count) 'Gravação antes da validação'
    Check-Failure {Set-RtxSelection $base $id $true} 'Habilitar componente incompleto'
    Check-Failure {Set-RtxSelection $base '..\inválido' $true} 'Destino externo'
    $state.cancel=$true
    Check-Failure {Read-RtxArchive (Join-Path $base 'cancelado.zip') $state} 'Cancelamento antes da rede'
    Check (![IO.File]::Exists((Join-Path $base 'cancelado.zip'))) 'Cancelamento deixou arquivo'
    $state.cancel=$false
    if($Online){
        if(Get-Process vodka,Painel -ErrorAction SilentlyContinue){throw 'Feche o jogo antes do teste online.'}
        Copy-Item "$repo\Transacao.ps1","$repo\CompatRTX.ps1" $base
        $job=[PowerShell]::Create()
        $progress=[hashtable]::Synchronized(@{percent=0;cancel=$false})
        try{
            [void]$job.AddCommand("$base\CompatRTX.ps1").AddParameter('InstalarRTX',$progress)
            $handle=$job.BeginInvoke()
            $result=$job.EndInvoke($handle)
            if($job.HadErrors){throw $job.Streams.Error[0]}
            Check ($result.Count -eq 1 -and $result[0] -ceq 'ok' -and $progress.percent -eq 100) 'Execução em segundo plano'
        }finally{$job.Dispose()}
        $selected=Get-RtxSelection $base
        $target=$selected.path;$id=$selected.id
        Check ($selected.enabled -and (Test-RtxFiles $target)) 'Falha após baixar'
        Check (!@(Get-ChildItem -LiteralPath (Split-Path $target) -Filter '*.tmp').Count) 'Pacote temporário abandonado'
    }elseif($Arquivo){
        Expand-RtxArchive (Resolve-Path -LiteralPath $Arquivo).Path $target $state
        Set-RtxSelection $base $id $true
    }
    if($Online -or $Arquivo){
        Check (!(Get-RtxLaunch $base $name $auto '32.0.15.7918')) 'Driver abaixo de R580'
        foreach($model in 'AMD Radeon RX 7600','NVIDIA GeForce RTX 4090','NVIDIA GeForce RTX 5080','Intel UHD','NVIDIA RTX 3000 Ada Generation',''){
            Check (!(Get-RtxLaunch $base $model $auto)) "Extensão indevida em $model"
        }
        foreach($variant in 'fsr','dlss','default'){
            foreach($level in 'off','default','2x','3x','4x'){
                $cfg=@{upscaler='dlss';frame_generator=$variant;frame_generation=$level}
                $wanted=($level -eq '2x' -and $variant -in 'default','dlss') -or ($level -in '3x','4x' -and $variant -eq 'dlss')
                if($level -in '3x','4x'){
                    Check (!(Get-RtxLaunch $base 'NVIDIA GeForce RTX 2060' $cfg)) '3×/4× fora da RTX 20'
                    Check (!(Get-RtxLaunch $base 'NVIDIA GeForce RTX 4090' $cfg)) 'RTX 40 usa apenas o runtime normal'
                }
                $launch=Get-RtxLaunch $base $name $cfg
                Check ([bool]$launch -eq $wanted) "Geração indevida em $variant $level"
                if($launch){Check ($launch.LARP_DLSS_INT8 -ceq 'fg-only' -and $launch.LARP_DLSS_INT8_DIR -ceq $target -and $launch.LARP_DLSS_INT8_FG -ceq '1') 'Modo de lançamento'}
            }
        }
        Check (!(Get-RtxLaunch $base $name @{upscaler='fsr';frame_generator='default';frame_generation='2x'})) 'Sem DLSS na imagem'
        Set-RtxSelection $base $id $false
        Check (!(Get-RtxLaunch $base $name $auto)) 'Desativação do componente'
        Set-RtxSelection $base $id $true
        Check ((Get-RtxLaunch $base $name $auto).LARP_DLSS_INT8_DIR -ceq $target) 'Reativação local'
        $foreign=Join-Path $target 'extra.dll'
        [IO.File]::WriteAllText($foreign,'test')
        Check (!(Test-RtxFiles $target)) 'Arquivo sem registro aceito'
        [IO.File]::Delete($foreign)
        $part=Get-LocalPath $target 'dlssg_sm86.dll'
        [IO.File]::AppendAllText($part,'test')
        Check (!(Get-RtxLaunch $base $name $auto 3>$null)) 'Arquivo modificado habilitado'
        Check-Failure {Set-RtxSelection $base $id $true} 'Reativação após adulteração'
        'Conferência das quatro DLLs e das licenças, placa, seleção, reativação e rejeição de alterações OK. Nenhuma DLL carregada.'
    }
    'Permissão, privacidade, cancelamento e seleção local das RTX 20 e 30 OK'
}finally{
    $root=[IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\')
    $full=[IO.Path]::GetFullPath($base)
    if([IO.Directory]::Exists($full) -and [IO.Path]::GetDirectoryName($full) -eq $root -and [IO.Path]::GetFileName($full) -match '^DV-RTX-[0-9a-f]{32}$'){
        Remove-Item -LiteralPath $full -Recurse -Force
    }
}
