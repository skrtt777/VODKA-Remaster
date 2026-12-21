# Trecho executado só no ambiente descartável de tests/painel.ps1.
if(!$Teste -or [IO.Path]::GetFileName($PSScriptRoot) -notmatch '^DV-WPF-[0-9a-f]{32}$'){throw 'Requer instalação descartável'}
function Check($ok,$label){if(!$ok){throw $label}}
function Capture([string]$name){
    $win.UpdateLayout()
    $im=[Windows.Media.Imaging.RenderTargetBitmap]::new(1160,640,96,96,[Windows.Media.PixelFormats]::Pbgra32)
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
Check $script:profileInvalid 'Preferências corrompidas'
$invalidPath=$false
try{Save-GamePath "$PSScriptRoot\dummy.exe"}catch{$invalidPath=$true}
Check ($invalidPath -and (Read-GamePath) -eq "$PSScriptRoot\dummy.exe") 'Seleção inválida'
[IO.File]::WriteAllText("$PSScriptRoot\game_scarlett_master.exe",'teste')
Save-GamePath "$PSScriptRoot\game_scarlett_master.exe"
Check ((Read-GamePath) -eq "$PSScriptRoot\game_scarlett_master.exe") 'Localizar jogo'
SimulateClick 'ProfilesTab'
Capture 'perfis'
$win.FindName('Profiles').ScrollToEnd()
Capture 'controles'
$win.FindName('PrepareMode').BringIntoView()
$win.UpdateLayout()
$profiles=$win.FindName('Profiles')
$profiles.ScrollToVerticalOffset([math]::Max([double]0,[double]($profiles.VerticalOffset-118)))
$again=$win.FindName('PrepareRecheck')
Check (!$again.IsChecked -and $again.Foreground.ToString() -eq '#FFE2E1F8') 'Releitura opcional e legível'
$note=$win.FindName('PrepareNote')
$oldText=$note.Text
$sample="scan_cache   reused=15 bytes=4294967296 indexed=15 refresh=false saved=true`ntiming       wall_ms=21056 scan_ms=5400 dedup_ms=120`nprepared     2800/2810 shaders (2700 cached, 100 newly translated, 2800 pipelines, 10 skipped)"
$progress=Get-PreparationProgress $sample '' $true 0
$note.Text="00:00:21   ·   $($progress.message)"
$win.FindName('PrepareBar').Value=$progress.percent
$win.UpdateLayout()
Capture 'preparo'
$note.Text=$oldText
$win.FindName('PrepareBar').Value=0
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
$win.FindName('ProfileName').Text='Teste portátil'
SimulateClick 'StoreProfile'
Check ($ui.profilePaths.Count -eq 1) 'Guardar'
$p=Read-PortableProfile $ui.profilePaths[0]
Check ($p.profile.Display -eq 2 -and $p.ini.Count -eq 122 -and $p.profile.CardBudget -eq 2 -and $p.profile.StreamBudget -eq 3) 'Perfil portátil'
Invoke-Options $true
Check ((Read-Preferences).Display -eq 2 -and (Read-Preferences).CardBudget -eq 2 -and (Read-Preferences).StreamBudget -eq 3) 'Persistência'
Check ((Read-IniMap "$runner\data\7952987A\settings.ini").upscaler -eq 'off') 'INI'
$win.FindName('Resolution').SelectedIndex=10
$win.FindName('CardBudget').SelectedIndex=0
$win.FindName('StreamBudget').SelectedIndex=0
Invoke-Options $true
Check ((Read-MenuOptions).Resolution -eq 10) 'Resolução de dois dígitos'
SimulateClick 'LoadProfile'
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
Move-MenuTab 1
Check ($ui.stage -eq 'Profiles') 'Atalho'
Open-Page 'Pc'
Capture 'pc'
Check ($win.FindName('SessionOverview').Visibility -eq 'Collapsed') 'Sem partida'
$example=[pscustomobject]@{
    cargaAlta=[pscustomobject]@{janelas=32;segundos=162.7;janelasMaisDensas=7;desenhosMinimos=4800;fpsBaseDensos=35.32;fpsBaseMinimo=27.1;fpsUmPorCento=25.96;segundosDoLote=5.05;loteMaisLento=20;maiorIntervaloMs=143.75;acimaDe100ms=3;acimaDe50ms=15;janelasEmCompilacao=2;janelasComDescartes=1;desenhosDescartados=3}
    usoDeCPU=[pscustomobject]@{amostras=30;segundos=152.34;total=84.9;jogo=46.7;outros=38.2}
    memoriaDeVideo=[pscustomobject]@{amostras=30;picoMiB=6673;orcamentoNoPicoMiB=21840;menorOrcamentoMiB=21840;menorFolgaMiB=15167;maiorPercentual=30.6;pertoDoLimite=0;acimaDoLimite=0}
    janelas=30;excluidas=15;gpu='Placa de teste';resolucao='1920x1080';console='series-s'
    primeiroPlano=30;segundoPlano=0;janelasComGeracao=30;quadrosGeradosConfirmados=5980
    duracaoSegundos=152.34;medianaFPS=39.74;medianaApresentados=78.9;medianaP99ms=32.17
    medianaP50ms=25;medianaP95ms=30;pausas50PorMinuto=1;pausas100PorMinuto=0
    encerramento='prazo';encerramentoConfirmado=$true;filaDeSavesConcluida=$true;carregamento='padrão'
    solicitado=@{upscaler='fsr';upscaler_mode='quality';frame_generation='2x';frame_generator='fsr';reflex='off'}
    ultimaEmJogo=@{scale_req='fsr';scale='fsr';fg='fsr';reflex='off';present_fps=78.8;base_fps=39.69;render='1280x720';output='1920x1080'}
}
Show-SessionOverview $example
Check ($win.FindName('MeasuredBase').Text -eq '39,74' -and $win.FindName('MeasuredOut').Text -eq '78,9' -and $win.FindName('MeasuredP99').Text -eq '32,17') 'Resumo da partida em português'
Check ($win.FindName('SessionNotice').Visibility -eq 'Collapsed' -and $win.FindName('SessionReport').Visibility -eq 'Collapsed') 'Relatório inicial'
Check ($win.FindName('VideoMemory').Visibility -eq 'Visible' -and $win.FindName('VideoPeak').Text -match '6,52 GiB' -and $win.FindName('VideoFraction').Text -match '30,6%' -and [math]::Abs($win.FindName('VideoGauge').RenderTransform.ScaleX-0.306) -lt .001) 'Pico e orçamento da memória de vídeo'
Check ($win.FindName('CpuLoad').Visibility -eq 'Visible' -and $win.FindName('CpuTotal').Text -match '84,9%' -and $win.FindName('CpuGame').Text -match '46,7%' -and $win.FindName('CpuOther').Text -match '38,2%') 'Tempo médio de CPU'
Check ([math]::Abs($win.FindName('FreeTime').Width.Value-15.1) -lt .01) 'Folga de CPU'
Check ($win.FindName('HeavyView').Visibility -eq 'Visible' -and $win.FindName('HeavyDense').Text -eq '35,32 FPS' -and $win.FindName('HeavySlow').Text -eq '25,96 FPS' -and $win.FindName('HeavyHint').Text -match 'com compilação') 'Estresse sem confundir FPS base com geração'
Capture 'partida'
$example.cargaAlta.fpsUmPorCento=$null
$example.cargaAlta.janelasEmCompilacao=0
$example.cargaAlta.janelasComDescartes=0
Show-SessionOverview $example
Check ($win.FindName('HeavySlow').Text -eq '—' -and $win.FindName('HeavyHint').Text -match 'Grave') 'Sem CSV não inventar 1% low'
$example.cargaAlta=$null
$budget=$example.memoriaDeVideo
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
Check ($ui.stage -eq 'Guide' -and $win.FindName('GuidePreset').Text -match '1080p') 'Guia e recomendação'
Capture 'guia'
Check ($win.FindName('GuideTab').TranslatePoint([Windows.Point]::new($win.FindName('GuideTab').ActualWidth,0),$win.FindName('Motion')).X -lt 0) 'Sobreposição no cabeçalho'
SimulateClick 'GuideSafe'
Check ($ui.stage -eq 'General' -and (Get-FormProfile).Frames -eq 3 -and (Get-FormProfile).SkipMods) 'Guia e modo seguro'
Open-Page 'Guide'
SimulateClick 'GuideUse'
Check ($ui.stage -eq 'General' -and (Get-FormProfile).Frames -eq 2 -and (Get-FormProfile).Resolution -eq 2) 'Guia e padrão'
SimulateClick 'GuideTab'
SimulateClick 'GuideGraphics'
$win.UpdateLayout()
Check ($ui.stage -eq 'Pc' -and $win.FindName('GraphicsNeural').Text -and $win.FindName('GraphicsAMD').Text) 'Recursos gráficos'
Check ($win.FindName('Pc').VerticalOffset -gt 100) 'Posição dos recursos'
Check ($ui.pc.GPU -eq $script:graphics.GPU.Name -and $ui.pc.Details['Placa gráfica'] -eq $ui.pc.GPU) 'Mesmo adaptador no guia e no histórico'
Capture 'recursos'
SimulateClick 'PickGraphics'
Check ($ui.stage -eq 'General') 'Ajustar gráficos'
SimulateClick 'GuideTab'
SimulateClick 'GuidePC'
Check ($ui.stage -eq 'Pc') 'Guia e PC'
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
'Perfis, persistência, resolução, conflito de escrita e abas OK'
