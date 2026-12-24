# Offline por padrão. -Arquivo usa um ZIP já baixado. Nenhuma DLL é carregada.
param([string]$Arquivo,[switch]$Online)
$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
foreach($n in 'Transacao','Graficos','CompatRTX','CompatMFG'){. "$repo\$n.ps1"}
function Check($ok,[string]$reason){if(!$ok){throw $reason}}
function Check-Failure([scriptblock]$test,[string]$reason){$failed=$false;try{& $test}catch{$failed=$true};Check $failed $reason}
$base=Join-Path ([IO.Path]::GetTempPath()) ('DV-MFG-'+[guid]::NewGuid().ToString('N'))
try{
    [void][IO.Directory]::CreateDirectory($base)
    $g30='NVIDIA GeForce RTX 3060';$g40='NVIDIA GeForce RTX 4090'
    $auto=@{upscaler='dlss';frame_generator='default';frame_generation='2x'}
    foreach($n in 'NVIDIA GeForce RTX 2060','NVIDIA GeForce RTX 3060 Laptop GPU',$g30,$g40){Check (Test-MfgGpu $n) $n}
    foreach($n in 'AMD Radeon RX 7600','NVIDIA GeForce RTX 5090','NVIDIA GeForce GTX 1660','NVIDIA RTX 4000 Ada Generation','Intel UHD',''){Check (!(Test-MfgGpu $n)) "Placa indevida $n"}
    Check (!(Test-MfgEnabled $base) -and !(Get-MfgLaunch $base $g30 $auto)) 'Ativação sem escolha'
    Check-Failure {Set-MfgSelection $base $true} 'Ativação sem arquivo'
    Check ((Get-MfgNotice $true) -match 'GitHub recebe seu IP' -and (Get-MfgNotice $false) -match 'assinatura digital') 'Aviso incompleto'
    foreach($t in '',"[A]`r`nx=1`r`n","[Overlay]`r`nk=2`r`n[B]`r`ny=3`r`n","[Overlay]`r`nFirstLaunchMenuShown=0`r`nk=2`r`n"){
        [IO.File]::WriteAllText("$base\RTX40MFG-UI.ini",$t)
        Set-MfgMenuSeen $base;$a=[IO.File]::ReadAllText("$base\RTX40MFG-UI.ini");Set-MfgMenuSeen $base
        Check ($a -match '\[Overlay\]\r\nFirstLaunchMenuShown=1\r\n' -and ([regex]::Matches($a,'FirstLaunchMenuShown')).Count -eq 1 -and ([regex]::Matches($a,'\[Overlay\]')).Count -eq 1) 'Menu inicial'
        foreach($k in [regex]::Matches($t,'(?m)^[kxy]=\d')){Check $a.Contains($k.Value) 'Ajuste do componente perdido'}
        Check ($a -ceq [IO.File]::ReadAllText("$base\RTX40MFG-UI.ini")) 'Regravação sem mudança'
    }
    $dll=Get-MfgPath $base
    [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($dll))
    [IO.File]::WriteAllText("$base\ruim.zip",'x')
    Check-Failure {Expand-MfgArchive "$base\ruim.zip" $dll} 'ZIP sem integridade'
    Check (![IO.File]::Exists($dll)) 'Gravação antes da conferência'
    if($Online){
        Copy-Item "$repo\Transacao.ps1","$repo\CompatRTX.ps1","$repo\CompatMFG.ps1" $base
        $job=[PowerShell]::Create();$st=[hashtable]::Synchronized(@{percent=0;cancel=$false})
        try{
            [void]$job.AddCommand("$base\CompatMFG.ps1").AddParameter('InstalarMFG',$st)
            $r=$job.EndInvoke($job.BeginInvoke())
            if($job.HadErrors){throw $job.Streams.Error[0]}
            Check ($r.Count -eq 1 -and $r[0] -ceq 'ok' -and $st.percent -eq 100) 'Instalação em segundo plano'
        }finally{$job.Dispose()}
        Check (!@(Get-ChildItem "$base\Componentes\MFG" -Filter *.tmp).Count) 'Temporário abandonado'
    }elseif($Arquivo){Expand-MfgArchive (Resolve-Path -LiteralPath $Arquivo).Path $dll;Set-MfgSelection $base $true}
    if($Online -or $Arquivo){
        Check ((Test-MfgEnabled $base) -and (Test-MfgFile $base)) 'Ativação'
        foreach($gpu in 'NVIDIA GeForce RTX 2060',$g30,$g40,'NVIDIA GeForce RTX 5090','AMD Radeon RX 7600'){foreach($up in 'dlss','fsr'){foreach($gen in 'dlss','default','fsr'){foreach($l in 'off','2x','3x','4x'){
            $want=$up -eq 'dlss' -and (($l -eq '2x' -and $gen -in 'dlss','default' -and $gpu -match '2060|3060') -or ($l -in '3x','4x' -and $gen -eq 'dlss' -and $gpu -match '3060|4090'))
            $x=Get-MfgLaunch $base $gpu @{upscaler=$up;frame_generator=$gen;frame_generation=$l}
            Check ([bool]$x -eq $want) "$gpu $up $gen $l"
            if($x){Check ($x.Count -eq 1 -and $x.LARP_MFG_UNLOCKER -ceq $dll) 'Variável'}
        }}}}
        # Exclusão mútua com o componente RTX, com arquivos simulados.
        $id=[guid]::NewGuid().ToString('N')
        function Test-RtxFiles([string]$folder){return $true}
        Set-RtxSelection $base $id $true
        Check (!(Test-MfgEnabled $base) -and (Get-RtxSelection $base).enabled) 'RTX desativa MFG'
        Set-MfgSelection $base $true
        Check ((Test-MfgEnabled $base) -and !(Get-RtxSelection $base).enabled) 'MFG desativa RTX'
        [IO.File]::AppendAllText($dll,'x')
        Check (!(Get-MfgLaunch $base $g30 $auto 3>$null)) 'DLL alterada aceita'
        Check-Failure {Set-MfgSelection $base $true} 'Reativação após alteração'
        'Pacote, combinações, exclusão mútua e adulteração OK. Nenhuma DLL carregada.'
    }
    'Universal MFG: placa, aviso, escolha local e menu inicial OK'
}finally{
    if([IO.Path]::GetFileName($base) -match '^DV-MFG-[0-9a-f]{32}$' -and [IO.Directory]::Exists($base)){Remove-Item -LiteralPath $base -Recurse -Force}
}
