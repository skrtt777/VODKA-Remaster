# Funções compartilhadas entre a consulta assíncrona, o menu e os testes.
function Test-SdlComponent([string]$runtimeDir){
    try{
        $folder=Join-Path $runtimeDir 'sdl3'
        $file=Join-Path $folder 'SDL3.dll'
        if(![IO.File]::Exists($file)){return $false}
        foreach($path in $folder,$file){
            if([IO.File]::GetAttributes($path) -band [IO.FileAttributes]::ReparsePoint){return $false}
        }
        return (Get-FileHash -LiteralPath $file -ErrorAction Stop).Hash -eq '66844F10251CC1C10619ED5D8E4E3224F564900EE6D69BA87D63DE782ADDAE40'
    }catch{return $false}
}
# Consulta local e opcional. Nunca procurar o executável no PATH ou na pasta do jogo.
function Read-NvidiaRecoveryRows {
    $process=$null
    try{
        $system=[Environment]::SystemDirectory
        $file=[IO.Path]::Combine($system,'nvidia-smi.exe')
        if(![IO.File]::Exists($file) -or ([IO.File]::GetAttributes($file) -band [IO.FileAttributes]::ReparsePoint)){return}
        $version=[Diagnostics.FileVersionInfo]::GetVersionInfo($file)
        if($version.CompanyName -ne 'NVIDIA Corporation' -or $version.ProductName -notmatch '^NVIDIA-SMI\b'){return}
        $info=[Diagnostics.ProcessStartInfo]::new()
        $info.FileName=$file
        $info.WorkingDirectory=$system
        $info.Arguments='--query-gpu=name,gpu_recovery_action --format=csv,noheader,nounits'
        $info.UseShellExecute=$false
        $info.CreateNoWindow=$true
        $info.RedirectStandardOutput=$true
        $info.RedirectStandardError=$true
        $process=[Diagnostics.Process]::Start($info)
        $output=$process.StandardOutput.ReadToEndAsync()
        $errors=$process.StandardError.ReadToEndAsync()
        if(!$process.WaitForExit(1500)){
            $process.Kill()
            return
        }
        if($process.ExitCode -ne 0 -or !$output.Wait(100) -or !$errors.Wait(100) -or $errors.Result.Trim()){return}
        return $output.Result -split '\r?\n'
    }catch{return}
    finally{if($process){$process.Dispose()}}
}
function Get-NvidiaRecoveryAction($graphics){
    $name=([string]$graphics.GPU.Name).Trim()
    if($name -notmatch '^NVIDIA\s' -or $graphics.GPU.Driver -eq 'Simulação'){return}
    $cards=@($graphics.Cards | Where-Object {$_.Name})
    if($cards.Count -gt 1 -and (!$graphics.Confirmed -or @($cards | Where-Object Name -eq $name).Count -ne 1)){return}
    $states=@(foreach($row in Read-NvidiaRecoveryRows){
        if([string]::IsNullOrWhiteSpace($row)){continue}
        if($row -notmatch '^\s*([^,]+),\s*([^,]+)$'){return}
        if($Matches[1].Trim() -eq $name){$Matches[2].Trim()}
    })
    if($states.Count -eq 1 -and $states[0] -cin 'Reset','Reboot','Drain P2P','Drain and Reset','Recover IMEX Domain','Bus Reset','System Reboot'){
        return $states[0]
    }
}
function Confirm-GraphicsReady($graphics){
    $action=Get-NvidiaRecoveryAction $graphics
    if(!$action){return}
    throw "O driver da $($graphics.GPU.Name) pediu recuperação ($action). O painel pausou a abertura do jogo e o preparo de shaders.`n`nSalve seu trabalho e reinicie o Windows antes de tentar de novo. Se o aviso persistir, procure o suporte da placa. O painel não reinicia o PC nem altera o driver."
}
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
    $local=Get-GraphicsSupport $name $base
    if($local.DLSS){return @{Scale=0;Generation=1}}
    if($local.FSR){return @{Scale=6;Generation=1}}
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
    $fgOn=if($o.Generation -eq 2){$ini.frame_generation -in '2x','3x','4x'}else{$o.Generation -in 0,3,4,5,6}
    $fgType=if($o.Generation -eq 2){$ini.frame_generator}elseif($o.Generation -eq 3){'fsr'}elseif($o.Generation -eq 6){'default'}else{'dlss'}
    $autoFG=$fgOn -and $fgType -eq 'default'
    $higher=$o.Generation -in 4,5 -or ($o.Generation -eq 2 -and $ini.frame_generation -in '3x','4x')
    if($o.Generation -eq 6 -and $gpu -notmatch 'NVIDIA.*RTX'){return 'Este modo dá preferência à NVIDIA. Em uma Radeon, escolha AMD FSR 2×.'}
    if($autoFG -and $higher){return 'Com seleção automática, escolha geração 2×. Para testar 3× ou 4×, selecione DLSS manualmente.'}
    if($fgOn -and $scale -eq 'off'){return 'Escolha uma qualidade de imagem ou desligue a geração de quadros.'}
    if($scale -eq 'dlss'){
        if($gpu -and $gpu -notmatch 'NVIDIA.*RTX'){return 'DLSS requer uma GeForce RTX. Use AMD FSR ou desligue o ampliador.'}
        if(![IO.File]::Exists("$base\runtime\dlss\nvngx_dlss.dll")){return 'DLL de DLSS ausente. Use FSR ou reinstale o painel.'}
    }
    if(($fgOn -and $fgType -eq 'dlss') -or ($autoFG -and $gpu -match 'NVIDIA.*RTX')){
        if($gpu -and $gpu -notmatch '\bNVIDIA\b.*\bRTX\s*(40|50)\d{2}(?!\d)' -and !(Test-OlderGeForce $gpu)){return 'A geração DLSS requer uma GeForce RTX compatível. Escolha FSR 2× ou desligue a geração.'}
        if($higher -and $gpu -notmatch '\bNVIDIA\b.*\bRTX\s*50\d\d(?!\d)'){
            if(!(Test-DimasMultiTrial $gpu)){return 'Esta placa não oferece o teste de múltiplos quadros. Escolha 2× ou desligue a geração.'}
            if($scale -ne 'dlss'){return 'Para testar 3× ou 4× nesta RTX, escolha DLSS para imagem e geração de quadros.'}
        }
        foreach($dll in 'nvngx_dlssg.dll','sl.interposer.dll','sl.dlss_g.dll','sl.common.dll'){
            if(![IO.File]::Exists("$base\runtime\streamline\$dll")){return "Falta $dll. Desligue a geração DLSS ou reinstale."}
        }
    }
    # The new automatic profile advertises both routes. Verify both in advance.
    if($scale -eq 'fsr' -or $autoFG -or ($fgOn -and $fgType -eq 'fsr')){
        $folder=if([IO.File]::Exists("$base\AMD\amd_fidelityfx_loader_dx12.dll")){"$base\AMD"}else{"$base\runtime\fsr"}
        foreach($lib in 'loader','upscaler','framegeneration'){
            if($lib -eq 'framegeneration' -and !$autoFG -and !($fgOn -and $fgType -eq 'fsr')){continue}
            if(![IO.File]::Exists("$folder\amd_fidelityfx_$($lib)_dx12.dll")){return "Falta AMD FidelityFX ($lib). Desligue o recurso ou reinstale."}
        }
        if($fgType -eq 'fsr' -and $fgOn -and $o.Generation -eq 2 -and $ini.frame_generation -in '3x','4x'){return 'A geração FSR deste motor usa 2×.'}
    }
}
# Uma oferta local exige o mesmo conjunto de componentes que a partida.
# É a leitura da sessão que confirma a versão escolhida pelo driver.
# A manual request is not proof of support. Streamline can report a lower
# limit, refuse the request, or stop generating. Never alter adapter identity.
function Test-DimasMultiTrial([string]$gpu){
    return $gpu -match '\bNVIDIA\b.*\bRTX\s*(?:30|40)(?!00)\d{2}(?!\d)'
}
function Test-OlderGeForce([string]$gpu){
    return $gpu -match '\bNVIDIA\b.*\bRTX\s*(?:20|30)(?!00)\d{2}(?!\d)'
}
function Get-NvidiaGenerators($support){
    # IDs are stored in portable profiles. Keep unavailable saved IDs intact
    # under Personalizado, and never select a different generator silently.
    if($support.OlderRtx){
        if($support.AutoFG){6}
        if($support.TrialFG){0}
        if($support.FSRFG -and $support.DLSS){3}
        1
        if($support.MultiTrial){4;5}
        return
    }
    if($support.DLSS){
        if($support.DLSSFG){0}
        1
        if($support.Multi){4;5}
        if($support.FSRFG){3}
        if($support.MultiTrial){4;5}
        return
    }
    # Keep manual options available before detection. Launch still validates.
    0;1
}
function Get-GraphicsSupport([string]$gpu,[string]$base=$PSScriptRoot){
    $rtx=$gpu -match 'NVIDIA.*RTX'
    $older=Test-OlderGeForce $gpu
    $rx=$gpu -match 'Radeon.*RX\s*[5679]\d{3}'
    $fsr=[bool]$gpu -and !(Get-GraphicsIssue @{Scale=6;Generation=1} $gpu @{} $base)
    $fsrFG=$fsr -and !(Get-GraphicsIssue @{Scale=6;Generation=3} $gpu @{} $base)
    $dlss=$rtx -and !(Get-GraphicsIssue @{Scale=0;Generation=1} $gpu @{} $base)
    # The local files are enough to request a test. Only the engine can
    # confirm DLSS-G for this adapter through Streamline and actual frames.
    $canAsk=$dlss -and !(Get-GraphicsIssue @{Scale=0;Generation=0} $gpu @{} $base)
    $dlssFG=$canAsk -and !$older
    $trial=$older -and $canAsk
    $autoFG=$trial -and $fsrFG
    $multiTrial=$canAsk -and (Test-DimasMultiTrial $gpu)
    $multi=$dlssFG -and !$multiTrial -and !(Get-GraphicsIssue @{Scale=0;Generation=5} $gpu @{} $base)
    $fsrLabel=if(!$gpu){'Aguardando identificação da placa.'}
        elseif(!$fsr){'Faltam componentes. Repare a instalação para testar.'}
        elseif(!$fsrFG){'Ampliação disponível. Falta a biblioteca de geração.'}
        else{'Ampliação, modo nativo e geração de quadros 2×.'}
    $dlssLabel=if(!$rtx){'Requer uma GeForce RTX.'}
        elseif(!$dlss){'Falta a biblioteca de ampliação DLSS.'}
        elseif($autoFG){'DLSS ou DLAA para a imagem. Geração DLSS experimental. O modo automático usa FSR 2× se necessário.'}
        elseif($trial){'Geração DLSS experimental. Falta o componente FSR para usar o modo automático.'}
        elseif($older -and $fsrFG){'DLSS e DLAA disponíveis. Falta um componente da NVIDIA para testar a geração DLSS. Use FSR 2×.'}
        elseif($older){'DLSS e DLAA disponíveis. Repare os componentes de geração.'}
        elseif($multi){'DLSS, DLAA e geração 2×, 3× ou 4×.'}
        elseif($dlssFG){'DLSS, DLAA e geração de quadros 2×.'}
        elseif($gpu -match 'RTX\s*(40|50)\d\d'){'DLSS e DLAA. Faltam componentes de geração.'}
        else{'DLSS e DLAA. A geração DLSS depende da GPU e do driver.'}
    if($multiTrial){$dlssLabel+=' Testes 3× e 4× sujeitos ao limite do driver.'}
    $latency=if($rx){'AMD Anti-Lag 2 em Ajustes. Experimental. Desliga o Reflex.'}
        elseif($rtx){'NVIDIA Reflex em Ajustes → Tudo. Pesquise por Reflex.'}
        else{'Compatibilidade a confirmar pelo driver.'}
    $generation=if($autoFG){6}elseif($dlssFG -or $trial){0}elseif($fsrFG){3}else{1}
    $tip=switch($generation){
        6 {'Em Recursos da placa, confira o componente opcional para testar DLSS-G nesta RTX. O teste tenta NVIDIA primeiro e usa FSR 2× se necessário.'}
        0 {
            if($trial){'DLSS 2× é experimental nesta RTX. Sem suporte do runtime, o jogo continua sem geração.'}
            else{'Em Ajustes, experimente DLSS 2× em Geração de quadros.'}
        }
        3 {
            if($dlss){'Use DLSS para a imagem e FSR 2× para gerar quadros. O atalho prepara ambos em 1080p, sem limite e sem mods.'}
            else{'Em Ajustes, experimente AMD FSR 2× em Geração de quadros.'}
        }
        1 {'Deixe a geração desligada. Confira a placa e os componentes em Recursos da placa.'}
    }
    if($generation -eq 3){$tip+=' A AMD recomenda cerca de 60 FPS de base ou mais.'}
    if($generation -eq 6){$tip+=' Confira o gerador em Desempenho.'}
    elseif($generation -ne 1){$tip+=' Mantenha o jogo em primeiro plano. Compare os FPS em Desempenho.'}
    [pscustomobject]@{
        OlderRtx=$older;TrialFG=$trial;AutoFG=$autoFG;FSR=$fsr;FSRFG=$fsrFG;DLSS=$dlss;DLSSFG=$dlssFG;Multi=$multi;MultiTrial=$multiTrial;AntiLag=$rx
        Generation=$generation;Hint=$tip;AMD=$fsrLabel;NVIDIA=$dlssLabel;Latency=$latency
    }
}
function Get-SessionPlan([string]$kind,[string]$gpu,[string]$base=$PSScriptRoot) {
    $p=Get-InitialGraphics $gpu $base
    $o=[ordered]@{Campaign=0;ConsoleModel='series-s';Resolution=2;Frames=0;Scale=$p.Scale;Generation=1;Display=0;CardBudget=0;StreamBudget=0;PadBackend=0;PadTouch=0;PadTriggers=0;PipelineMode=0;FsrVersion=0;FsrPacing=0;FsrNativeS=0;Engine=1;Record=$true;SkipMods=$true}
    switch($kind){
        'base' {$o.Scale=4}
        'safe' {$o.Scale=4;$o.Display=2;$o.Frames=3;$o.PadBackend=1;$o.PadTouch=3;$o.PadTriggers=1}
        'recommended' {$o.Frames=2;$o.Record=$false}
        'quality' {}
        'city' {}
        'citydetail' {}
        'fg' {
            $o.Generation=(Get-GraphicsSupport $gpu $base).Generation
            if($o.Generation -eq 1){throw 'Geração indisponível. Confira os componentes em Desempenho → Placa e PC.'}
        }
        default {throw 'Teste desconhecido.'}
    }
    return $o
}
function Get-NativeFramePlan($card,[string]$base=$PSScriptRoot,[switch]$FullCity){
    $o=Get-SessionPlan 'base' $card.Name $base
    $caps=Get-GraphicsSupport $card.Name $base
    # TAAU can stay at 2/3 despite a 1/1 setting. Ask the host for native
    # AA, then use the geometry and dispatch measurements to confirm it.
    $desktop=$card.Name -match '\bRTX\s*(?:4090|5090)\b' -and $card.Name -notmatch 'Laptop|Mobile'
    $o.Resolution=if($desktop){1}else{2}
    $o.Record=$false
    $ini=if($FullCity){
        if($desktop){$o.ConsoleModel='series-x'}
        @{draw_scale='100%';crowd_density='100%';traffic_density='100%';texture_detail='full'}
    }else{Get-CityOptions 'city'}
    $ini.scaling_mode='1/1'
    if($caps.DLSS){
        $o.Scale=3
        $aa='DLAA'
    }elseif($caps.FSR){
        $o.Scale=9
        # The Series S path accepts FSR Native AA only at 1080p. A desktop
        # RTX with no DLSS component can still use Series X for 1440p.
        if($o.ConsoleModel -eq 'series-s'){
            $o.Resolution=2
            $o.FsrNativeS=1
        }
        $aa='FSR AA'
    }else{
        return [pscustomobject]@{profile=$null;ini=@{};note='Confira a placa e os componentes em Desempenho.'}
    }
    $size=if($o.Resolution -eq 1){'1440p'}else{'1080p'}
    $console=if($o.ConsoleModel -eq 'series-x'){'Series X'}else{'Series S'}
    $note="$size   ·   $console   ·   $aa   ·   Sem FG"
    return [pscustomobject]@{profile=$o;ini=$ini;note=$note}
}
function Get-GeForce3060Plan($card,[switch]$WithFG,[string]$base=$PSScriptRoot){
    # Only the settings and memory budget are simulated. Leave the real
    # adapter, driver, capabilities and diagnostic identity untouched.
    $caps=Get-GraphicsSupport $card.Name $base
    if(!$caps.DLSS -or ($WithFG -and !$caps.FSRFG)){return}
    $o=Get-SessionPlan 'base' $card.Name $base
    $o.CardBudget=[Array]::IndexOf($cardMiB,12288)
    if($o.CardBudget -lt 1){throw 'Falta o orçamento de 12 GiB.'}
    $o.Resolution=2
    $o.Scale=if($WithFG){0}else{3}
    $o.Generation=if($WithFG){3}else{1}
    $o.Record=$false
    $ini=Get-CityOptions 'city'
    if(!$WithFG){$ini.scaling_mode='1/1'}
    $kind=if($WithFG){'sim3060fg'}else{'sim3060'}
    $note=if($WithFG){'DLSS Qualidade e FSR 2×'}else{'DLAA sem geração'}
    return [pscustomobject]@{profile=$o;ini=$ini;kind=$kind;note="Simulação de 12 GB   ·   1080p   ·   $note"}
}
function Get-CityFramePlan($card,[string]$base=$PSScriptRoot){
    # Keep the screen's native size as a ceiling. Unknown refresh/VRAM is
    # never a reason to escalate the profile to Series X or a 4K output.
    $o=Get-SessionPlan 'fg' $card.Name $base
    $width=0
    $height=0
    if($card.Screen -match '^\s*(\d{3,5})\s*[x×]\s*(\d{3,5})\b'){
        $width=[int]$Matches[1]
        $height=[int]$Matches[2]
    }
    $big=($card.Name -match 'RTX\s*(?:40[89]0|50[89]0)\b' -and $card.Name -notmatch 'Laptop|Mobile' -and $card.VRAM -ge 15)
    if($width -and ($width -lt 1920 -or $height -lt 1080)){$o.Resolution=3}
    elseif($big -and $width -ge 2560 -and $height -ge 1440){$o.Resolution=1}
    $o.Record=$false
    if($big){$o.ConsoleModel='series-x'}
    $advanced=if($big){Get-CityOptions 'citydetail'}else{Get-CityOptions 'city'}
    if($big){$advanced.texture_detail='full'}
    $advanced.reflex=if($o.Generation -in 0,6){'on'}else{'off'}
    $label=switch($o.Generation){
        0 {if(Test-OlderGeForce $card.Name){'DLSS 2× experimental'}else{'DLSS 2×'}}
        3 {'FSR 2×'}
        6 {'NVIDIA primeiro 2×'}
        default {throw 'Geração de quadros indisponível.'}
    }
    $console=if($big){'Series X'}else{'Series S'}
    $size=@('4K','1440p','1080p','720p')[$o.Resolution]
    $note="$console   ·   $size   ·   $label"
    return [pscustomobject]@{profile=$o;ini=$advanced;note=$note}
}
function Get-CityOptions([string]$kind) {
    # Distância, pedestres e veículos são independentes. A memória continua automática.
    switch($kind){
        'city' {return @{draw_scale='60%';crowd_density='50%';traffic_density='45%';texture_detail='near priority'}}
        'citydetail' {return @{draw_scale='75%';crowd_density='75%';traffic_density='75%';texture_detail='near priority'}}
        default {return @{}}
    }
}
