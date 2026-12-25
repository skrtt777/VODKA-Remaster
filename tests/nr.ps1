# Offline. -Arquivo usa um ZIP já baixado. Nenhuma DLL é carregada.
param([string]$Arquivo)
$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
foreach($n in 'Transacao','CompatRTX','CompatNR','Graficos'){. "$repo\$n.ps1"}
function Check($ok,[string]$reason){if(!$ok){throw $reason}}
function Check-Failure([scriptblock]$test,[string]$reason){$failed=$false;try{& $test}catch{$failed=$true};Check $failed $reason}
$base=Join-Path ([IO.Path]::GetTempPath()) ('DV-NR-'+[guid]::NewGuid().ToString('N'))
$g40='NVIDIA GeForce RTX 4090'
try{
    [void][IO.Directory]::CreateDirectory($base)
    foreach($n in 'NVIDIA GeForce RTX 2060','NVIDIA GeForce RTX 3060','NVIDIA GeForce RTX 3080 Ti','NVIDIA GeForce RTX 4060 Laptop GPU',$g40){
        $m=Get-NrModel $n;Check ($m -and !$m.signed -and $m.folder -eq 'runtime/dlss-nr-compat') "Rota errada $n"}
    foreach($n in 'NVIDIA GeForce RTX 5060','NVIDIA GeForce RTX 5090'){$m=Get-NrModel $n;Check ($m.signed -and $m.folder -eq 'runtime/dlss') "Rota errada $n"}
    foreach($n in 'AMD Radeon RX 7600','NVIDIA GeForce GTX 1660','NVIDIA RTX 4000 Ada Generation','Intel UHD',''){Check (!(Get-NrModel $n)) "Placa indevida $n"}
    Check ((Test-NrDriver '32.0.16.2147') -and (Test-NrDriver '32.0.16.1088') -and !(Test-NrDriver '32.0.16.1087') -and !(Test-NrDriver '32.0.15.9999') -and (Test-NrDriver 'desconhecido')) 'Driver'
    Check (!(Test-NrFile $base $g40) -and !(Get-OptionalGraphics $g40 $base).neural_rendering) 'Pronto sem arquivo'
    $dll=Get-NrPath $base $g40
    [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($dll))
    [IO.File]::WriteAllText($dll,'x');Check (!(Test-NrFile $base $g40)) 'Arquivo pequeno aceito'
    $f=[IO.File]::Create($dll);$f.SetLength((Get-NrModel $g40).length);$f.Dispose()
    Check (!(Test-NrFile $base $g40)) 'Arquivo falso do mesmo tamanho aceito'
    [IO.File]::Delete($dll)
    [IO.File]::WriteAllText("$base\ruim.zip",'x')
    Check-Failure {Expand-NrArchive "$base\ruim.zip" $dll (Get-NrModel $g40)} 'ZIP sem integridade'
    Check (![IO.File]::Exists($dll)) 'Gravação antes da conferência'
    if($Arquivo){
        Copy-Item "$repo\Transacao.ps1","$repo\CompatRTX.ps1","$repo\CompatNR.ps1" $base
        # Instalação completa com o download trocado pelo arquivo local.
        function Read-RtxArchive($path,$state,$pkg){[IO.File]::Copy($Arquivo,$path)}
        foreach($gpu in $g40,'NVIDIA GeForce RTX 5090'){
            $state=[hashtable]::Synchronized(@{percent=0;cancel=$false;gpu=$gpu})
            if(Get-Process vodka,Painel -ErrorAction SilentlyContinue){throw 'Feche o jogo para este teste.'}
            Install-NrPackage $base $state
            Check ((Test-NrFile $base $gpu) -and $state.percent -eq 100 -and (Get-OptionalGraphics $gpu $base).neural_rendering) "Instalação $gpu"
        }
        Check (!@(Get-ChildItem "$base\Componentes\NR" -File).Count) 'Temporário abandonado'
        'Instalação das duas rotas, conferência e limpeza OK.'
    }
    'DLSS 5: placa, driver, recusa de arquivo falso OK'
}finally{
    if([IO.Path]::GetFileName($base) -match '^DV-NR-[0-9a-f]{32}$' -and [IO.Directory]::Exists($base)){Remove-Item -LiteralPath $base -Recurse -Force}
}
