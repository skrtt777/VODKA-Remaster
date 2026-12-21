param([switch]$Teste,[switch]$Estabilidade,[switch]$RX7600,[switch]$SemFG)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName PresentationFramework
. "$PSScriptRoot\Campanha.ps1"
[xml]$layout=@"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="VODKA Remaster 0.4.0" Width="744" Height="746" ResizeMode="CanMinimize" WindowStartupLocation="CenterScreen" FontFamily="Segoe UI" Background="#111420" Foreground="#F2F5FC" UseLayoutRounding="True">
<Window.Resources>
 <Style TargetType="TextBlock"><Setter Property="Foreground" Value="#F2F5FC"/></Style>
 <Style x:Key="Label" TargetType="TextBlock"><Setter Property="FontSize" Value="14"/><Setter Property="Foreground" Value="#BEC7DD"/><Setter Property="Margin" Value="0,0,0,7"/></Style>
 <Style TargetType="ComboBoxItem">
  <Setter Property="Foreground" Value="#F2F5FC"/>
  <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ComboBoxItem">
   <Border Name="Row" Padding="14,8" Background="#252C41"><ContentPresenter/></Border>
   <ControlTemplate.Triggers><Trigger Property="IsHighlighted" Value="True"><Setter TargetName="Row" Property="Background" Value="#485572"/></Trigger></ControlTemplate.Triggers>
  </ControlTemplate></Setter.Value></Setter>
 </Style>
 <Style TargetType="ComboBox">
  <Setter Property="FontSize" Value="15"/><Setter Property="Foreground" Value="#F2F5FC"/><Setter Property="Height" Value="43"/>
  <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ComboBox">
   <Grid>
    <ToggleButton Focusable="False" ClickMode="Press" IsChecked="{Binding IsDropDownOpen,Mode=TwoWay,RelativeSource={RelativeSource TemplatedParent}}">
     <ToggleButton.Template><ControlTemplate TargetType="ToggleButton">
      <Border Name="box" Background="#20263A" BorderBrush="#384059" BorderThickness="1" CornerRadius="7">
       <Path Stroke="#94E1DC" StrokeThickness="1.7" HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,0,17,0" Data="M0 0 L5 5 L10 0"/>
      </Border>
      <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="box" Property="BorderBrush" Value="#94E1DC"/></Trigger></ControlTemplate.Triggers>
     </ControlTemplate></ToggleButton.Template>
    </ToggleButton>
    <ContentPresenter Content="{TemplateBinding SelectionBoxItem}" ContentTemplate="{TemplateBinding SelectionBoxItemTemplate}" Margin="15,0,36,0" VerticalAlignment="Center" IsHitTestVisible="False"/>
    <Popup Name="PART_Popup" Placement="Bottom" AllowsTransparency="True" IsOpen="{TemplateBinding IsDropDownOpen}" Focusable="False">
     <Border MinWidth="{Binding ActualWidth, RelativeSource={RelativeSource TemplatedParent}}" Background="#252C41" BorderThickness="1" BorderBrush="#52627C" Padding="0,3"><ScrollViewer MaxHeight="230"><ItemsPresenter/></ScrollViewer></Border>
    </Popup>
   </Grid>
  </ControlTemplate></Setter.Value></Setter>
 </Style>
 <Style TargetType="Button">
  <Setter Property="Background" Value="#82E5D5"/><Setter Property="Foreground" Value="#121D27"/>
  <Setter Property="FontSize" Value="15"/><Setter Property="FontWeight" Value="SemiBold"/>
  <Setter Property="Height" Value="46"/><Setter Property="Padding" Value="22,0"/>
  <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
   <Border Name="B" CornerRadius="8" Background="{TemplateBinding Background}" Padding="{TemplateBinding Padding}">
    <ContentPresenter VerticalAlignment="Center" HorizontalAlignment="Center"/>
   </Border>
   <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Opacity" Value="0.82"/></Trigger></ControlTemplate.Triggers>
  </ControlTemplate></Setter.Value></Setter>
 </Style>
</Window.Resources>
<Grid>
 <Grid.RowDefinitions><RowDefinition Height="143"/><RowDefinition Height="*"/><RowDefinition Height="92"/></Grid.RowDefinitions>
 <Grid ClipToBounds="True">
  <Grid.Background><LinearGradientBrush StartPoint="0,0" EndPoint="1,0.4"><GradientStop Color="#1F2645"/><GradientStop Offset=".56" Color="#50356B"/><GradientStop Offset="1" Color="#E36788"/></LinearGradientBrush></Grid.Background>
  <Canvas HorizontalAlignment="Right" Width="320">
   <Ellipse Canvas.Left="129" Canvas.Top="17" Height="134" Width="134"><Ellipse.Fill><LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Color="#FFD793"/><GradientStop Offset="1" Color="#FF7399"/></LinearGradientBrush></Ellipse.Fill></Ellipse>
   <Path Fill="#673965" Data="M0,145 L0,116 37,116 37,83 48,83 48,71 68,71 68,119 97,119 97,55 115,55 115,106 134,106 134,95 157,95 157,121 208,121 208,82 242,82 242,115 300,115 320,80 320,145 Z"/>
   <Path Fill="#22233F" Data="M0,145 L0,128 25,128 25,99 42,99 42,122 77,122 77,91 110,91 110,129 155,129 155,112 179,112 179,139 255,139 255,111 268,111 268,67 275,67 275,56 291,56 291,112 320,112 320,145 Z"/>
   <Path Fill="#242039" Data="M230,147 Q231,97 261,48 Q238,63 227,82 Q227,60 251,47 Q221,43 201,51 Q219,31 253,40 Q230,20 213,16 Q239,9 262,37 Q270,5 301,6 Q280,17 268,40 Q298,22 321,42 Q294,36 269,46 Q299,50 302,81 Q285,60 267,53 Q245,91 245,147 Z"/>
  </Canvas>
  <StackPanel Margin="34,21,0,0"><TextBlock FontWeight="SemiBold" FontSize="13" Foreground="#98EFE0" Text="REMASTER LOCAL    /    0.4.0"/>
   <TextBlock FontFamily="Segoe UI Black" FontSize="45" Text="VODKA" Margin="-2,1,0,0"/>
   <TextBlock Name="Info" FontSize="14" Text="F4   ·   Painel     /     Campanha de teste"/></StackPanel>
 </Grid>
 <Grid Grid.Row="1" Margin="34,23,34,5">
  <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="22"/><ColumnDefinition/></Grid.ColumnDefinitions>
  <Grid.RowDefinitions><RowDefinition/><RowDefinition/><RowDefinition/><RowDefinition/><RowDefinition/><RowDefinition Height="26"/></Grid.RowDefinitions>
  <StackPanel><TextBlock Style="{StaticResource Label}" Text="Campanha"/><ComboBox Name="Campaign"/></StackPanel>
  <StackPanel Grid.Column="2"><TextBlock Style="{StaticResource Label}" Text="Resolução de saída"/><ComboBox Name="Resolution"/></StackPanel>
  <StackPanel Grid.Row="1"><TextBlock Style="{StaticResource Label}" Text="Modo de exibição"/><ComboBox Name="Display"/></StackPanel>
  <StackPanel Grid.Row="1" Grid.Column="2"><TextBlock Style="{StaticResource Label}" Text="Limite de FPS"/><ComboBox Name="Frames"/></StackPanel>
  <StackPanel Grid.Row="3"><TextBlock Style="{StaticResource Label}" Text="Qualidade de imagem"/><ComboBox Name="Scale"/></StackPanel>
  <StackPanel Grid.Row="3" Grid.Column="2"><TextBlock Style="{StaticResource Label}" Text="Geração de quadros"/><ComboBox Name="Generation"/></StackPanel>
  <StackPanel Grid.Row="2" Grid.ColumnSpan="3"><TextBlock Style="{StaticResource Label}" Text="Tecnologia gráfica"/><ComboBox Name="Brand"/></StackPanel>
  <StackPanel Grid.Row="4"><TextBlock Style="{StaticResource Label}" Text="Motor e processamento"/><ComboBox Name="Engine"/></StackPanel>
  <StackPanel Grid.Row="4" Grid.Column="2"><TextBlock Style="{StaticResource Label}" Text="Diagnóstico"/><CheckBox Name="Record" Foreground="#BCF0E6" FontSize="14" Margin="0,10,0,0" Content="Registrar tempos de quadro (CSV)"/></StackPanel>
  <TextBlock Grid.Row="5" Grid.ColumnSpan="3" Name="SaveDate" Foreground="#9DAAC3" FontSize="13"/>
 </Grid>
 <Border Grid.Row="2" BorderBrush="#2B3146" BorderThickness="0,1,0,0" Padding="34,0">
  <DockPanel LastChildFill="False" VerticalAlignment="Center">
   <Button Name="Reset" Content="Recarregar perfil" Background="#262C42" Foreground="#E6E9F2"/>
   <CheckBox Name="SkipMods" Content="Iniciar sem mods externos" Foreground="#F7D895" VerticalAlignment="Center" Margin="18,0,0,0" FontSize="13"/>
   <Button DockPanel.Dock="Right" Name="Play" Content="Jogar campanha" IsDefault="True" MinWidth="186"/>
  </DockPanel>
 </Border>
</Grid>
</Window>
"@
$win=[Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $layout))
$labels=@{
 Campaign=@('Cópia local de teste')
 Resolution=@('3840 × 2160   ·   4K','2560 × 1440   ·   QHD','1920 × 1080   ·   Full HD')
 Display=@('Padrão do jogo','Sem bordas','Janela')
 Frames=@('Sem limite','60 FPS','40 FPS','30 FPS','120 FPS','20 FPS')
 Scale=@('DLSS   ·   Qualidade','DLSS   ·   Equilibrado','DLSS   ·   Desempenho','DLAA   ·   Nativa','Desligado','Manter ajustes do painel','AMD FSR · Qualidade','AMD FSR · Equilibrado','AMD FSR · Desempenho','AMD FSR · Nativo')
 Generation=@('DLSS Frame Generation   ·   2×','Desligada','Manter ajustes do painel','AMD FSR · 2×')
}
$engine=$win.FindName("Engine")
$engine.ItemsSource=@("0 · Referência 0.8.1","1 · Remaster · CPU local","2 · Remaster · Tarefas automáticas","3 · Automático + envio antecipado")
$engine.Add_SelectionChanged({$win.FindName("Record").IsEnabled=$engine.SelectedIndex -ne 0})
$engine.SelectedIndex=1
$choice=Read-Options
if($RX7600){
    $choice.Resolution=2
    $choice.Frames=2
    $choice.Scale=6
    $choice.Generation=if($SemFG){1}else{3}
    $win.FindName('Record').IsChecked=$true
    $win.FindName('SkipMods').IsChecked=$true
    $win.Title='Remaster | RX 7600'
}elseif($Estabilidade){
    $choice.Resolution=1
    $choice.Frames=2
    $choice.Scale=0
    $choice.Generation=1
    $win.FindName('Record').IsChecked=$true
    $win.FindName('SkipMods').IsChecked=$true
    $win.Title='Remaster | Teste de estabilidade'
}
foreach($k in $fields.Keys){
    $ctrl=$win.FindName($k)
    $ctrl.ItemsSource=$labels[$k]
    $ctrl.SelectedIndex=$choice[$k]
}
$brand=$win.FindName('Brand')
$brand.ItemsSource=@('NVIDIA   ·   GeForce RTX','AMD   ·   Radeon','Personalizado   ·   Todas as opções')
$mapping=@{}
function Show-GpuOptions([int]$index,[int]$scale,[int]$generation){
    switch($index){
        0 {$mapping.Scale=@(0,1,2,3,4);$mapping.Generation=@(0,1)}
        1 {$mapping.Scale=@(6,7,8,9,4);$mapping.Generation=@(3,1)}
        2 {$mapping.Scale=@(0..9);$mapping.Generation=@(0..3)}
    }
    foreach($k in 'Scale','Generation'){
        $ctrl=$win.FindName($k)
        $ctrl.ItemsSource=@(foreach($i in $mapping[$k]){$labels[$k][$i]})
        $id=if($k -eq 'Scale'){$scale}else{$generation}
        $ctrl.SelectedIndex=[array]::IndexOf($mapping[$k],[int]$id)
    }
}
function Sync-Brand {
    $b=2
    if($choice.Scale -in 0,1,2,3,4 -and $choice.Generation -in 0,1){$b=0}
    if($choice.Scale -in 6,7,8,9 -and $choice.Generation -in 1,3){$b=1}
    $brand.SelectedIndex=$b
    Show-GpuOptions $b $choice.Scale $choice.Generation
}
Sync-Brand
$brand.Add_SelectionChanged({
    $s=$mapping.Scale[$win.FindName('Scale').SelectedIndex]
    $g=$mapping.Generation[$win.FindName('Generation').SelectedIndex]
    switch($brand.SelectedIndex){
        0 {Show-GpuOptions 0 0 1}
        1 {Show-GpuOptions 1 6 1}
        2 {Show-GpuOptions 2 $s $g}
    }
})

function Refresh-Save {
    $date=Get-LastSave $win.FindName('Campaign').SelectedIndex
    $win.FindName('SaveDate').Text="Último save da campanha    $date"
}
Refresh-Save
$win.FindName('Campaign').Add_SelectionChanged({
    Refresh-Save
    $choice.Campaign=$win.FindName('Campaign').SelectedIndex
    Sync-Video $choice
    Sync-Brand
    foreach($key in 'Display','Frames'){$win.FindName($key).SelectedIndex=$choice[$key]}
})
$win.FindName('Reset').Add_Click({$savedOptions=Read-Options;foreach($k in $fields.Keys){$choice[$k]=$savedOptions[$k]};Sync-Brand;foreach($k in 'Resolution','Display','Frames'){$win.FindName($k).SelectedIndex=$choice[$k]}})
function Update-OutputHint {
    $idx=$win.FindName('Scale').SelectedIndex
    $native4k=$win.FindName('Resolution').SelectedIndex -eq 0 -and $idx -ge 0 -and $mapping.Scale[$idx] -eq 3
    $info=$win.FindName('Info')
    if($native4k){
       $info.Text='4K no Series S usa DLSS Qualidade em vez de DLAA.'
       $info.Foreground='#FFE09C'
    }else{
       $info.Text='F4   ·   Painel     /     Campanha de teste'
       $info.Foreground='#F2F5FC'
    }
}
$win.FindName('Resolution').Add_SelectionChanged({Update-OutputHint})
$win.FindName('Scale').Add_SelectionChanged({Update-OutputHint})
Update-OutputHint
if($RX7600){$env:LARP_TEXTURE_DETAIL='2 levels down'}
$inGame=[bool](Get-Process vodka -ErrorAction SilentlyContinue)
if($inGame){
    $win.FindName('Play').Content='Feche o jogo para testar'
    $win.FindName('Play').IsEnabled=$false
    Update-OutputHint
}
$win.FindName('Play').Add_Click({
    try{
        $script:skipNativeMods=[bool]$win.FindName("SkipMods").IsChecked
        $script:mode=$engine.SelectedIndex
        $script:record=[bool]$win.FindName("Record").IsChecked
        foreach($k in $fields.Keys){$choice[$k]=$win.FindName($k).SelectedIndex}
        $choice.Scale=$mapping.Scale[$choice.Scale]
        $choice.Generation=$mapping.Generation[$choice.Generation]
        if($choice.Scale -eq 4 -and $choice.Generation -in 0,3){throw "Escolha uma qualidade de imagem para usar geração de quadros."}
        if($inGame){Set-VideoOptions (Get-LaunchSettings $choice);$choice|ConvertTo-Json|Set-Content -LiteralPath $prefs -Encoding UTF8}
        else{[void](Start-Campaign $choice)}
        $win.Close()
    }catch{[void][Windows.MessageBox]::Show($_.Exception.Message,'GTA VI')}
})
if($Teste){
    if($RX7600){
        $expected=if($SemFG){1}else{3}
        if($brand.SelectedIndex -ne 1 -or $win.FindName('Resolution').SelectedIndex -ne 2 -or $win.FindName('Frames').SelectedIndex -ne 2 -or
          $mapping.Scale[$win.FindName('Scale').SelectedIndex] -ne 6 -or $mapping.Generation[$win.FindName('Generation').SelectedIndex] -ne $expected -or
          !$win.FindName('Record').IsChecked -or !$win.FindName('SkipMods').IsChecked){throw 'RX 7600 divergente'}
        'RX 7600 OK'
    }
    if($Estabilidade){
        if($engine.SelectedIndex -ne 1 -or !$win.FindName('Record').IsChecked -or !$win.FindName('SkipMods').IsChecked -or
           $win.FindName('Resolution').SelectedIndex -ne 1 -or $win.FindName('Frames').SelectedIndex -ne 2 -or
           $mapping.Generation[$win.FindName('Generation').SelectedIndex] -ne 1 -or $mapping.Scale[$win.FindName('Scale').SelectedIndex] -ne 0){throw 'Perfil divergente'}
        'Perfil OK'
    }
    $brand.SelectedIndex=1
    if($win.FindName("Scale").Items.Count -ne 5 -or $win.FindName("Generation").Items[0] -notlike "AMD*"){throw "AMD"}
    $brand.SelectedIndex=0
    if($win.FindName("Scale").Items.Count -ne 5 -or $win.FindName("Generation").Items[0] -notlike "DLSS*"){throw "NVIDIA"}
    $brand.SelectedIndex=2
    $win.ShowInTaskbar=$false
    $win.ShowActivated=$false
    $win.Opacity=0
    $win.Show()
    $win.Content.Background=$win.Background
    $win.Measure([Windows.Size]::new(744,746))
    $win.Arrange([Windows.Rect]::new(0,0,744,746))
    $win.UpdateLayout()
    foreach($key in $fields.Keys){
        if($win.FindName($key).Items.Count -ne $fields[$key]){throw $key}
    }
    Sync-Brand
    $win.UpdateLayout()
    $bmp=[Windows.Media.Imaging.RenderTargetBitmap]::new(744,746,96,96,[Windows.Media.PixelFormats]::Pbgra32)
    $bmp.Render($win.Content)
    $enc=[Windows.Media.Imaging.PngBitmapEncoder]::new()
    $enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp))
    $out=[IO.File]::Create("$PSScriptRoot\teste.png")
    try{$enc.Save($out)}finally{$out.Dispose()}

    $win.FindName('SaveDate').Text
    $win.Close()
    return
}
[void]$win.ShowDialog()










