# Exercita as opções que chegam ao processo do jogo sem iniciar um executável.
$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
. "$repo\Transacao.ps1"
. "$repo\Campanha.ps1"
function Check($ok,[string]$name){if(!$ok){throw $name}}
$base=Join-Path ([IO.Path]::GetTempPath()) ('DV-Launch-'+[guid]::NewGuid().ToString('N'))
try{
    $runner=Join-Path $base 'runtime'
    $exe=Join-Path $runner 'vodka.exe'
    $titlePath=Join-Path $base 'game_scarlett_master.exe'
    [void][IO.Directory]::CreateDirectory("$runner\data\7952987A\saves")
    Copy-Item "$repo\Padrao\settings.ini" "$runner\data\7952987A\settings.ini"
    [void][IO.Directory]::CreateDirectory("$runner\sdl3")
    [IO.File]::WriteAllText("$runner\sdl3\SDL3.dll",'biblioteca de teste')
    Check (!(Test-SdlComponent $runner)) 'SDL3 adulterado'
    $o=Get-SessionPlan base 'AMD Radeon RX 7600' $base
    $opt=Get-LaunchSettings $o -BeforeInstall
    Check ($opt.LARP_SDL -eq '0' -and $opt.LARP_DS_TOUCHPAD -eq 'auto' -and $opt.LARP_DS_TRIGGERS -eq 'auto') 'Automático e fallback'
    Check ($opt.LARP_LAZY_PIPELINES -eq '0' -and $opt.LARP_LAZY_DRAWN_REPLAY -eq '0') 'Antecipado'
    Check ($opt.REMASTER_FSR_EARLY_PAIR -ceq '0' -and $opt.REMASTER_FSR_SKIP_MISSED -ceq '0') 'Perfil de teste sem recuperação'
    Check ($opt.REMASTER_FSR_NATIVE_S -ceq '0') 'FSR AA desligado por padrão'
    $o.Remove('FsrNativeS')
    Check ((Get-LaunchSettings $o -BeforeInstall).REMASTER_FSR_NATIVE_S -ceq '0') 'Preferências anteriores não ativam FSR nativo'
    foreach($bad in -1,2,'1',$true){
        $denied=$false
        $o.FsrNativeS=$bad
        try{[void](Get-LaunchSettings $o -BeforeInstall)}catch{$denied=$true}
        Check $denied 'Recusar escolha inválida de FSR nativo'
    }
    $o.FsrNativeS=0
    Check ((Get-LaunchSettings $o -BeforeInstall).LARP_SPREAD -ceq '0') 'Preferências anteriores mantêm os núcleos no padrão'
    foreach($bad in -1,3,'1',$true){
        $denied=$false
        $o.CoreSpread=$bad
        try{[void](Get-LaunchSettings $o -BeforeInstall)}catch{$denied=$true}
        Check $denied 'Recusar distribuição de núcleos inválida'
    }
    $savedBuild=$o.EngineBuild
    foreach($case in @(0,0,'0'),@(0,1,'2'),@(0,2,'1'),@(1,1,'2'),@(1,2,'1')){
        $o.EngineBuild=$case[0];$o.CoreSpread=$case[1]
        Check ((Get-LaunchSettings $o -BeforeInstall).LARP_SPREAD -ceq $case[2]) "Núcleos $($case[1]) no motor $($case[0])"
    }
    foreach($case in @(0,0,'cache','0'),@(2,0,'cache','1'),@(1,0,'cache-novo','1'),@(1,3,'cache-novo','0'),@(0,1,'cache','1')){
        $o.EngineBuild=$case[0];$o.PipelineMode=$case[1];$l=Get-LaunchSettings $o -BeforeInstall
        Check ([IO.Path]::GetFileName($l.LARP_CACHE_DIR) -ceq $case[2] -and $l.LARP_LAZY_PIPELINES -ceq $case[3]) "Cache e preparo do motor $($case[0]), modo $($case[1])"
    }
    $o.PipelineMode=0
    $o.EngineBuild=$savedBuild;$o.CoreSpread=0
    Check ((Get-LaunchSettings $o -BeforeInstall).LARP_HUD_METER -ceq '0') 'Preferências anteriores mantêm o velocímetro do HUD desligado'
    foreach($k in 'HudMeter','HudWarnings','HudTrip','HudRevs','HudSprint','HudHost'){
        foreach($bad in -1,2,'1',$true){
            $denied=$false
            $o.$k=$bad
            try{[void](Get-LaunchSettings $o -BeforeInstall)}catch{$denied=$true}
            Check $denied "Recusar $k inválido"
        }
        $o.$k=0
    }
    # motor, velocímetro, avisos, tela -> variáveis
    foreach($case in @(0,0,0,0,'0','0','auto'),@(0,1,0,0,'1','0','auto'),@(0,0,1,0,'0','1','auto'),@(0,1,1,1,'1','1','1'),@(1,1,1,0,'1','1','auto')){
        $o.EngineBuild=$case[0];$o.HudMeter=$case[1];$o.HudWarnings=$case[2];$o.HudHost=$case[3];$l=Get-LaunchSettings $o -BeforeInstall
        Check ($l.LARP_HUD_METER -ceq $case[4] -and $l.LARP_HUD_WARNINGS -ceq $case[5] -and $l.LARP_HUD_METER_HOST -ceq $case[6]) "HUD $($case[0..3])"
    }
    foreach($case in @(0,1,'1'),@(0,0,'0'),@(1,1,'1')){
        $o.EngineBuild=$case[0];$o.HudTrip=$case[1]
        Check ((Get-LaunchSettings $o -BeforeInstall).LARP_HUD_TRIP -ceq $case[2]) "Hodômetro $case"
    }
    $o.HudTrip=0
    foreach($case in @(0,1,'1'),@(0,0,'0'),@(1,1,'1')){
        $o.EngineBuild=$case[0];$o.HudRevs=$case[1]
        Check ((Get-LaunchSettings $o -BeforeInstall).LARP_HUD_REVS -ceq $case[2]) "Marcha e giro $case"
    }
    $o.HudRevs=0
    foreach($case in @(0,1,'1'),@(0,0,'0'),@(1,1,'1')){
        $o.EngineBuild=$case[0];$o.HudSprint=$case[1]
        Check ((Get-LaunchSettings $o -BeforeInstall).LARP_HUD_SPRINT -ceq $case[2]) "Cronômetro $case"
    }
    $o.HudSprint=0
    $o.EngineBuild=$savedBuild;$o.HudMeter=0;$o.HudWarnings=0;$o.HudHost=0
    $o.FsrNativeS=1
    $o.Scale=9
    $testAA=Get-LaunchSettings $o -BeforeInstall
    Check ($testAA.REMASTER_FSR_NATIVE_S -ceq '1' -and $testAA.LARP_UPSCALER -ceq 'fsr' -and $testAA.LARP_UPSCALER_SCALE -ceq 'native' -and $testAA.LARP_RESOLUTION -ceq '1920x1080') 'FSR nativo solicitado no Series S'
    $o.ConsoleModel='series-x'
    Check ((Get-LaunchSettings $o -BeforeInstall).REMASTER_FSR_NATIVE_S -ceq '0') 'Series X independe da opção do Series S'
    $o.ConsoleModel='series-s'
    $o.Scale=4
    $o.FsrNativeS=0
    $o.Remove('FsrPacing')
    Check ((Get-LaunchSettings $o -BeforeInstall).REMASTER_FSR_EARLY_PAIR -ceq '0') 'Preferência anterior ao ajuste de cadência'
    foreach($bad in -1,2,'1',$true){
        $denied=$false
        $o.FsrPacing=$bad
        try{[void](Get-LaunchSettings $o -BeforeInstall)}catch{$denied=$true}
        Check $denied 'Recusar cadência inválida'
    }
    $o.FsrPacing=1
    foreach($id in 0,1,2){
        $o.FsrVersion=$id
        $o.Scale=6
        $o.Generation=3
        $a=Get-LaunchSettings $o -BeforeInstall
        Check ($a.REMASTER_FSR_IMAGE -ceq @('auto','4','3.1')[$id] -and $a.LARP_FRAME_GENERATOR -ceq 'fsr' -and $a.LARP_FRAME_GENERATION -ceq '2x') 'Versão só na imagem FSR'
        Check ($a.REMASTER_FSR_EARLY_PAIR -ceq '1' -and $a.REMASTER_FSR_SKIP_MISSED -ceq '1') 'Recuperar só com o apresentador FSR'
        $o.Scale=0
        $a=Get-LaunchSettings $o -BeforeInstall
        Check ($a.REMASTER_FSR_IMAGE -ceq 'auto' -and $a.LARP_UPSCALER -ceq 'dlss') 'DLL de imagem independente'
    }
    foreach($bad in -1,3,'1',$true){
        $denied=$false
        $o.FsrVersion=$bad
        try{[void](Get-LaunchSettings $o -BeforeInstall)}catch{$denied=$true}
        Check $denied 'Recusar seletor inválido'
    }
    $o.FsrVersion=0
    $o.FsrPacing=0
    $o.Scale=4
    $o.Generation=1
    $o.PipelineMode=1
    $opt=Get-LaunchSettings $o -BeforeInstall
    Check ($opt.LARP_LAZY_PIPELINES -eq '1' -and $opt.LARP_LAZY_DRAWN_REPLAY -eq '0') 'Sob demanda'
    $o.PipelineMode=2
    $o.PadBackend=1
    $o.PadTouch=1
    $o.PadTriggers=1
    $o.CardBudget=2
    $o.StreamBudget=3
    $opt=Get-LaunchSettings $o -BeforeInstall
    Check ($opt.LARP_LAZY_PIPELINES -eq '1' -and $opt.LARP_LAZY_DRAWN_REPLAY -eq '1') 'Sob demanda e histórico'
    Check ($opt.LARP_SDL -eq '0' -and $opt.LARP_DS_TOUCHPAD -eq 'map' -and $opt.LARP_DS_TRIGGERS -eq 'off') 'Touchpad e gatilhos'
    Check ((Get-RunArguments $o) -match ' --console series-s --card-budget 7168 --stream-budget 4096$') 'Memória'
    Check ($opt.REMASTER_QUAD_HISTORY -ceq '0') 'Histórico sob demanda independente do seletivo'
    $o.PipelineMode=3
    $opt=Get-LaunchSettings $o -BeforeInstall
    Check ($opt.LARP_LAZY_PIPELINES -eq '0' -and $opt.LARP_LAZY_DRAWN_REPLAY -eq '0' -and $opt.REMASTER_QUAD_HISTORY -ceq '1') 'Preparação seletiva e base completa'
    $o=Get-SessionPlan safe 'AMD Radeon RX 7600' $base
    $opt=Get-LaunchSettings $o -BeforeInstall
    Check ($opt.LARP_SDL -eq '0' -and $opt.LARP_DS_TOUCHPAD -eq 'off' -and !$o.PipelineMode -and $opt.REMASTER_QUAD_HISTORY -eq '0' -and (Get-RunArguments $o) -notmatch 'budget') 'Modo seguro'
    $o.CardBudget=1000
    $rejeitado=$false
    try{[void](Get-RunArguments $o)}catch{$rejeitado=$true}
    Check $rejeitado 'Índice de orçamento'
    # Drive the launch settings and INI writer without a graphical device.
    & {
        foreach($part in 'AMD\amd_fidelityfx_loader_dx12.dll','AMD\amd_fidelityfx_upscaler_dx12.dll','runtime\dlss\nvngx_dlss.dll'){
            [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName("$base\$part"))
            [IO.File]::WriteAllText("$base\$part",'teste')
        }
        $catalog=[ordered]@{}
        $json=Get-Content "$repo\opcoes.json" -Encoding UTF8 -Raw|ConvertFrom-Json
        foreach($prop in $json.PSObject.Properties){$catalog[$prop.Name]=$prop.Value}
        $script:restoreDefaults=$true
        foreach($model in 'NVIDIA GeForce RTX 4090','AMD Radeon RX 7600','NVIDIA GeForce RTX 3060'){
            $nv=$model -match 'NVIDIA'
            foreach($full in $true,$false,$true){
                $plan=Get-NativeFramePlan @{Name=$model} $base -FullCity:$full
                $script:edits=$plan.ini.Clone()
                foreach($k in 'frame_warp','reflex','neural_rendering','ray_reconstruction','hdr'){$script:edits[$k]='off'}
                $start=Get-LaunchSettings $plan.profile -BeforeInstall
                $cmd=Get-RunArguments $plan.profile
                $size=if($model -match '4090'){'2560x1440'}else{'1920x1080'}
                $console=if($full -and $model -match '4090'){'series-x'}else{'series-s'}
                Check ($start.LARP_RESOLUTION -ceq $size -and $cmd.EndsWith("--console $console")) "Resolução e console para $model"
                Check ($start.LARP_FRAME_GENERATION -eq 'off' -and $start.LARP_FRAME_RATE -eq '1000' -and $start.LARP_NO_MODS -eq '1') 'Teste sem limitador, geração e mods'
                Check ($start.LARP_UPSCALER_SCALE -ceq 'native' -and $start.REMASTER_FSR_NATIVE_S -ceq [string][int](!$nv)) 'Tratamento de bordas em escala real'
                $cfg=Set-VideoOptions $start
                $map=@{}
                foreach($line in $cfg -split '\r?\n'){
                    if($line -match '^(\w+) = (.+)$'){$map[$Matches[1]]=$Matches[2].Trim()}
                }
                $aa=if($nv){'dlss'}else{'fsr'}
                Check ($map.upscaler -ceq $aa -and $map.upscaler_mode -ceq 'native' -and $map.frame_rate -ceq 'default' -and $map.frame_generation -ceq 'off') "Arquivo nativo de $model"
                foreach($k in $plan.ini.Keys){Check ($map[$k] -ceq $plan.ini[$k]) "Perfil gravado em $k"}
                $label=Get-SessionScenario @{scenario='nativefull';mods=$false} $map $false
                Check (($label -eq 'nativefull') -eq $full) "Configuração reconhecida de $model"
            }
        }
        $script:restoreDefaults=$false
        $script:edits=@{}
    }
    & {
        . "$repo\Shaders.ps1"
        $script:graphics=@{GPU=@{Name='NVIDIA GeForce RTX 4090'}}
        $script:attempts=0
        $script:answer='Drain and Reset'
        function Read-NvidiaRecoveryRows {"NVIDIA GeForce RTX 4090, $script:answer"}
        function Confirm-RequestedGraphics($o){}
        function Get-RunArguments($o){$script:attempts++;throw 'Início simulado'}
        function Invoke-Options([bool]$saveOnly){$script:attempts++;$script:saveSucceeded=$saveOnly}
        foreach($test in {Start-Campaign $o},{Save-PreparationOptions}){
            $blocked=$false
            try{[void](& $test)}catch{$blocked=$_.Exception.Message.Contains('Drain and Reset')}
            Check ($blocked -and !$script:attempts) 'Interromper antes de gravar opções, mexer nos saves ou iniciar o jogo'
        }
        $script:answer='None'
        $opened=$false
        try{[void](Start-Campaign $o)}catch{$opened=$_.Exception.Message -ceq 'Início simulado'}
        Check ($opened -and (Save-PreparationOptions) -and $script:attempts -eq 2) 'Nova consulta nas duas ações'
        function Invoke-Options([bool]$saveOnly){$script:saveSucceeded=$false}
        Check (!(Save-PreparationOptions)) 'Falha ao salvar ainda impede o preparo'
    }
    'Limites de memória, carregamento, controle e modo seguro OK'
}finally{
    if([IO.Directory]::Exists($base) -and [IO.Path]::GetDirectoryName($base) -eq [IO.Path]::GetTempPath().TrimEnd('\') -and [IO.Path]::GetFileName($base) -match '^DV-Launch-[0-9a-f]{32}$'){Remove-Item -LiteralPath $base -Recurse -Force}
}
