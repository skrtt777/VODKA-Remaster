. "$PSScriptRoot\Graficos.ps1"
. "$PSScriptRoot\CompatRTX.ps1"
. "$PSScriptRoot\CompatMFG.ps1"
. "$PSScriptRoot\CompatNR.ps1"
. "$PSScriptRoot\Recuperacao.ps1"
. "$PSScriptRoot\Diagnostico.ps1"
. "$PSScriptRoot\Progresso.ps1"
. "$PSScriptRoot\RP.ps1"
$script:scenario='custom'
$script:skipNativeMods=$false
function Set-NativeModSelection($settings,[string]$base,[string]$runtimeDir,[string]$session,[bool]$skip){
    $settings.LARP_NO_MODS='1'
    $settings.Remove('LARP_MODS_DIR')
    $list=Join-Path $base 'mods-ativos.txt'
    if($skip -or ![IO.File]::Exists($list)){return}
    $names=@{}
    foreach($line in [IO.File]::ReadAllLines($list)){
        if(!$line){continue}
        $parts=$line.Split([char]9)
        if($parts.Length -ne 2 -or $parts[0] -notmatch '^[0-9A-F]{64}$'){throw 'Lista de mods inválida. Inicie sem mods e confira a seleção.'}
        $name=$parts[1]
        if($name -notmatch '^.+\.(asi|dll)$' -or $name.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0 -or $name -ne [IO.Path]::GetFileName($name) -or $names.ContainsKey($name)){throw 'Nome de mod inválido ou repetido.'}
        $names[$name]=$parts[0]
    }
    if(!$names.Count){return}
    $legacy=Join-Path $runtimeDir 'mods'
    if([IO.Directory]::Exists($legacy) -and @(Get-ChildItem -LiteralPath $legacy -File -Force | Where-Object {$_.Extension -in '.dll','.asi'}).Count){
       throw 'Há arquivos em runtime\mods que seriam carregados fora da seleção. Mova-os para a pasta Mods do Dimas Vodka ou inicie sem mods.'
    }
    $folder=Join-Path $base 'Mods'
    $stage=New-Item -ItemType Directory -Path "$session-mods"
    foreach($name in $names.Keys){
        $source=Join-Path $folder $name
        if(![IO.File]::Exists($source) -or ([IO.File]::GetAttributes($source) -band [IO.FileAttributes]::ReparsePoint)){throw "Mod ausente ou inválido: $name. Inicie sem mods e reveja a seleção."}
        $target=Join-Path $stage.FullName $name
        [IO.File]::Copy($source,$target)
        if((Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash -ne $names[$name]){throw "O arquivo $name foi alterado. Inicie sem mods, desative e reative apenas se confiar na nova versão."}
    }
    $settings.LARP_MODS_DIR=$stage.FullName
    $settings.LARP_NO_MODS='0'
}

$script:mode=1
$script:record=$false
# 0 = motor padrão, 1 = motor novo (base Vodka Continued),
# 2 = GTA6 RP: motor padrão com o VISE, o mod do RP e todos os extras do HUD.
$engineFiles=@('motores\remaster.exe','motores\novo.exe')
# Até a 1.0.23, 0 era o motor que hoje é o padrão e 1 era o antigo, que saiu.
# EngineSet=2 marca as escolhas feitas depois da troca.
function Convert-EngineChoice($o){
    if($o -and $o.EngineSet -ne 2){
        if($o.EngineBuild -eq 1){$o.EngineBuild=0}
        $o|Add-Member -NotePropertyName EngineSet -NotePropertyValue 2 -Force
    }
    return $o
}
# Cada motor tem o próprio cache: os shaders são diferentes e um não pode limpar o do outro.
# O novo parte da lista do que o jogo já desenhou neste PC, para preparar só o necessário.
function Get-CacheDir($o){
    if($o.EngineBuild -ne 1){return "$runner\cache"}
    $own="$runner\cache-novo"
    foreach($n in 'drawn-pipelines.txt','quad-pipelines.txt'){
        $from="$runner\cache\pipelines\$n";$to="$own\pipelines\$n"
        if([IO.File]::Exists($from) -and ![IO.File]::Exists($to)){[void][IO.Directory]::CreateDirectory("$own\pipelines");[IO.File]::Copy($from,$to)}
    }
    return $own
}
# Preparar tudo antes de entrar leva horas num cache vazio, e na cidade a pessoa fica presa na abertura.
# Uma preparação completa deixa uns 30 mil shaders; 16 das 256 pastas bastam para estimar.
function Test-CacheReady([string]$dir){
    $n=0
    for($i=0;$i -lt 256;$i+=16){try{$n+=[IO.Directory]::GetFiles("$dir\shaders\$($i.ToString('x2'))").Length}catch{}}
    return $n*16 -ge 20000
}
function Test-Lazy($o){
    if($o.PipelineMode -in 1,2){return $true}
    return $o.PipelineMode -eq 0 -and ($o.EngineBuild -eq 1 -or ($o.EngineBuild -eq 2 -and !(Test-CacheReady (Get-CacheDir $o))))
}
# A gravação direta só foi testada em NVIDIA. O Modo seguro também fica sem ela.
function Test-DirectWrites($o,[string]$gpu){
    return $gpu -match '\bNVIDIA\b|GeForce' -and !($o.Scale -eq 4 -and $o.Frames -eq 3 -and $o.Display -eq 2)
}
function Sync-EngineFile($o) {
    if($script:mode -notin 1,2,3){throw 'Selecione um perfil do Dimas Vodka.'}
    $pick=if($o.EngineBuild -eq 1){1}else{0}
    $source=Join-Path $PSScriptRoot $engineFiles[$pick]
    if(!(Test-Path $source)){
        if($pick -eq 1){throw 'O motor novo não está na pasta. Escolha Motor padrão em Início ou reinstale a beta.'}
        throw "Motor ausente: $source"
    }
    if(!(Test-Path $exe) -or (Get-FileHash $exe).Hash -ne (Get-FileHash $source).Hash){Copy-Item $source $exe -Force}
}
function Select-Engine($o) {
    Sync-EngineFile $o
    $stamp=Get-Date -Format yyyyMMdd-HHmmss-fff
    $script:runFile="$PSScriptRoot\resultados\$stamp-modo$script:mode"
    foreach($n in 'LARP_IN_WORLD_PIPELINE_WORKERS','LARP_SUBMIT_AHEAD','REMASTER_FRAME_CSV'){
        [Environment]::SetEnvironmentVariable($n,$null,'Process')
    }
    [Environment]::SetEnvironmentVariable("REMASTER_PANEL_DIR",$null,"Process")
    [Environment]::SetEnvironmentVariable("REMASTER_PANEL_SESSION",$null,"Process")
    [Environment]::SetEnvironmentVariable("REMASTER_SPEED_FILE",$null,"Process")
    if($script:mode -ne 0){
       if([IO.File]::Exists("$PSScriptRoot\Painel.exe")){$env:REMASTER_PANEL_SESSION=[Guid]::NewGuid().ToString("N")}
       $env:REMASTER_SPEED_FILE=Join-Path $PSScriptRoot 'velocimetro.txt'
       $env:REMASTER_PANEL_DIR=(New-Item -Type Directory -Path "$script:runFile-panel").FullName
    }
    if($script:record -and $script:mode -ne 0){$env:REMASTER_FRAME_CSV="$script:runFile.csv"}
    if(Test-Path "$PSScriptRoot\jogo.log"){
        $prev=if(Test-Path "$PSScriptRoot\ultima.txt"){[IO.File]::ReadAllText("$PSScriptRoot\ultima.txt").Trim()}else{'anterior'}
        if($prev -match '^\d{8}-\d{6}-\d{3}-modo[0-3]$|^anterior$'){Copy-Item "$PSScriptRoot\jogo.log" "$PSScriptRoot\resultados\$prev.log"}
    }
    [IO.File]::WriteAllText("$PSScriptRoot\ultima.txt",[IO.Path]::GetFileName($script:runFile))
}
$ErrorActionPreference='Stop'
$runner=Join-Path $PSScriptRoot 'runtime'
$exe=Join-Path $runner 'vodka.exe'
function Read-GamePath {
    $source=Get-LocalPath $PSScriptRoot 'jogo.txt'
    if([IO.File]::Exists($source) -and (Get-Item -LiteralPath $source).Length -lt 16KB){return [IO.File]::ReadAllText($source).Trim()}
    return ''
}
function Save-GamePath([string]$candidate){
    if([IO.Path]::GetFileName($candidate) -ine 'game_scarlett_master.exe' -or ![IO.File]::Exists($candidate)){throw 'Escolha game_scarlett_master.exe na pasta Game\game.'}
    $newPath=[IO.Path]::GetFullPath($candidate)
    $lock=Lock-Local $PSScriptRoot 'update'
    try{
        if(Get-Process vodka -ErrorAction SilentlyContinue){throw 'Feche o jogo antes de mudar a pasta.'}
        Write-LocalText (Get-LocalPath $PSScriptRoot 'jogo.txt') $newPath
        $script:titlePath=$newPath
    }finally{$lock.Dispose()}
}
$titlePath=Read-GamePath
$prefs=Join-Path $PSScriptRoot 'preferencias.json'
$res=@('3840x2160','2560x1440','1920x1080','1280x720','1280x800','1664x936','1680x1050','1920x1200','2560x1600','3440x1440','3840x2400')
$fps=@('1000','60','40','30','120','20')
$dlss=@('quality','balanced','performance','native','off','keep','quality','balanced','performance','native','ultra quality','ultra performance','ultra quality','ultra performance')
$fg=@('2x','off','keep','2x','3x','4x','2x')
$windowModes=@('default','borderless','windowed')
$cardMiB=@(0,6144,7168,8192,10240,12288,16384,20480)
$streamMiB=@(0,2048,3072,4096,5120,6144)
$fields=[ordered]@{Resolution=$res.Count;Frames=6;Scale=$dlss.Count;Generation=$fg.Count;Display=3;CardBudget=$cardMiB.Count;StreamBudget=$streamMiB.Count;PadBackend=2;PadTouch=4;PadTriggers=2;PipelineMode=4;FsrVersion=3;FsrPacing=2;FsrNativeS=2;CoreSpread=3;HudMeter=2;HudWarnings=2;HudTrip=2;HudRevs=2;HudSprint=2;HudHost=2;EngineBuild=3}
$optionalSelectors=@('HudMeter','HudWarnings','HudTrip','HudRevs','HudSprint','HudHost','CoreSpread','PipelineMode','FsrVersion','FsrPacing','FsrNativeS','CardBudget','StreamBudget','PadBackend','PadTouch','PadTriggers')
function Read-Options {
    $result=[ordered]@{Campaign=0;ConsoleModel='series-s'}
    $script:profileInvalid=$false
    $saved=Read-Preferences
    if($saved -and $saved.ConsoleModel -ceq 'series-x'){$result.ConsoleModel='series-x'}
    foreach($k in $fields.Keys){
        $result[$k]=0
        if($saved -and "$($saved.$k)" -match '^\d{1,2}$' -and [int]$saved.$k -lt $fields[$k]){$result[$k]=[int]$saved.$k}
    }
    Sync-Video $result
    return $result
}
function Get-ProfileDir([int]$id){
    if($id -eq 1){return "$PSScriptRoot\Campanha-alternativa"}
    return "$runner\data"
}
function Sync-Video($o){
    $folder=Get-ProfileDir $o.Campaign
    $file=Join-Path $folder '7952987A\settings.ini'
    if(![IO.File]::Exists($file)){return}
    $map=@{}
    foreach($line in [IO.File]::ReadLines($file)){
        if($line -match '^([a-z_]+) = ([^;]+)'){$map[$Matches[1]]=$Matches[2].Trim()}
    }
    $o.Frames=[Math]::Max(0,[array]::IndexOf($fps,$map.frame_rate))
    $o.Display=[Math]::Max(0,[array]::IndexOf($windowModes,$map.display_mode))
    $o.Scale=5
    if($map.upscaler -eq 'off'){$o.Scale=4}
    elseif($map.upscaler -eq 'dlss'){
        $idx=[array]::IndexOf($dlss,$map.upscaler_mode)
        if($idx -in 0,1,2,3,10,11){$o.Scale=$idx}
    }
    elseif($map.upscaler -eq 'fsr'){
        $idx=[array]::IndexOf($dlss,$map.upscaler_mode)
        if($idx -in 0,1,2,3){$o.Scale=6+$idx}elseif($idx -in 10,11){$o.Scale=2+$idx}
    }
    $o.Generation=2
    if($map.frame_generator -eq 'dlss' -and $map.frame_generation -eq '2x'){$o.Generation=0}
    elseif($map.frame_generator -eq 'dlss' -and $map.frame_generation -in '3x','4x'){$o.Generation=[array]::IndexOf($fg,$map.frame_generation)}
    elseif($map.frame_generator -eq 'fsr' -and $map.frame_generation -eq '2x'){$o.Generation=3}
    elseif($map.frame_generator -eq 'default' -and $map.frame_generation -eq '2x'){$o.Generation=6}
    elseif($map.frame_generation -eq 'off'){$o.Generation=1}
}
function Get-LastSave([int]$id){
    $data=Get-ProfileDir $id
    $save=Get-LastCampaignWrite "$data\7952987A"
    if($save){return $save.ToString('dd/MM/yyyy   HH:mm')}
    return 'Sem save identificado'
}
$script:edits=@{}
$newOptions='neural_rendering_style','neural_rendering_intensity'
function Get-RequestedConfig($o){
    $ini=if($script:restoreDefaults){Read-IniMap "$PSScriptRoot\Padrao\settings.ini"}else{Read-IniMap "$runner\data\7952987A\settings.ini"}
    foreach($k in $script:edits.Keys){$ini[$k]=$script:edits[$k]}
    return $ini
}
function Confirm-RequestedGraphics($o){
    $ini=Get-RequestedConfig $o
    $issue=Get-GraphicsIssue $o $script:graphics.GPU.Name $ini
    if($issue){throw $issue}
    foreach($k in 'neural_rendering','frame_warp','ray_reconstruction'){
        if($ini[$k] -eq 'on' -and !$script:optionalGraphics[$k]){
            $feature=switch($k){'neural_rendering'{'DLSS 5'}'frame_warp'{'Frame Warp'}'ray_reconstruction'{'Reconstrução de raios'}}
            throw "Desative $feature em Ajustes → Tudo ou escolha Ajustes → Perfis → Modo seguro. Esta opção exige placa compatível e biblioteca verificada."
        }
    }
    if($ini.neural_rendering -eq 'on' -and $o.Scale -eq 4){throw 'A renderização neural exige um ampliador de imagem.'}
}
function Write-SessionMetadata($o){
    $native=($env:LARP_NO_MODS -eq '0')
    $references=$false
    if(!$native -and $script:hasDataMods -and $script:modPlan.data.Count -eq 2 -and $env:REMASTER_HUD_THEME -eq 'cyan' -and $env:REMASTER_DIAGNOSTICS -eq '1'){
        $ids=@($script:modPlan.data.Values|ForEach-Object {$_.Id+'@'+$_.Version})
        $references=($ids -contains 'dimas-ciano@1.0.0' -and $ids -contains 'dimas-telemetria@1.0.0')
    }
    $meta=[ordered]@{
        tracking=2
        referenceMods=$references
        version=[IO.File]::ReadAllText("$PSScriptRoot\versao.txt").Trim()
        gpu=$script:graphics.GPU.Name
        driver=$script:graphics.GPU.Driver
        record=[bool]$script:record
        antilag=[bool]$o.AntiLag
        scenario=$script:scenario
        motor=$(if($o.EngineBuild -eq 1){'continued'}else{'novo'})   # 'novo' é o padrão de hoje: mantém o histórico comparável
        rp=($o.EngineBuild -eq 2)
        mfg=[bool](Get-MfgLaunch $PSScriptRoot $script:graphics.GPU.Name (Read-IniMap "$script:runFile.ini"))
        pipelineMode=[int]$o.PipelineMode
        fsrPacing=[int]$o.FsrPacing
        nucleos=[int]$o.CoreSpread
        velocimetroHud=$(if($o.EngineBuild -eq 2){1}else{[int]$o.HudMeter})
        avisosHud=$(if($o.EngineBuild -eq 2){1}else{[int]$o.HudWarnings})
        viagemHud=$(if($o.EngineBuild -eq 2){1}else{[int]$o.HudTrip})
        giroHud=$(if($o.EngineBuild -eq 2){1}else{[int]$o.HudRevs})
        cronometroHud=$(if($o.EngineBuild -eq 2){1}else{[int]$o.HudSprint})
        telaHud=[int]$o.HudHost
        fsrNativeS=[int]($o.FsrNativeS -eq 1 -and $o.ConsoleModel -ceq 'series-s')
        fsrVersion=$(if($o.Scale -in 6,7,8,9,12,13){[int]$o.FsrVersion}else{0})
        cardMiB=$cardMiB[[int]$o.CardBudget]
        streamMiB=$streamMiB[[int]$o.StreamBudget]
        mods=($native -or [bool]$script:hasDataMods)
        resolution=$res[$o.Resolution]
    }
    [IO.File]::WriteAllText("$script:runFile.json",($meta|ConvertTo-Json -Compress))
}
function Get-InputSettings($o,[string]$dir){
    foreach($key in 'PadBackend','PadTouch','PadTriggers'){
        if($null -ne $o.$key -and ($o.$key -isnot [int] -or $o.$key -lt 0 -or $o.$key -ge $fields[$key])){throw 'Opção de controle inválida.'}
    }
    $sdl=Join-Path $dir 'sdl3'
    $allow=($o.PadBackend -ne 1 -and (Test-SdlComponent $dir))
    return @{
        LARP_SDL=$(if($allow){'1'}else{'0'})
        LARP_SDL_PATH=$sdl
        LARP_DS_TOUCHPAD=@('auto','map','split','off')[[int]$o.PadTouch]
        LARP_DS_TRIGGERS=$(if($o.PadTriggers -eq 1){'off'}else{'auto'})
    }
}
function Get-LaunchSettings($o,[switch]$BeforeInstall){
    $data=Get-ProfileDir $o.Campaign
    foreach($item in $exe,$titlePath,"$data\7952987A\settings.ini","$data\7952987A\saves"){
        if($BeforeInstall -and $item -in $exe,$titlePath){continue}
        if(!(Test-Path -LiteralPath $item)){throw "Não encontrei $item"}
    }
    foreach($name in 'vise_core.dll','xinput1_4.dll','sixm.dll','sixm_host.dll'){
        if([IO.File]::Exists("$runner\$name") -and !(Test-RpDll $PSScriptRoot $name)){throw "Verifique o arquivo extra $name na pasta do VODKA."}
    }
    $enable=$o.Scale -ne 4
    if($null -ne $o.FsrVersion -and ($o.FsrVersion -isnot [int] -or $o.FsrVersion -notin 0,1,2)){throw 'Versão de imagem FSR inválida.'}
    if($null -ne $o.FsrPacing -and ($o.FsrPacing -isnot [int] -or $o.FsrPacing -notin 0,1)){throw 'Cadência da geração FSR inválida.'}
    if($null -ne $o.FsrNativeS -and ($o.FsrNativeS -isnot [int] -or $o.FsrNativeS -notin 0,1)){throw 'Preferência de FSR nativo no Series S inválida.'}
    if($null -ne $o.CoreSpread -and ($o.CoreSpread -isnot [int] -or $o.CoreSpread -notin 0,1,2)){throw 'Distribuição de núcleos inválida.'}
    foreach($k in 'HudMeter','HudWarnings','HudTrip','HudRevs','HudSprint','HudHost'){if($null -ne $o.$k -and ($o.$k -isnot [int] -or $o.$k -notin 0,1)){throw 'Opção de HUD inválida.'}}
    # The FSR presenter reads these only when it is used. Keep them valid
    # for an in-game provider switch or automatic fallback from DLSS.
    $fsrTiming=if($o.FsrPacing -eq 1){'1'}else{'0'}
    $fsrImage=$o.Scale -in 6,7,8,9,12,13
    $directWrites=if(Test-DirectWrites $o $script:graphics.GPU.Name){'1'}else{'0'}
    $roleplay=$o.EngineBuild -eq 2
    $launch=[ordered]@{
        LARP_NO_MODS='1'
        LARP_HEAP_DIRECT_FREE=$directWrites
        LARP_HEAP_DIRECT_NOWAIT=$directWrites
        LARP_SPREAD=@('0','2','1')[[int]$o.CoreSpread]
        LARP_HUD_METER=$(if($roleplay -or $o.HudMeter -eq 1){'1'}else{'0'})
        LARP_HUD_TRIP=$(if($roleplay -or $o.HudTrip -eq 1){'1'}else{'0'})
        LARP_HUD_REVS=$(if($roleplay -or $o.HudRevs -eq 1){'1'}else{'0'})
        LARP_HUD_SPRINT=$(if($roleplay -or $o.HudSprint -eq 1){'1'}else{'0'})
        LARP_HUD_WARNINGS=$(if($roleplay -or $o.HudWarnings -eq 1){'1'}else{'0'})
        LARP_HUD_METER_HOST=$(if($o.HudHost -eq 1){'1'}else{'auto'})
        LARP_LAZY_PIPELINES=$(if(Test-Lazy $o){'1'}else{'0'})
        LARP_LAZY_DRAWN_REPLAY=$(if($o.PipelineMode -eq 2){'1'}else{'0'})
        REMASTER_FSR_NATIVE_S=$(if($o.FsrNativeS -eq 1 -and $o.ConsoleModel -ceq 'series-s'){'1'}else{'0'})
        REMASTER_FSR_EARLY_PAIR=$fsrTiming
        REMASTER_FSR_SKIP_MISSED=$fsrTiming
        REMASTER_QUAD_HISTORY=$(if($o.PipelineMode -eq 3){'1'}else{'0'})
        LARP_DATA_DIR=$data
        LARP_CACHE_DIR=Get-CacheDir $o
        LARP_RESOLUTION=$res[$o.Resolution]
        LARP_FRAME_RATE=$fps[$o.Frames]
        LARP_DISPLAY_MODE=$windowModes[$o.Display]
        REMASTER_FSR_IMAGE=$(if($fsrImage){@('auto','4','3.1')[[int]$o.FsrVersion]}else{'auto'})
        LARP_UPSCALER=$(if($fsrImage){'fsr'}elseif($enable){'dlss'}else{'off'})
        LARP_UPSCALER_SCALE=$(if($enable){$dlss[$o.Scale]}else{'default'})
        LARP_FRAME_GENERATION=$fg[$o.Generation]
        LARP_FRAME_GENERATOR=$(if($o.Generation -eq 3){'fsr'}elseif($o.Generation -eq 6){'default'}else{'dlss'})
        LARP_FSR_PATH=$(if(Test-Path "$PSScriptRoot\AMD\amd_fidelityfx_loader_dx12.dll"){"$PSScriptRoot\AMD"}else{"$runner\fsr"})
        LARP_DLSS_PATH="$runner\dlss"
        LARP_STREAMLINE_DIR="$runner\streamline"
        REMASTER_NV_PROFILE=(Get-NvidiaProfileOption $PSScriptRoot)
        LARP_IN_WORLD_PIPELINE_WORKERS=$(if($script:mode -lt 2){'2'}else{'auto'})
        LARP_SUBMIT_AHEAD=$(if($script:mode -eq 3){'1'}else{'0'})
    }
    $pad=Get-InputSettings $o $runner
    foreach($key in $pad.Keys){$launch[$key]=$pad[$key]}
    return $launch
}
function Set-VideoOptions($settings){
    $file=Join-Path $settings.LARP_DATA_DIR '7952987A\settings.ini'
    $content=if($script:restoreDefaults){[IO.File]::ReadAllText("$PSScriptRoot\Padrao\settings.ini")}else{[IO.File]::ReadAllText($file)}
    $new=$content
    $values=[ordered]@{
        display_mode=$settings.LARP_DISPLAY_MODE
        upscaler=$settings.LARP_UPSCALER
        upscaler_mode=$settings.LARP_UPSCALER_SCALE
        frame_generation=$settings.LARP_FRAME_GENERATION
        frame_generator=$settings.LARP_FRAME_GENERATOR
        frame_rate=$(if($settings.LARP_FRAME_RATE -eq '1000'){'default'}else{$settings.LARP_FRAME_RATE})
    }
    foreach($key in $script:edits.Keys){
        $value=$script:edits[$key]
        if(!$catalog.Contains($key) -or $value -cnotin $catalog[$key].items){throw "Valor inválido em $key"}
        $values[$key]=$value
    }
    if($settings.LARP_UPSCALER_SCALE -eq 'keep'){$values.Remove('upscaler');$values.Remove('upscaler_mode')}
    if($settings.LARP_FRAME_GENERATION -eq 'keep'){$values.Remove('frame_generation');$values.Remove('frame_generator')}
    elseif($settings.LARP_FRAME_GENERATION -eq 'off'){$values.Remove('frame_generator')}
    if($settings.LARP_UPSCALER -eq 'off'){$values.Remove('upscaler_mode')}
    $activeUpscale=$settings.LARP_UPSCALER
    if($settings.LARP_UPSCALER_SCALE -eq 'keep' -and $content -match '(?m)^upscaler = (\w+)'){$activeUpscale=$Matches[1]}
    $activeFG=$settings.LARP_FRAME_GENERATION
    if($activeFG -eq 'keep' -and $content -match '(?m)^frame_generation = (\w+)'){$activeFG=$Matches[1]}
    if($activeUpscale -eq 'off' -and $activeFG -match '^[234]x$'){throw 'Ative um ampliador de imagem ou desligue a geração de quadros.'}
    if($script:edits['frame_warp'] -eq 'on' -and $settings.LARP_FRAME_GENERATOR -in 'fsr','default' -and $activeFG -eq '2x'){throw 'Desative Frame Warp antes de usar geração FSR ou automática.'}
    if($settings.LARP_FRAME_GENERATOR -in 'fsr','default' -and $settings.LARP_FRAME_GENERATION -eq '2x'){
        if($settings.LARP_UPSCALER -eq 'off'){throw 'Selecione FSR, DLSS ou XeSS antes da geração de quadros.'}
        $values.frame_warp='off'
    }
    if($settings.LARP_UPSCALER -eq 'fsr' -and ($values.upscaler_sharpener -eq 'cas' -or (!$values.Contains('upscaler_sharpener') -and $new -match '(?m)^upscaler_sharpener = cas\s*$'))){$values.upscaler_sharpener='rcas'}
    foreach($k in $values.Keys){
        $rule="(?m)^$k[ \t]*=[ \t]*[^\r\n]*"
        if($k -in $newOptions -and ![regex]::IsMatch($new,$rule)){$new=[regex]::new('(?m)^neural_rendering_scale[ \t]*=[ \t]*[^\r\n]*').Replace($new,('$0'+"`r`n$k = default"),1)}
        if([regex]::Matches($new,$rule).Count -ne 1){throw "Confira $k em settings.ini"}
        $new=[regex]::Replace($new,$rule,"$k = $($values[$k])")
    }
    return $new
}
function Get-RunArguments($o){
    if($o.ConsoleModel -cnotin 'series-s','series-x'){throw 'Escolha Xbox Series S ou Xbox Series X.'}
    $arguments='run "'+$titlePath+'" --execute --console '+$o.ConsoleModel
    foreach($key in 'CardBudget','StreamBudget'){
        if($null -eq $o.$key){continue}
        if($o.$key -isnot [int] -or $o.$key -lt 0 -or $o.$key -ge $fields[$key]){throw 'Limite de memória inválido.'}
        if($o.$key -eq 0){continue}
        if($key -eq 'CardBudget'){$arguments+=' --card-budget '+$cardMiB[$o.CardBudget]}
        else{$arguments+=' --stream-budget '+$streamMiB[$o.StreamBudget]}
    }
    return $arguments
}
# Janela de fim de partida. Uma falha aqui nunca impede o jogo.
function Start-SessionReport([string]$base,[string]$id,[int]$process=0,$rp=$null){
    if(!$id -or ![IO.File]::Exists("$base\Fim.ps1")){return}
    if($null -eq $rp){try{$rp=([IO.File]::ReadAllText("$base\resultados\$id.prefs")|ConvertFrom-Json).EngineBuild -eq 2}catch{$rp=$false}}
    $list='-NoProfile -STA -ExecutionPolicy RemoteSigned -File "'+"$base\Fim.ps1"+'" -Sessao '+$id
    if($process){$list+=" -Partida $process"}
    if($rp){$list+=' -Rp'}
    try{Start-Process -FilePath (Join-Path ([Environment]::SystemDirectory) 'WindowsPowerShell\v1.0\powershell.exe') -WindowStyle Hidden -WorkingDirectory $base -ArgumentList $list}catch{}
}
function Start-Campaign($o){
    Confirm-RequestedGraphics $o
    Confirm-GraphicsReady $script:graphics
    $runArguments=Get-RunArguments $o
    if(Get-Process vodka -ErrorAction SilentlyContinue){throw 'O Dimas Vodka já está aberto. Feche o jogo antes de iniciar outra sessão.'}
    if($o.Scale -in 0,1,2,3,10,11 -and !(Test-Path "$runner\dlss\nvngx_dlss.dll")){throw 'DLSS não está instalado. Selecione AMD FSR em Tecnologia gráfica.'}
    if($o.Generation -in 0,4,5,6 -and !(Test-Path "$runner\streamline\nvngx_dlssg.dll")){throw 'DLSS Frame Generation ausente. Desligue a geração ou escolha AMD FSR.'}
    if([IO.File]::Exists((Get-LocalPath $PSScriptRoot 'Backups/Progresso/.troca'))){throw 'Reabra o painel para concluir a recuperação dos saves.'}
    # Uma partida do RP interrompida pode ter deixado o VISE no runtime.
    Close-RpProgress $PSScriptRoot
    Remove-RpRuntime $PSScriptRoot
    $roleplay=$o.EngineBuild -eq 2
    Set-RpCity $PSScriptRoot ($roleplay -and [bool](Get-MpRoom $PSScriptRoot))
    $settings=Get-LaunchSettings $o -BeforeInstall
    if($settings.LARP_IN_WORLD_PIPELINE_WORKERS -eq 'auto'){$settings.Remove('LARP_IN_WORLD_PIPELINE_WORKERS')}

    if($settings.LARP_UPSCALER -eq 'fsr' -or $settings.LARP_FRAME_GENERATOR -in 'fsr','default'){
        foreach($lib in 'loader','upscaler','framegeneration'){
            if($lib -eq 'framegeneration' -and $settings.LARP_FRAME_GENERATION -eq 'off'){continue}
            if(!(Test-Path -LiteralPath "$($settings.LARP_FSR_PATH)\amd_fidelityfx_$($lib)_dx12.dll")){throw "Falta AMD FidelityFX ($lib). Reinstale o pacote completo."}
        }
    }
    if(!$script:skipNativeMods){Test-ModPlan}
    Set-SessionDataMods $script:skipNativeMods
    Save-LocalProfile $o $settings
    Select-Engine $o
    Set-NativeModSelection $settings $PSScriptRoot $runner $script:runFile $script:skipNativeMods
    if($o.Campaign -eq 0 -and !$roleplay){[void](Protect-Campaign $PSScriptRoot ($settings.LARP_NO_MODS -eq '0'))}
    [IO.File]::Copy("$runner\data\7952987A\settings.ini","$script:runFile.ini")
    foreach($n in 'LARP_FRAME_GENERATION','LARP_FRAME_GENERATOR','LARP_DISPLAY_MODE','LARP_UPSCALER_SCALE','LARP_UPSCALER','LARP_FRAME_RATE'){
        if($n -eq 'LARP_FRAME_RATE' -and $settings[$n] -eq '1000'){continue}
        $settings.Remove($n)
        [Environment]::SetEnvironmentVariable($n,$null,'Process')
    }
    if($roleplay){
        Open-RpProgress $PSScriptRoot
        $settings.LARP_DATA_DIR=(Get-RpFolders $PSScriptRoot).game
    }
    foreach($name in $rpEnvNames){[Environment]::SetEnvironmentVariable($name,$null,'Process')}
    if($roleplay){
        $extra=Get-RpEnvironment $PSScriptRoot
        foreach($name in $extra.Keys){[Environment]::SetEnvironmentVariable($name,[string]$extra[$name],'Process')}
    }
    foreach($name in 'LARP_REFLEX','LARP_MODS_DIR','LARP_MODS','VISE_MENU_OVERLAY','VISE_COMPACT_MENU','SIXM_LAUNCH_JOIN'){
        [Environment]::SetEnvironmentVariable($name,$null,'Process')
    }
    foreach($k in $settings.Keys){[Environment]::SetEnvironmentVariable($k,[string]$settings[$k],'Process')}
    [IO.File]::WriteAllText("$script:runFile.console",$o.ConsoleModel)
    Write-SessionMetadata $o
    $env:REMASTER_RR_READY=if($script:optionalGraphics.ray_reconstruction){'1'}else{'0'}
    $env:REMASTER_WARP_READY=if($script:optionalGraphics.frame_warp){'1'}else{'0'}
    $env:REMASTER_ANTILAG2=if($o.AntiLag -and $script:graphics.GPU.Name -match 'Radeon.*RX\s*[5679]\d{3}'){'1'}else{'0'}
    if($env:REMASTER_ANTILAG2 -eq '1'){$env:LARP_REFLEX='off'}
    $env:REMASTER_NR_READY=if($script:optionalGraphics.neural_rendering){'1'}else{'0'}
    [IO.File]::Copy($prefs,"$script:runFile.prefs")
    [IO.File]::WriteAllText("$script:runFile.pending",'Aguardando encerramento da partida')
    # Informe ao motor o instante da escolha Jogar. Só a janela do próprio
    # jogo pode tentar receber o foco e apenas se não houve nova interação.
    $rtx=Get-MfgLaunch $PSScriptRoot $script:graphics.GPU.Name (Read-IniMap "$script:runFile.ini")
    if($rtx){Set-MfgMenuSeen $runner}
    else{$rtx=Get-RtxLaunch $PSScriptRoot $script:graphics.GPU.Name (Read-IniMap "$script:runFile.ini") $script:graphics.GPU.Driver}
    $savedEnv=@{}
    $env:REMASTER_PLAY_TICK=[Environment]::TickCount.ToString([Globalization.CultureInfo]::InvariantCulture)
    try{
        # A extensão é local e opcional. Uma variável global não pode habilitá-la
        # por acidente, nem combinar duas extensões no mesmo processo.
        foreach($name in 'LARP_MFG_UNLOCKER','LARP_DLSS_INT8','LARP_DLSS_INT8_DIR','LARP_DLSS_INT8_FG'){
            $savedEnv[$name]=[Environment]::GetEnvironmentVariable($name,'Process')
            $value=if($rtx){$rtx[$name]}
            [Environment]::SetEnvironmentVariable($name,$value,'Process')
        }
        if($roleplay){Install-RpRuntime $PSScriptRoot}
        $p=Start-Process -FilePath $exe -WorkingDirectory $runner -ArgumentList $runArguments -RedirectStandardOutput "$PSScriptRoot\saida.log" -RedirectStandardError "$PSScriptRoot\jogo.log" -PassThru
    }catch{
        $failure=$_
        if($roleplay){try{Remove-RpRuntime $PSScriptRoot}catch{}}
        throw $failure
    }finally{
        foreach($name in $savedEnv.Keys){[Environment]::SetEnvironmentVariable($name,$savedEnv[$name],'Process')}
        [Environment]::SetEnvironmentVariable("REMASTER_PLAY_TICK",$null,"Process")
    }
    if($roleplay){
        Start-Process -FilePath (Join-Path ([Environment]::SystemDirectory) 'WindowsPowerShell\v1.0\powershell.exe') -WindowStyle Hidden -WorkingDirectory $PSScriptRoot -ArgumentList ('-NoProfile -ExecutionPolicy RemoteSigned -File "'+"$PSScriptRoot\RPFim.ps1"+'" -Partida '+$p.Id)
    }
    if([IO.File]::Exists("$PSScriptRoot\Painel.exe")){
        Start-Process -FilePath "$PSScriptRoot\Painel.exe" -WorkingDirectory $PSScriptRoot -ArgumentList "$($p.Id) $(if($roleplay){1}else{$o.Campaign}) $([IO.Path]::GetFileName($script:runFile))" -WindowStyle Hidden
    }
    Start-SessionReport $PSScriptRoot ([IO.Path]::GetFileName($script:runFile)) $p.Id $roleplay
    return $p.Id
}
