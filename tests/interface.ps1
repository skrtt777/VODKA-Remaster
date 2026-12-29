# Trecho executado só no ambiente descartável de tests/painel.ps1.
if(!$Teste -or [IO.Path]::GetFileName($PSScriptRoot) -notmatch '^DV-WPF-[0-9a-f]{32}$'){throw 'Requer instalação descartável'}
function Check($ok,$label){if(!$ok){throw $label}}
function Capture([string]$name){
    $win.UpdateLayout()
    $im=[Windows.Media.Imaging.RenderTargetBitmap]::new(1280,720,96,96,[Windows.Media.PixelFormats]::Pbgra32)
    $im.Render($win.Content)
    $png=[Windows.Media.Imaging.PngBitmapEncoder]::new()
    $png.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($im))
    $stream=[IO.File]::Create("$PSScriptRoot\tela-$name.png")
    try{$png.Save($stream)}finally{$stream.Dispose()}
}
function SimulateClick($name){
    $b=$win.FindName($name)
    $b.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent,$b))
}
Check ($win.FindName('MouseY').IsEnabled -and !$win.FindName('MouseY').IsChecked -and $win.FindName('MouseYSense').Text -match 'olha para cima') 'Direção inicial do mouse'
Check $script:profileInvalid 'Preferências corrompidas'
$invalidPath=$false
try{Save-GamePath "$PSScriptRoot\dummy.exe"}catch{$invalidPath=$true}
Check ($invalidPath -and (Read-GamePath) -eq "$PSScriptRoot\dummy.exe") 'Seleção inválida'
[IO.File]::WriteAllText("$PSScriptRoot\game_scarlett_master.exe",'teste')
Save-GamePath "$PSScriptRoot\game_scarlett_master.exe"
Check ((Read-GamePath) -eq "$PSScriptRoot\game_scarlett_master.exe") 'Localizar jogo'
Check ($ui.stage -eq 'Home' -and $win.FindName('Home').Visibility -eq 'Visible' -and $win.FindName('General').Visibility -eq 'Collapsed') 'Abrir em Início'
$motor=$win.FindName('EngineBuild')
$expected=0
Check ($motor.Items.Count -eq 3 -and $motor.SelectedIndex -eq $expected) 'Motor inicial conforme a placa'
$plain=@{Scale=3;Frames=0;Display=0};$safe=@{Scale=4;Frames=3;Display=2}
Check ((Test-DirectWrites $plain 'NVIDIA GeForce RTX 4090') -and !(Test-DirectWrites $plain 'AMD Radeon RX 7600') -and !(Test-DirectWrites $plain '') -and !(Test-DirectWrites $safe 'NVIDIA GeForce RTX 4090')) 'Gravação direta só em NVIDIA e fora do Modo seguro'
foreach($case in @(0,0),@(1,0),@(2,2)){
    $moved=Convert-EngineChoice ([pscustomobject]@{EngineBuild=$case[0]})
    Check ($moved.EngineBuild -eq $case[1] -and $moved.EngineSet -eq 2) "Escolha antiga $($case[0]) vira $($case[1])"
}
Check ((Convert-EngineChoice ([pscustomobject]@{EngineBuild=1;EngineSet=2})).EngineBuild -eq 1) 'Escolha nova do motor novo fica'
$motor.SelectedIndex=0
Update-Home
Check ($win.FindName('HomeSummary').Text -match '×' -and $win.FindName('HomeSummary').ActualWidth -gt 0) 'Resumo da partida'
Capture 'novo'
$cfg=Get-LaunchSettings (Get-FormProfile) -BeforeInstall
$direct=if(Test-DirectWrites (Get-FormProfile) $script:graphics.GPU.Name){'1'}else{'0'}
Check ($cfg.LARP_HEAP_DIRECT_FREE -eq $direct -and $cfg.LARP_HEAP_DIRECT_NOWAIT -eq $direct) 'Gravação direta no motor padrão'
[void][IO.Directory]::CreateDirectory("$PSScriptRoot\motores")
[IO.File]::WriteAllText("$PSScriptRoot\motores\novo.exe",'novo')
[IO.File]::WriteAllText("$PSScriptRoot\motores\remaster.exe",'padrao')
Sync-EngineFile (Get-FormProfile)
Check ([IO.File]::ReadAllText($exe) -eq 'padrao') 'Copiar o motor padrão'
$motor.SelectedIndex=1
$cfg=Get-LaunchSettings (Get-FormProfile) -BeforeInstall
Check ($cfg.LARP_HEAP_DIRECT_FREE -eq $direct -and $cfg.LARP_HEAP_DIRECT_NOWAIT -eq $direct) 'Gravação direta no motor novo'
Sync-EngineFile (Get-FormProfile)
Check ([IO.File]::ReadAllText($exe) -eq 'novo') 'Copiar o motor novo'
SimulateClick 'HomeBalanced'
Check ($ui.stage -eq 'Home' -and $script:scenario -eq 'recommended' -and (Get-FormProfile).EngineBuild -eq 1) 'Perfil pronto mantém o motor'
$motor.SelectedIndex=1
SimulateClick 'HomeSafe'
Check ($ui.stage -eq 'Home' -and (Get-FormProfile).EngineBuild -eq 0 -and (Get-FormProfile).Frames -eq 3) 'Modo seguro usa o motor padrão'
# GTA6 RP: terceira opção, variáveis e janela própria.
$motor.SelectedIndex=2
Check ([string]$win.FindName('Play').Content -match 'RP' -or $inGame) 'Botão Jogar do RP'
$rpForm=Get-FormProfile
$cfg=Get-LaunchSettings $rpForm -BeforeInstall
Check ($cfg.LARP_HEAP_DIRECT_FREE -ceq $(if(Test-DirectWrites $rpForm $script:graphics.GPU.Name){'1'}else{'0'})) 'Gravação direta no RP'
foreach($k in 'LARP_HUD_METER','LARP_HUD_WARNINGS','LARP_HUD_TRIP','LARP_HUD_REVS','LARP_HUD_SPRINT'){Check ($cfg[$k] -ceq '1') "RP liga $k"}
Check ($rpForm.EngineBuild -eq 2 -and $rpForm.HudMeter -eq 0) 'O RP não muda as escolhas de Mods'
Capture 'rp-inicio'
$w=New-RpWindow
$w.ShowInTaskbar=$false;$w.ShowActivated=$false;$w.Opacity=0;$w.WindowStartupLocation='Manual';$w.Left=-4000;$w.Show()
foreach($id in $rpPages.Keys){
    Open-RpPage $id
    if($id -eq 'Hotkeys'){
        Check (Invoke-RpKey 0x72 $true) 'Tecla F3'
        [void](Invoke-RpKey 0x72 $false);[void](Invoke-RpKey 0x25 $true);[void](Invoke-RpKey 0x25 $false)
        Check (!(Invoke-RpKey 0x5A $true) -and !(Invoke-RpKey 0x09 $true)) 'Tecla sem função'
        Update-RpPad 0x1000;Check $script:rpUi.hit['p4096'] 'Botão A';Update-RpPad 0
        [void](Invoke-RpKey 0xBC $true)
        Check ($w.FindName('Score').Text -eq '3 de 12') "Contagem $($w.FindName('Score').Text)"
    }else{Check (!(Invoke-RpKey 0x72 $true)) 'Teste só na página Teclas'}
    $w.UpdateLayout()
    $im=[Windows.Media.Imaging.RenderTargetBitmap]::new(1040,660,96,96,[Windows.Media.PixelFormats]::Pbgra32)
    $im.Render($w.Content);$png=[Windows.Media.Imaging.PngBitmapEncoder]::new();$png.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($im))
    $f=[IO.File]::Create("$PSScriptRoot\tela-rp-$id.png");try{$png.Save($f)}finally{$f.Dispose()}
}
$w.Close()
$motor.SelectedIndex=0
[IO.File]::Delete($exe)
# Toda página abre, mostra só a si mesma e acende uma única área do menu.
foreach($name in $pages.Keys){
    SimulateClick ($name+'Tab');$win.UpdateLayout()
    $shown=@($pages.Keys|Where-Object{$win.FindName($_).IsVisible});$lit=@($pageAreas.Keys|Where-Object{[string]$win.FindName($_).BorderBrush -ne '#00FFFFFF'})
    Check ($ui.stage -eq $name -and $shown.Count -eq 1 -and $shown[0] -eq $name -and $lit.Count -eq 1 -and $lit[0] -eq $pages[$name][0]) "Navegar até $name"
    Capture "p-$name"
}
foreach($pair in @('ModsNav','Mods'),@('SettingsNav','General'),@('PerfNav','Pc')){SimulateClick $pair[0];Check ($ui.stage -eq $pair[1]) "Área $($pair[1])"}
SimulateClick 'ProfilesTab'
Capture 'perfis'
SimulateClick 'ModsTab'
Capture 'mods'
SimulateClick 'ProfilesTab'
$win.FindName('Profiles').ScrollToEnd()
Capture 'controles'
Open-Page 'Tuning'
$win.FindName('PrepareMode').BringIntoView()
$win.UpdateLayout()
$profiles=$win.FindName('Tuning')
$profiles.ScrollToVerticalOffset([math]::Max([double]0,[double]($profiles.VerticalOffset-118)))
$again=$win.FindName('PrepareRecheck')
$driverTest=$win.FindName('PrepareDriver')
$prepTest=$win.FindName('PrepareMode')
Check (!$driverTest.IsChecked -and $driverTest.IsEnabled) 'Rever o driver é opcional'
$driverTest.IsChecked=$true
$prepTest.SelectedIndex=0
Check (!$driverTest.IsChecked -and !$driverTest.IsEnabled) 'Modo rápido não testa o driver'
$prepTest.SelectedIndex=1
Check (!$driverTest.IsChecked -and $driverTest.IsEnabled) 'Modo equilibrado libera a verificação'
Check (!$again.IsChecked -and $again.Foreground.ToString() -eq '#FFE2E1F8') 'Releitura opcional e legível'
$note=$win.FindName('PrepareNote')
$oldText=$note.Text
$sample="scan_cache   reused=15 bytes=4294967296 indexed=15 refresh=false saved=true`npipeline_reuse same_run=1200 previous=0 state=cold`npipelines    1200 reused, 1600 created`ntiming       wall_ms=21056 scan_ms=5400 dedup_ms=120`nprepared     2800/2810 shaders (2700 cached, 100 newly translated, 2800 pipelines, 10 skipped)"
$progress=Get-PreparationProgress $sample '' $true 0
$note.Text="00:00:21   ·   $($progress.message)"
$win.FindName('PrepareBar').Value=$progress.percent
$win.UpdateLayout()
Capture 'preparo'
$pace=$win.FindName('FsrPacing')
$pace.Parent.Parent.BringIntoView()
$pace.SelectedIndex=1
$aaS=$win.FindName('FsrNativeS')
Check ($aaS.Items.Count -eq 2 -and $aaS.ActualWidth -ge 280) 'Seleção de FSR AA no Series S legível'
Capture 'cadencia'
Check ($pace.ActualWidth -ge 280 -and $pace.SelectedItem -match 'Recuperar') 'Cadência legível'
$pace.SelectedIndex=0
$note.Text=$oldText
$win.FindName('PrepareBar').Value=0
Open-Page 'Profiles'
$win.FindName('Profiles').ScrollToHome()
SimulateClick 'StandardTest'
Check ((Get-FormProfile).Scale -eq 4 -and $script:scenario -eq 'base') 'Perfil comum'
SimulateClick 'QualityTest'
Check ((Get-FormProfile).Generation -eq 1) 'Sem FG'
SimulateClick 'SafeMode'
$o=Get-FormProfile
Check ($o.Scale -eq 4 -and $o.Display -eq 2 -and $o.Frames -eq 3 -and $o.SkipMods -and $o.Generation -eq 1) 'Modo seguro'
$win.FindName('CardBudget').SelectedIndex=2
$win.FindName('StreamBudget').SelectedIndex=3
Check ((Get-FormProfile).FsrPacing -eq 0 -and (Get-FormProfile).FsrNativeS -eq 0) 'Cadência padrão e FSR AA experimental desligado no modo seguro'
$cores=$win.FindName('CoreSpread')
Check ($cores.Items.Count -eq 3 -and (Get-FormProfile).CoreSpread -eq 0) 'Núcleos no padrão no modo seguro'
$cores.SelectedIndex=2
$hud=$win.FindName('HudMeter');$avisos=$win.FindName('HudWarnings')
Check ($hud.Items.Count -eq 2 -and $avisos.Items.Count -eq 2 -and (Get-FormProfile).HudMeter -eq 0 -and (Get-FormProfile).HudWarnings -eq 0 -and (Get-FormProfile).HudTrip -eq 0 -and (Get-FormProfile).HudRevs -eq 0 -and (Get-FormProfile).HudSprint -eq 0) 'Mods do HUD desligados por padrão'
$hud.SelectedIndex=1;$avisos.SelectedIndex=1
$aaS.SelectedIndex=1
$win.FindName('FsrPacing').SelectedIndex=1
$win.FindName('ProfileName').Text='Teste portátil'
$motor.SelectedIndex=0
SimulateClick 'StoreProfile'
Check ($ui.profilePaths.Count -eq 1) 'Guardar'
$p=Read-PortableProfile $ui.profilePaths[0]
Check ($p.profile.Display -eq 2 -and $p.ini.Count -eq 124 -and $p.profile.CardBudget -eq 2 -and $p.profile.StreamBudget -eq 3 -and $p.profile.FsrPacing -eq 1 -and $p.profile.FsrNativeS -eq 1) 'Perfil portátil'
Invoke-Options $true
Check ((Read-Preferences).Display -eq 2 -and (Read-Preferences).CardBudget -eq 2 -and (Read-Preferences).StreamBudget -eq 3 -and (Read-Preferences).FsrPacing -eq 1 -and (Read-Preferences).FsrNativeS -eq 1 -and (Read-Preferences).EngineBuild -eq 0) 'Persistência'
Check ((Read-Preferences).CoreSpread -eq 2 -and $p.profile.CoreSpread -eq 2) 'Guardar a distribuição de núcleos'
$cores.SelectedIndex=0
Check ((Read-Preferences).HudMeter -eq 1 -and (Read-Preferences).HudWarnings -eq 1) 'Guardar os mods do HUD'
$hud.SelectedIndex=0;$avisos.SelectedIndex=0
$motor.SelectedIndex=1
SimulateClick 'Reset'
Check ($motor.SelectedIndex -eq 0) 'Recarregar o motor salvo'
Check ($cores.SelectedIndex -eq 2) 'Recarregar os núcleos salvos'
Check ($hud.SelectedIndex -eq 1 -and $avisos.SelectedIndex -eq 1) 'Recarregar os mods do HUD salvos'
Check ((Read-IniMap "$runner\data\7952987A\settings.ini").upscaler -eq 'off') 'INI'
$win.FindName('Resolution').SelectedIndex=10
$win.FindName('CardBudget').SelectedIndex=0
$win.FindName('StreamBudget').SelectedIndex=0
$win.FindName('FsrPacing').SelectedIndex=0
$aaS.SelectedIndex=0
SimulateClick 'Reset'
Check ($aaS.SelectedIndex -eq 1 -and $pace.SelectedIndex -eq 1) 'Restaurar as duas opções de FSR'
$win.FindName('Resolution').SelectedIndex=10
$win.FindName('CardBudget').SelectedIndex=0
$win.FindName('StreamBudget').SelectedIndex=0
$pace.SelectedIndex=0
$aaS.SelectedIndex=0
Invoke-Options $true
Check ((Read-MenuOptions).Resolution -eq 10) 'Resolução de dois dígitos'
SimulateClick 'LoadProfile'
Check ((Get-FormProfile).FsrPacing -eq 1 -and (Get-FormProfile).FsrNativeS -eq 1) 'Importar cadência e FSR AA'
$oldProfile=[IO.File]::ReadAllText($ui.profilePaths[0])|ConvertFrom-Json
Check ($oldProfile.profile.EngineBuild -eq 0) 'Exportar o motor'
Check ($win.FindName('Resolution').SelectedIndex -eq 2 -and $win.FindName('CardBudget').SelectedIndex -eq 2 -and $win.FindName('StreamBudget').SelectedIndex -eq 3) 'Restauração'
$before=[IO.File]::ReadAllText($prefs)
[IO.File]::WriteAllText($prefs,$before+' ')
$blocked=$false
try{Invoke-Options $true}catch{$blocked=$_.Exception.Message -match 'Outra janela'}
Check $blocked 'Gravação concorrente'
SimulateClick 'Reset'
SimulateClick 'RemoveProfile'
Check (!$ui.profilePaths.Count) 'Arquivar'
Open-Page 'Advanced'
$category.SelectedIndex=0
Capture 'avancado'
$star=$options.Children[0].Children[0].Children[0]
Set-OptionFavorite $star
$category.SelectedItem='Favoritos'
Check ($options.Children.Count -eq 1) 'Favoritos'
Reset-VisibleOptions
$category.SelectedIndex=0
$search.Text='campo de visao'
Show-Options
Check ($options.Children.Count -eq 1 -and $options.Children[0].Children[1].Items.Count -eq 52) 'Campo de visão'
$search.Text=''
Move-MenuTab -1
Check ($ui.stage -eq 'Pads') 'Atalho'
Open-Page 'Pc'
Capture 'pc'
Check ($win.FindName('SessionOverview').Visibility -eq 'Collapsed') 'Sem partida'
Check (!$win.FindName('PreviewReport').IsEnabled -and !$win.FindName('ReportPC').IsChecked) 'Sem partida não há prévia ou seleção opcional'
Check ($win.FindName('ReadReports').IsEnabled -and $win.FindName('ShareNote').Text -match 'exporte.*envie') 'Leitor e explicação de envio manual disponíveis mesmo sem partida'
& {
    $probe=@{file=''}
    function Start-Process([string]$FilePath){$probe.file=$FilePath}
    Open-LocalReportReader $PSScriptRoot
    Check ($probe.file -ieq (Join-Path $PSScriptRoot 'Ler-resumos.html')) 'Leitor abre só a página local'
}
$example=[pscustomobject]@{
    cargaAlta=[pscustomobject]@{janelas=32;cargaDoPiorTrecho=[pscustomobject]@{cpu=[pscustomobject]@{total=90.2;jogo=55.8;outros=34.4};desenhosPorQuadro=6517;desenhosDescartados=1;emCompilacao=1};meta3060=[pscustomobject]@{base30=27;base30Saida60=23;comSaida=29;comGeracao=26;menorSaida=44.5};acimaDe33ms=253;segundos=162.7;janelasMaisDensas=7;desenhosMinimos=4800;fpsBaseDensos=35.32;fpsBaseMinimo=27.1;fpsUmPorCento=25.96;segundosDoLote=5.05;loteMaisLento=20;maiorIntervaloMs=143.75;acimaDe100ms=3;acimaDe50ms=15;janelasEmCompilacao=2;janelasComDescartes=1;desenhosDescartados=3}
    usoDeCPU=[pscustomobject]@{amostras=30;segundos=152.34;total=84.9;jogo=46.7;outros=38.2}
    memoriaDeVideo=[pscustomobject]@{amostras=30;picoMiB=6673;orcamentoNoPicoMiB=21840;menorOrcamentoMiB=21840;menorFolgaMiB=15167;maiorPercentual=30.6;pertoDoLimite=0;acimaDoLimite=0}
    janelas=30;excluidas=15;gpu='NVIDIA GeForce RTX 4090';resolucao='1920x1080';console='series-s'
    primeiroPlano=30;segundoPlano=0;janelasComGeracao=30;quadrosGeradosConfirmados=5980
    duracaoSegundos=152.34;medianaFPS=39.74;medianaApresentados=78.9;medianaP99ms=32.17
    medianaP50ms=25;medianaP95ms=30;pausas50PorMinuto=1;pausas100PorMinuto=0
    encerramento='prazo';encerramentoConfirmado=$true;filaDeSavesConcluida=$true;carregamento='padrão'
    solicitado=@{upscaler='fsr';upscaler_mode='quality';frame_generation='2x';frame_generator='fsr';reflex='off'}
    ultimaEmJogo=@{scale_req='fsr';scale='fsr';fg='fsr';reflex='off';present_fps=78.8;base_fps=39.69;render='1280x720';output='1920x1080'}
}
Show-SessionOverview $example
Check ($win.FindName('Privacy').Content -eq 'Privacidade' -and $win.FindName('Record').ToolTip -match 'diagnóstico') 'Acesso permanente ao aviso e alcance do CSV'
Check ($win.FindName('MeasuredBase').Text -eq '39,74' -and $win.FindName('MeasuredOut').Text -eq '78,9' -and $win.FindName('MeasuredP99').Text -eq '32,17') 'Resumo da partida em português'
Check ($win.FindName('SessionNotice').Visibility -eq 'Collapsed' -and $win.FindName('SessionReport').Visibility -eq 'Collapsed') 'Relatório inicial'
Check ($win.FindName('SessionFG').Visibility -eq 'Collapsed') 'Ocultar contagem incompleta'
$example|Add-Member -NotePropertyName geracaoMedida -NotePropertyValue ([pscustomobject]@{tecnologia='fsr';versao='3.1.6';extrasPorCem=92.4;quadrosBase=5000;quadrosGerados=4620})
Show-SessionOverview $example
Check ($win.FindName('SessionFG').Visibility -eq 'Visible' -and $win.FindName('SessionFG').Text -match 'FSR 3.1.6.*92,4 extras' -and $win.FindName('SessionNotice').Text -match '60 FPS') 'Resultado da geração com base baixa'
$example.medianaFPS=60
Show-SessionOverview $example
Check ($win.FindName('SessionNotice').Text -notmatch '60 FPS') 'Aviso na base recomendada'
$example.medianaFPS=39.74
$example.geracaoMedida.tecnologia='dlss'
Show-SessionOverview $example
Check ($win.FindName('SessionNotice').Text -notmatch 'AMD') 'Recomendação exclusiva de FSR'
$example.geracaoMedida=$null
Show-SessionOverview $example
Check ($win.FindName('SessionFG').Visibility -eq 'Collapsed' -and !$win.FindName('SessionFG').Text) 'Limpar a geração da sessão anterior'
Check ($win.FindName('VideoMemory').Visibility -eq 'Visible' -and $win.FindName('VideoPeak').Text -match '6,52 GiB' -and $win.FindName('VideoFraction').Text -match '30,6%' -and [math]::Abs($win.FindName('VideoGauge').RenderTransform.ScaleX-0.306) -lt .001) 'Pico e orçamento da memória de vídeo'
Check ($win.FindName('CpuLoad').Visibility -eq 'Visible' -and $win.FindName('CpuTotal').Text -match '84,9%' -and $win.FindName('CpuGame').Text -match '46,7%' -and $win.FindName('CpuOther').Text -match '38,2%') 'Tempo médio de CPU'
Check ([math]::Abs($win.FindName('FreeTime').Width.Value-15.1) -lt .01) 'Folga de CPU'
Check ($win.FindName('HeavyView').Visibility -eq 'Visible' -and $win.FindName('HeavyDense').Text -eq '35,32 FPS' -and $win.FindName('HeavySlow').Text -eq '25,96 FPS' -and $win.FindName('HeavyHint').Text -match 'com compilação') 'Estresse sem confundir FPS base com geração'
Check ($win.FindName('HeavyWorst').ToolTip -match '90,2%.*55,8%.*34,4%' -and $win.FindName('SessionReport').Text -match 'CPU no pior trecho') 'CPU no ponto de queda'
$goalView=$win.FindName('HeavyGoals')
Check ($goalView.Visibility -eq 'Visible' -and $win.FindName('HeavyGoal').Text -match '3 sem leitura.*253 quadros') '30 e 60 no mesmo trecho e dados em falta'
Check ($win.FindName('HeavyBaseCount').Text -eq '27/32' -and $win.FindName('HeavyBothCount').Text -eq '23/32') 'Metas separadas'
Check ($win.FindName('HeavyBaseBar').RenderTransform.ScaleX -eq 27/32 -and $win.FindName('HeavyBothBar').RenderTransform.ScaleX -eq 23/32) 'Barras com o mesmo denominador'
$refTargets=$example.cargaAlta.meta3060
$example.cargaAlta.meta3060=[pscustomobject]@{base30=32;base60=12;base30Saida60=12;comSaida=32;semAmpliacaoEsemGeracao=32;nativos60=11;escalaNativa=30;resolucaoNativa='2560x1440';acimaDe16ms=2401}
Show-HeavyLoad $example.cargaAlta
Check ($win.FindName('HeavyBothLabel').Text -eq '60 FPS nativos' -and $win.FindName('HeavyBaseCount').Text -eq '12/32' -and $win.FindName('HeavyBothCount').Text -eq '11/32') '60 nativos medidos separadamente da base'
Check ($win.FindName('HeavyGoal').Text -match '30/32.*2560x1440.*2401.*16,67') 'Resolução, cobertura e orçamento para base nativa'
$example.cargaAlta.meta3060.escalaNativa=0
$example.cargaAlta.meta3060.nativos60=0
Show-HeavyLoad $example.cargaAlta
Check ($win.FindName('HeavyBothCount').Text -eq '—' -and $win.FindName('HeavyGoal').Text -match 'sem confirmação') 'Escala nativa sem cobertura'
$example.cargaAlta.meta3060=$refTargets
Show-HeavyLoad $example.cargaAlta
Check ($win.FindName('HeavyBothLabel').Text -eq '30 reais e 60 de saída') 'Exibição anterior restaurada'
$originalPC=$ui.pc
$infoTeste=[pscustomobject]@{CPU='AMD Ryzen 5 5600';RAM=32.0;VRAM=24;Hz=144;Driver='1.2.3.4';GPU=$example.gpu;Summary=$example;Tests=@{};Details=@{usuario='segredo'};History=@()}
$example|Add-Member -NotePropertyName driver -NotePropertyValue $infoTeste.Driver
Show-Hardware $infoTeste
Check ($win.FindName('PreviewReport').IsEnabled -and !$win.FindName('ReportPC').IsChecked) 'Prévia sem dados opcionais por padrão'
Capture 'partida'
$win.FindName('Pc').ScrollToVerticalOffset(42)
Capture 'carga'
Check ($goalView.ActualHeight -gt 0 -and $goalView.ActualWidth -gt 0) 'Medições de 30 e 60 visíveis'
$win.FindName('OptionsScroll').ScrollToTop()
$win.FindName('Pc').ScrollToTop()
SimulateClick 'PreviewReport'
$jsonViewer=$win.FindName('PreviewJson')
Check ($jsonViewer.IsReadOnly -and !$jsonViewer.IsUndoEnabled -and $jsonViewer.Text -ceq (ConvertTo-SessionJson $example) -and $jsonViewer.Text -notmatch 'pcAtual|segredo') 'Prévia fiel ao arquivo sem dados adicionais'
Capture 'previa'
$win.FindName('ReportPC').IsChecked=$true
Check ($jsonViewer.Text -ceq (ConvertTo-SessionJson $example $infoTeste) -and $jsonViewer.Text -match 'pcAtual' -and $jsonViewer.Text -notmatch 'segredo' -and $win.FindName('PreviewHint').Text -match 'Desmarque') 'Inclusão opcional no conteúdo'
$win.FindName('ReportPC').IsChecked=$false
Check ($jsonViewer.Text -notmatch 'pcAtual|Ryzen|segredo' -and !$jsonViewer.CanUndo) 'Retirada integral dos opcionais'
SimulateClick 'PreviewReport'
Check (!$jsonViewer.Text -and $win.FindName('PreviewPanel').Visibility -eq 'Collapsed') 'Recolher limpa a prévia'
$win.FindName('ReportPC').IsChecked=$true
SimulateClick 'PreviewReport'
Show-Hardware $originalPC
Check (!$jsonViewer.Text -and !$win.FindName('ReportPC').IsChecked -and !$win.FindName('PreviewReport').IsEnabled) 'Troca de sessão limpa seleção e prévia'
$example.cargaAlta.fpsUmPorCento=$null
$example.cargaAlta.acimaDe33ms=$null
$example.cargaAlta.meta3060=$null
$example.cargaAlta.cargaDoPiorTrecho=$null
$example.cargaAlta.janelasEmCompilacao=0
$example.cargaAlta.janelasComDescartes=0
Show-SessionOverview $example
Check ($win.FindName('HeavySlow').Text -eq '—' -and $win.FindName('HeavyHint').Text -match 'Grave') 'Sem CSV não inventar 1% low'
Check (!$win.FindName('HeavyWorst').ToolTip -and $goalView.Visibility -eq 'Collapsed') 'Sessão anterior sem contagens de 30/60'
$example.cargaAlta=$null
$budget=$example.memoriaDeVideo
$simulated=$example.PSObject.Copy()
$simulated|Add-Member -NotePropertyName limiteConfirmadoMiB -NotePropertyValue 12288
$simulated|Add-Member -NotePropertyName limiteVramMiB -NotePropertyValue 12288
$simulated|Add-Member -NotePropertyName memoriaDoMotor -NotePropertyValue ([pscustomobject]@{amostras=30;picoMiB=6673;orcamentoNoPicoMiB=12288;menorOrcamentoMiB=12288;menorFolgaMiB=5615;maiorPercentual=54.3;pertoDoLimite=0;acimaDoLimite=0})
Show-SessionOverview $simulated
Check ($win.FindName('VideoTip').Text -match 'Teto de 12.*5615 MiB' -and $win.FindName('VideoFraction').Text -match '54,3%' -and [math]::Abs($win.FindName('VideoGauge').RenderTransform.ScaleX-0.543) -lt .001) 'A barra usa o menor orçamento confirmado'
Check ($win.FindName('SessionReport').Text -match '21840 MiB' -and $win.FindName('SessionReport').Text -match 'Teto confirmado pelo motor   12288 MiB') 'Separar o orçamento do Windows e o teto do motor'
$simulated.limiteConfirmadoMiB=$null
Show-SessionOverview $simulated
Check ($win.FindName('VideoTip').Text -match 'sem confirmação' -and $win.FindName('VideoFraction').Text -match '30,6%') 'A preferência sozinha não comprova um teto ativo'
$example.memoriaDeVideo=[pscustomobject]@{amostras=20;picoMiB=7250;orcamentoNoPicoMiB=8000;menorOrcamentoMiB=6700;menorFolgaMiB=50;maiorPercentual=99.3;pertoDoLimite=10;acimaDoLimite=0}
Show-SessionOverview $example
Check ($win.FindName('VideoTip').Text -match '50 MiB' -and $win.FindName('VideoFraction').Text -match '99,3%') 'Aviso de margem reduzida'
$example.memoriaDeVideo=[pscustomobject]@{amostras=30;picoMiB=7600;orcamentoNoPicoMiB=8100;menorOrcamentoMiB=5800;menorFolgaMiB=-300;maiorPercentual=104.3;pertoDoLimite=3;acimaDoLimite=2}
Show-SessionOverview $example
Check ($win.FindName('VideoGauge').RenderTransform.ScaleX -eq 1 -and $win.FindName('VideoFraction').Text -match '104,3%' -and $win.FindName('VideoTip').Text -match '300 MiB') 'Excesso visível sem ultrapassar a barra'
Check ($win.FindName('SessionReport').Text -match '7600 MiB' -and $win.FindName('SessionReport').Text -match '5800 MiB') 'Pico e menor orçamento na mesma partida'
Check ($win.FindName('VideoTip').Text -match 'sem geração' -and $win.FindName('VideoTip').Text -notmatch 'Series S') 'Não sugerir o perfil já ativo'
Check ((Get-VideoAdvice @{console='series-x'}) -match 'Series S') 'Memória e console'
Check ((Get-VideoAdvice @{resolucao='2560x1440'}) -match '1920') 'Memória e resolução'
Check ((Get-VideoAdvice @{solicitado=@{texture_detail='full'}}) -match 'texturas') 'Memória e texturas'
Check ((Get-VideoAdvice @{solicitado=@{texture_detail='2 levels down'}}) -match 'aplicativos') 'Texturas já reduzidas'
Capture 'pressao'
$example.memoriaDeVideo=$null
$example.usoDeCPU=$null
Show-SessionOverview $example
Check ($win.FindName('CpuLoad').Visibility -eq 'Collapsed') 'Sem CPU registrada'
Check ($win.FindName('VideoMemory').Visibility -eq 'Collapsed') 'Não exibir barra do teste anterior'
$example.memoriaDeVideo=$budget
Show-SessionOverview $example
SimulateClick 'ShowSession'
Check ($win.FindName('SessionReport').Visibility -eq 'Visible' -and $win.FindName('SessionReport').Text -match 'fila de gravações') 'Mais detalhes'
Capture 'detalhes'
Show-StabilityReview $null
Check (!$win.FindName('ExportRuns').IsEnabled -and $win.FindName('StartsBar').Value -eq 0) 'Relatório sem sessão'
$exampleRuns=[pscustomobject]@{
    aberturasSeguidas=8;maiorSemModsSegundos=7320;maiorComModsSegundos=4680
    sessoes=@(1..8|ForEach-Object {@{estado='confirmada'}});falhas=0;naoConfirmadas=0
}
Show-StabilityReview $exampleRuns
Check ($win.FindName('ExportRuns').IsEnabled -and $win.FindName('StartsBar').Value -eq 8 -and $win.FindName('CleanBar').Value -eq 7200 -and $win.FindName('ModsValue').Text -eq '78 / 120 min') 'Progresso da estabilidade'
Open-Page 'Tests'
$win.FindName('ExportRuns').BringIntoView()
Capture 'estabilidade'
SimulateClick 'CheckRuns'
$timerWatch=[Diagnostics.Stopwatch]::StartNew()
while($script:reviewJob -and $timerWatch.Elapsed.TotalSeconds -lt 12){
    [void]$script:reviewJob.work.AsyncWaitHandle.WaitOne(100)
    Complete-StabilityReview
}
Check (!$script:reviewJob -and $win.FindName('CheckRuns').IsEnabled -and !$win.FindName('ExportRuns').IsEnabled -and $win.FindName('RunNote').Text -match 'Ainda não há partidas') 'Análise local da instalação vazia'

SimulateClick 'ShowSession'
Check ($win.FindName('SessionReport').Visibility -eq 'Collapsed') 'Menos detalhes'
$example.primeiroPlano=0;$example.segundoPlano=30;$example.medianaApresentados=$null;$example.janelasComGeracao=0
Show-SessionOverview $example
Check ($win.FindName('MeasuredOut').Text -eq '—' -and $win.FindName('SessionNotice').Text -match 'primeiro plano') 'Saída não confirmada e foco'
Capture 'segundo-plano'
Show-SessionOverview $null
SimulateClick 'GuideTab'
# Cartão do DLSS 5: ligar, mudar a qualidade e desligar, sem baixar nem gravar.
if(Get-NrModel $script:graphics.GPU.Name){
    Check ($win.FindName('NrCard').Visibility -eq 'Visible' -and $win.FindName('NrAction').Content -eq 'Baixar' -and !$win.FindName('NrScale').IsVisible) 'DLSS 5 sem modelo'
    $script:optionalGraphics.neural_rendering=$true
    Update-NrCard
    Check ($win.FindName('NrAction').Content -eq 'Ligar') 'DLSS 5 pronto'
    SimulateClick 'NrAction'
    Check ((Get-OptValue 'neural_rendering') -eq 'on' -and (Get-OptValue 'neural_rendering_scale') -eq '50%' -and $win.FindName('NrScale').SelectedIndex -eq 2) 'DLSS 5 ligado'
    $win.FindName('NrScale').SelectedIndex=1
    Check ((Get-OptValue 'neural_rendering_scale') -eq '75%') 'Qualidade do DLSS 5'
    Check ((Get-OptValue 'neural_rendering_style') -eq 'photoreal' -and $win.FindName('NrStyle').SelectedIndex -eq 3 -and $win.FindName('NrPower').SelectedIndex -eq 2) 'Estilo inicial do DLSS 5'
    $win.FindName('NrStyle').SelectedIndex=1;$win.FindName('NrPower').SelectedIndex=3
    Check ((Get-OptValue 'neural_rendering_style') -eq 'natural' -and (Get-OptValue 'neural_rendering_intensity') -eq '125%') 'Estilo e força do DLSS 5'
    $page=$ui.stage;Open-Page 'Hardware';$win.UpdateLayout();$win.FindName('NrCard').BringIntoView();$win.UpdateLayout()
    Capture 'nr';Open-Page $page
    SimulateClick 'NrAction'
    Check ((Get-OptValue 'neural_rendering') -ne 'on' -and $win.FindName('NrScale').Visibility -eq 'Collapsed') 'DLSS 5 desligado'
    $script:optionalGraphics.neural_rendering=$false
    Set-NrOption 'neural_rendering' $ui.saved.neural_rendering;Set-NrOption 'neural_rendering_scale' $ui.saved.neural_rendering_scale
    foreach($k in $newOptions){Set-NrOption $k $ui.saved[$k]}
    Show-Options;Update-NrCard
}
# Conta do GitHub: sem aplicativo o cartão some; com ele, mostra entrar, sair e a janela do código. Sem rede.
$ghKept=$ghClient
$script:ghClient='';Update-GhCard
Check ($win.FindName('GhCard').Visibility -eq 'Collapsed') 'Conta desligada'
$script:ghClient='Iv23liTesteTeste1234';Update-GhCard
Check ($win.FindName('GhCard').Visibility -eq 'Visible' -and $win.FindName('GhAction').Content -eq 'Entrar no GitHub') 'Conta para entrar'
Capture 'conta'
$gw=New-GhWindow;$gw.Left=-5000;$gw.WindowStartupLocation='Manual';$gw.ShowActivated=$false;$gw.Show()
$gs=@{code='';login='';access=$false;note='';error='';cancel=$false}
Update-GhWindow $gw $gs;Check (!$gw.FindName('GhGo').IsEnabled) 'Botão antes do código'
$gs.code='ABCD-1234';Update-GhWindow $gw $gs
Check ($gw.FindName('GhGo').IsEnabled -and $gw.FindName('GhCode').Text -eq 'ABCD-1234') 'Código na janela'
$gw.UpdateLayout()
$im=[Windows.Media.Imaging.RenderTargetBitmap]::new([int]$gw.Content.ActualWidth+60,[int]$gw.Content.ActualHeight+48,96,96,[Windows.Media.PixelFormats]::Pbgra32)
$im.Render($gw);$png=[Windows.Media.Imaging.PngBitmapEncoder]::new();$png.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($im))
$stream=[IO.File]::Create("$PSScriptRoot\tela-github.png");try{$png.Save($stream)}finally{$stream.Dispose()}
$gs.login='testador-1';$gs.note='Aceite o convite.';Update-GhWindow $gw $gs
Check ($gw.FindName('GhGo').IsEnabled -and $gw.FindName('GhGo').Content -eq 'Abrir o convite' -and $gw.FindName('GhStatus').Text -match 'convite') 'Entrada sem convite'
$gs.access=$true;Update-GhWindow $gw $gs;Check (!$gw.FindName('GhGo').IsEnabled -and $gw.FindName('GhStatus').Text -match 'Pronto') 'Entrada pronta'
$gs.login='';$gs.error='O código venceu.';Update-GhWindow $gw $gs;Check ($gw.FindName('GhStatus').Text -eq 'O código venceu.') 'Erro na janela'
$gw.Close()
Save-GhAccount $PSScriptRoot ([pscustomobject]@{access_token='x';refresh_token='y';expires_in=28800}) 'testador-1';Update-GhCard
Check ($win.FindName('GhAction').Content -eq 'Sair' -and $win.FindName('GhLine').Text -match 'testador-1') 'Conta conectada'
SimulateClick 'GhAction'
Check (![IO.File]::Exists("$PSScriptRoot\conta.dat") -and $win.FindName('GhAction').Content -eq 'Entrar no GitHub' -and $updateButton.Content -eq 'Verificar atualização') 'Sair da conta'
$script:ghClient=$ghKept;Update-GhCard
Check ($ui.stage -eq 'Guide' -and $win.FindName('GuidePreset').Text -match '1080p') 'Guia e recomendação'
Capture 'guia'
if($support.Generation -ne 1){
    SimulateClick 'GuideUseFG'
    $mix=Get-FormProfile
    Check ($ui.stage -eq 'General' -and $mix.Generation -eq $support.Generation -and $mix.Resolution -eq 2 -and $mix.Frames -eq 0 -and $mix.Record -and $mix.SkipMods) 'Teste guiado de geração 2×'
    if($support.OlderRtx){
        Check ($brand.SelectedIndex -eq 0 -and $mix.Scale -eq 0 -and $mix.Generation -eq 6 -and $win.FindName('Generation').SelectedItem -match 'NVIDIA primeiro.*2×') 'NVIDIA em primeiro lugar'
        Check (($mapping.Generation -join ',') -eq $(if($support.MultiTrial){'6,0,3,1,4,5'}else{'6,0,3,1'}) -and $win.FindName('Generation').Items[1] -match 'experimental') 'Geração 2× com opções manuais'
        $cfg=Get-LaunchSettings $mix -BeforeInstall
        Check ($cfg.LARP_UPSCALER -eq 'dlss' -and $cfg.LARP_FRAME_GENERATOR -eq 'default' -and $cfg.LARP_FRAME_GENERATION -eq '2x') 'DLSS mais geração automática enviados ao motor'
        Update-Forecast
        Check ($win.FindName('WithFG').Text -eq 'A confirmar') 'Não prometer duplicação em RTX antiga'
        Capture 'rtx30'
        $brand.SelectedIndex=2
        Check ((Get-FormProfile).Generation -eq 6) 'Personalizado mantém geração automática'
        Set-FormProfile $mix @{} 'custom'
        Check ($brand.SelectedIndex -eq 0 -and (Get-FormProfile).Generation -eq 6) 'Reabrir perfil NVIDIA'
        foreach($id in 0,3){
            $mix.Generation=$id
            Set-FormProfile $mix @{} 'custom'
            $cfg=Get-LaunchSettings $mix -BeforeInstall
            $preferred=if($id -eq 0){'dlss'}else{'fsr'}
            Check ($brand.SelectedIndex -eq 0 -and (Get-FormProfile).Generation -eq $id -and $cfg.LARP_FRAME_GENERATOR -eq $preferred -and $cfg.LARP_FRAME_GENERATION -eq '2x') 'Gerador explícito preservado'
        }
    }
    if($support.MultiTrial){
        foreach($id in 4,5){
            $mix.Generation=$id
            Set-FormProfile $mix @{} 'custom'
            $cfg=Get-LaunchSettings $mix -BeforeInstall
            Check ($brand.SelectedIndex -eq 0 -and $win.FindName('Generation').SelectedItem -match 'Testar DLSS' -and (Get-FormProfile).Generation -eq $id) 'Teste claramente indicado'
            Check ($cfg.LARP_FRAME_GENERATOR -eq 'dlss' -and $cfg.LARP_FRAME_GENERATION -eq "$($id-1)x") 'Pedido DLSS explícito'
            Update-Forecast
            Check ($win.FindName('WithFG').Text -eq 'A confirmar') 'Não prometer geração múltipla'
        }
        Capture 'multi'
    }
    SimulateClick 'GuideTab'
}
Check ($win.FindName('GuideTab').TranslatePoint([Windows.Point]::new($win.FindName('GuideTab').ActualWidth,0),$win.FindName('Motion')).X -lt 0) 'Sobreposição no cabeçalho'
$aaS=$win.FindName('FsrNativeS')
$nativePlan=Get-NativeFramePlan $script:graphics.GPU -FullCity
$nativeCard=@{Name='AMD Radeon RX 7600';VRAM=8;Screen='2560 x 1440'}
Check ((Get-NativeFramePlan $nativeCard).profile.Resolution -eq 2) 'Radeon em 1080p sem gerar quadros'
Check ((Get-NativeFramePlan $nativeCard).profile.Scale -eq 9 -and (Get-NativeFramePlan $nativeCard).profile.ConsoleModel -eq 'series-s' -and (Get-NativeFramePlan $nativeCard).profile.FsrNativeS -eq 1) 'FSR AA experimental no Series S a 1080p'
$nativeCard.Name='NVIDIA GeForce RTX 3060'
Check ((Get-NativeFramePlan $nativeCard).profile.Scale -eq 3 -and (Get-NativeFramePlan $nativeCard).profile.Resolution -eq 2) 'DLAA na RTX 3060 em 1080p'
$nativeCard.Name='NVIDIA GeForce RTX 4090'
Check ((Get-NativeFramePlan $nativeCard).profile.Resolution -eq 1) 'RTX 4090 em 1440p'
Check ($win.FindName('GuideNativeSpec').Text -eq $nativePlan.note -and $win.FindName('NativeSpec').Text -eq $nativePlan.note) 'Guia e Perfis mostram a mesma meta'
foreach($id in 'GuideNative','NativeTest'){
    SimulateClick $id
    $nativeProfile=Get-FormProfile
    Check ($nativeProfile.FsrNativeS -eq $nativePlan.profile.FsrNativeS) 'Consentimento do modo FSR nativo sincronizado'
    if($nativeProfile.Scale -eq 9 -and $nativeProfile.ConsoleModel -eq 'series-s'){
        Check ($win.FindName('Info').Text -match '1080p') 'Sinal de FSR nativo em 1080p'
        $aaS.SelectedIndex=0
        Check ($win.FindName('Info').Text -match 'Qualidade') 'Aviso ao desativar FSR AA'
        $aaS.SelectedIndex=1
        $win.FindName('Resolution').SelectedIndex=1
        Check ($win.FindName('Info').Text -match 'Qualidade') 'Proteção em 1440p no Series S'
        SimulateClick $id
    }
    Check ($nativeProfile.Resolution -eq $nativePlan.profile.Resolution -and $nativeProfile.ConsoleModel -eq $nativePlan.profile.ConsoleModel -and $nativeProfile.Scale -eq $nativePlan.profile.Scale -and $nativeProfile.Generation -eq 1) 'Perfil nativo sem geração de quadros'
    Check ($nativeProfile.Frames -eq 0 -and $nativeProfile.SkipMods -and !$nativeProfile.Record -and $script:scenario -eq 'nativefull') 'Teste nativo sem limite, mods ou CSV'
    Check ((Get-OptValue 'scaling_mode') -ceq '1/1' -and (Get-OptValue 'neural_rendering') -ceq 'off') 'Escala interna explícita'
    foreach($k in $nativePlan.ini.Keys){Check ((Get-OptValue $k) -ceq $nativePlan.ini[$k]) "Opção do perfil nativo $k"}
}
SimulateClick 'NativeLight'
$lightPlan=Get-NativeFramePlan $script:graphics.GPU
Check ($script:scenario -eq 'native' -and (Get-FormProfile).ConsoleModel -eq 'series-s') 'Perfil nativo leve preservado'
foreach($k in $lightPlan.ini.Keys){Check ((Get-OptValue $k) -ceq $lightPlan.ini[$k]) "Cidade leve $k"}
SimulateClick 'GuideNative'
foreach($k in $nativePlan.ini.Keys){Check ((Get-OptValue $k) -ceq $nativePlan.ini[$k]) "Retorno à cidade a 100% $k"}
Open-Page 'Guide'
if($support.Generation -ne 1){
    $fp=Get-CityFramePlan $script:graphics.GPU
    Open-Page 'Guide'
    $win.UpdateLayout()
    Check ($win.FindName('GuideCitySpec').Text -eq $fp.note) 'Guia mostra o perfil e a geração antes de aplicar'
    $action=$win.FindName('GuideCityFG')
    $edge=$action.TranslatePoint([Windows.Point]::new(0,$action.ActualHeight),$win)
    Check ($action.IsVisible -and $edge.Y -gt 0 -and $edge.Y -lt $win.ActualHeight-90) 'Cidade visível sem rolar o guia'
    Open-Page 'Profiles'
    Check ($win.FindName('CitySpec').Text.Contains($fp.note)) 'Perfil de cidade corresponde ao guia'
    Capture 'perfis-fg'
    foreach($id in 'CityFG','GuideCityFG'){
        SimulateClick $id
        $c=Get-FormProfile
        Check ($c.Resolution -eq $fp.profile.Resolution -and $c.Scale -eq $fp.profile.Scale -and $c.ConsoleModel -eq $fp.profile.ConsoleModel) "Cidade em $id"
        Check ($c.Generation -eq $support.Generation -and $c.SkipMods -and !$c.Record -and $c.Frames -eq 0) 'Gerador adequado e sem captura CSV'
        foreach($k in $fp.ini.Keys){Check ((Get-OptValue $k) -ceq $fp.ini[$k]) "Aplicar cidade com FG em $k"}
    }
    if($script:graphics.GPU.Driver -eq 'Simulação'){
        if($script:graphics.GPU.Name -match '4090|5090'){
            Check ($c.Resolution -eq 1 -and $c.ConsoleModel -eq 'series-x' -and $c.Generation -eq 0 -and (Get-OptValue 'reflex') -eq 'on') 'Tela 1440p e DLSS 2×'
            $small=Get-CityFramePlan @{Name=$script:graphics.GPU.Name;VRAM=24;Screen='1920 × 1080 · 60 Hz'}
            Check ($small.profile.Resolution -eq 2) 'Não exceder o monitor Full HD'
        }elseif($script:graphics.GPU.Name -match '7600'){
            Check ($c.Resolution -eq 2 -and $c.ConsoleModel -eq 'series-s' -and $c.Generation -eq 3 -and $c.Scale -eq 6 -and (Get-OptValue 'reflex') -eq 'off') 'Cidade Radeon com FSR 2×'
        }else{
            Check ($c.Generation -eq 6 -and $c.Resolution -eq 2) 'Cidade RTX 30'
        }
        $small=Get-CityFramePlan @{Name=$script:graphics.GPU.Name;VRAM=8;Screen='1366 × 768 · 60 Hz'}
        Check ($small.profile.Resolution -eq 3) 'Monitor abaixo de 1080p'
    }
}
$identity=$script:graphics.GPU.Name
Check ($win.FindName('Sim3060Native').IsEnabled -eq $support.DLSS -and $win.FindName('Sim3060FG').IsEnabled -eq ($support.DLSS -and $support.FSRFG)) 'A simulação depende do adaptador real e dos componentes'
if($support.DLSS){
    if($identity -match 'RTX 3060' -and $script:graphics.GPU.Driver -eq 'Simulação'){
        Check ($script:graphics.GPU.VRAM -eq 12) 'Modelo de mesa da RTX 3060 com 12 GB'
    }
    foreach($b in 'Sim3060Native','Sim3060FG'){
        if(!$win.FindName($b).IsEnabled){continue}
        SimulateClick $b
        $testProfile=Get-FormProfile
        $simFG=$b -eq 'Sim3060FG'
        Check ($testProfile.ConsoleModel -eq 'series-s' -and $testProfile.Resolution -eq 2 -and $cardMiB[$testProfile.CardBudget] -eq 12288) 'Simulação de 1080p e 12 GiB'
        Check ($testProfile.SkipMods -and !$testProfile.Record -and $testProfile.Frames -eq 0) 'Sem mods, sem CSV e sem limitador na simulação'
        Check ($script:graphics.GPU.Name -ceq $identity -and $win.FindName('Info').Text -match '12 GB.*GPU instalada') 'Preserva a identificação da GPU instalada'
        if($simFG){
            Check ($script:scenario -eq 'sim3060fg' -and $testProfile.Scale -eq 0 -and $testProfile.Generation -eq 3) 'Simulação DLSS Qualidade e FSR 2×'
        }else{
            Check ($script:scenario -eq 'sim3060' -and $testProfile.Scale -eq 3 -and $testProfile.Generation -eq 1) 'Simulação DLAA sem geração'
            if($identity -match 'RTX 3060' -and $script:graphics.GPU.Driver -eq 'Simulação'){
                Update-Forecast
                Open-Page 'Profiles'
                Capture 'simular-3060'
            }
        }
    }
    $win.FindName('CardBudget').SelectedIndex=0
    Check ($script:scenario -eq 'custom' -and $win.FindName('Info').Text -notmatch 'Simulação') 'Edição manual encerra a identificação de simulação'
}else{
    Check (!(Get-GeForce3060Plan $script:graphics.GPU)) 'Evitar um teste DLSS com outra marca'
}
foreach($id in 'CityLight','CityDetail'){
    SimulateClick $id
    $preset=Get-FormProfile
    $light=$id -eq 'CityLight'
    Check ($preset.Frames -eq 0 -and $preset.Resolution -eq 2 -and $preset.SkipMods -and $preset.Record -and $preset.Generation -eq 1 -and !$preset.FsrVersion) 'Cidade sem mods em 1080p'
    Check ((Get-OptValue 'texture_detail') -ceq 'near priority') 'Texturas próximas'
    Check ((Get-OptValue 'draw_scale') -eq $(if($light){'60%'}else{'75%'}) -and (Get-OptValue 'traffic_density') -eq $(if($light){'45%'}else{'75%'}) -and (Get-OptValue 'crowd_density') -eq $(if($light){'50%'}else{'75%'})) 'Trânsito e distância'
}
if($support.FSR -and $script:graphics.GPU.Name -match 'Radeon'){
    Check ($win.FindName('GuideCityRow').Visibility -eq 'Visible') 'Acesso rápido Radeon'
    SimulateClick 'GuideCity'
    Check ((Get-FormProfile).Scale -eq 6 -and $win.FindName('FsrRow').Visibility -eq 'Visible') 'FSR Qualidade para cidade'
    $win.FindName('FsrVersion').SelectedIndex=1
    Check ((Get-ExportProfile).profile.FsrVersion -eq 1) 'Exportar preferência'
    Capture 'cidade'
    $brand.SelectedIndex=0
    Check ($win.FindName('FsrRow').Visibility -eq 'Collapsed') 'Ocultar FSR fora de imagem AMD'
}
SimulateClick 'GuideSafe'
Check (!(Get-FormProfile).FsrVersion -and !(Get-FormProfile).FsrPacing -and !(Get-FormProfile).FsrNativeS) 'Limpar preferência no modo seguro'
Check ($ui.stage -eq 'General' -and (Get-FormProfile).Frames -eq 3 -and (Get-FormProfile).SkipMods) 'Guia e modo seguro'
Open-Page 'Guide'
SimulateClick 'GuideUse'
Check ($ui.stage -eq 'General' -and (Get-FormProfile).Frames -eq 2 -and (Get-FormProfile).Resolution -eq 2) 'Guia e padrão'
SimulateClick 'GuideTab'
SimulateClick 'GuideGraphics'
$win.UpdateLayout()
Check ($ui.stage -eq 'Hardware' -and $win.FindName('GraphicsNeural').Text -and $win.FindName('GraphicsAMD').Text) 'Recursos gráficos'
Check ($win.FindName('GraphicsTitle').IsVisible) 'Posição dos recursos'
Check ($ui.pc.GPU -eq $script:graphics.GPU.Name -and $ui.pc.Details['Placa gráfica'] -eq $ui.pc.GPU) 'Mesmo adaptador no guia e no histórico'
Check (($win.FindName('MfgCard').Visibility -eq 'Visible') -eq (Test-MfgGpu $script:graphics.GPU.Name)) 'Universal MFG restrito às RTX 20, 30 e 40'
if(Test-MfgGpu $script:graphics.GPU.Name){Check ($win.FindName('MfgAction').Tag -ceq 'download' -and $win.FindName('MfgStatus').Text -match 'terceiros.*FPS reais') 'Opt-in do Universal MFG'}
Check (($win.FindName('RtxCard').Visibility -eq 'Visible') -eq [bool]$support.OlderRtx) 'Componente restrito à geração das RTX antigas'
if($support.OlderRtx){
    Check ($win.FindName('RtxAction').Tag -ceq 'download' -and $win.FindName('RtxStatus').Text -match 'terceiros') 'Opt-in do componente externo'
    Check (!(Test-Path "$PSScriptRoot\Componentes") -and !$script:rtxTask.job) 'Nenhum download ao navegar'
    Capture 'componente-rtx'
}
Capture 'recursos'
$nvCard=$win.FindName('NvidiaProfileCard')
$nvCheck=$win.FindName('NvidiaProfile')
Check (($nvCard.Visibility -eq 'Visible') -eq ($script:graphics.GPU.Name -match '\bNVIDIA\b')) 'Ajuste de memória restrito a NVIDIA'
if($nvCard.Visibility -eq 'Visible'){
    Check ($nvCheck.IsChecked -and !(Test-Path "$PSScriptRoot\Componentes\NVIDIA\perfil.txt")) 'Apenas uma consulta ao abrir'
    foreach($selected in $false,$true){
        $nvCheck.IsChecked=$selected
        SimulateClick 'NvidiaProfile'
        Check ((Get-NvidiaProfileOption $PSScriptRoot) -ceq [string][int]$selected) 'Bloqueio de ajustes do driver'
        Check (![IO.Directory]::Exists("$PSScriptRoot\Componentes\RTX")) 'Ajuste do driver não instala complementos'
    }
}
SimulateClick 'PickGraphics'
Check ($ui.stage -eq 'General') 'Ajustar gráficos'
SimulateClick 'GuideTab'
SimulateClick 'GuidePC'
Check ($ui.stage -eq 'Hardware') 'Guia e PC'
Move-MenuTab 1
Check ($ui.stage -eq 'Guide') 'Guia no controle'
SimulateClick 'GuideTests'
Check ($ui.stage -eq 'Profiles') 'Guia e testes'
$beforeSave="$runner\data\7952987A\saves\jogador\jogo~01\v1\manifest"
Write-LocalText $beforeSave 'progresso de teste'
SimulateClick 'BackupSave'
Check ($win.FindName('RestoreSave').IsEnabled -and $win.FindName('SaveCopies').SelectedItem -match '^\d{2}/\d{2}/\d{4}') 'Tela de progresso'
Check $win.FindName('AutoBackup').IsChecked 'Cópia de progresso automática'
$win.FindName('AutoBackup').IsChecked=$false
SimulateClick 'AutoBackup'
Check (!(Test-AutoProgress $PSScriptRoot)) 'Modo manual para a campanha'
$win.FindName('AutoBackup').IsChecked=$true
SimulateClick 'AutoBackup'
Check (Test-AutoProgress $PSScriptRoot) 'Volta à proteção automática'
Open-Page 'Saves'
$win.FindName('SaveCopyNote').BringIntoView()
Capture 'progresso'
Open-Page 'Mods'
Capture 'mods'
Check ($script:modPlan.index.Count -eq 2) 'Dois pacotes'
foreach($row in $win.FindName('ModRows').Children){
    $box=$row.Child.Children[0].Children[3]
    $box.IsChecked=$true
    Change-ModRow $box
}
Check ($script:modPlan.data.Count -eq 2 -and !$win.FindName('SkipMods').IsChecked) 'Ativação de pacotes'
Invoke-Options $true
Reset-ModRows
Check ($script:modPlan.data.Count -eq 2 -and !$script:modPlan.invalid) 'Persistência de pacotes'
$win.FindName('ProfileName').Text='Meu HUD'
SimulateClick 'StoreProfile'
SimulateClick 'ClearMods'
SimulateClick 'LoadProfile'
Check ($script:modPlan.data.Count -eq 2 -and !$win.FindName('SkipMods').IsChecked) 'Pacotes por perfil'
Invoke-Options $true
Set-SessionDataMods $false
Check ($env:REMASTER_HUD_THEME -eq 'cyan' -and $env:REMASTER_DIAGNOSTICS -eq '1') 'Carregamento de pacotes'
Set-SessionDataMods $true
Check (!$env:REMASTER_HUD_THEME -and !$env:REMASTER_DIAGNOSTICS -and $script:modPlan.data.Count -eq 2) 'Ignorar uma vez'
SimulateClick 'ClearMods'
Invoke-Options $true
Reset-ModRows
Check (!$script:modPlan.data.Count -and !$script:modPlan.invalid) 'Desativar pacotes'
Remove-ModVersion 'dimas-ciano' '1.0.0'
Check ($script:modPlan.index.Count -eq 1) 'Remoção de mod'
Open-Page 'General'
Capture 'inicio'
# Assistente da primeira vez e reabertura segura.
SimulateClick 'HudAll'
Check (@($hudExtras|Where-Object {$win.FindName($_).SelectedIndex -ne 1}).Count -eq 0) 'Ligar tudo no painel do carro'
SimulateClick 'HudNone'
Check (@($hudExtras|Where-Object {$win.FindName($_).SelectedIndex -ne 0}).Count -eq 0) 'Desligar tudo no painel do carro'
$disk=Join-Path $PSScriptRoot 'disco'
[void][IO.Directory]::CreateDirectory("$disk\Jogos\GTAVI\Game\game")
Check (!(Find-GameFile @($disk))) 'Pasta sem o jogo'
[IO.File]::WriteAllText("$disk\Jogos\GTAVI\Game\game\game_scarlett_master.exe",'x')
Check ((Find-GameFile @($disk)) -like '*\Jogos\GTAVI\Game\game\game_scarlett_master.exe') 'Achar o jogo'
$gameBefore=Read-GamePath
Write-LocalText "$PSScriptRoot\jogo.txt" "$disk\nada.exe"
$setupWin=New-SetupWindow
Check (!$setupWin.FindName('Go').IsEnabled -and $setupWin.FindName('Find').Visibility -eq 'Visible') 'Sem o jogo não dá para jogar'
Write-LocalText "$PSScriptRoot\jogo.txt" "$disk\Jogos\GTAVI\Game\game\game_scarlett_master.exe"
[void][IO.Directory]::CreateDirectory("$PSScriptRoot\motores");if(![IO.File]::Exists("$PSScriptRoot\motores\novo.exe")){[IO.File]::WriteAllText("$PSScriptRoot\motores\novo.exe",'x')}
$setupWin.Close();$setupWin=New-SetupWindow
Check ($setupWin.FindName('Go').IsEnabled -and $setupWin.FindName('PickRp').IsEnabled -and $script:setup.pick -eq 'rp') 'Assistente pronto'
$setupWin.ShowInTaskbar=$false;$setupWin.ShowActivated=$false;$setupWin.Opacity=0;$setupWin.Show();$setupWin.UpdateLayout()
$shot=[Windows.Media.Imaging.RenderTargetBitmap]::new([int]$setupWin.ActualWidth,[int]$setupWin.ActualHeight,96,96,[Windows.Media.PixelFormats]::Pbgra32);$shot.Render($setupWin.Content)
$png=[Windows.Media.Imaging.PngBitmapEncoder]::new();$png.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($shot))
$f=[IO.File]::Create("$PSScriptRoot\tela-assistente.png");try{$png.Save($f)}finally{$f.Dispose()}
$setupWin.FindName('PickStory').RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))
Check ($script:setup.pick -eq 'story') 'Escolher a campanha'
$setupWin.Close()
Set-SetupChoice 'rp'
Check ($win.FindName('EngineBuild').SelectedIndex -eq 2 -and $script:scenario -ceq 'recommended' -and $ui.stage -eq 'Home') 'Assistente leva ao RP'
Set-SetupChoice 'story'
Check ($win.FindName('EngineBuild').SelectedIndex -eq 0 -and $win.FindName('HudMeter').SelectedIndex -eq 1) 'Assistente leva à campanha'
Set-SafeReopen $true
Check ($win.FindName('EngineBuild').SelectedIndex -eq 2 -and $win.FindName('Display').SelectedIndex -eq 2) 'Reabrir o RP com cuidado'
Capture 'reabrir'
Set-SafeReopen $false
Check ($win.FindName('EngineBuild').SelectedIndex -eq 0 -and $script:scenario -ceq 'safe') 'Reabrir a campanha com cuidado'
Check (Test-SetupNeeded "$disk") 'Primeira vez'
Write-LocalText "$disk\.dimas-assistente" '1';Check (!(Test-SetupNeeded "$disk")) 'Só uma vez'
# Uma atualização trava todas as páginas e todos os botões do menu.
Set-UpdateLock $true
foreach($name in @($pages.Keys)+'RpTab','ModsNav','SettingsNav','PerfNav'){Check (!$win.FindName($name).IsEnabled) "Travar $name"}
Set-UpdateLock $false
foreach($name in $pages.Keys){Check $win.FindName($name).IsEnabled "Destravar $name"}
Write-LocalText "$PSScriptRoot\jogo.txt" $gameBefore
Open-Page 'Hud'
Capture 'ligar-tudo'
Open-Page 'General'
'Perfis, persistência, resolução, conflito de escrita e abas OK'
