. "$PSScriptRoot\Previsao.ps1"
$catalog=[ordered]@{}
$json=Get-Content "$PSScriptRoot\opcoes.json" -Encoding UTF8 -Raw|ConvertFrom-Json
foreach($prop in $json.PSObject.Properties){$catalog[$prop.Name]=$prop.Value}
$ui=@{pc=$null;loading=$false;stage='Home';saved=@{};buttons=@{}}
$category=$win.FindName('Category')
$category.ItemsSource=@('Todos','Exigem reinício','Imagem','Mundo','Tecnologia gráfica','Controles e painel','Experimentais','Alterados','Favoritos')
$category.SelectedIndex=0
$search=$win.FindName('Search')
$options=$win.FindName('Options')
$translations=@{'standard'='Original do DLSS 5';'natural'='Natural';'cinematic'='Cinematográfico';'photoreal'='Fotorrealista';'default'='Padrão';'on'='Ativado';'off'='Desativado';'low'='Baixo';'medium'='Médio';'high'='Alto';'ultra'='Ultra';'full'='Completo';'1 level down'='1 nível abaixo';'2 levels down'='2 níveis abaixo';'near priority'='Priorizar texturas próximas';'auto'='Automático';'linear'='Linear';'quadratic'='Quadrático';'bottom-right'='Inferior direito';'top-right'='Superior direito';'top-left'='Superior esquerdo';'bottom-left'='Inferior esquerdo'}
function Read-Advanced {
    $ui.saved=@{}
    $ini=if($script:restoreDefaults){"$PSScriptRoot\Padrao\settings.ini"}else{"$runner\data\7952987A\settings.ini"}
    if(Test-Path $ini){
        foreach($line in [IO.File]::ReadAllLines($ini)){
            if($line -match '^(\w+)\s*=\s*(.+)$'){$ui.saved[$Matches[1]]=$Matches[2].Trim()}
        }
    }
    # Opções novas não existem nos ajustes salvos por versões anteriores.
    if($ui.saved.Count){foreach($k in $newOptions){if(!$ui.saved.ContainsKey($k)){$ui.saved[$k]='default'}}}
    $script:edits.Clear()
    foreach($k in 'first_person_fov','gamma','lens_flares_screen_res_div_exponent'){
        if($ui.saved[$k] -in '70 to 120','0 to 30','0 to 4'){$script:edits[$k]='default'}
    }
}
function Read-Extras {
    if($Estabilidade -or $script:profileInvalid){return}
    if(!(Test-Path $prefs)){return}
    try{$old=Read-Preferences}catch{return}
    $win.FindName('AntiLag').IsChecked=([bool]$old.AntiLag -and $win.FindName('AntiLag').IsEnabled)
    if($old.Engine -in 1,2,3){$engine.SelectedIndex=[int]$old.Engine-1}
        if($null -ne $old.Record){$win.FindName('Record').IsChecked=[bool]$old.Record}
        if($null -ne $old.SkipMods){$win.FindName('SkipMods').IsChecked=[bool]$old.SkipMods}
}
function Get-OptValue($key){
    if($script:edits.ContainsKey($key)){return $script:edits[$key]}
    return $ui.saved[$key]
}
$ui.favorites=@{}
$favFile=Get-LocalPath $PSScriptRoot 'favoritos.json'
if([IO.File]::Exists($favFile)){
    try{
        $data=[IO.File]::ReadAllText($favFile)|ConvertFrom-Json -ErrorAction Stop
        foreach($key in $data){if($key -is [string] -and $catalog.Contains($key)){$ui.favorites[$key]=$true}}
    }catch{$ui.favorites=@{}}
}
function Get-OptionHint($k){
    $def=$catalog[$k]
    $help=@(
        "$($def.label)   ·   $k"
        if($def.restart){'No F4, entra em vigor ao reiniciar o jogo.'}
        if($k -in 'desired_fps','graphics_quality_preset','texture_quality','sharpen_intensity'){'Sem efeito identificado no motor. Mantido para compatibilidade.'}
        elseif($def.group -eq 'Experimentais' -or $k -in 'frame_warp','depth_of_field','vignette','aim_vignette','dark_edges','heat_haze'){'Experimental. O resultado depende da cena e do motor.'}
        if($k -eq 'neural_rendering'){'DLSS 5 experimental: a IA refaz a luz e os detalhes. Baixe e ligue em Desempenho, em Recursos da placa. Precisa de DLSS, DLAA, FSR ou XeSS.'}
        if($k -like 'neural_rendering_?*'){'Só afeta o DLSS 5 ligado.'}
        if($k -in $newOptions){'Vale no motor novo e no GTA6 RP. O motor antigo usa sempre o estilo original.'}
        if($k -eq 'frame_warp_reach'){'Requer Frame Warp ativo.'}
        if($k -eq 'reflex'){'Latência NVIDIA. Desligado quando o AMD Anti-Lag 2 está em uso.'}
        if($k -eq 'gamma'){'Ajuste de brilho em SDR.'}
        if($k -like 'hdr_*'){'Só afeta a imagem HDR.'}
        if($k -eq 'first_person_fov'){'Requer câmera em primeira pessoa.'}
        if($k -eq 'scaling_mode'){'Usado com o ampliador padrão do jogo.'}
        if($k -like 'motion_blur_*'){'Requer desfoque de movimento.'}
        if($k -in 'texture_detail','reflection_quality','local_shadow_quality','volumetrics_lighting_quality'){'Aumentar a qualidade pode elevar o uso de GPU ou VRAM. Compare o mesmo trajeto.'}
        if($k -in 'traffic_density','crowd_density','draw_scale'){'Pode elevar a carga de CPU. Teste em área movimentada.'}
        if($script:optionalGraphics.ContainsKey($k) -and !$script:optionalGraphics[$k]){'Indisponível nesta instalação. Confira a GPU e a biblioteca opcional.'}
    )
    $help -join [Environment]::NewLine
}
function Set-OptionFavorite($b){
    $k=$b.Tag
    if($ui.favorites.ContainsKey($k)){$ui.favorites.Remove($k)}else{$ui.favorites[$k]=$true}
    $b.Content=if($ui.favorites[$k]){'★'}else{'☆'}
    try{
        Write-LocalText $favFile (ConvertTo-Json -InputObject @($ui.favorites.Keys) -Compress)
        if($category.SelectedItem -eq 'Favoritos'){Show-Options}
    }catch{$win.FindName('Results').Text='Não foi possível guardar os favoritos.'}
}
function Reset-VisibleOptions {
    $defaults=Read-IniMap "$PSScriptRoot\Padrao\settings.ini"
    $count=$options.Children.Count
    if(!$count){return}
    if(!$Teste -and [Windows.MessageBox]::Show($win,"Restaurar as $count opções do filtro atual? Você poderá revisar antes de salvar.",'Restaurar seção','YesNo','Question') -ne 'Yes'){return}
    foreach($row in $options.Children){
        $k=$row.Tag
        if($defaults[$k] -cnotin $catalog[$k].items){continue}
        if($defaults[$k] -ceq $ui.saved[$k]){$script:edits.Remove($k)}else{$script:edits[$k]=$defaults[$k]}
    }
    Show-Options
    Request-Forecast
}
$win.FindName('ResetGroup').Add_Click({Reset-VisibleOptions})

function Show-Options {
    $ui.loading=$true
    try{
        $options.Children.Clear()
        $filter=$category.SelectedItem
        $term=$search.Text.Trim()
        $cmp=[Globalization.CultureInfo]::CurrentCulture.CompareInfo
        foreach($name in $catalog.Keys){
            $def=$catalog[$name]
            if(!$ui.saved.ContainsKey($name)){continue}
            if($filter -eq 'Exigem reinício'){if(!$def.restart){continue}}
            elseif($filter -eq 'Favoritos'){if(!$ui.favorites.ContainsKey($name)){continue}}
            elseif($filter -eq 'Alterados'){if(!$script:edits.ContainsKey($name)){continue}}
            elseif($filter -ne 'Todos' -and $def.group -ne $filter){continue}
            if($term -and $cmp.IndexOf("$($def.label) $name",$term,[Globalization.CompareOptions]'IgnoreCase,IgnoreNonSpace') -lt 0){continue}
            $box=[Windows.Controls.StackPanel]::new()
            $box.Margin='0,0,15,10'
            $box.Tag=$name
            $heading=[Windows.Controls.DockPanel]::new()
            $star=[Windows.Controls.Button]::new()
            $star.Content=if($ui.favorites[$name]){'★'}else{'☆'}
            $star.Width=27;$star.Height=24
            $star.Background='Transparent'
            $star.FontSize=17;$star.Foreground='#FCD897';$star.Padding=0
            $star.Tag=$name
            $star.ToolTip='Alternar favorito'
            [Windows.Automation.AutomationProperties]::SetName($star,"Favorito $($def.label)")
            [Windows.Controls.DockPanel]::SetDock($star,'Right')
            $star.Add_Click({Set-OptionFavorite $this})
            [void]$heading.Children.Add($star)
            $label=[Windows.Controls.TextBlock]::new()
            $label.FontSize=13
            $label.Margin='0,0,0,5'
            $label.Text=if($def.restart){"↻  $($def.label)"}else{$def.label}
            $label.TextTrimming='CharacterEllipsis'
            $box.ToolTip=Get-OptionHint $name
            if($name -eq 'neural_rendering'){$label.Text='DLSS 5 · Neural (experimental)'}
            if($name -in 'desired_fps','graphics_quality_preset','texture_quality','sharpen_intensity'){$label.Foreground='#D4A5A7';$label.Text='?  '+$label.Text}
            $combo=[Windows.Controls.ComboBox]::new()
            $combo.Tag=$name
            [Windows.Automation.AutomationProperties]::SetName($combo,$def.label)
            $unsupported=($script:optionalGraphics.ContainsKey($name) -and !$script:optionalGraphics[$name]) -or ($name -eq 'reflex' -and ($win.FindName('AntiLag').IsChecked -or $script:graphics.GPU.Name -notmatch 'NVIDIA'))
            if($unsupported -and (Get-OptValue $name) -in 'off','default'){
                $combo.IsEnabled=$false
                $combo.Opacity=0.55
                $label.Foreground='#B7A1B9'
                $label.Text='—  '+$label.Text
            }
            $combo.Height=36
            $combo.FontSize=14
            $combo.MaxDropDownHeight=280
            $combo.ItemsSource=@(foreach($v in $def.items){if($translations.ContainsKey($v)){$translations[$v]}else{$v}})
            $combo.SelectedIndex=[array]::IndexOf($def.items,(Get-OptValue $name))
            if($script:edits.ContainsKey($name)){$label.Foreground=[Windows.Media.Brushes]::Cyan}
            $combo.Add_SelectionChanged({
                if($ui.loading -or $this.SelectedIndex -lt 0){return}
                $key=$this.Tag
                $val=$catalog[$key].items[$this.SelectedIndex]
                if(($script:optionalGraphics.ContainsKey($key) -and !$script:optionalGraphics[$key] -and $val -eq 'on') -or ($key -eq 'reflex' -and $val -in 'on','boost' -and ($win.FindName('AntiLag').IsChecked -or $script:graphics.GPU.Name -notmatch 'NVIDIA'))){
                    $this.SelectedIndex=[array]::IndexOf($catalog[$key].items,'off')
                    $win.FindName('Results').Text='Recurso incompatível. Consulte Desempenho.'
                    return
                }
                if($val -ceq $ui.saved[$key]){
                    $script:edits.Remove($key)
                    $this.Parent.Children[0].Children[1].Foreground=[Windows.Media.Brushes]::White
                }else{
                    $script:edits[$key]=$val
                    $this.Parent.Children[0].Children[1].Foreground=[Windows.Media.Brushes]::Cyan
                }
                Update-Count
                Request-Forecast
            })
            [void]$heading.Children.Add($label)
            [void]$box.Children.Add($heading)
            [void]$box.Children.Add($combo)
            [void]$options.Children.Add($box)
        }
        Update-Count
        $win.FindName('OptionsScroll').ScrollToTop()
    }finally{$ui.loading=$false}
}
function Update-Count {
    $win.FindName('Results').Text="$($options.Children.Count) opções   ·   $($script:edits.Count) alterações avançadas pendentes"
}
# Cada página pertence a uma área do menu lateral.
$pages=[ordered]@{
    Home=@('HomeTab','Jogar','')
    Mods=@('ModsNav','Mods','Instale, ative e confira modificações')
    Hud=@('ModsNav','Mods','Velocímetro e avisos desenhados pelo próprio jogo')
    General=@('SettingsNav','Ajustes','Imagem, resolução e limite de FPS')
    Profiles=@('SettingsNav','Ajustes','Combinações prontas e as suas')
    Tuning=@('SettingsNav','Ajustes','Processador, memória e shaders')
    Pads=@('SettingsNav','Ajustes','Mouse e controle')
    Advanced=@('SettingsNav','Ajustes','Todas as opções do motor')
    Saves=@('SavesTab','Progresso','Cópias do seu progresso, só neste PC')
    Pc=@('PerfNav','Desempenho','O que foi medido na última vez que você jogou')
    Tests=@('PerfNav','Desempenho','Compare perfis e confira a estabilidade')
    Hardware=@('PerfNav','Desempenho','O que a sua placa oferece')
    Guide=@('GuideTab','Ajuda','Da primeira partida à geração de quadros')
}
$pageAreas=@{HomeTab=$null;ModsNav='SubMods';SettingsNav='SubSettings';SavesTab=$null;PerfNav='SubPerf';GuideTab=$null}
# Entrada curta da página. Com animações pausadas, a troca é imediata.
function Show-Page($view){
    $time=[Windows.Duration]::new([timespan]::FromMilliseconds(190))
    $fade=[Windows.Media.Animation.DoubleAnimation]::new(0,1,$time)
    $fade.FillBehavior='Stop'
    $slide=[Windows.Media.Animation.DoubleAnimation]::new(14,0,$time)
    $slide.FillBehavior='Stop'
    $slide.EasingFunction=[Windows.Media.Animation.CubicEase]::new()
    $view.RenderTransform=[Windows.Media.TranslateTransform]::new()
    $view.RenderTransform.BeginAnimation($yProperty,$slide)
    $view.BeginAnimation($opacityProperty,$fade)
}
function Open-Page($page){
    $ui.stage=$page
    $area=$pages[$page][0]
    foreach($name in $pages.Keys){
        $win.FindName($name).Visibility=if($name -eq $page){'Visible'}else{'Collapsed'}
        $btn=$win.FindName($name+'Tab')
        $btn.Background=if($name -eq $page){'#262C52'}else{'Transparent'}
        $btn.Foreground=if($name -eq $page){'#FFFFFF'}else{'#A3AAC8'}
    }
    foreach($name in $pageAreas.Keys){
        $btn=$win.FindName($name);$active=$name -eq $area
        $btn.Background=if($active){'#1B2040'}else{'Transparent'}
        $btn.BorderBrush=if($active){'#FF2E8B'}else{'Transparent'}
        $btn.Foreground=if($active){'#FFFFFF'}else{'#A3AAC8'}
        if($pageAreas[$name]){$win.FindName($pageAreas[$name]).Visibility=if($active){'Visible'}else{'Collapsed'}}
    }
    $isHome=$page -eq 'Home'
    $win.FindName('PageHead').Visibility=if($isHome){'Collapsed'}else{'Visible'}
    $win.FindName('PageTitle').Text=$pages[$page][1]
    $win.FindName('PageHint').Text=$pages[$page][2]
    foreach($name in 'Reset','Save'){$win.FindName($name).Visibility=if($isHome){'Collapsed'}else{'Visible'}}
    $win.FindName('PageFade').Visibility=if($win.FindName($page) -is [Windows.Controls.ScrollViewer]){'Visible'}else{'Collapsed'}
    if($motionState.Active){Show-Page $win.FindName($page)}
    if($page -eq 'Advanced'){Show-Options}
    if($page -eq 'Profiles'){Update-ProfileList}
    if($page -eq 'Saves'){Update-ProgressList}
}
function Update-Forecast {
    if(!$ui.pc){return}
    $si=$win.FindName('Scale').SelectedIndex
    $gi=$win.FindName('Generation').SelectedIndex
    if($si -lt 0 -or $gi -lt 0){return}
    $sc=$mapping.Scale[$si]
    $gen=$mapping.Generation[$gi]
    $cfg=$ui.saved.Clone()
    foreach($k in $script:edits.Keys){$cfg[$k]=$script:edits[$k]}
    $cfg.antilag=[bool]$win.FindName('AntiLag').IsChecked
    $cfg.resolution=$res[$win.FindName('Resolution').SelectedIndex]
    $cfg.console=Get-ConsoleChoice
    $cfg.engine=[string]($engine.SelectedIndex+1)
    $cfg.motor=if($win.FindName('EngineBuild').SelectedIndex -eq 1){'antigo'}else{'novo'}
    $cfg.pipelineMode=$win.FindName('PipelineMode').SelectedIndex
    $cfg.fsrPacing=$win.FindName('FsrPacing').SelectedIndex
    $cfg.nucleos=if($cfg.motor -ceq 'antigo'){0}else{$win.FindName('CoreSpread').SelectedIndex}
    $cfg.fsrNativeS=[int]($cfg.console -ceq 'series-s' -and $win.FindName('FsrNativeS').SelectedIndex -eq 1)
    $cfg.fsrVersion=if($sc -in 6,7,8,9,12,13){$win.FindName('FsrVersion').SelectedIndex}else{0}
    $cfg.cardMiB=$cardMiB[$win.FindName('CardBudget').SelectedIndex]
    $cfg.streamMiB=$streamMiB[$win.FindName('StreamBudget').SelectedIndex]
    $cfg.display_mode=$windowModes[$win.FindName('Display').SelectedIndex]
    $cfg.frame_rate=$fps[$win.FindName('Frames').SelectedIndex]
    if($cfg.frame_rate -eq '1000'){$cfg.frame_rate='default'}
    if($sc -ne 5){
        $cfg.upscaler=if($sc -eq 4){'off'}elseif($sc -in 6,7,8,9,12,13){'fsr'}else{'dlss'}
        if($sc -ne 4){$cfg.upscaler_mode=$dlss[$sc]}
    }
    if($gen -ne 2){$cfg.frame_generation=$fg[$gen]}
    if($cfg.upscaler -eq 'fsr' -and $cfg.upscaler_sharpener -eq 'cas'){$cfg.upscaler_sharpener='rcas'}
    if($gen -eq 3){$cfg.frame_generator='fsr';$cfg.frame_warp='off'}
    if($gen -eq 6){$cfg.frame_generator='default';$cfg.frame_warp='off'}
    if($gen -in 0,4,5){$cfg.frame_generator='dlss'}
    $withMods=!$win.FindName('SkipMods').IsChecked -and !$script:onceClean -and ($script:modPlan.data.Count -gt 0 -or $script:modPlan.native.Count -gt 0)
    $prediction=Get-Forecast $ui.pc $cfg -WithMods:$withMods
    if(($cfg.upscaler -eq 'dlss' -and !(Test-Path "$runner\dlss\nvngx_dlss.dll")) -or ($gen -eq 0 -and !(Test-Path "$runner\streamline\nvngx_dlssg.dll"))){
        $prediction.real='—';$prediction.generated='—'
        $prediction.note='Componente DLSS ausente. Use FSR ou desligue o recurso.'
    }
    if($cfg.upscaler -eq 'off' -and $cfg.frame_generation -match '^[234]x$'){
        $prediction.generated='—'
        $prediction.note='Selecione uma tecnologia de imagem para usar FG.'
    }
    $inputPlan=@{Scale=$sc;Generation=$gen}
    $reason=Get-GraphicsIssue $inputPlan $ui.pc.GPU $cfg
    if($reason){
        $prediction.real='—';$prediction.generated='—'
        $prediction.note=$reason;$prediction.why=$reason
    }
    elseif($cfg.frame_generation -in '3x','4x' -and $cfg.frame_generator -eq 'dlss' -and (Test-DimasMultiTrial $ui.pc.GPU)){
        $prediction.generated='A confirmar'
        $prediction.genLabel='Teste DLSS'
        $prediction.note='Teste experimental. O driver pode limitar a 2× ou desligar a geração.'
        $prediction.why='O pedido de múltiplos quadros depende da placa e do driver. Veja a saída medida em Desempenho → Última partida. Se a imagem falhar, volte a 2× ou Desligada.'
    }
    elseif($cfg.frame_generation -eq '2x' -and $cfg.frame_generator -in 'default','dlss' -and (Test-OlderGeForce $ui.pc.GPU)){
        $prediction.generated='A confirmar'
        $prediction.genLabel='Gerador'
        $prediction.note=if($cfg.frame_generator -eq 'default'){'Tenta DLSS-G e depois FSR. Confira o gerador em Desempenho.'}else{'DLSS-G experimental. Sem suporte, o jogo segue sem geração.'}
        $prediction.why=$prediction.note
    }
    if(!$reason -and $script:scenario -in 'sim3060','sim3060fg'){
        $prediction.note='Simulação de VRAM   ·   FPS estimados para este PC'
        $prediction.why="O motor usará o menor orçamento entre 12 GiB e o permitido pelo Windows. A GPU e o driver continuam os deste PC. A previsão e as medições são da $($ui.pc.GPU). O teste não reproduz a velocidade de outra placa. "+$prediction.why
    }
    $win.FindName('GenLabel').Text=if($prediction.genLabel){$prediction.genLabel}else{'Com quadros extras'}
    $win.FindName('WithFG').ToolTip=$prediction.why
    $win.FindName('Real').Text=$prediction.real
    $win.FindName('WithFG').Text=$prediction.generated
    $win.FindName('Confidence').Text=$prediction.note
    $win.FindName('Explanation').Text=$prediction.why
    if($ui.pc.History.Count){$win.FindName('Explanation').Text+=" O histórico inclui $($ui.pc.History.Count) sessões utilizáveis neste PC."}
    $win.FindName('Confidence').ToolTip=$prediction.why
}
$debounce=[Windows.Threading.DispatcherTimer]::new()
$debounce.Interval=[timespan]::FromMilliseconds(145)
$debounce.Add_Tick({$debounce.Stop();Update-Home;Update-Forecast})
function Request-Forecast {
    $win.FindName('Save').Content='Salvar'
    if(!$ui.settingProfile -and !$Estabilidade){
        $wasSim=$script:scenario -in 'sim3060','sim3060fg'
        $script:scenario='custom'
        if($wasSim){Update-OutputHint}
    }
    $debounce.Stop();$debounce.Start()
}
function Format-Reading($value){
    if($null -eq $value){return '—'}
    return ([double]$value).ToString('0.##',[Globalization.CultureInfo]::GetCultureInfo('pt-BR'))
}
function Show-CpuLoad($usage){
    $view=$win.FindName('CpuLoad')
    $hasReading=$usage -and $usage.amostras -gt 0
    $view.Visibility=if($hasReading){'Visible'}else{'Collapsed'}
    if(!$hasReading){return}
    $win.FindName('CpuTotal').Text="CPU média   $(Format-Reading $usage.total)%"
    $win.FindName('CpuGame').Text="Jogo  $(Format-Reading $usage.jogo)%"
    $win.FindName('CpuOther').Text="Outros  $(Format-Reading $usage.outros)%"
    $win.FindName('GameTime').Width=[Windows.GridLength]::new([double]$usage.jogo,[Windows.GridUnitType]::Star)
    $win.FindName('OtherTime').Width=[Windows.GridLength]::new([double]$usage.outros,[Windows.GridUnitType]::Star)
    $win.FindName('FreeTime').Width=[Windows.GridLength]::new([math]::Max(0.0,100.0-$usage.jogo-$usage.outros),[Windows.GridUnitType]::Star)
}
function Get-VideoAdvice($session){
    if($session.console -eq 'series-x'){return 'Experimente Series S na próxima partida.'}
    if($session.resolucao -match '^([0-9]+)x([0-9]+)$' -and ([int]$Matches[2] -gt 1080)){return 'Teste a resolução 1920 × 1080.'}
    if($session.solicitado.texture_detail -eq 'near priority'){return 'Se houver pausas ao se deslocar, teste Detalhe das texturas em 2 níveis abaixo.'}
    if($session.solicitado.texture_detail -in 'full','1 level down','default'){return 'Reduza Detalhe das texturas em Ajustes → Tudo → Mundo e reinicie.'}
    if($session.janelasComGeracao){return 'Compare a mesma cena sem geração de quadros.'}
    return 'Feche outros aplicativos que usam a placa e repita o teste.'
}
function Show-VideoMemory($session){
    $capped=$session.limiteConfirmadoMiB -gt 0 -and $session.memoriaDoMotor.amostras -gt 0
    $memory=if($capped){$session.memoriaDoMotor}else{$session.memoriaDeVideo}
    $view=$win.FindName('VideoMemory')
    $hasReading=$memory -and $memory.amostras -gt 0
    $view.Visibility=if($hasReading){'Visible'}else{'Collapsed'}
    if(!$hasReading){return}
    $warning=$memory.pertoDoLimite -or $memory.acimaDoLimite
    $accent=if($memory.acimaDoLimite){'#FF869E'}elseif($warning){'#FFCC93'}else{'#65F2F0'}
    $win.FindName('VideoPeak').Text="Pico de VRAM   $(Format-Reading ($memory.picoMiB/1024)) GiB"
    $ratio=$win.FindName('VideoFraction')
    $ratio.Foreground=$accent
    $ratio.Text="Até $(Format-Reading $memory.maiorPercentual)% do orçamento"
    $bar=$win.FindName('VideoGauge')
    $bar.Background=$accent
    $bar.RenderTransform.ScaleX=[math]::Min(1.0,[double]$memory.maiorPercentual/100.0)
    $tip=$win.FindName('VideoTip')
    $tip.Foreground=if($warning){$accent}else{'#C8C1D8'}
    $tip.Text=if($memory.acimaDoLimite){
        "O jogo passou do orçamento em até $(-$memory.menorFolgaMiB) MiB. $(Get-VideoAdvice $session)"
    }elseif($capped){
        "Margem mínima de $($memory.menorFolgaMiB) MiB."
    }elseif($warning){
        "Margem mínima de $($memory.menorFolgaMiB) MiB. Se houver travadas, feche outros aplicativos que usam a placa e repita o teste."
    }else{
        "Margem mínima de $(Format-Reading ($memory.menorFolgaMiB/1024)) GiB no orçamento do Windows durante a campanha."
    }
    if($capped){
        $limit=Format-Reading ($session.limiteConfirmadoMiB/1024)
        $tip.Text="Teto de $limit GiB no motor. Vale o menor valor entre o teto e o Windows. "+$tip.Text
    }elseif($session.limiteVramMiB -or $session.cenario -in 'sim3060','sim3060fg'){
        $tip.Text='Teto sem confirmação. A barra mostra o orçamento do Windows.'
    }
}
function Show-HeavyLoad($load){
    $view=$win.FindName('HeavyView')
    if(!$load){$view.Visibility='Collapsed';return}
    $view.Visibility='Visible'
    $goals=$win.FindName('HeavyGoals')
    $goals.Visibility='Collapsed'
    if($load.meta3060 -and $load.janelas -gt 0){
        $t=$load.meta3060
        $nativeView=$null -ne $t.base60 -and ($t.semAmpliacaoEsemGeracao+[int]$t.pedidosAA) -eq $load.janelas
        $one=if($nativeView){$t.base60}else{$t.base30}
        $two=if($nativeView){$t.nativos60}else{$t.base30Saida60}
        $win.FindName('HeavyBaseLabel').Text=if($nativeView){'60 FPS reais'}else{'30 FPS reais'}
        $win.FindName('HeavyBothLabel').Text=if($nativeView){'60 FPS nativos'}else{'30 reais e 60 de saída'}
        $win.FindName('HeavyBaseCount').Text="$one/$($load.janelas)"
        $win.FindName('HeavyBothCount').Text=if($nativeView -and !$t.escalaNativa){'—'}else{"$two/$($load.janelas)"}
        $win.FindName('HeavyBaseBar').RenderTransform.ScaleX=$one/[double]$load.janelas
        $win.FindName('HeavyBothBar').RenderTransform.ScaleX=$two/[double]$load.janelas
        $notes=@(
            'Trechos de 5 s'
            if($nativeView){
                if($t.foraDaResolucaoAlvo){"$($t.foraDaResolucaoAlvo) em outra resolução"}
                elseif($t.escalaNativa){"100% em $($t.escalaNativa)/$($load.janelas)   ·   $($t.resolucaoNativa)"}
                elseif($t.imagemMedida){"Cena e saída   $($t.imagemMedida)"}
                else{'Escala 100% sem confirmação'}
            }elseif($null -ne $t.base60){"60 FPS reais em $($t.base60)/$($load.janelas)"}
            if($t.comSaida -lt $load.janelas){"$($load.janelas-$t.comSaida) sem leitura de saída"}
            if($null -ne $t.acimaDe16ms){"$($t.acimaDe16ms) intervalos acima de 16,67 ms"}
            elseif($null -ne $load.acimaDe33ms){"$($load.acimaDe33ms) quadros acima de 33,33 ms"}
        )
        $win.FindName('HeavyGoal').Text=$notes -join '   ·   '
        $goals.Visibility='Visible'
    }
    $win.FindName('HeavyDense').Text="$(Format-Reading $load.fpsBaseDensos) FPS"
    $worstLabel=$win.FindName('HeavyWorst')
    $worstLabel.Text="$(Format-Reading $load.fpsBaseMinimo) FPS"
    $cpu=$load.cargaDoPiorTrecho.cpu
    $worstLabel.ToolTip=if($cpu){
        "CPU no pior trecho   $(Format-Reading $cpu.total)%   ·   Jogo $(Format-Reading $cpu.jogo)%   ·   Outros $(Format-Reading $cpu.outros)%"
    }else{$null}
    $win.FindName('HeavySlow').Text=if($load.fpsUmPorCento){"$(Format-Reading $load.fpsUmPorCento) FPS"}else{'—'}
    $detail=if($load.janelasEmCompilacao -or $load.janelasComDescartes){
        "$($load.janelasEmCompilacao) trechos com compilação   ·   $($load.janelasComDescartes) com descartes"
    }elseif($load.fpsUmPorCento){"Maior intervalo de base   $(Format-Reading $load.maiorIntervaloMs) ms"}
    else{'Grave os intervalos da partida para ver o 1% low.'}
    $win.FindName('HeavyHint').Text="$($load.acimaDe100ms) acima de 100 ms   ·   $detail"
}
function Show-SessionOverview($info){
    Show-HeavyLoad $info.cargaAlta
    Show-CpuLoad $info.usoDeCPU
    Show-VideoMemory $info
    $enabled=$info -and $info.janelas -gt 0
    $win.FindName('SessionOverview').Visibility=if($enabled){'Visible'}else{'Collapsed'}
    $win.FindName('SessionReport').Text=Format-SessionSummary $info
    $win.FindName('SessionReport').Visibility=if($enabled){'Collapsed'}else{'Visible'}
    $win.FindName('SessionReport').Margin=[Windows.Thickness]::new(0,$(if($enabled){10}else{0}),0,0)
    $win.FindName('ShowSession').Content='Detalhes   ▾'
    $generationView=$win.FindName('SessionFG')
    $reading=if($enabled -and $info.primeiroPlano -and !$info.perfilAlteradoDuranteJogo){$info.geracaoMedida}
    $generationView.Text=Format-GenerationReport $reading
    $generationView.Visibility=if($reading){'Visible'}else{'Collapsed'}
    if(!$enabled){return}
    $win.FindName('MeasuredBase').Text=Format-Reading $info.medianaFPS
    $win.FindName('MeasuredOut').Text=Format-Reading $info.medianaApresentados
    $win.FindName('MeasuredP99').Text=Format-Reading $info.medianaP99ms
    $g=$info.ultimaEmJogo
    $model=switch($info.console){'series-s'{'Series S'}'series-x'{'Series X'}default{'Console indefinido'}}
    $scale=if($g.scale_req -eq 'off'){'Padrão do jogo'}else{Format-GraphicsState $g.scale}
    if($g.aa_req -eq 'on' -and $g.size_source -eq 'paired' -and $g.render -and $g.render -ceq $g.output -and $g.fallback -eq 'no'){
        if($g.scale -eq 'dlss'){$scale='DLAA'}elseif($g.scale -eq 'fsr'){$scale='FSR AA'}
    }
    $inactive=Format-InactiveGeneration $info
    $fg=if($info.janelasComGeracao){"FG confirmado em $($info.janelasComGeracao)/$($info.janelas) amostras"}elseif($info.solicitado.frame_generation -eq 'off'){'FG desligado'}elseif($inactive){'FG indisponível'}else{'FG sem confirmação'}
    $win.FindName('SessionLine').Text="$model   ·   $($info.resolucao)   ·   $scale`n$(Format-Reading $info.duracaoSegundos) s de jogo   ·   $fg"
    $warnings=@(
        if($info.cenario -in 'sim3060','sim3060fg'){"Simulação de 12 GB. FPS medidos na $($info.gpu)."}
        if($info.encerramento -eq 'gravacao'){'Falha com os saves. Preserve uma cópia em Perfis antes de jogar.'}
        elseif($info.encerramento -eq 'erro'){'O motor registrou uma falha. Confira os detalhes ou use Modo seguro.'}
        elseif(!$info.encerramentoConfirmado){'Saída ainda sem confirmação. Confira os detalhes.'}
        elseif($info.encerramento -eq 'prazo' -and !$info.filaDeSavesConcluida){'Suspensão no limite de tempo. Confira a data do progresso.'}
        if($info.perfilAlteradoDuranteJogo){'O perfil mudou durante a partida. Para medir os ajustes atuais, reinicie a campanha e repita o teste sem editar a imagem.'}
        if($info.adaptador -in 'placa','driver','desconhecido'){'Placa ou driver diferente ou sem confirmação. Este resultado ficou fora da previsão de FPS.'}
        if(!$info.primeiroPlano -and ($info.segundoPlano -or $info.focoIndefinido)){'Fora da comparação. Repita com a janela do jogo em primeiro plano.'}
        elseif($inactive){$inactive}
        elseif($g.fallback -eq 'yes'){'O motor ajustou uma opção gráfica. Veja o motivo em Detalhes.'}
        elseif(!$info.janelasComGeracao -and $info.solicitado.frame_generation -in '2x','3x','4x'){'O motor não confirmou quadros extras. Consulte Detalhes.'}
        elseif($info.mods){'Partida com mods. O histórico de testes usa apenas partidas sem mods.'}
        Format-NvidiaPath $info
        if($reading.tecnologia -eq 'fsr' -and $info.medianaFPS -gt 0 -and $info.medianaFPS -lt 60){
            'A base ficou abaixo dos 60 FPS recomendados pela AMD para gerar quadros. Se os comandos parecerem lentos, compare com a geração desligada.'
        }
    )
    $win.FindName('SessionNotice').Text=$warnings -join ' '
    $win.FindName('SessionNotice').Visibility=if($warnings.Count){'Visible'}else{'Collapsed'}
}
$win.FindName('ShowSession').Add_Click({
    $report=$win.FindName('SessionReport')
    $open=$report.Visibility -ne 'Visible'
    $report.Visibility=if($open){'Visible'}else{'Collapsed'}
    $this.Content=if($open){'Recolher   ▴'}else{'Detalhes   ▾'}
})
function Get-ReportMachine{
    $box=$win.FindName('ReportPC')
    if($box.IsEnabled -and $box.IsChecked){return $ui.pc}
}
function Set-ReportPreview([bool]$show){
    $panel=$win.FindName('PreviewPanel')
    $button=$win.FindName('PreviewReport')
    $text=$win.FindName('PreviewJson')
    $hint=$win.FindName('PreviewHint')
    $button.Content='Ver prévia'
    $panel.Visibility='Collapsed'
    $text.Clear()
    $hint.Text=''
    if(!$show -or !$ui.pc.Summary){return}
    try{
        $text.Text=ConvertTo-SessionJson $ui.pc.Summary (Get-ReportMachine)
        $text.ScrollToHome()
        $hint.Text=if($text.Text -cmatch '"pcAtual"\s*:'){
            'Inclui os dados opcionais do PC. Desmarque a opção acima para retirá-los.'
        }else{
            'Inclui a GPU, o driver, os ajustes e o desempenho. Os dados opcionais do PC ficam de fora.'
        }
        $hint.Text+=' A prévia não salva nem envia o arquivo.'
        $button.Content='Ocultar prévia'
        $panel.Visibility='Visible'
    }catch{
        $text.Clear()
        [void][Windows.MessageBox]::Show($win,'Não foi possível montar a prévia do resumo.','Dimas Vodka')
    }
}
$win.FindName('PreviewReport').Add_Click({Set-ReportPreview ($win.FindName('PreviewPanel').Visibility -ne 'Visible')})
$win.FindName('ReportPC').Add_Checked({if($win.FindName('PreviewPanel').Visibility -eq 'Visible'){Set-ReportPreview $true}})
$win.FindName('ReportPC').Add_Unchecked({if($win.FindName('PreviewPanel').Visibility -eq 'Visible'){Set-ReportPreview $true}})
function Show-Hardware($hw){
    Set-ReportPreview $false
    $win.FindName('ReportPC').IsChecked=$false
    $ui.pc=$hw
    $win.FindName('TestsTitle').Text="Testes desta placa   $($hw.Tests.Count)/3"
    $win.FindName('TestResults').Text=Format-TestResults $hw.Tests
    Show-SessionOverview $hw.Summary
    $win.FindName('ShareNote').Text='A opção só acrescenta dados ao arquivo. Para compartilhar, exporte o resumo e envie pelo canal que preferir.'
    $win.FindName('ExportReport').IsEnabled=[bool]$hw.Summary
    $win.FindName('PreviewReport').IsEnabled=[bool]$hw.Summary
    $win.FindName('ReportPC').IsEnabled=($hw.Summary -and $hw.GPU -and $hw.Summary.gpu -eq $hw.GPU -and $hw.Summary.driver -eq $hw.Driver)
    $panel=$win.FindName('Specs')
    if($hw.GPU){$win.FindName('Real').ToolTip=$hw.GPU;$win.FindName('WithFG').ToolTip='Total teórico com quadros gerados, se o recurso estiver ativo.'}
    $panel.Children.Clear()
    foreach($k in 'ray_reconstruction','frame_warp'){
        $keyName=if($k -eq 'ray_reconstruction'){'Ray Reconstruction'}else{'Frame Warp'}
        $hw.Details[$keyName]=if($script:optionalGraphics[$k]){'Biblioteca verificada. Ativação depende do driver e do motor.'}else{'Biblioteca opcional ou GPU indisponível.'}
    }
    foreach($k in $hw.Details.Keys){
        $row=[Windows.Controls.DockPanel]::new()
        $row.Margin='0,0,0,10'
        $a=[Windows.Controls.TextBlock]::new()
        $a.Width=176;$a.Text=$k;$a.Foreground='#A69CBB';$a.TextWrapping='Wrap'
        $b=[Windows.Controls.TextBlock]::new()
        $b.Text=if($hw.Details[$k]){$hw.Details[$k]}else{'Não informado'}
        $b.TextWrapping='Wrap';$b.FontWeight='SemiBold'
        [void]$row.Children.Add($a);[void]$row.Children.Add($b);[void]$panel.Children.Add($row)
    }
    Update-Forecast
}
Read-Advanced
Read-Extras
$script:runReview=$null
$script:reviewJob=$null
function Show-StabilityReview($report){
    $script:runReview=$report
    $win.FindName('ExportRuns').IsEnabled=[bool]($report -and $report.sessoes.Count)
    foreach($entry in @(@('Starts',$report.aberturasSeguidas),@('Clean',$report.maiorSemModsSegundos),@('Mods',$report.maiorComModsSegundos))){
        $v=[int]$entry[1]
        $name=$entry[0]
        $bar=$win.FindName($name+'Bar')
        $bar.Value=[math]::Min([double]$v,$bar.Maximum)
        $win.FindName($name+'Value').Text=if(!$report){'—'}
        elseif($name -eq 'Starts'){if($v -ge 10){"$v  ✓"}else{"$v / 10"}}
        elseif($v -ge 7200){"$([math]::Floor($v/60)) min  ✓"}
        else{"$([math]::Floor($v/60)) / 120 min"}
    }
    $win.FindName('RunNote').Text=if(!$report){'Lendo os registros do jogo…'}
    elseif(!$report.sessoes.Count){'Ainda não há partidas desta versão, placa e driver. Jogue uma partida e confira de novo.'}
    else{
        $last=switch($report.sessoes[0].estado){
            'confirmada'{'Saída confirmada.'}
            'falha'{'Falha ao executar o jogo. Confira os detalhes da partida.'}
            'erro-save'{'Erro de gravação. Confira os saves em Perfis.'}
            'adaptador'{'O driver ou a placa usada pelo jogo foi diferente.'}
            'perfil'{'Confira a resolução e o perfil escolhidos.'}
            'intervalos'{'Registro de quadros incompleto.'}
            'sequencia'{'Houve uma lacuna no registro de quadros.'}
            'curta'{'Jogue por mais tempo com a janela em primeiro plano.'}
            default{'Saída sem confirmação. Feche o jogo e confira novamente.'}
        }
        "Sessões $($report.sessoes.Count)   ·   Falhas $($report.falhas)   ·   Sem validação $($report.naoConfirmadas)`nÚltima partida    $last"
    }
}
function Complete-StabilityReview {
    if(!$script:reviewJob -or !$script:reviewJob.work.IsCompleted){return}
    $runTimer.Stop()
    try{
        $data=$script:reviewJob.job.EndInvoke($script:reviewJob.work)
        if($data.Count -ne 1 -or $data[0].tipo -ne 'Dimas-Vodka-estabilidade-1'){throw 'Sem resultados'}
        Show-StabilityReview $data[0]
    }catch{$win.FindName('RunNote').Text='Confira se a placa e o driver aparecem em Desempenho. Feche o jogo antes de tentar novamente.'}
    finally{
        $script:reviewJob.job.Dispose()
        $script:reviewJob=$null
        $win.FindName('CheckRuns').IsEnabled=$true
    }
}
$runTimer=[Windows.Threading.DispatcherTimer]::new()
$runTimer.Interval=[TimeSpan]::FromMilliseconds(200)
$runTimer.Add_Tick({Complete-StabilityReview})
$win.FindName('CheckRuns').Add_Click({
    if($script:reviewJob){return}
    Show-StabilityReview $null
    $this.IsEnabled=$false
    $reader=[PowerShell]::Create()
    try{
        [void]$reader.AddCommand("$PSScriptRoot\Estabilidade.ps1").AddArgument($PSScriptRoot).AddArgument($script:graphics.GPU)
        $script:reviewJob=@{job=$reader;work=$reader.BeginInvoke()}
        $runTimer.Start()
    }catch{
        $reader.Dispose()
        $script:reviewJob=$null
        $this.IsEnabled=$true
        $win.FindName('RunNote').Text='Não foi possível abrir o relatório. Reabra o Dimas Vodka.'
    }
})
$win.Add_Closed({
    $runTimer.Stop()
    if($script:reviewJob){$script:reviewJob.job.Dispose();$script:reviewJob=$null}
})
$win.FindName('ExportRuns').Add_Click({
    try{
        if(!$script:runReview -or !$script:runReview.sessoes.Count){return}
        $picker=[Microsoft.Win32.SaveFileDialog]::new()
        $picker.Filter='Validação de estabilidade (*.json)|*.json'
        $picker.FileName='Dimas-Vodka-estabilidade.json'
        if($picker.ShowDialog($win)){
            Write-LocalText $picker.FileName ($script:runReview|ConvertTo-Json -Depth 6)
            $win.FindName('RunNote').Text='Resumo salvo. Você pode enviar apenas esse JSON a quem vai analisar os testes.'
        }
    }catch{[void][Windows.MessageBox]::Show($win,'Não foi possível salvar. Escolha uma pasta em que você possa gravar.','Dimas Vodka')}
})
function Open-LocalReportReader([string]$base) {
    $page=Get-LocalPath $base 'Ler-resumos.html'
    if(![IO.File]::Exists($page)){throw 'Leitor indisponível'}
    # Apenas a página do programa. Nenhum caminho de resumo é passado ao navegador.
    Start-Process -FilePath $page -ErrorAction Stop
}
$win.FindName('ReadReports').Add_Click({
    try{Open-LocalReportReader $PSScriptRoot}
    catch{[void][Windows.MessageBox]::Show($win,'Abra Ler-resumos.html na pasta do Dimas Vodka com seu navegador. Se o arquivo não estiver lá, reinstale a beta.','Dimas Vodka')}
})
$win.FindName('ExportReport').Add_Click({
    try{
        $summary=$ui.pc.Summary
        $machine=Get-ReportMachine
        $picker=[Microsoft.Win32.SaveFileDialog]::new()
        $picker.Filter='Resumo de desempenho (*.json)|*.json'
        $picker.FileName='Dimas-Vodka-desempenho.json'
        if($picker.ShowDialog($win)){
            Export-SessionSummary $summary $picker.FileName -Machine $machine
            $win.FindName('ShareNote').Text='Resumo salvo neste PC. Para compartilhar, envie o arquivo salvo em particular. Nenhum dado foi enviado pelo painel.'
        }
    }catch{[void][Windows.MessageBox]::Show($win,$_.Exception.Message,'Dimas Vodka')}
})
# Início: resumo em linguagem simples e perfis prontos. Os seletores de
# Ajustes continuam sendo a única fonte das opções.
$script:homeCards=[ordered]@{HomeBalanced='recommended';HomeSharp='nativefull';HomeSmooth='fg';HomeSafe='safe'}
function Update-Home {
    $pick=$win.FindName('EngineBuild').SelectedIndex
    $gpu=[string]$script:graphics.GPU.Name
    if(!$inGame){$win.FindName('Play').Content=if($pick -eq 2){'Jogar GTA6 RP   ›'}else{'Jogar campanha   ›'}}
    $win.FindName('HeroTitle').Text=if($pick -eq 2){'GTA6 RP'}else{'Campanha'}
    $win.FindName('SaveDate').Visibility=if($pick -eq 2){'Collapsed'}else{'Visible'}
    $win.FindName('EngineNote').Text=if($pick -eq 2){'Liga todos os mods do RP. O save é separado: sua campanha não muda.'}
        elseif($pick -eq 1){'Você pode voltar ao motor novo quando quiser. Seus saves são os mesmos.'}
        elseif($gpu -match 'RTX 4090' -and $gpu -notmatch 'Laptop'){'O motor novo rende mais na sua RTX 4090: de 45 para 48 FPS em média, em 1440p nativo.'}
        elseif($gpu -match 'NVIDIA|GeForce'){'Medido só na RTX 4090. Na sua placa, compare os dois motores.'}
        else{'Ainda não testado nesta placa. Se algo falhar, volte ao motor antigo.'}
    $clean={param($id) $v=[string]$win.FindName($id).SelectedItem;($v -replace '\s+·\s+',' ').Trim()}
    $size=([string]$win.FindName('Resolution').SelectedItem -split '\s+·\s+')[0]
    $extra=if($mapping.Generation[$win.FindName('Generation').SelectedIndex] -eq 1){'sem quadros extras'}else{'com quadros extras'}
    $win.FindName('HomeSummary').Text="$size   ·   $(& $clean 'Scale')"
    $win.FindName('HomeLimits').Text="$(& $clean 'Frames')   ·   $extra"
    $mods=$pick -ne 2 -and !$win.FindName('SkipMods').IsChecked
    if($mods){$win.FindName('HomeLimits').Text+='   ·   com mods'}
    foreach($name in $script:homeCards.Keys){
        $on=$script:scenario -ceq $script:homeCards[$name]
        $win.FindName($name).BorderBrush=if($on){'#5CE1F2'}else{'#20253F'}
        $win.FindName($name).Background=if($on){'#12263A'}else{'#111428'}
    }
}
foreach($name in $script:homeCards.Keys){
    $win.FindName($name).Add_Click({
        $wanted=$this.Tag
        Invoke-ProfileAction $wanted
        if($script:scenario -ceq $wanted){Open-Page 'Home';Update-Home}
    })
}
$win.FindName('HomeSharp').IsEnabled=$win.FindName('GuideNative').IsEnabled
$win.FindName('HomeSharp').ToolTip=$win.FindName('NativeSpec').Text
$win.FindName('HomeSmooth').IsEnabled=$support.Generation -ne 1
$win.FindName('HomeSmooth').ToolTip='Prepara 1080p com geração de quadros 2×. Funciona melhor quando a placa já chega perto de 60 FPS reais.'
$win.FindName('HomeSafe').ToolTip='Janela, 30 FPS, sem mods e com o motor antigo.'
$win.FindName('HomeAdjust').Add_Click({Open-Page 'General'})
$win.FindName('HomeTab').Add_Click({Open-Page 'Home'})
$win.FindName('EngineBuild').Add_SelectionChanged({Update-Home;Update-NrCard;Request-Forecast})
Open-Page 'Home'
Update-Home
foreach($name in $pages.Keys){if($name -ne 'Home'){$win.FindName($name+'Tab').Add_Click({Open-Page ($this.Name -replace 'Tab$','')})}}
$win.FindName('ModsNav').Add_Click({Open-Page 'Mods'})
$win.FindName('SettingsNav').Add_Click({Open-Page 'General'})
$win.FindName('PerfNav').Add_Click({Open-Page 'Pc'})
$win.FindName('GuideGeneral').Add_Click({Open-Page 'General'})
$win.FindName('GuideTests').Add_Click({Open-Page 'Profiles';$win.FindName('Profiles').ScrollToTop()})
$win.FindName('GuideGraphics').Add_Click({
    Open-Page 'Hardware'
    $win.FindName('Hardware').ScrollToTop()
    [void]$win.FindName('PickGraphics').Focus()
})
$win.FindName('PickGraphics').Add_Click({Open-Page 'General';[void]$win.FindName('Brand').Focus()})
$win.FindName('GuidePC').Add_Click({Open-Page 'Hardware';$win.FindName('Hardware').ScrollToTop()})
$win.FindName('GoTests').Add_Click({Open-Page 'Profiles'})
$category.Add_SelectionChanged({Show-Options})
$filterDelay=[Windows.Threading.DispatcherTimer]::new()
$filterDelay.Interval=[timespan]::FromMilliseconds(145)
$filterDelay.Add_Tick({$filterDelay.Stop();if($ui.stage -eq 'Advanced'){Show-Options}})
$search.Add_TextChanged({$filterDelay.Stop();$filterDelay.Start()})
$win.Add_Closed({$filterDelay.Stop()})
$win.FindName('Reset').Add_Click({Read-Advanced;Read-Extras;Open-Page $ui.stage;Request-Forecast})
foreach($id in 'Resolution','Frames','Scale','Generation','Engine','Display','Brand','CardBudget','StreamBudget','PipelineMode','FsrVersion','FsrPacing','FsrNativeS','CoreSpread','HudMeter','HudWarnings','HudTrip','HudRevs','HudSprint','HudHost'){$win.FindName($id).Add_SelectionChanged({Request-Forecast})}
foreach($id in 'SeriesS','SeriesX','SkipMods','Record','AntiLag'){$win.FindName($id).Add_Click({Request-Forecast})}
if($inGame){$win.FindName('Save').IsEnabled=$false}
if($Teste){
    Show-Hardware (& "$PSScriptRoot\Hardware.ps1" $PSScriptRoot $script:graphics)
}else{
    $jobPC=[PowerShell]::Create()
    [void]$jobPC.AddCommand("$PSScriptRoot\Hardware.ps1").AddArgument($PSScriptRoot).AddArgument($script:graphics)
    $handlePC=$jobPC.BeginInvoke()
    $pollPC=[Windows.Threading.DispatcherTimer]::new()
    $pollPC.Interval=[timespan]::FromMilliseconds(200)
    $pollPC.Add_Tick({
        if(!$handlePC.IsCompleted){return}
        $pollPC.Stop()
        try{
            $data=$jobPC.EndInvoke($handlePC)
            if(!$data.Count){throw 'Sem hardware'}
            Show-Hardware $data[0]
        }catch{$win.FindName('Confidence').Text='Leitura do hardware indisponível.'}
        finally{$jobPC.Dispose()}
    })
    $pollPC.Start()
    $win.Add_Closed({$debounce.Stop();$pollPC.Stop();if(!$handlePC.IsCompleted){$jobPC.Dispose()}})
}
