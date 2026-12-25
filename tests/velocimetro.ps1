$ErrorActionPreference='Stop'
. "$PSScriptRoot\..\Diagnostico.ps1"
$f=[IO.Path]::GetTempFileName()
try{
    $antes='INFO vodka: iniciado'
    $add="INFO larp_game::prompts::hook: HUD meter: gauge added to the title's HUD movie host=0"
    $no='WARN larp_game::prompts::hook: HUD meter: this movie does not take the gauge; it stays as it was host=0'
    $run="INFO larp_game::prompts::meter: HUD meter: running inside the title's HUD host=WantedStars"
    foreach($c in @('sem-hud',@($antes)),@('adicionado',@($antes,$add,$no)),@('recusado',@($antes,$no)),@('funcionou',@($antes,$add,$run))){
        [IO.File]::WriteAllLines($f,[string[]]$c[1])
        $r=Get-HudMeterReport $f
        if($r -cne $c[0]){throw "Esperado $($c[0]), veio $r"}
    }
    'Relato do velocímetro no HUD OK'
}finally{Remove-Item -LiteralPath $f}
