$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
. "$repo\Transacao.ps1"
. "$repo\Pacotes.ps1"
. "$repo\Catalogo.ps1"
function Check($ok,[string]$label){if(!$ok){throw $label}}
function Reject([scriptblock]$action,[string]$label){try{& $action}catch{return};throw "Aceitou $label"}
$base=Join-Path ([IO.Path]::GetTempPath()) ('DV-Themes-'+[guid]::NewGuid().ToString('N'))
try{
    [void][IO.Directory]::CreateDirectory($base)
    $version=[IO.File]::ReadAllText("$repo\versao.txt").Trim()
    $cyan=Read-DataMod "$repo\Pacotes\dimas-ciano\1.0.0" $version
    $diag=Read-DataMod "$repo\Pacotes\dimas-telemetria\1.0.0" $version
    $zip="$base\tema.zip"
    foreach($color in 'ff3190','000000','FFFFFF','1B89DE'){
        Export-ColorMod $color $zip
        $hash=Get-LocalHash $zip
        Export-ColorMod $color $zip
        Check ((Get-LocalHash $zip) -ceq $hash) 'ZIP reproduzível'
        $custom=Expand-DataPackage $zip "$base\$color" $version
        Check ($custom.Id -ceq ('tema-'+$color.ToLowerInvariant()) -and $custom.Data.hudTheme -ceq ('#'+$color.ToUpperInvariant())) 'Cor do manifesto'
        Reject {Resolve-ModOrder @($cyan,$custom)} 'dois temas'
        Check (@(Resolve-ModOrder @($diag,$custom)).Count -eq 2) 'Tema com diagnóstico'
    }
    Reject {Export-ColorMod '1234567' $zip} 'cor longa'
    Reject {Export-ColorMod 'ZABCDE' $zip} 'cor inválida'
    Reject {Export-ColorMod 'ffeecc' "$base\teste.exe"} 'extensão incorreta'
    'Criação de ZIP, RGB, validação, conflito e combinação de temas OK'
}finally{
    if([IO.Directory]::Exists($base) -and [IO.Path]::GetDirectoryName($base) -eq [IO.Path]::GetTempPath().TrimEnd('\') -and [IO.Path]::GetFileName($base) -match '^DV-Themes-[0-9a-f]{32}$'){Remove-Item -LiteralPath $base -Recurse -Force}
}
