param([switch]$Capturas,[ValidateSet('AMD Radeon RX 7600','NVIDIA GeForce RTX 4090','NVIDIA GeForce RTX 3060','NVIDIA GeForce RTX 5090')][string]$SimularPlaca)
$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
$base=Join-Path ([IO.Path]::GetTempPath()) ('DV-WPF-'+[guid]::NewGuid().ToString('N'))
try{
    foreach($dir in 'runtime\data\7952987A\saves','runtime\streamline','runtime\dlss','resultados','AMD','Mods','Padrao'){
        [void][IO.Directory]::CreateDirectory("$base\$dir")
    }
    Copy-Item "$repo\Padrao\settings.ini" "$base\runtime\data\7952987A\settings.ini"
    Copy-Item "$repo\Padrao\settings.ini" "$base\Padrao\settings.ini"
    Copy-Item "$repo\Padrao\bindings.ini" "$base\runtime\bindings.ini"
    Copy-Item "$repo\Padrao\bindings.ini" "$base\Padrao\bindings.ini"
    Copy-Item "$repo\Pacotes" $base -Recurse
    foreach($file in 'AMD\amd_fidelityfx_loader_dx12.dll','AMD\amd_fidelityfx_upscaler_dx12.dll','AMD\amd_fidelityfx_framegeneration_dx12.dll','runtime\dlss\nvngx_dlss.dll','runtime\streamline\nvngx_dlssg.dll','runtime\streamline\sl.interposer.dll','runtime\streamline\sl.common.dll','runtime\streamline\sl.dlss_g.dll','dummy.exe'){
        [IO.File]::WriteAllText("$base\$file",'fixture')
    }
    [IO.File]::WriteAllText("$base\jogo.txt","$base\dummy.exe")
    [IO.File]::WriteAllText("$base\preferencias.json",'{invalido')
    Copy-Item "$repo\*.ps1","$repo\opcoes.json","$repo\versao.txt","$repo\tema.png","$repo\logo.ico","$repo\logo.png","$repo\assinatura.pub","$repo\Ler-resumos.html" $base
    $menu=[IO.File]::ReadAllText("$base\Menu.ps1").Replace("`r`n","`n")
    $marker="    Set-Motion `$true`n    if(`$win.FindName('Dust')"
    $menu=$menu.Replace("`r`n","`n")
    if(!$menu.Contains($marker)){throw 'Local do teste alterado'}
    $test=[IO.File]::ReadAllText("$repo\tests\interface.ps1")
    if($SimularPlaca){
        # Só navegação e textos do guia. Sem executar o motor ou gravar opções.
        $line='$script:graphics=Get-GraphicsInfo $PSScriptRoot'
        if(!$menu.Contains($line)){throw 'Consulta de placa mudou'}
        $vram=switch -Regex ($SimularPlaca){'7600'{8}'3060'{12}'4090'{24}'5090'{32}}
        $menu=$menu.Replace($line,"`$script:graphics=@{GPU=@{Name='$SimularPlaca';Driver='Simulação';VRAM=$vram;Screen='2560 × 1440 · 170 Hz'};Cards=@();Confirmed=`$false}")
        $startGuide=$test.IndexOf("SimulateClick 'GuideTab'")
        $test=$test.Substring(0,$test.IndexOf('Check $script:profileInvalid'))+$test.Substring($startGuide,$test.IndexOf('$beforeSave=')-$startGuide)
    }
    # O jogo de verdade pode estar aberto neste PC: a cópia de teste não o enxerga.
    $first=$menu.IndexOf("`n")+1
    $menu=$menu.Insert($first,"function Get-Process{`$list=@(`$args);if(`$list.Count -and !(@(`$list[0])|Where-Object {`$_ -notin 'vodka','Painel'})){return};Microsoft.PowerShell.Management\Get-Process @args}`n")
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
