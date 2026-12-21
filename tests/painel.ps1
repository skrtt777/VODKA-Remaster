param([switch]$Capturas)
$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
$base=Join-Path ([IO.Path]::GetTempPath()) ('DV-WPF-'+[guid]::NewGuid().ToString('N'))
try{
    foreach($dir in 'runtime\data\7952987A\saves','runtime\streamline','runtime\dlss','resultados','AMD','Mods','Padrao'){
        [void][IO.Directory]::CreateDirectory("$base\$dir")
    }
    Copy-Item "$repo\Padrao\settings.ini" "$base\runtime\data\7952987A\settings.ini"
    Copy-Item "$repo\Padrao\settings.ini" "$base\Padrao\settings.ini"
    Copy-Item "$repo\Pacotes" $base -Recurse
    foreach($file in 'AMD\amd_fidelityfx_loader_dx12.dll','AMD\amd_fidelityfx_upscaler_dx12.dll','AMD\amd_fidelityfx_framegeneration_dx12.dll','runtime\dlss\nvngx_dlss.dll','runtime\streamline\nvngx_dlssg.dll','runtime\streamline\sl.interposer.dll','runtime\streamline\sl.common.dll','runtime\streamline\sl.dlss_g.dll','dummy.exe'){
        [IO.File]::WriteAllText("$base\$file",'fixture')
    }
    [IO.File]::WriteAllText("$base\jogo.txt","$base\dummy.exe")
    [IO.File]::WriteAllText("$base\preferencias.json",'{invalido')
    Copy-Item "$repo\*.ps1","$repo\opcoes.json","$repo\versao.txt","$repo\tema.png","$repo\logo.ico","$repo\logo.png","$repo\assinatura.pub" $base
    $menu=[IO.File]::ReadAllText("$base\Menu.ps1")
    $marker="    Set-Motion `$true`n    if(`$win.FindName('Dust')"
    $menu=$menu.Replace("`r`n","`n")
    if(!$menu.Contains($marker)){throw 'Local do teste alterado'}
    $test=[IO.File]::ReadAllText("$repo\tests\interface.ps1")
    $menu=$menu.Replace($marker,$test+"`n"+$marker)
    [IO.File]::WriteAllText("$base\Menu.ps1",$menu,[Text.UTF8Encoding]::new($true))
    & "$base\Menu.ps1" -Teste
    if($Capturas){
        $out=Join-Path ([IO.Path]::GetTempPath()) 'Dimas-Testes-Painel'
        [void][IO.Directory]::CreateDirectory($out)
        Copy-Item "$base\tela-*.png" $out
        $out
    }
}finally{
    if([IO.Directory]::Exists($base) -and [IO.Path]::GetFileName($base) -match '^DV-WPF-[0-9a-f]{32}$'){Remove-Item -LiteralPath $base -Recurse -Force}
}
