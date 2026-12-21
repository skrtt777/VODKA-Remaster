. "$PSScriptRoot\Previsao.ps1"
$catalog=[ordered]@{}
$json=Get-Content "$PSScriptRoot\opcoes.json" -Encoding UTF8 -Raw|ConvertFrom-Json
foreach($prop in $json.PSObject.Properties){$catalog[$prop.Name]=$prop.Value}
$ui=@{pc=$null;loading=$false;stage='General';saved=@{};buttons=@{}}
$category=$win.FindName('Category')
$category.ItemsSource=@('Todos','Exigem reinício','Imagem','Mundo','Tecnologia gráfica','Controles e painel','Experimentais','Alterados')
$category.SelectedIndex=0
$search=$win.FindName('Search')
$options=$win.FindName('Options')
$translations=@{'default'='Padrão';'on'='Ativado';'off'='Desativado';'low'='Baixo';'medium'='Médio';'high'='Alto';'ultra'='Ultra';'full'='Completo';'1 level down'='1 nível abaixo';'2 levels down'='2 níveis abaixo';'auto'='Automático';'linear'='Linear';'quadratic'='Quadrático';'bottom-right'='Inferior direito';'top-right'='Superior direito';'top-left'='Superior esquerdo';'bottom-left'='Inferior esquerdo'}
function Read-Advanced {
    $ui.saved=@{}
    $ini=if($script:restoreDefaults){"$PSScriptRoot\Padrao\settings.ini"}else{"$runner\data\7952987A\settings.ini"}
    if(Test-Path $ini){
        foreach($line in [IO.File]::ReadAllLines($ini)){
            if($line -match '^(\w+)\s*=\s*(.+)$'){$ui.saved[$Matches[1]]=$Matches[2].Trim()}
        }
    }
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
            elseif($filter -eq 'Alterados'){if(!$script:edits.ContainsKey($name)){continue}}
            elseif($filter -ne 'Todos' -and $def.group -ne $filter){continue}
            if($term -and $cmp.IndexOf("$($def.label) $name",$term,[Globalization.CompareOptions]'IgnoreCase,IgnoreNonSpace') -lt 0){continue}
            $box=[Windows.Controls.StackPanel]::new()
            $box.Margin='0,0,15,15'
            $label=[Windows.Controls.TextBlock]::new()
            $label.FontSize=13
            $label.Margin='0,0,0,5'
            $label.Text=if($def.restart){"↻  $($def.label)"}else{$def.label}
            $label.TextTrimming='CharacterEllipsis'
            $box.ToolTip="$($def.group) · $name"
            $combo=[Windows.Controls.ComboBox]::new()
            $combo.Tag=$name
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
                if($val -ceq $ui.saved[$key]){
                    $script:edits.Remove($key)
                    $this.Parent.Children[0].Foreground=[Windows.Media.Brushes]::White
                }else{
                    $script:edits[$key]=$val
                    $this.Parent.Children[0].Foreground=[Windows.Media.Brushes]::Cyan
                }
                Update-Count
                Request-Forecast
            })
            [void]$box.Children.Add($label)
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
function Open-Page($page){
    $ui.stage=$page
    foreach($tab in 'General','Advanced','Profiles','Mods','Pc'){
        $active=$page -eq $tab
        $win.FindName($tab).Visibility=if($active){'Visible'}else{'Collapsed'}
        $btn=$win.FindName($tab+'Tab')
        $btn.Background=if($active){'#AC126D'}else{'#271D36'}
    }
    if($page -eq 'Advanced'){Show-Options}
    if($page -eq 'Profiles'){Update-ProfileList}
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
    $cfg.resolution=$res[$win.FindName('Resolution').SelectedIndex]
    $cfg.console=Get-ConsoleChoice
    $cfg.engine=[string]($engine.SelectedIndex+1)
    $cfg.display_mode=$windowModes[$win.FindName('Display').SelectedIndex]
    $cfg.frame_rate=$fps[$win.FindName('Frames').SelectedIndex]
    if($cfg.frame_rate -eq '1000'){$cfg.frame_rate='default'}
    if($sc -ne 5){
        $cfg.upscaler=if($sc -eq 4){'off'}elseif($sc -ge 6){'fsr'}else{'dlss'}
        if($sc -ne 4){$cfg.upscaler_mode=$dlss[$sc]}
    }
    if($gen -ne 2){$cfg.frame_generation=$fg[$gen]}
    if($gen -eq 3){$cfg.frame_generator='fsr';$cfg.frame_warp='off'}
    if($gen -eq 0){$cfg.frame_generator='dlss'}
    $prediction=Get-Forecast $ui.pc $cfg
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
    $win.FindName('Real').Text=$prediction.real
    $win.FindName('WithFG').Text=$prediction.generated
    $win.FindName('Confidence').Text=$prediction.note
    $win.FindName('Explanation').Text=$prediction.why
    if($ui.pc.History.Count){$win.FindName('Explanation').Text+=" Sessões utilizáveis neste PC: $($ui.pc.History.Count)."}
    $win.FindName('Confidence').ToolTip=$prediction.why
}
$debounce=[Windows.Threading.DispatcherTimer]::new()
$debounce.Interval=[timespan]::FromMilliseconds(145)
$debounce.Add_Tick({$debounce.Stop();Update-Forecast})
function Request-Forecast {
    $win.FindName('Save').Content='Salvar'
    if(!$ui.settingProfile -and !$Estabilidade){$script:scenario='custom'}
    $debounce.Stop();$debounce.Start()
}
function Show-Hardware($hw){
    $ui.pc=$hw
    $win.FindName('SessionReport').Text=Format-SessionSummary $hw.Summary
    $win.FindName('ExportReport').IsEnabled=[bool]$hw.Summary
    $panel=$win.FindName('Specs')
    if($hw.GPU){$win.FindName('Real').ToolTip=$hw.GPU;$win.FindName('WithFG').ToolTip='Total teórico com quadros gerados, se o recurso estiver ativo.'}
    $panel.Children.Clear()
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
$win.FindName('ExportReport').Add_Click({
    try{
        $picker=[Microsoft.Win32.SaveFileDialog]::new()
        $picker.Filter='Resumo de desempenho (*.json)|*.json'
        $picker.FileName='Dimas-Vodka-desempenho.json'
        if($picker.ShowDialog($win)){Export-SessionSummary $ui.pc.Summary $picker.FileName}
    }catch{[void][Windows.MessageBox]::Show($win,$_.Exception.Message,'Dimas Vodka')}
})
Open-Page 'General'
$win.FindName('GeneralTab').Add_Click({Open-Page 'General'})
$win.FindName('AdvancedTab').Add_Click({Open-Page 'Advanced'})
$win.FindName('ProfilesTab').Add_Click({Open-Page 'Profiles'})
$win.FindName('ModsTab').Add_Click({Open-Page 'Mods'})
$win.FindName('PcTab').Add_Click({Open-Page 'Pc'})
$category.Add_SelectionChanged({Show-Options})
$search.Add_TextChanged({Show-Options})
$win.FindName('Reset').Add_Click({Read-Advanced;Read-Extras;Open-Page $ui.stage;Request-Forecast})
foreach($id in 'Resolution','Frames','Scale','Generation','Engine','Display','Brand'){$win.FindName($id).Add_SelectionChanged({Request-Forecast})}
foreach($id in 'SeriesS','SeriesX','SkipMods','Record','AntiLag'){$win.FindName($id).Add_Click({Request-Forecast})}
if($inGame){$win.FindName('Save').IsEnabled=$false}
if($Teste){
    Show-Hardware (& "$PSScriptRoot\Hardware.ps1" $PSScriptRoot)
}else{
    $jobPC=[PowerShell]::Create()
    [void]$jobPC.AddCommand("$PSScriptRoot\Hardware.ps1").AddArgument($PSScriptRoot)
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
