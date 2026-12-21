# Funções compartilhadas entre a consulta assíncrona, o menu e os testes.
function Select-GraphicsCard($cards,[string]$previous) {
    $physical=@($cards | Where-Object { $_.Name -and $_.Name -notmatch 'Virtual|Remote Display|Basic (Render|Display)|Mirror Driver|Parsec|Indirect Display' })
    $matched=$physical | Where-Object Name -eq $previous | Select-Object -First 1
    if($matched){return $matched}
    $physical | Sort-Object @{Expression={if($_.Name -match 'GeForce|Radeon.*RX\s*\d|Arc.*[AB]\d'){1}else{0}};Descending=$true},
        @{Expression={[double]$_.VRAM};Descending=$true},Name | Select-Object -First 1
}
function Get-GraphicsInfo([string]$base) {
    $adapters=@(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue)
    $registry=@(Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}' -ErrorAction SilentlyContinue | Get-ItemProperty -ErrorAction SilentlyContinue)
    $cards=@(foreach($a in $adapters){
        if($a.ConfigManagerErrorCode -and $a.ConfigManagerErrorCode -ne 0){continue}
        $key=$registry | Where-Object DriverDesc -eq $a.Name | Select-Object -First 1
        $bytes=$key.'HardwareInformation.qwMemorySize'
        $vram=if($bytes){[math]::Round($bytes/1GB,1)}else{0}
        $card=[pscustomobject]@{Name=$a.Name;VRAM=$vram;Driver=$a.DriverVersion;Screen=if($a.CurrentHorizontalResolution){"$($a.CurrentHorizontalResolution) × $($a.CurrentVerticalResolution) · $($a.CurrentRefreshRate) Hz"}else{''}}
        if(Select-GraphicsCard @($card) ''){$card}
    })
    $previous=''
    $log=Join-Path $base 'jogo.log'
    if([IO.File]::Exists($log)){
        $row=Get-Content -LiteralPath $log -Encoding UTF8 -TotalCount 600 -ErrorAction SilentlyContinue | Select-String 'selected hardware adapter name=(.+?) luid=' | Select-Object -First 1
        if($row){$previous=$row.Matches[0].Groups[1].Value}
    }
    $gpu=Select-GraphicsCard $cards $previous
    [pscustomobject]@{GPU=$gpu;Cards=$cards;Confirmed=[bool]($gpu -and $gpu.Name -eq $previous);Previous=$previous}
}
function Get-InitialGraphics([string]$name,[string]$base=$PSScriptRoot) {
    # FG is opt-in until a session demonstrates stable base frames on this machine.
    $rtx=$name -match 'NVIDIA.*RTX'
    $fsr=[IO.File]::Exists("$base\AMD\amd_fidelityfx_upscaler_dx12.dll") -and [IO.File]::Exists("$base\AMD\amd_fidelityfx_loader_dx12.dll")
    if($rtx -and [IO.File]::Exists("$base\runtime\dlss\nvngx_dlss.dll")){return @{Scale=0;Generation=1}}
    if($name -and $fsr){return @{Scale=6;Generation=1}}
    return @{Scale=4;Generation=1}
}
function Get-OptionalGraphics([string]$name,[string]$base=$PSScriptRoot) {
    # The optional libraries are not redistributed. Accept only the specific NVIDIA releases checked by this build.
    $pins=@{
        neural_rendering=@('nvngx_dlssnr.dll','2bc19bc09a7b89dd44f73e2ac0108fcc586e2154bdd0830f242f4f040e28789f')
        ray_reconstruction=@('nvngx_dlssd.dll','b49435ae346f227feafe7bbe937d88277ea0ee7323975ec06488f377fdb46cee')
        frame_warp=@('nvngx_latewarp.dll','4cd075c1602458f731480db39c8c84965fb15c36e77c5ecc3304a6c199a893d2')
    }
    $ready=@{}
    foreach($k in $pins.Keys){
        $ready[$k]=$false
        if($name -notmatch 'NVIDIA.*RTX' -or ($k -eq 'neural_rendering' -and $name -notmatch 'RTX\s*50\d\d')){continue}
        $file=Join-Path "$base\runtime\dlss" $pins[$k][0]
        if(![IO.File]::Exists($file)){continue}
        try{
            if((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $pins[$k][1]){continue}
            $signature=Get-AuthenticodeSignature -LiteralPath $file
            $ready[$k]=$signature.Status -eq 'Valid' -and $signature.SignerCertificate.Subject -match '(^|, )O=NVIDIA Corporation(,|$)'
        }catch{$ready[$k]=$false}
    }
    return $ready
}
function Get-GraphicsIssue($o,[string]$gpu,$ini,[string]$base=$PSScriptRoot) {
    $scale=if($o.Scale -eq 5){$ini.upscaler}elseif($o.Scale -eq 4){'off'}elseif($o.Scale -in 6,7,8,9,12,13){'fsr'}else{'dlss'}
    $fgOn=if($o.Generation -eq 2){$ini.frame_generation -in '2x','3x','4x'}else{$o.Generation -in 0,3,4,5}
    $fgType=if($o.Generation -eq 2){$ini.frame_generator}elseif($o.Generation -eq 3){'fsr'}else{'dlss'}
    if($fgOn -and $scale -eq 'off'){return 'Escolha uma qualidade de imagem ou desligue a geração de quadros.'}
    if($scale -eq 'dlss'){
        if($gpu -and $gpu -notmatch 'NVIDIA.*RTX'){return 'DLSS requer uma GeForce RTX. Use AMD FSR ou desligue o ampliador.'}
        if(![IO.File]::Exists("$base\runtime\dlss\nvngx_dlss.dll")){return 'DLL de DLSS ausente. Use FSR ou reinstale o painel.'}
    }
    if($fgOn -and $fgType -eq 'dlss'){
        if($gpu -and $gpu -notmatch 'RTX\s*(40|50)\d{2}'){return 'Este perfil de geração DLSS requer RTX 40 ou 50. Use FSR 2× ou desligue a geração.'}
        if(($o.Generation -in 4,5 -or ($o.Generation -eq 2 -and $ini.frame_generation -in '3x','4x')) -and $gpu -notmatch 'RTX\s*50\d\d'){return 'Este multiplicador exige uma RTX 50. Escolha 2× ou desligue a geração.'}
        foreach($dll in 'nvngx_dlssg.dll','sl.interposer.dll','sl.dlss_g.dll','sl.common.dll'){
            if(![IO.File]::Exists("$base\runtime\streamline\$dll")){return "Falta $dll. Desligue a geração DLSS ou reinstale."}
        }
    }
    if($scale -eq 'fsr' -or ($fgOn -and $fgType -eq 'fsr')){
        $folder=if([IO.File]::Exists("$base\AMD\amd_fidelityfx_loader_dx12.dll")){"$base\AMD"}else{"$base\runtime\fsr"}
        foreach($lib in 'loader','upscaler','framegeneration'){
            if($lib -eq 'framegeneration' -and !($fgOn -and $fgType -eq 'fsr')){continue}
            if(![IO.File]::Exists("$folder\amd_fidelityfx_$($lib)_dx12.dll")){return "Falta AMD FidelityFX ($lib). Desligue o recurso ou reinstale."}
        }
        if($fgType -eq 'fsr' -and $fgOn -and $o.Generation -eq 2 -and $ini.frame_generation -in '3x','4x'){return 'A geração FSR deste motor usa 2×.'}
    }
}
function Get-SessionPlan([string]$kind,[string]$gpu,[string]$base=$PSScriptRoot) {
    $p=Get-InitialGraphics $gpu $base
    $o=[ordered]@{Campaign=0;ConsoleModel='series-s';Resolution=2;Frames=0;Scale=$p.Scale;Generation=1;Display=0;Engine=1;Record=$true;SkipMods=$true}
    switch($kind){
        'base' {$o.Scale=4}
        'safe' {$o.Scale=4;$o.Display=2;$o.Frames=3}
        'recommended' {$o.Frames=2;$o.Record=$false}
        'quality' {}
        'fg' {
            if($p.Scale -eq 4){throw 'Ampliador indisponível.'}
            $o.Generation=if($p.Scale -eq 0 -and $gpu -match 'RTX\s*(40|50)\d\d'){0}else{3}
        }
        default {throw 'Teste desconhecido.'}
    }
    return $o
}
