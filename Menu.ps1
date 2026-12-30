param([switch]$Teste,[switch]$Estabilidade,[switch]$RX7600,[switch]$SemFG,[switch]$Seguro,[switch]$Rp,[switch]$Cidade)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName PresentationFramework
. "$PSScriptRoot\Transacao.ps1"
$bootLock=Lock-Local $PSScriptRoot 'boot'
try{
    $startup=Resume-LocalWrite $PSScriptRoot
    if($startup -eq 'restored'){
        $bootLock.Dispose()
        if(!$Teste){[void][Windows.MessageBox]::Show('Uma gravação foi interrompida. A versão anterior foi restaurada.','Dimas Vodka')}
        & "$PSScriptRoot\Menu.ps1" @PSBoundParameters
        return
    }
    if($startup -ne 'opening'){$bootLock.Dispose()}
}catch{$bootLock.Dispose();throw}

. "$PSScriptRoot\Aviso.ps1"
. "$PSScriptRoot\Mouse.ps1"
if(!$Teste -and !(Test-DiagnosticNotice $PSScriptRoot)){
    if(!(Show-DiagnosticNotice Abrir)){
        if($startup -eq 'opening'){
            try{Defer-LocalOpen $PSScriptRoot}finally{$bootLock.Dispose()}
        }
        return
    }
    Save-DiagnosticNotice $PSScriptRoot
}

. "$PSScriptRoot\Campanha.ps1"
if([IO.File]::Exists((Get-LocalPath $PSScriptRoot 'Backups/Progresso/.troca'))){
    try{
        Invoke-ProgressAction $PSScriptRoot recover
        if(!$Teste){[void][Windows.MessageBox]::Show('Uma restauração foi interrompida. O progresso anterior foi recuperado.','Dimas Vodka')}
    }catch{
        if($Teste){throw}
        [void][Windows.MessageBox]::Show("Preserve as pastas de progresso. "+$_.Exception.Message,'Dimas Vodka')
        return
    }
}
$script:settingsStamp=Get-SettingsStamp
$script:restoreDefaults=$false
$appVersion=[IO.File]::ReadAllText("$PSScriptRoot\versao.txt").Trim()
[xml]$layout=@"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="Dimas Vodka $appVersion RC · Canal beta" Width="1296" Height="759" ResizeMode="CanMinimize" WindowStartupLocation="CenterScreen" FontFamily="Segoe UI" Background="#090B17" Foreground="#F2F5FC" UseLayoutRounding="True">
<Window.Resources>
 <Style TargetType="TextBlock"><Setter Property="Foreground" Value="#F2F5FC"/></Style>
 <Style x:Key="ScrollThumb" TargetType="Thumb">
  <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Thumb">
   <Border Name="Grip" CornerRadius="3" Background="#343B66" Margin="2,0"/>
   <ControlTemplate.Triggers>
    <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Grip" Property="Background" Value="#5CE1F2"/></Trigger>
    <Trigger Property="IsDragging" Value="True"><Setter TargetName="Grip" Property="Background" Value="#FF3D9E"/></Trigger>
   </ControlTemplate.Triggers>
  </ControlTemplate></Setter.Value></Setter>
 </Style>
 <Style x:Key="ScrollPage" TargetType="RepeatButton">
  <Setter Property="Focusable" Value="False"/><Setter Property="IsTabStop" Value="False"/>
  <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RepeatButton"><Border Background="Transparent"/></ControlTemplate></Setter.Value></Setter>
 </Style>
 <Style TargetType="ScrollBar">
  <Setter Property="Width" Value="10"/><Setter Property="MinWidth" Value="10"/><Setter Property="Background" Value="Transparent"/>
  <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ScrollBar">
   <Grid Background="Transparent">
    <Border Width="2" CornerRadius="1" Background="#15192E" HorizontalAlignment="Center"/>
    <Track Name="PART_Track" IsDirectionReversed="True">
     <Track.DecreaseRepeatButton><RepeatButton Style="{StaticResource ScrollPage}" Command="ScrollBar.PageUpCommand"/></Track.DecreaseRepeatButton>
     <Track.IncreaseRepeatButton><RepeatButton Style="{StaticResource ScrollPage}" Command="ScrollBar.PageDownCommand"/></Track.IncreaseRepeatButton>
     <Track.Thumb><Thumb Style="{StaticResource ScrollThumb}" MinHeight="34"/></Track.Thumb>
    </Track>
   </Grid>
  </ControlTemplate></Setter.Value></Setter>
 </Style>
 <Style TargetType="ToolTip">
  <Setter Property="Foreground" Value="#F2F5FC"/><Setter Property="FontSize" Value="13"/><Setter Property="MaxWidth" Value="360"/>
  <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ToolTip">
   <Border Background="#F2141830" BorderBrush="#3A4270" BorderThickness="1" CornerRadius="8" Padding="12,9">
    <ContentPresenter><ContentPresenter.Resources><Style TargetType="TextBlock"><Setter Property="TextWrapping" Value="Wrap"/></Style></ContentPresenter.Resources></ContentPresenter>
   </Border>
  </ControlTemplate></Setter.Value></Setter>
 </Style>
 <Style TargetType="CheckBox">
  <Setter Property="Foreground" Value="#E2E1F8"/>
  <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="CheckBox">
   <Grid Name="Row" Background="Transparent">
    <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
    <Border Name="Rail" Width="34" Height="18" CornerRadius="9" Background="#1A1E36" BorderBrush="#3A4270" BorderThickness="1" VerticalAlignment="Center">
     <Ellipse Name="Knob" Width="10" Height="10" Fill="#A79DC2" HorizontalAlignment="Left" Margin="3,0"/>
    </Border>
    <ContentPresenter Grid.Column="1" Margin="10,0,0,0" VerticalAlignment="Center" RecognizesAccessKey="True"/>
   </Grid>
   <ControlTemplate.Triggers>
    <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Rail" Property="BorderBrush" Value="#5CE1F2"/></Trigger>
    <Trigger Property="IsChecked" Value="True">
     <Setter TargetName="Rail" Property="Background" Value="#0F6E78"/><Setter TargetName="Rail" Property="BorderBrush" Value="#5CE1F2"/>
     <Setter TargetName="Knob" Property="Fill" Value="#FFFFFF"/><Setter TargetName="Knob" Property="HorizontalAlignment" Value="Right"/>
    </Trigger>
    <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Rail" Property="BorderBrush" Value="#FFFFFF"/></Trigger>
    <Trigger Property="IsEnabled" Value="False"><Setter TargetName="Row" Property="Opacity" Value=".5"/></Trigger>
   </ControlTemplate.Triggers>
  </ControlTemplate></Setter.Value></Setter>
 </Style>
 <Style TargetType="TextBox">
  <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TextBox">
   <Border Name="Edge" CornerRadius="8" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}">
    <ScrollViewer Name="PART_ContentHost" Margin="{TemplateBinding Padding}" VerticalAlignment="{TemplateBinding VerticalContentAlignment}"/>
   </Border>
   <ControlTemplate.Triggers><Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Edge" Property="BorderBrush" Value="#5CE1F2"/></Trigger></ControlTemplate.Triggers>
  </ControlTemplate></Setter.Value></Setter>
 </Style>
 <Style x:Key="Nav" TargetType="Button">
  <Setter Property="Height" Value="44"/><Setter Property="Margin" Value="14,0,14,4"/><Setter Property="Foreground" Value="#A3AAC8"/><Setter Property="Cursor" Value="Hand"/><Setter Property="FocusVisualStyle" Value="{x:Null}"/>
  <Setter Property="Background" Value="Transparent"/><Setter Property="BorderBrush" Value="Transparent"/>
  <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
   <Grid Background="Transparent">
    <Border Name="Pill" CornerRadius="10" Background="{TemplateBinding Background}"/>
    <Border Name="Hover" CornerRadius="10" Background="#FFFFFF" Opacity="0"/>
    <Border Width="3" Height="18" CornerRadius="1.5" HorizontalAlignment="Left" VerticalAlignment="Center" Background="{TemplateBinding BorderBrush}"/>
    <StackPanel Orientation="Horizontal" Margin="16,0,0,0" VerticalAlignment="Center">
     <TextBlock Text="{TemplateBinding Tag}" FontFamily="Segoe MDL2 Assets" FontSize="17" Width="32" VerticalAlignment="Center" Foreground="{TemplateBinding Foreground}"/>
     <TextBlock Text="{TemplateBinding Content}" FontSize="14.5" FontWeight="SemiBold" VerticalAlignment="Center" Foreground="{TemplateBinding Foreground}"/>
    </StackPanel>
   </Grid>
   <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Trigger.EnterActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="Hover" Storyboard.TargetProperty="Opacity" To=".06" Duration="0:0:0.130"/></Storyboard></BeginStoryboard></Trigger.EnterActions><Trigger.ExitActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="Hover" Storyboard.TargetProperty="Opacity" To="0" Duration="0:0:0.200"/></Storyboard></BeginStoryboard></Trigger.ExitActions></Trigger>
    <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Pill" Property="BorderBrush" Value="#FFFFFF"/><Setter TargetName="Pill" Property="BorderThickness" Value="1"/></Trigger>
   </ControlTemplate.Triggers>
  </ControlTemplate></Setter.Value></Setter>
 </Style>
 <Style x:Key="SubBar" TargetType="Border"><Setter Property="CornerRadius" Value="12"/><Setter Property="Background" Value="#0F1224"/><Setter Property="BorderBrush" Value="#20253F"/><Setter Property="BorderThickness" Value="1"/><Setter Property="Padding" Value="4"/><Setter Property="Visibility" Value="Collapsed"/></Style>
 <Style x:Key="Sub" TargetType="Button">
  <Setter Property="Height" Value="34"/><Setter Property="Foreground" Value="#A3AAC8"/><Setter Property="Background" Value="Transparent"/><Setter Property="Cursor" Value="Hand"/><Setter Property="FocusVisualStyle" Value="{x:Null}"/>
  <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
   <Grid Background="Transparent"><Border Name="Pill" CornerRadius="9" Background="{TemplateBinding Background}"/><Border Name="Hover" CornerRadius="9" Background="#FFFFFF" Opacity="0"/>
    <TextBlock Text="{TemplateBinding Content}" FontSize="13.5" FontWeight="SemiBold" Margin="16,0" VerticalAlignment="Center" Foreground="{TemplateBinding Foreground}"/></Grid>
   <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Trigger.EnterActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="Hover" Storyboard.TargetProperty="Opacity" To=".06" Duration="0:0:0.130"/></Storyboard></BeginStoryboard></Trigger.EnterActions><Trigger.ExitActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="Hover" Storyboard.TargetProperty="Opacity" To="0" Duration="0:0:0.200"/></Storyboard></BeginStoryboard></Trigger.ExitActions></Trigger><Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Pill" Property="BorderBrush" Value="#FFFFFF"/><Setter TargetName="Pill" Property="BorderThickness" Value="1"/></Trigger></ControlTemplate.Triggers>
  </ControlTemplate></Setter.Value></Setter>
 </Style>
 <Style x:Key="Link" TargetType="Button">
  <Setter Property="Cursor" Value="Hand"/><Setter Property="FocusVisualStyle" Value="{x:Null}"/>
  <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border Name="Line" Background="Transparent" BorderBrush="Transparent" BorderThickness="0,0,0,1"><ContentPresenter/></Border>
   <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Line" Property="BorderBrush" Value="#5CE1F2"/></Trigger><Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Line" Property="BorderBrush" Value="#FFFFFF"/></Trigger></ControlTemplate.Triggers>
  </ControlTemplate></Setter.Value></Setter>
 </Style>
 <Style x:Key="Step" TargetType="TextBlock"><Setter Property="FontSize" Value="16"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Margin" Value="0,0,0,9"/></Style>
 <Style x:Key="EngineCard" TargetType="ListBoxItem">
  <Setter Property="Margin" Value="0,0,12,0"/><Setter Property="Cursor" Value="Hand"/><Setter Property="FocusVisualStyle" Value="{x:Null}"/>
  <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ListBoxItem">
   <Border Name="Card" CornerRadius="14" BorderThickness="1.5" BorderBrush="#20253F" Background="#111428">
    <Grid>
     <Border Name="Hover" CornerRadius="13" Background="#FFFFFF" Opacity="0"/>
     <StackPanel Margin="18,15,16,0">
      <DockPanel LastChildFill="False">
       <TextBlock Name="Icon" Text="&#xE945;" FontFamily="Segoe MDL2 Assets" FontSize="18" Foreground="#5CE1F2" VerticalAlignment="Center" Margin="0,1,12,0"/>
       <TextBlock Name="Title" FontSize="17" FontWeight="Bold" Foreground="#F2F5FC" Text="{TemplateBinding Content}"/>
       <TextBlock Name="Mark" DockPanel.Dock="Right" Text="&#xE73E;" FontFamily="Segoe MDL2 Assets" FontSize="15" Foreground="#5CE1F2" VerticalAlignment="Center" Visibility="Hidden"/>
      </DockPanel>
      <TextBlock Name="About" Text="A campanha no motor mais testado." TextWrapping="Wrap" FontSize="13.5" LineHeight="19" Foreground="#A3AAC8" Margin="0,9,0,0"/>
     </StackPanel>
    </Grid>
   </Border>
   <ControlTemplate.Triggers>
    <Trigger Property="Content" Value="Motor novo"><Setter TargetName="Icon" Property="Text" Value="&#xE945;"/><Setter TargetName="About" Property="Text" Value="A próxima geração, em teste."/></Trigger>
    <Trigger Property="Content" Value="GTA6 RP"><Setter TargetName="Icon" Property="Text" Value="&#xE77B;"/><Setter TargetName="Icon" Property="Foreground" Value="#FFB02E"/><Setter TargetName="Mark" Property="Foreground" Value="#FFB02E"/><Setter TargetName="About" Property="Text" Value="Celular, banco, fome e carros."/></Trigger><Trigger Property="IsMouseOver" Value="True"><Trigger.EnterActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="Hover" Storyboard.TargetProperty="Opacity" To=".04" Duration="0:0:0.130"/></Storyboard></BeginStoryboard></Trigger.EnterActions><Trigger.ExitActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="Hover" Storyboard.TargetProperty="Opacity" To="0" Duration="0:0:0.200"/></Storyboard></BeginStoryboard></Trigger.ExitActions></Trigger>
    <Trigger Property="IsSelected" Value="True"><Setter TargetName="Card" Property="BorderBrush" Value="#5CE1F2"/><Setter TargetName="Card" Property="Background" Value="#12263A"/><Setter TargetName="Mark" Property="Visibility" Value="Visible"/><Setter TargetName="About" Property="Foreground" Value="#D3D8EC"/></Trigger>
    <MultiTrigger><MultiTrigger.Conditions><Condition Property="Content" Value="GTA6 RP"/><Condition Property="IsSelected" Value="True"/></MultiTrigger.Conditions><Setter TargetName="Card" Property="BorderBrush" Value="#FFB02E"/><Setter TargetName="Card" Property="Background" Value="#2C2030"/></MultiTrigger>
    <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Card" Property="BorderBrush" Value="#FFFFFF"/></Trigger>
   </ControlTemplate.Triggers>
  </ControlTemplate></Setter.Value></Setter>
  <Style.Triggers><Trigger Property="Content" Value="Motor novo"><Setter Property="Grid.Column" Value="1"/></Trigger><Trigger Property="Content" Value="GTA6 RP"><Setter Property="Grid.Column" Value="2"/></Trigger></Style.Triggers>
 </Style>
 <Style x:Key="Choice" TargetType="Button">
  <Setter Property="Height" Value="76"/><Setter Property="Background" Value="#111428"/><Setter Property="BorderBrush" Value="#20253F"/><Setter Property="Cursor" Value="Hand"/><Setter Property="FocusVisualStyle" Value="{x:Null}"/>
  <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
   <Grid Name="Body">
    <Border CornerRadius="12" BorderThickness="1.5" BorderBrush="{TemplateBinding BorderBrush}" Background="{TemplateBinding Background}"/>
    <Border Name="Hover" CornerRadius="12" BorderThickness="1.5" BorderBrush="#4C5690" Opacity="0"/>
    <ContentPresenter Margin="14,0" VerticalAlignment="Center"/>
   </Grid>
   <ControlTemplate.Triggers>
    <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Hover" Property="Opacity" Value="1"/></Trigger>
    <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Hover" Property="Opacity" Value="1"/><Setter TargetName="Hover" Property="BorderBrush" Value="#FFFFFF"/></Trigger>
    <Trigger Property="IsEnabled" Value="False"><Setter TargetName="Body" Property="Opacity" Value=".42"/></Trigger>
   </ControlTemplate.Triggers>
  </ControlTemplate></Setter.Value></Setter>
 </Style>
 <Style x:Key="Label" TargetType="TextBlock"><Setter Property="FontSize" Value="14"/><Setter Property="Foreground" Value="#C3C9E2"/><Setter Property="Margin" Value="0,0,0,7"/></Style>
 <Style TargetType="ComboBoxItem">
  <Setter Property="Foreground" Value="#F2F5FC"/>
  <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ComboBoxItem">
   <Border Name="Row" Padding="14,8" Background="#161A33"><ContentPresenter/></Border>
   <ControlTemplate.Triggers><Trigger Property="IsHighlighted" Value="True"><Setter TargetName="Row" Property="Background" Value="#2B3268"/></Trigger></ControlTemplate.Triggers>
  </ControlTemplate></Setter.Value></Setter>
 </Style>
 <Style TargetType="ComboBox">
  <Setter Property="FontSize" Value="15"/><Setter Property="Foreground" Value="#F2F5FC"/><Setter Property="Height" Value="43"/>
  <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ComboBox">
   <Grid>
    <ToggleButton Focusable="False" ClickMode="Press" IsChecked="{Binding IsDropDownOpen,Mode=TwoWay,RelativeSource={RelativeSource TemplatedParent}}">
     <ToggleButton.Template><ControlTemplate TargetType="ToggleButton">
      <Border Name="box" Background="#141830" BorderBrush="#2A3056" BorderThickness="1" CornerRadius="7">
       <Path Stroke="#5CE1F2" StrokeThickness="1.7" HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,0,17,0" Data="M0 0 L5 5 L10 0"/>
      </Border>
      <ControlTemplate.Triggers><Trigger Property="IsKeyboardFocusWithin" Value="True"><Setter TargetName="box" Property="BorderBrush" Value="#E8E6FF"/></Trigger><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="box" Property="BorderBrush" Value="#5CE1F2"/></Trigger></ControlTemplate.Triggers>
     </ControlTemplate></ToggleButton.Template>
    </ToggleButton>
    <ContentPresenter Content="{TemplateBinding SelectionBoxItem}" ContentTemplate="{TemplateBinding SelectionBoxItemTemplate}" Margin="15,0,36,0" VerticalAlignment="Center" IsHitTestVisible="False"/>
    <Popup Name="PART_Popup" Placement="Bottom" AllowsTransparency="True" IsOpen="{TemplateBinding IsDropDownOpen}" Focusable="False">
     <Border MinWidth="{Binding ActualWidth, RelativeSource={RelativeSource TemplatedParent}}" Background="#161A33" BorderThickness="1" BorderBrush="#2A3056" Padding="0,3"><ScrollViewer MaxHeight="230"><ItemsPresenter/></ScrollViewer></Border>
    </Popup>
   </Grid>
  </ControlTemplate></Setter.Value></Setter>
 </Style>
 <Style TargetType="Button">
  <Setter Property="Background" Value="#1C2140"/><Setter Property="Foreground" Value="#FFFFFF"/>
  <Setter Property="FontSize" Value="15"/><Setter Property="FontWeight" Value="SemiBold"/>
  <Setter Property="Height" Value="46"/><Setter Property="Padding" Value="22,0"/>
  <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
   <Grid Name="Body" RenderTransformOrigin=".5,.5">
    <Border Name="B" CornerRadius="9" Background="{TemplateBinding Background}"/>
    <Border Name="Shine" CornerRadius="9" Background="#FFFFFF" Opacity="0"/>
    <Border Name="Edge" CornerRadius="9" BorderThickness="1"><Border.BorderBrush><LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Color="#38FFFFFF"/><GradientStop Offset="1" Color="#0CFFFFFF"/></LinearGradientBrush></Border.BorderBrush></Border>
    <ContentPresenter Margin="{TemplateBinding Padding}" VerticalAlignment="Center" HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}"/>
   </Grid>
   <ControlTemplate.Triggers>
    <Trigger Property="Background" Value="Transparent"><Setter TargetName="Edge" Property="Visibility" Value="Collapsed"/></Trigger>
    <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Edge" Property="BorderBrush" Value="#60FFFFFF"/></Trigger>
    <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Edge" Property="BorderBrush" Value="#FFFFFF"/></Trigger>
    <Trigger Property="IsMouseOver" Value="True"><Trigger.EnterActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="Shine" Storyboard.TargetProperty="Opacity" To=".09" Duration="0:0:0.130"/></Storyboard></BeginStoryboard></Trigger.EnterActions><Trigger.ExitActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="Shine" Storyboard.TargetProperty="Opacity" To="0" Duration="0:0:0.200"/></Storyboard></BeginStoryboard></Trigger.ExitActions></Trigger>
    <Trigger Property="IsPressed" Value="True"><Setter TargetName="Body" Property="RenderTransform"><Setter.Value><ScaleTransform ScaleX=".975" ScaleY=".975"/></Setter.Value></Setter></Trigger>
    <Trigger Property="IsEnabled" Value="False"><Setter TargetName="Body" Property="Opacity" Value=".45"/></Trigger>
   </ControlTemplate.Triggers>
  </ControlTemplate></Setter.Value></Setter>
 </Style>
 <Style TargetType="RadioButton">
  <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton">
   <Border Name="Segment" Background="#141830" BorderBrush="#2A3056" BorderThickness="1" CornerRadius="7">
    <StackPanel Orientation="Horizontal" VerticalAlignment="Center" HorizontalAlignment="Center">
     <Ellipse Name="Dot" Width="7" Height="7" Fill="#675F78" Margin="0,1,8,0"/>
     <TextBlock Name="Caption" FontSize="14" FontWeight="SemiBold" Foreground="#C3BFD0" Text="{Binding Content, RelativeSource={RelativeSource TemplatedParent}}"/>
    </StackPanel>
   </Border>
   <ControlTemplate.Triggers>
    <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Segment" Property="BorderBrush" Value="#CD78C7"/></Trigger>
    <Trigger Property="IsChecked" Value="True">
     <Setter TargetName="Segment" Property="BorderBrush" Value="#5CE1F2"/>
     <Setter TargetName="Segment" Property="Background" Value="#12263A"/>
     <Setter TargetName="Caption" Property="Foreground" Value="#F2F5FC"/>
     <Setter TargetName="Dot" Property="Fill" Value="#46F8F6"/>
    </Trigger>
    <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Segment" Property="BorderBrush" Value="White"/></Trigger>
   </ControlTemplate.Triggers>
  </ControlTemplate></Setter.Value></Setter>
 </Style>
</Window.Resources>
<Viewbox Stretch="Uniform">
<Grid Width="1280" Height="720" Background="#090B17">
 <Grid.ColumnDefinitions><ColumnDefinition Width="216"/><ColumnDefinition/></Grid.ColumnDefinitions>
 <Border Background="#070812" BorderBrush="#1A1E36" BorderThickness="0,0,1,0">
  <DockPanel LastChildFill="False">
   <StackPanel DockPanel.Dock="Top" Orientation="Horizontal" Margin="20,24,0,26">
    <Border Width="42" Height="42" CornerRadius="11"><Border.Background><ImageBrush x:Name="LogoBrush" Stretch="UniformToFill" Viewbox=".27,.10,.50,.75"/></Border.Background></Border>
    <StackPanel Margin="12,0,0,0" VerticalAlignment="Center"><TextBlock Text="Dimas Vodka" FontSize="17" FontWeight="Bold"/><TextBlock Text="Beta $appVersion" FontSize="12" Foreground="#8A92B2" Margin="0,1,0,0"/></StackPanel>
   </StackPanel>
   <StackPanel DockPanel.Dock="Top"><Button Name="HomeTab" Style="{StaticResource Nav}" Tag="&#xE768;" Content="Jogar" /><Button Name="RpTab" Style="{StaticResource Nav}" Tag="&#xE77B;" Content="GTA6 RP" ToolTip="Guia, teclas e progresso do GTA6 RP"/><Button Name="ModsNav" Style="{StaticResource Nav}" Tag="&#xE7B8;" Content="Mods" /><Button Name="SettingsNav" Style="{StaticResource Nav}" Tag="&#xE713;" Content="Ajustes" /><Button Name="SavesTab" Style="{StaticResource Nav}" Tag="&#xE81C;" Content="Progresso" /><Button Name="PerfNav" Style="{StaticResource Nav}" Tag="&#xE9D9;" Content="Desempenho" /></StackPanel>
   <Button Name="UpdateButton" DockPanel.Dock="Bottom" Content="Verificar atualização" FontSize="12.5" Padding="10,0" Margin="14,0,14,16" Height="36"/>
   <StackPanel DockPanel.Dock="Bottom" Margin="0,0,0,6"><Button Name="GuideTab" Style="{StaticResource Nav}" Tag="&#xE897;" Content="Ajuda" ToolTip="Primeira partida, geração de quadros e recuperação · Ctrl+6"/></StackPanel>
  </DockPanel>
 </Border>
 <Grid Grid.Column="1" ClipToBounds="True">
  <Grid.RowDefinitions><RowDefinition Height="88"/><RowDefinition Height="*"/><RowDefinition Height="86"/></Grid.RowDefinitions>
  <Ellipse Name="Light" IsHitTestVisible="False" Grid.RowSpan="3" Width="900" Height="520" Margin="0,-330,-260,0" HorizontalAlignment="Right" VerticalAlignment="Top" Opacity=".45"><Ellipse.Fill><RadialGradientBrush><GradientStop Color="#553B2BB8"/><GradientStop Offset="1" Color="#003B2BB8"/></RadialGradientBrush></Ellipse.Fill></Ellipse>
  <StackPanel Name="PageHead" Margin="32,6,0,0" VerticalAlignment="Center" HorizontalAlignment="Left">
   <TextBlock Name="PageTitle" Text="Jogar" FontSize="26" FontWeight="Bold"/>
   <TextBlock Name="PageHint" Foreground="#A3AAC8" FontSize="13.5" Margin="1,2,0,0"/>
  </StackPanel>
  <Grid HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,6,32,0">
   <Border Name="SubSettings" Style="{StaticResource SubBar}"><StackPanel Orientation="Horizontal"><Button Name="GeneralTab" Style="{StaticResource Sub}" Content="Vídeo"/><Button Name="ProfilesTab" Style="{StaticResource Sub}" Content="Perfis"/><Button Name="TuningTab" Style="{StaticResource Sub}" Content="Sistema"/><Button Name="PadsTab" Style="{StaticResource Sub}" Content="Controles"/><Button Name="AdvancedTab" Style="{StaticResource Sub}" Content="Tudo"/></StackPanel></Border>
   <Border Name="SubMods" Style="{StaticResource SubBar}"><StackPanel Orientation="Horizontal"><Button Name="ModsTab" Style="{StaticResource Sub}" Content="Meus mods"/><Button Name="HudTab" Style="{StaticResource Sub}" Content="Painel do carro"/></StackPanel></Border>
   <Border Name="SubPerf" Style="{StaticResource SubBar}"><StackPanel Orientation="Horizontal"><Button Name="PcTab" Style="{StaticResource Sub}" Content="Última partida"/><Button Name="TestsTab" Style="{StaticResource Sub}" Content="Testes"/><Button Name="HardwareTab" Style="{StaticResource Sub}" Content="Placa e PC"/></StackPanel></Border>
  </Grid>
  <Grid Name="Home" Grid.RowSpan="2">
   <Grid.RowDefinitions><RowDefinition Height="312"/><RowDefinition/></Grid.RowDefinitions>
   <Grid ClipToBounds="True" Background="#071228">
    <Image Name="Tema" Width="1064" Height="312" Stretch="Fill" RenderOptions.BitmapScalingMode="HighQuality"/>
    <Grid Name="DriveLayer" Visibility="Collapsed" IsHitTestVisible="False" ClipToBounds="True">
     <Canvas><MediaElement Name="Drive" Canvas.Top="-440" LoadedBehavior="Manual" UnloadedBehavior="Close" IsMuted="True" Stretch="Fill" Width="1064" Height="760"/></Canvas>
    </Grid>
    <Ellipse Name="Neon" Width="330" Height="120" HorizontalAlignment="Left" VerticalAlignment="Top" Margin="620,100,0,0" Opacity="0" IsHitTestVisible="False"><Ellipse.Fill><RadialGradientBrush><GradientStop Color="#50FF2A4D"/><GradientStop Offset="1" Color="#00FF2A4D"/></RadialGradientBrush></Ellipse.Fill></Ellipse>
    <Canvas Name="Dust" IsHitTestVisible="False"/>
    <Rectangle IsHitTestVisible="False"><Rectangle.Fill><LinearGradientBrush StartPoint="0,0" EndPoint="1,0"><GradientStop Color="#F2090B17"/><GradientStop Offset=".28" Color="#B8090B17"/><GradientStop Offset=".58" Color="#00090B17"/></LinearGradientBrush></Rectangle.Fill></Rectangle>
    <Rectangle IsHitTestVisible="False"><Rectangle.Fill><LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Offset=".55" Color="#00090B17"/><GradientStop Offset="1" Color="#FF090B17"/></LinearGradientBrush></Rectangle.Fill></Rectangle>
    <StackPanel VerticalAlignment="Center" HorizontalAlignment="Left" Margin="32,0,0,4" Width="470">
     <TextBlock Name="HeroTitle" Text="Campanha" FontSize="42" FontWeight="Bold"/>
     <TextBlock Name="EngineNote" FontSize="15" Foreground="#D3D8EC" Margin="1,6,0,0" TextWrapping="Wrap" LineHeight="22"/>
     <TextBlock Name="SaveDate" FontSize="13" Foreground="#A3AAC8" Margin="1,14,0,0" TextTrimming="CharacterEllipsis"/>
    </StackPanel>
    <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Top" Margin="0,18,24,0">
     <Button Name="Replay" Content="▶  Rever abertura" Background="#B0101326" FontSize="12.5" Padding="13,0" Height="32" ToolTip="Night Drive · 12 segundos"/>
     <Button Name="Motion" Content="Ⅱ  Animação" Background="#B0101326" FontSize="12.5" Padding="13,0" Height="32" Margin="8,0,0,0" ToolTip="Liga ou desliga os efeitos animados do painel"/>
    </StackPanel>
    <Grid Name="IntroBox" VerticalAlignment="Bottom" Height="26" Opacity="0" IsHitTestVisible="False">
     <TextBlock Name="IntroLabel" Text="INICIANDO PAINEL" Visibility="Collapsed"/>
     <TextBlock Name="Percent" Text="0%" FontSize="12" Foreground="#A3AAC8" HorizontalAlignment="Right" Margin="0,0,32,0"/>
     <Border Name="FillBar" Height="2" VerticalAlignment="Bottom"><Border.RenderTransform><ScaleTransform ScaleX="0"/></Border.RenderTransform><Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="1,0"><GradientStop Color="#35DDF2"/><GradientStop Offset="1" Color="#FF2E8B"/></LinearGradientBrush></Border.Background></Border>
    </Grid>
   </Grid>
   <StackPanel Grid.Row="1" Margin="32,18,20,0">
    <TextBlock Style="{StaticResource Step}" Text="O que você quer jogar?"/>
    <Grid>
     <ListBox Name="EngineBuild" Height="120" Background="Transparent" BorderThickness="0" Padding="0" ItemContainerStyle="{StaticResource EngineCard}" ScrollViewer.HorizontalScrollBarVisibility="Disabled" ScrollViewer.VerticalScrollBarVisibility="Disabled" AutomationProperties.Name="Motor do jogo">
      <ListBox.Template><ControlTemplate TargetType="ListBox"><ItemsPresenter/></ControlTemplate></ListBox.Template>
      <ListBox.ItemsPanel><ItemsPanelTemplate><Grid><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition/><ColumnDefinition/></Grid.ColumnDefinitions></Grid></ItemsPanelTemplate></ListBox.ItemsPanel>
     </ListBox>
     <Button Name="RpOpen" Content="Como jogar" ToolTip="Abre a janela do GTA6 RP: guia, teclas, controle e progresso" Height="30" FontSize="12.5" Padding="14,0" HorizontalAlignment="Right" VerticalAlignment="Bottom" Margin="0,0,28,14"/>
    </Grid>
    <TextBlock Style="{StaticResource Step}" Text="Como quer jogar?" Margin="0,18,0,10"/>
    <UniformGrid Columns="4"><Button Name="HomeBalanced" Tag="recommended" Style="{StaticResource Choice}" Margin="0,0,12,0"><DockPanel Width="208"><TextBlock Text="&#xE735;" FontFamily="Segoe MDL2 Assets" FontSize="20" Foreground="#5CE1F2" VerticalAlignment="Center" Margin="0,0,14,0"/><StackPanel VerticalAlignment="Center"><TextBlock Text="Recomendado" FontSize="15" FontWeight="SemiBold"/><TextBlock Text="1080p a 40 FPS" FontSize="12.5" Foreground="#A3AAC8" Margin="0,2,0,0" TextWrapping="Wrap"/></StackPanel></DockPanel></Button><Button Name="HomeSharp" Tag="nativefull" Style="{StaticResource Choice}" Margin="0,0,12,0"><DockPanel Width="208"><TextBlock Text="&#xE7B3;" FontFamily="Segoe MDL2 Assets" FontSize="20" Foreground="#5CE1F2" VerticalAlignment="Center" Margin="0,0,14,0"/><StackPanel VerticalAlignment="Center"><TextBlock Text="Imagem máxima" FontSize="15" FontWeight="SemiBold"/><TextBlock Text="Exige placa forte" FontSize="12.5" Foreground="#A3AAC8" Margin="0,2,0,0" TextWrapping="Wrap"/></StackPanel></DockPanel></Button><Button Name="HomeSmooth" Tag="fg" Style="{StaticResource Choice}" Margin="0,0,12,0"><DockPanel Width="208"><TextBlock Text="&#xE945;" FontFamily="Segoe MDL2 Assets" FontSize="20" Foreground="#5CE1F2" VerticalAlignment="Center" Margin="0,0,14,0"/><StackPanel VerticalAlignment="Center"><TextBlock Text="Mais fluidez" FontSize="15" FontWeight="SemiBold"/><TextBlock Text="Com quadros extras" FontSize="12.5" Foreground="#A3AAC8" Margin="0,2,0,0" TextWrapping="Wrap"/></StackPanel></DockPanel></Button><Button Name="HomeSafe" Tag="safe" Style="{StaticResource Choice}" Margin="0,0,12,0"><DockPanel Width="208"><TextBlock Text="&#xEA18;" FontFamily="Segoe MDL2 Assets" FontSize="20" Foreground="#5CE1F2" VerticalAlignment="Center" Margin="0,0,14,0"/><StackPanel VerticalAlignment="Center"><TextBlock Text="Modo seguro" FontSize="15" FontWeight="SemiBold"/><TextBlock Text="Se o jogo não abrir" FontSize="12.5" Foreground="#A3AAC8" Margin="0,2,0,0" TextWrapping="Wrap"/></StackPanel></DockPanel></Button></UniformGrid>
   </StackPanel>
  </Grid>
<ScrollViewer Name="Guide" Grid.Row="1" Margin="32,0,20,0" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Visibility="Collapsed">
   <StackPanel Margin="0,0,8,5">
    <DockPanel>
     <Button Name="SetupAgain" DockPanel.Dock="Right" Content="Preparar tudo para mim" FontSize="13" Height="32" Padding="14,0" Margin="8,0,0,0"/>
     <Button Name="GuidePC" DockPanel.Dock="Right" Content="Conferir PC" FontSize="13" Height="32" Padding="14,0"/>
     <StackPanel>
      <TextBlock Text="Primeira partida" FontSize="22" FontWeight="Bold"/>
      <TextBlock Name="GuideGpu" FontSize="13" Margin="0,3,8,0" TextTrimming="CharacterEllipsis" Foreground="#A3AAC8"/>
     </StackPanel>
    </DockPanel>
    <Border Name="GhCard" Visibility="Collapsed" Margin="0,13,0,0" Padding="18,14" CornerRadius="14" Background="#111428" BorderBrush="#20253F" BorderThickness="1">
     <DockPanel><Button Name="GhAction" DockPanel.Dock="Right" Content="Entrar no GitHub" FontSize="13" Padding="14,0" Height="35" Margin="12,0,0,0" VerticalAlignment="Center"/><StackPanel VerticalAlignment="Center"><TextBlock Text="Versões de teste" FontSize="15" FontWeight="SemiBold"/><TextBlock Name="GhLine" TextWrapping="Wrap" FontSize="13" Margin="0,2,0,0" LineHeight="19" Foreground="#A3AAC8"/></StackPanel></DockPanel>
    </Border>
    <Border Margin="0,13,0,0" Padding="18,16" CornerRadius="14" Background="#111428" BorderBrush="#20253F" BorderThickness="1">
     <StackPanel>
      <DockPanel Margin="0,0,0,8">
       <TextBlock DockPanel.Dock="Right" Text="Sem mods" FontSize="12" FontWeight="SemiBold" VerticalAlignment="Center"/>
       <TextBlock Text="1   Escolha um perfil" FontWeight="SemiBold" FontSize="16"/>
      </DockPanel>
      <DockPanel Name="GuideNativeRow" Margin="0,0,0,10">
       <Button Name="GuideNative" DockPanel.Dock="Right" Tag="nativefull" Content="Testar nativo" FontSize="13" Padding="12,0" Height="37" Width="154" Margin="10,0,0,0" VerticalAlignment="Center"/>
       <StackPanel VerticalAlignment="Center">
        <TextBlock Text="Meta de 60 FPS   ·   Cidade a 100%" FontSize="14" FontWeight="SemiBold"/>
        <TextBlock Name="GuideNativeSpec" TextWrapping="Wrap" FontSize="13" Margin="0,2,0,0" LineHeight="19" Foreground="#A3AAC8"/>
       </StackPanel>
      </DockPanel>
      <DockPanel Name="GuideCityFGRow" Margin="0,0,0,10">
       <Button Name="GuideCityFG" DockPanel.Dock="Right" Tag="cityfg" Content="Cidade com FG 2×" FontSize="13" Padding="12,0" Height="37" Width="154" Margin="10,0,0,0" VerticalAlignment="Center"/>
       <StackPanel VerticalAlignment="Center">
        <TextBlock Text="Com geração de quadros" FontSize="14" FontWeight="SemiBold"/>
        <TextBlock Name="GuideCitySpec" TextWrapping="Wrap" FontSize="13" Margin="0,2,0,0" LineHeight="19" Foreground="#A3AAC8"/>
       </StackPanel>
      </DockPanel>
      <DockPanel>
       <Button Name="GuideUse" DockPanel.Dock="Right" Content="Usar recomendado" FontSize="13" Tag="recommended" Padding="12,0" Height="37" Width="154" VerticalAlignment="Center" Margin="10,0,0,0" ToolTip="Prepara os ajustes de fábrica sem mods. Salve ou jogue para aplicar."/>
       <StackPanel VerticalAlignment="Center">
        <TextBlock Text="Sem geração de quadros" FontSize="14" FontWeight="SemiBold"/>
        <TextBlock Name="GuidePreset" TextWrapping="Wrap" FontSize="13" Margin="0,2,0,0" LineHeight="19" Foreground="#A3AAC8"/>
       </StackPanel>
      </DockPanel>
     </StackPanel>
    </Border>
    <StackPanel Margin="17,15,14,0">
     <TextBlock Text="2   Clique em Jogar campanha" FontSize="16" FontWeight="SemiBold"/>
     <TextBlock Text="Aguarde os shaders. Na tela do jogador, aperte Enter ou A no controle. Use F4 ou F10 para conferir os FPS durante a partida." TextWrapping="Wrap" LineHeight="20" FontSize="14" Margin="0,5,0,14" Foreground="#A3AAC8"/>
     <DockPanel Name="GuideCityRow" Visibility="Collapsed" LastChildFill="True" Margin="0,0,0,14">
      <Button Name="GuideCity" DockPanel.Dock="Right" Content="Cidade leve" Tag="city" FontSize="13" Padding="16,0" Height="36" Margin="12,0,0,0" VerticalAlignment="Center"/>
      <TextBlock Text="Radeon com 8 GB? Teste a cidade em 1080p com menos trânsito. Depois, compare o FSR 2× em Ajustes." TextWrapping="Wrap" FontSize="14" LineHeight="20" Foreground="#A3AAC8"/>
     </DockPanel>
     <TextBlock Text="3   Compare a geração de quadros" FontSize="16" FontWeight="SemiBold"/>
     <TextBlock Name="GuideFG" TextWrapping="Wrap" LineHeight="20" FontSize="14" Margin="0,5,0,12" Foreground="#A3AAC8"/>
     <WrapPanel>
      <Button Name="GuideUseFG" Height="34" Tag="fg" FontSize="13" Padding="13,0" Margin="0,0,8,0" ToolTip="Prepara o teste com geração 2×, perfil S a 1080p, sem limite e sem mods. Clique em Jogar campanha para aplicar."/>
       <Button Name="GuideGeneral" Height="34" Content="Ajustar gráficos" FontSize="13" Padding="13,0"/>
      <Button Name="GuideTests" Height="34" Content="Comparar perfis" FontSize="13" Padding="13,0" Margin="8,0,0,0"/>
      <Button Name="GuideGraphics" Height="34" Content="Recursos da placa" FontSize="13" Padding="13,0" Margin="8,0,0,0"/>
     </WrapPanel>
    </StackPanel>
    <Border BorderBrush="#20253F" BorderThickness="1" Margin="0,18,0,0" Padding="18,16" CornerRadius="14" Background="#111428">
     <DockPanel>
      <Button Name="GuideSafe" DockPanel.Dock="Right" Height="35" Content="Modo seguro" Tag="safe" FontSize="13" Padding="14,0" VerticalAlignment="Center" Margin="12,0,0,0"/>
      <StackPanel>
       <TextBlock Text="O jogo não abriu?" FontWeight="SemiBold" FontSize="15"/>
       <TextBlock Text="Confirme o arquivo em Desempenho → Placa e PC → Localizar jogo ou tente o modo seguro sem mods, em janela a 30 FPS." TextWrapping="Wrap" LineHeight="19" FontSize="13" Margin="0,4,0,0" Foreground="#A3AAC8"/>
      </StackPanel>
     </DockPanel>
    </Border>
    <TextBlock Text="Nas próximas vezes, use o atalho Dimas Vodka Beta na Área de Trabalho. Para atualizar, feche o jogo e use o botão ao lado da versão." Margin="4,14,4,0" TextWrapping="Wrap" FontSize="13" LineHeight="19" Foreground="#A3AAC8"/>
   </StackPanel>
  </ScrollViewer>
<ScrollViewer Name="Profiles" Grid.Row="1" Margin="32,0,20,0" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Visibility="Collapsed"><StackPanel Margin="0,0,12,18"><DockPanel>
        <Button Name="Compare" Content="Revisar mudanças" Height="32" DockPanel.Dock="Right" Padding="12,0" FontSize="13"/>
        <TextBlock FontSize="21" FontWeight="SemiBold" Text="Escolha um ponto de partida"/>
      </DockPanel><TextBlock Name="ProfileNote" Text="Escolha um perfil e confira as opções antes de salvar ou jogar." TextWrapping="Wrap" FontSize="13" Margin="0,6,0,14" Foreground="#A3AAC8"/><UniformGrid Columns="2" Margin="0,0,-12,0"><Button Name="NativeTest" Tag="nativefull" Margin="0,0,12,12" Padding="15,8" Height="64" HorizontalContentAlignment="Stretch">
       <DockPanel LastChildFill="True">
        <TextBlock DockPanel.Dock="Right" VerticalAlignment="Center" FontSize="13" FontWeight="SemiBold" Text="Testar nativo  →" Margin="12,0,0,0"/>
        <StackPanel VerticalAlignment="Center">
         <TextBlock Text="Nativo   ·   Cidade a 100%" FontWeight="SemiBold" FontSize="16"/>
         <TextBlock Name="NativeSpec" Margin="0,2,0,0" TextTrimming="CharacterEllipsis" FontSize="13" Foreground="#A3AAC8"/>
        </StackPanel>
       </DockPanel>
      </Button><Button Name="NativeLight" Tag="native" Margin="0,0,12,12" Padding="15,8" Height="64" HorizontalContentAlignment="Stretch" ToolTip="Perfil anterior em escala de 100%. Usa Series S e prioriza texturas próximas. Sem geração de quadros ou mods.">
       <DockPanel LastChildFill="True">
        <TextBlock DockPanel.Dock="Right" VerticalAlignment="Center" FontSize="13" FontWeight="SemiBold" Text="Testar leve  →" Margin="12,0,0,0"/>
        <StackPanel VerticalAlignment="Center">
         <TextBlock Text="Nativo   ·   Cidade leve" FontWeight="SemiBold" FontSize="16"/>
         <TextBlock Text="Distância 60%  ·  Pedestres 50%  ·  Trânsito 45%" Margin="0,2,0,0" TextTrimming="CharacterEllipsis" FontSize="13" Foreground="#A3AAC8"/>
        </StackPanel>
       </DockPanel>
      </Button><Button Name="CityFG" Tag="cityfg" Margin="0,0,12,12" Padding="15,8" Height="64" HorizontalContentAlignment="Stretch" ToolTip="Prepara uma partida sem mods. Aplique em Salvar ou Jogar campanha. Use F4 ou F10 para conferir se há quadros extras.">
       <DockPanel LastChildFill="True">
        <TextBlock DockPanel.Dock="Right" VerticalAlignment="Center" FontSize="13" FontWeight="SemiBold" Text="Preparar perfil  →" Margin="12,0,0,0"/>
        <StackPanel VerticalAlignment="Center">
         <TextBlock Text="Cidade com FG 2×" FontWeight="SemiBold" FontSize="16"/>
         <TextBlock Name="CitySpec" Margin="0,2,0,0" TextTrimming="CharacterEllipsis" FontSize="13" Foreground="#A3AAC8"/>
        </StackPanel>
       </DockPanel>
      </Button><Button HorizontalContentAlignment="Left" Name="LastGood" Margin="0,0,12,12" Height="64"><StackPanel><TextBlock FontWeight="SemiBold" Text="Última partida encerrada"/><TextBlock Text="Recuperar ajustes de abertura" FontSize="12" Foreground="#A3AAC8"/></StackPanel></Button></UniformGrid><TextBlock Text="Mais perfis" FontWeight="SemiBold" FontSize="16" Margin="0,8,0,10"/><UniformGrid Columns="4" Margin="0,0,-10,0">
        <Button HorizontalContentAlignment="Left" Name="Suggested" Margin="0,0,10,10" Height="64" Padding="12,0" Tag="recommended"><StackPanel><TextBlock Text="Recomendado" FontWeight="SemiBold"/><TextBlock Text="1080p  ·  40 FPS  ·  sem FG" FontSize="12" Foreground="#A3AAC8"/></StackPanel></Button>
        <Button HorizontalContentAlignment="Left" Name="SafeMode" Margin="0,0,10,10" Height="64" Padding="12,0" Tag="safe"><StackPanel><TextBlock Text="Modo seguro" FontWeight="SemiBold"/><TextBlock Text="Janela  ·  30 FPS  ·  sem mods" FontSize="12" Foreground="#A3AAC8"/></StackPanel></Button>
        <Button HorizontalContentAlignment="Left" Name="StandardTest" Margin="0,0,10,10" Height="64" Padding="12,0" Tag="base"><StackPanel><TextBlock FontWeight="SemiBold" Text="1   Teste comum"/><TextBlock Text="1080p  ·  TAAU  ·  sem limite" FontSize="12" Foreground="#A3AAC8"/></StackPanel></Button>
        <Button HorizontalContentAlignment="Left" Name="QualityTest" Margin="0,0,10,10" Height="64" Padding="12,0" Tag="quality"><StackPanel><TextBlock FontWeight="SemiBold" Text="2   Teste de qualidade"/><TextBlock Text="FSR ou DLSS  ·  sem FG" FontSize="12" Foreground="#A3AAC8"/></StackPanel></Button>
        <Button HorizontalContentAlignment="Left" Name="GenerationTest" Margin="0,0,10,10" Height="64" Padding="12,0" Tag="fg"><StackPanel><TextBlock FontWeight="SemiBold" Text="3   Teste com FG"/><TextBlock Text="Mesma rota  ·  geração 2×" FontSize="12" Foreground="#A3AAC8"/></StackPanel></Button>
        
        <Button HorizontalContentAlignment="Left" Name="CityLight" Margin="0,0,10,10" Height="64" Padding="12,0" Tag="city" ToolTip="1080p, distância 60%, pedestres 50%, trânsito 45%. Prioridade para texturas próximas. Sem mods e sem geração de quadros."><StackPanel><TextBlock FontWeight="SemiBold" Text="Cidade leve   ·   8 GB"/><TextBlock Text="Menos trânsito e pedestres" FontSize="12" Foreground="#A3AAC8"/></StackPanel></Button>
        <Button HorizontalContentAlignment="Left" Name="CityDetail" Margin="0,0,10,10" Height="64" Padding="12,0" Tag="citydetail" ToolTip="1080p, distância, pedestres e trânsito em 75%. Prioridade para texturas próximas. Sem mods e sem geração de quadros."><StackPanel><TextBlock FontWeight="SemiBold" Text="Cidade detalhada"/><TextBlock Text="Mais alcance e movimento" FontSize="12" Foreground="#A3AAC8"/></StackPanel></Button>
      </UniformGrid><Border BorderBrush="#20253F" BorderThickness="1" Name="Sim3060Card" Background="#111428" Padding="18,16" CornerRadius="14" Margin="0,4,0,14">
       <StackPanel>
        <DockPanel LastChildFill="True">
         <TextBlock DockPanel.Dock="Right" Text="Series S · 1080p" FontSize="12" FontWeight="SemiBold" VerticalAlignment="Center"/>
         <TextBlock Text="Simular RTX 3060   ·   12 GB" FontSize="16" FontWeight="SemiBold"/>
        </DockPanel>
        <TextBlock Name="Sim3060Hint" Text="Simula o orçamento de VRAM. Os FPS são da placa instalada." TextWrapping="Wrap" FontSize="13" LineHeight="17" Margin="0,3,0,9" Foreground="#A3AAC8"/>
        <UniformGrid Columns="2">
         <Button Name="Sim3060Native" Tag="sim3060" Height="33" Margin="0,0,4,0" FontSize="13" Padding="6,2" ToolTip="DLAA em 1080p, sem limite, mods ou geração de quadros. Usa a RTX deste PC.">DLAA   ·   Sem geração</Button>
         <Button Name="Sim3060FG" Tag="sim3060fg" Height="33" Margin="4,0,0,0" FontSize="13" Padding="6,2" ToolTip="DLSS Qualidade com geração AMD FSR 2×. A geração precisa ser confirmada durante a partida.">DLSS   +   FSR 2×</Button>
        </UniformGrid>
       </StackPanel>
      </Border><Border BorderBrush="#20253F" BorderThickness="1" Background="#111428" CornerRadius="14" Padding="18,16"><StackPanel><DockPanel Margin="0,0,0,10"><TextBlock Text="Meus perfis" FontWeight="SemiBold" FontSize="16"/><TextBlock Name="ProfileGPU" TextTrimming="CharacterEllipsis" FontSize="13" TextAlignment="Right" Margin="8,2,0,0" Foreground="#A3AAC8"/></DockPanel><Grid>
        <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="86"/><ColumnDefinition Width="94"/></Grid.ColumnDefinitions>
        <ComboBox Name="SavedProfiles" Height="36" FontSize="13" MaxDropDownHeight="180"/>
        <Button Name="LoadProfile" Content="Usar" Grid.Column="1" Margin="7,0,0,0" Padding="7,0" FontSize="13" Height="36"/>
        <Button Name="RemoveProfile" Content="Arquivar" Grid.Column="2" Margin="7,0,0,0" Padding="7,0" FontSize="13" Height="36"/>
      </Grid><Grid Margin="0,9,0,0">
        <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="94"/><ColumnDefinition Width="95"/><ColumnDefinition Width="95"/></Grid.ColumnDefinitions>
        <TextBox Name="ProfileName" Height="36" VerticalContentAlignment="Center" FontSize="13" Background="#141830" BorderBrush="#2A3056" Foreground="White" CaretBrush="Cyan" Padding="10,0" MaxLength="40" ToolTip="Digite um nome para guardar os ajustes atuais. Exemplo: RX 7600 noite"/>
        <Button Name="StoreProfile" Content="Guardar" Grid.Column="1" Margin="7,0,0,0" FontSize="13" Padding="5,0" Height="36"/>
        <Button Name="ImportProfile" Content="Importar" Grid.Column="2" Margin="7,0,0,0" FontSize="13" Padding="5,0" Height="36"/>
        <Button Name="ExportProfile" Content="Exportar" Grid.Column="3" Margin="7,0,0,0" FontSize="13" Padding="5,0" Height="36"/>
      </Grid><TextBlock Text="Digite um nome para guardar os ajustes atuais. A exportação inclui apenas ajustes." TextWrapping="Wrap" Margin="0,8,0,0" FontSize="12" Foreground="#A3AAC8"/></StackPanel></Border></StackPanel></ScrollViewer>
<ScrollViewer Name="Tuning" Grid.Row="1" Margin="32,0,20,0" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Visibility="Collapsed"><StackPanel Margin="0,0,12,18"><Grid><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="16"/><ColumnDefinition/></Grid.ColumnDefinitions><StackPanel><Border BorderBrush="#20253F" BorderThickness="1" Background="#111428" CornerRadius="14" Padding="18,16" Margin="0,0,0,14">
       <StackPanel>
        <TextBlock Text="Núcleos do processador" FontSize="15" FontWeight="SemiBold"/>
        <ComboBox Name="CoreSpread" AutomationProperties.Name="Distribuição dos núcleos do processador" Margin="0,9,0,0" FontSize="13"/>
        <TextBlock Text="Só em processadores com 8 ou mais núcleos econômicos, como o i9-14900K. Nos outros não muda nada. Equilibrado rendeu 0,4 FPS. Mais FPS rendeu 1,5, com mais oscilações. Se sentir travadas, use Padrão." TextWrapping="Wrap" FontSize="13" LineHeight="19" Margin="0,7,0,0" Foreground="#A3AAC8"/>
       </StackPanel>
      </Border><Border BorderBrush="#20253F" BorderThickness="1" Background="#111428" CornerRadius="14" Padding="18,16" Margin="0,0,0,14">
       <StackPanel>
        <TextBlock Text="FSR Native AA no Series S" FontSize="15" FontWeight="SemiBold"/>
        <ComboBox Name="FsrNativeS" AutomationProperties.Name="FSR Native AA em 1080p no Series S" Margin="0,9,0,0" FontSize="13"/>
        <TextBlock Text="Para testar, escolha FSR e Nativo em 1920 × 1080. O motor usa Qualidade se não confirmar a resolução e a memória reservada para a imagem." TextWrapping="Wrap" FontSize="13" Margin="0,7,0,15" Foreground="#A3AAC8"/>
        <TextBlock Text="Cadência da geração FSR 2×" FontSize="15" FontWeight="SemiBold"/>
        <ComboBox Name="FsrPacing" AutomationProperties.Name="Cadência da geração FSR 2×" Margin="0,9,0,0" FontSize="13"/>
        <TextBlock Text="A recuperação aproveita quadros adiantados e evita gerar os que já perderam o prazo. Pode aumentar o atraso dos comandos. Vale na próxima partida, só quando o FSR gerar os quadros." FontSize="13" TextWrapping="Wrap" LineHeight="19" Margin="0,7,0,0" Foreground="#A3AAC8"/>
       </StackPanel>
      </Border></StackPanel><StackPanel Grid.Column="2"><Border BorderBrush="#20253F" BorderThickness="1" Background="#111428" CornerRadius="14" Padding="18,16" Margin="0,0,0,14">
       <StackPanel>
        <TextBlock Text="Preparar shaders   ·   Opcional" FontWeight="SemiBold" FontSize="15"/>
        <TextBlock Text="Rápida traduz os shaders. Equilibrada também prepara cálculos e efeitos usados em partidas anteriores. Completa testa todas as etapas compatíveis e pode demorar." TextWrapping="Wrap" FontSize="13" LineHeight="19" Margin="0,4,0,8" Foreground="#A3AAC8"/>
        <Grid><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="14"/><ColumnDefinition/></Grid.ColumnDefinitions>
         <ComboBox Name="PrepareMode" AutomationProperties.Name="Modo de preparação"/>
         <Button Name="Prepare" Grid.Column="2" Content="Salvar e preparar" Height="42"/>
        </Grid>
        <WrapPanel>
         <CheckBox Name="PrepareRecheck" Foreground="#E2E1F8" FontSize="13" Margin="0,11,24,0" Content="Reler todos os arquivos" ToolTip="Refaz a busca de shaders em todos os arquivos elegíveis. O cache de shaders compatíveis é preservado."/>
         <CheckBox Name="PrepareDriver" Foreground="#E2E1F8" FontSize="13" Margin="0,11,0,0" Content="Repetir verificações no driver" ToolTip="Para diagnóstico, testa cada combinação compatível, até as repetidas. Preserva o cache e pode demorar mais."/>
        </WrapPanel>
        <ProgressBar Height="5" Foreground="#56EAF6" Background="#27364A" BorderThickness="0" Name="PrepareBar" Margin="0,12,0,6" Minimum="0" Maximum="100"/>
        <TextBlock Name="PrepareNote" Text="Use o mesmo perfil de console da partida." TextWrapping="Wrap" FontSize="13" LineHeight="19" Foreground="#A3AAC8"/>
        <TextBlock Style="{StaticResource Label}" Text="Carregamento ao iniciar a partida" Margin="0,12,0,7"/>
        <ComboBox Name="PipelineMode" ToolTip="Seletivo mantém a preparação principal e deixa algumas variações de geometria para o primeiro uso."/>
        <TextBlock Text="Seletivo prepara os efeitos já usados e reduz variações previstas. Sob demanda adia mais trabalho. Se notar pausas ou falhas visuais em áreas novas, volte ao padrão." TextWrapping="Wrap" FontSize="13" LineHeight="19" Margin="0,6,0,0" Foreground="#A3AAC8"/>
       </StackPanel>
      </Border><Border BorderBrush="#20253F" BorderThickness="1" Background="#111428" CornerRadius="14" Padding="18,16" Margin="0,0,0,14">
       <StackPanel>
        <TextBlock Text="Memória   ·   Experimental" FontWeight="SemiBold" FontSize="15"/>
        <TextBlock Text="Deixe em Automático para começar. Valores menores podem reduzir detalhes e aumentar as pausas. Alterações valem na próxima partida." TextWrapping="Wrap" FontSize="13" LineHeight="19" Margin="0,4,0,8" Foreground="#A3AAC8"/>
        <Grid><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="14"/><ColumnDefinition/></Grid.ColumnDefinitions>
         <StackPanel><TextBlock Style="{StaticResource Label}" Text="Limite de VRAM"/><ComboBox Name="CardBudget" ToolTip="O menor valor entre este e o orçamento de vídeo do Windows será usado pelo motor."/></StackPanel>
         <StackPanel Grid.Column="2"><TextBlock Style="{StaticResource Label}" Text="Texturas e geometria"/><ComboBox Name="StreamBudget" ToolTip="Meta para as categorias de carregamento. A reserva para dados obrigatórios permanece disponível."/></StackPanel>
        </Grid>
       </StackPanel>
      </Border></StackPanel></Grid></StackPanel></ScrollViewer>
<ScrollViewer Name="Pads" Grid.Row="1" Margin="32,0,20,0" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Visibility="Collapsed"><StackPanel Margin="0,0,12,18"><Border BorderBrush="#20253F" BorderThickness="1" Background="#111428" CornerRadius="14" Padding="18,16" Margin="0,0,0,14"><StackPanel><TextBlock Text="Mouse" FontWeight="SemiBold" FontSize="15" Margin="0,0,0,10"/><DockPanel LastChildFill="False" VerticalAlignment="Center" Margin="0,0,0,4">
   <CheckBox Name="MouseY" Content="Inverter eixo vertical do mouse" FontSize="13" Foreground="#D7D0EB" VerticalAlignment="Center" ToolTip="Salva ao clicar. Desmarque para olhar para cima ao mover o mouse para cima. Não altera o controle."/>
   <TextBlock Name="MouseYSense" FontSize="12" DockPanel.Dock="Right" VerticalAlignment="Center" Margin="8,0,0,0" TextTrimming="CharacterEllipsis" Foreground="#A3AAC8"/>
  </DockPanel></StackPanel></Border><Border BorderBrush="#20253F" BorderThickness="1" Background="#111428" CornerRadius="14" Padding="18,16" Margin="0,0,0,14">
       <StackPanel>
        <TextBlock Text="Controles na partida" FontWeight="SemiBold" FontSize="15"/>
        <TextBlock Text="Use Automático para começar. Se os comandos estiverem duplicados, experimente XInput. Touchpad e gatilhos dependem do controle e da conexão." TextWrapping="Wrap" FontSize="13" LineHeight="19" Margin="0,4,0,8" Foreground="#A3AAC8"/>
        <Grid><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="12"/><ColumnDefinition/><ColumnDefinition Width="12"/><ColumnDefinition/></Grid.ColumnDefinitions>
         <StackPanel><TextBlock Style="{StaticResource Label}" Text="Leitura"/><ComboBox Name="PadBackend" FontSize="13"/></StackPanel>
         <StackPanel Grid.Column="2"><TextBlock Style="{StaticResource Label}" Text="Touchpad"/><ComboBox Name="PadTouch" FontSize="13"/></StackPanel>
         <StackPanel Grid.Column="4"><TextBlock Style="{StaticResource Label}" Text="Gatilhos adaptáveis"/><ComboBox Name="PadTriggers" FontSize="13"/></StackPanel>
        </Grid>
       </StackPanel>
      </Border></StackPanel></ScrollViewer>
<ScrollViewer Name="Saves" Grid.Row="1" Margin="32,0,20,0" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Visibility="Collapsed"><StackPanel Margin="0,0,12,18"><Grid><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="16"/><ColumnDefinition/></Grid.ColumnDefinitions><StackPanel><Border BorderBrush="#20253F" BorderThickness="1" Background="#111428" CornerRadius="14" Padding="18,16" Margin="0,0,0,14">
       <StackPanel>
        <TextBlock Text="Progresso da campanha" FontWeight="SemiBold" FontSize="15"/>
        <CheckBox Name="AutoBackup" Content="Guardar uma cópia antes de jogar" FontSize="14" Margin="0,10,0,3" Foreground="#EFEAFF" IsChecked="True"/>
        <TextBlock Text="Só criamos outra cópia quando o progresso muda. Com DLL ou ASI, a proteção fica sempre ativa. As cópias são locais e ficam fora das atualizações." TextWrapping="Wrap" FontSize="13" Margin="0,4,0,10" LineHeight="18" Foreground="#A3AAC8"/>
        <Grid><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="103"/><ColumnDefinition Width="100"/></Grid.ColumnDefinitions>
         <ComboBox Name="SaveCopies" FontSize="13" Height="36" ToolTip="Escolha a data do progresso que deseja restaurar."/>
         <Button Name="BackupSave" Grid.Column="1" Height="36" FontSize="13" Padding="5,0" Margin="7,0,0,0" Content="Criar cópia"/>
         <Button Name="RestoreSave" Grid.Column="2" Height="36" FontSize="13" Padding="5,0" Margin="7,0,0,0" Content="Restaurar" Background="#572341" Foreground="#FFDCEC" IsEnabled="False"/>
        </Grid>
        <TextBlock Name="SaveCopyNote" Text="A restauração também preserva o progresso atual." Margin="0,7,0,0" TextWrapping="Wrap" FontSize="12" Foreground="#A3AAC8"/>
       </StackPanel>
      </Border></StackPanel><StackPanel Grid.Column="2"><Border BorderBrush="#20253F" BorderThickness="1" Background="#111428" CornerRadius="14" Padding="18,16"><StackPanel>
 <TextBlock Text="Progresso do GTA6 RP" FontWeight="SemiBold" FontSize="15"/>
 <TextBlock Text="O RP grava em um lugar separado. Ele também é copiado antes e depois de cada partida, e sua campanha não muda." TextWrapping="Wrap" FontSize="13" LineHeight="19" Margin="0,10,0,14" Foreground="#A3AAC8"/>
 <Button Name="RpProgress" Content="Ver cópias do RP" HorizontalAlignment="Left" Height="36" FontSize="13" Padding="16,0"/></StackPanel></Border></StackPanel></Grid></StackPanel></ScrollViewer>
<Grid Name="Mods" Grid.Row="1" Visibility="Collapsed" Margin="32,0,28,14">
   <Grid.RowDefinitions><RowDefinition Height="43"/><RowDefinition Height="55"/><RowDefinition/><RowDefinition Height="44"/></Grid.RowDefinitions>
   <DockPanel VerticalAlignment="Top">
    <StackPanel DockPanel.Dock="Right" Orientation="Horizontal">
     <Button Name="MakeTheme" Content="Criar tema" ToolTip="Escolha uma cor para o F4 e salve um ZIP que pode compartilhar." Height="32" Padding="12,0" FontSize="13" Margin="0,0,8,0"/>
     <Button Name="ImportMod" Content="Instalar ZIP" Height="32" Padding="12,0" FontSize="13" Margin="0,0,8,0"/>
     <Button Name="CheckMods" Content="Ver novidades" Height="32" Padding="12,0" FontSize="13"/>
    </StackPanel>
    <CheckBox Name="SkipMods" Content="Jogar sem mods" VerticalAlignment="Center" FontSize="14"/>
   </DockPanel>
   <TextBlock Grid.Row="1" Name="ModNotice" TextWrapping="Wrap" FontSize="13" LineHeight="18" Foreground="#A3AAC8"/>
   <ScrollViewer Grid.Row="2" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
    <StackPanel Margin="0,0,8,0">
     
     <StackPanel Name="ModRows"/>
     <TextBlock Text="Módulos locais   ·   DLL e ASI" Margin="0,10,0,6" FontSize="15" FontWeight="SemiBold"/>
     <TextBlock Text="Arquivos nativos executam código no jogo. Ative apenas arquivos de origem confiável. Mudanças exigem uma nova confirmação." TextWrapping="Wrap" FontSize="13" LineHeight="18" Foreground="#A3AAC8"/>
     <StackPanel Name="NativeRows" Margin="0,8,0,0"/>
     <StackPanel Name="NewMods"/>
    </StackPanel>
   </ScrollViewer>
   <DockPanel Grid.Row="3" VerticalAlignment="Bottom">
    <Button Name="OnceClean" DockPanel.Dock="Right" Content="Jogar uma vez sem mods" Height="33" Padding="12,0" FontSize="13"/>
    <StackPanel Orientation="Horizontal">
     <Button Name="BrowseMods" Content="Abrir pasta" Height="33" FontSize="13" Padding="10,0" Margin="0,0,7,0"/>
     <Button Name="VerifyMods" Content="Conferir" Height="33" FontSize="13" Padding="10,0" Margin="0,0,7,0"/>
     <Button Name="ClearMods" Content="Limpar seleção" Height="33" FontSize="13" Padding="10,0"/>
    </StackPanel>
   </DockPanel>
  </Grid>
<ScrollViewer Name="Hud" Grid.Row="1" Margin="32,0,20,0" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Visibility="Collapsed"><StackPanel Margin="0,0,12,18"><Border BorderBrush="#20253F" BorderThickness="1" Background="#111428" CornerRadius="14" Padding="18,16" Margin="0,0,0,14">
      <StackPanel>
       <DockPanel><Button Name="HudAll" DockPanel.Dock="Right" Content="Ligar tudo" FontSize="13" Height="32" Padding="16,0"/><Button Name="HudNone" DockPanel.Dock="Right" Content="Desligar tudo" FontSize="13" Height="32" Padding="14,0" Margin="0,0,8,0"/><TextBlock Text="HUD do jogo   ·   Experimental" FontSize="15" FontWeight="SemiBold" VerticalAlignment="Center"/></DockPanel>
       <DockPanel Margin="0,10,0,0">
        <ComboBox Name="HudMeter" DockPanel.Dock="Right" Width="230" AutomationProperties.Name="Velocímetro, gasolina e motor no HUD do jogo" FontSize="13"/>
        <TextBlock Text="Velocímetro, gasolina e motor" FontSize="14" VerticalAlignment="Center" Foreground="#A3AAC8"/>
       </DockPanel>
       <DockPanel Margin="0,8,0,0">
        <ComboBox Name="HudWarnings" DockPanel.Dock="Right" Width="230" AutomationProperties.Name="Avisos de combustível e motor no HUD do jogo" FontSize="13"/>
        <TextBlock Text="Avisos de combustível e motor" FontSize="14" VerticalAlignment="Center" Foreground="#A3AAC8"/>
       </DockPanel>
       <DockPanel Margin="0,8,0,0">
        <ComboBox Name="HudTrip" DockPanel.Dock="Right" Width="230" AutomationProperties.Name="Hodômetro e autonomia no HUD do jogo" FontSize="13"/>
        <TextBlock Text="Hodômetro e autonomia" FontSize="14" VerticalAlignment="Center" Foreground="#A3AAC8"/>
       </DockPanel>
       <DockPanel Margin="0,8,0,0">
        <ComboBox Name="HudRevs" DockPanel.Dock="Right" Width="230" AutomationProperties.Name="Marcha e conta-giros no HUD do jogo" FontSize="13"/>
        <TextBlock Text="Marcha e conta-giros" FontSize="14" VerticalAlignment="Center" Foreground="#A3AAC8"/>
       </DockPanel>
       <DockPanel Margin="0,8,0,0">
        <ComboBox Name="HudSprint" DockPanel.Dock="Right" Width="230" AutomationProperties.Name="0 a 100 e velocidade máxima no HUD do jogo" FontSize="13"/>
        <TextBlock Text="0 a 100 e velocidade máxima" FontSize="14" VerticalAlignment="Center" Foreground="#A3AAC8"/>
       </DockPanel>
       <DockPanel Margin="0,8,0,0">
        <ComboBox Name="HudHost" DockPanel.Dock="Right" Width="230" AutomationProperties.Name="Tela do HUD no HUD do jogo" FontSize="13"/>
        <TextBlock Text="Tela do HUD" FontSize="14" VerticalAlignment="Center" Foreground="#A3AAC8"/>
       </DockPanel>
       <TextBlock Text="O próprio jogo desenha, quando você está em um veículo. Os avisos só aparecem com pouco combustível ou motor danificado. A autonomia aparece após uns 300 metros. Só foi testado em uma RTX 4090. Se a tela ficar preta, feche o jogo e desligue. Se nada aparecer, troque a tela." TextWrapping="Wrap" FontSize="13" LineHeight="19" Margin="0,9,0,0" Foreground="#A3AAC8"/>
      </StackPanel>
     </Border></StackPanel></ScrollViewer>
<Grid Grid.Row="1" Margin="32,0,32,8" Name="Advanced" Visibility="Collapsed">
  <Grid.RowDefinitions><RowDefinition Height="58"/><RowDefinition Height="38"/><RowDefinition Height="*"/><RowDefinition Height="35"/></Grid.RowDefinitions>
  <Grid>
   <ComboBox Name="Category" Width="249" HorizontalAlignment="Left" VerticalAlignment="Top"/>
   <TextBlock Text="Buscar" VerticalAlignment="Top" Margin="265,12,0,0" Foreground="#A3AAC8"/>
   <TextBox Name="Search" VerticalAlignment="Top" Margin="317,0,0,0" Height="43" VerticalContentAlignment="Center" Padding="10,0" FontSize="15" Background="#141830" BorderBrush="#2A3056" Foreground="White" CaretBrush="Cyan"/>
  </Grid>
  <Button Name="ResetGroup" Grid.Row="1" HorizontalAlignment="Right" VerticalAlignment="Top" Content="Restaurar filtro" Padding="10,0" Height="26" FontSize="12" ToolTip="Redefinir as opções visíveis desta seção"/>
  <TextBlock Grid.Row="1" Margin="0,4,136,0" Name="Results" FontSize="13" TextWrapping="Wrap" Foreground="#A3AAC8"/>
  <ScrollViewer Name="OptionsScroll" Grid.Row="2" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
   <UniformGrid Name="Options" Columns="3" VerticalAlignment="Top"/>
  </ScrollViewer>
  <TextBlock Grid.Row="3" Margin="0,8,0,0" FontSize="13" Text="↻ Reinício no jogo    ☆ Favoritos    •    Passe o mouse para ver os requisitos." Foreground="#A3AAC8"/>
 </Grid>
<ScrollViewer Grid.Row="1" Name="Pc" Visibility="Collapsed" Margin="32,0,20,0" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
  <StackPanel Margin="0,0,14,0">
   <DockPanel Margin="0,0,0,8"><Button Name="TestFile" DockPanel.Dock="Right" Content="Arquivo de teste" FontSize="13" Height="34" Padding="14,0" Margin="8,0,0,0" ToolTip="Diga como foi a última partida e crie um arquivo para mandar a quem faz o Dimas Vodka"/><Button Name="ExportReport" DockPanel.Dock="Right" Content="Exportar resumo" FontSize="13" Height="34" Padding="14,0" IsEnabled="False"/><Button Name="Privacy" DockPanel.Dock="Right" Content="Privacidade" FontSize="13" Height="34" Padding="12,0" Margin="0,0,8,0" ToolTip="Ver o aviso de diagnóstico e privacidade"/><TextBlock FontSize="20" FontWeight="Bold" VerticalAlignment="Center" Text="Última partida"/></DockPanel>
   <DockPanel Margin="0,0,0,10">
    <Button Name="PreviewReport" DockPanel.Dock="Right" Content="Ver prévia" FontSize="12" Height="28" Width="112" Padding="8,0" IsEnabled="False" ToolTip="Conferir o conteúdo do resumo antes de salvar"/>
    <CheckBox Name="ReportPC" Content="Incluir CPU, RAM, VRAM, Windows e Hz no arquivo" ToolTip="Opcional. O resumo já inclui a GPU e o driver. Nenhum arquivo é enviado automaticamente." FontSize="13" Foreground="#C8C1D8" IsEnabled="False" IsChecked="False" VerticalAlignment="Center" Margin="0,0,8,0"/>
   </DockPanel>
   <DockPanel Margin="0,0,0,12">
    <Button Name="ReadReports" DockPanel.Dock="Right" Content="Ler resumos" FontSize="13" Width="112" Height="32" Padding="6,0" ToolTip="Abrir no navegador resumos de outros PCs ou de partidas anteriores. Leitura local, sem envio."/>
    <TextBlock Name="ShareNote" Text="A opção só acrescenta dados ao arquivo. Para compartilhar, exporte o resumo e envie pelo canal que preferir." FontSize="13" TextWrapping="Wrap" VerticalAlignment="Center" Margin="0,0,10,0" Foreground="#A3AAC8"/>
   </DockPanel>
   <Border BorderBrush="#20253F" BorderThickness="1" Name="PreviewPanel" Background="#111428" CornerRadius="14" Padding="18,16" Margin="0,0,0,12" Visibility="Collapsed">
    <StackPanel>
     <TextBlock Text="Prévia do resumo" FontSize="15" FontWeight="SemiBold"/>
     <TextBlock Name="PreviewHint" TextWrapping="Wrap" Margin="0,4,0,8" FontSize="13" Foreground="#A3AAC8"/>
     <TextBox Name="PreviewJson" FontFamily="Consolas" FontSize="13" TextWrapping="Wrap" Height="148" IsReadOnly="True" IsUndoEnabled="False"
       AutomationProperties.Name="Dados do resumo em JSON" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Padding="8" Background="#0D1421" BorderThickness="0" Foreground="#DEF1FF"/>
    </StackPanel>
   </Border>
   <Border BorderBrush="#20253F" BorderThickness="1" Background="#111428" CornerRadius="14" Padding="18,16" Margin="0,0,0,16">
    <StackPanel>
     <StackPanel Name="SessionOverview" Visibility="Collapsed">
      <UniformGrid Columns="3" Margin="0,0,0,8">
       <StackPanel ToolTip="Mediana dos FPS que o motor renderizou nos trechos aceitos.">
        <TextBlock Text="FPS reais" FontSize="12" FontWeight="SemiBold"/>
        <TextBlock Name="MeasuredBase" Foreground="#65F2F0" FontWeight="Bold" FontSize="25"/>
       </StackPanel>
       <Border BorderBrush="#20253F" BorderThickness="1,0" Padding="14,0" ToolTip="Mediana dos FPS de saída informados pelo motor. Inclui quadros gerados confirmados e pode diferir da taxa no monitor.">
        <StackPanel>
         <TextBlock Text="FPS na tela" FontSize="12" FontWeight="SemiBold"/>
         <TextBlock Name="MeasuredOut" Foreground="#FF7BBB" FontWeight="Bold" FontSize="25"/>
        </StackPanel>
       </Border>
       <StackPanel Margin="14,0,0,0" ToolTip="Mediana do P99 por trecho. Em cada trecho, 99% dos intervalos duraram até esse tempo. Quanto menor, melhor.">
        <TextBlock Text="P99 em ms" FontSize="12" FontWeight="SemiBold"/>
        <TextBlock Name="MeasuredP99" Foreground="#F2F5FC" FontWeight="Bold" FontSize="25"/>
       </StackPanel>
      </UniformGrid>
      <DockPanel LastChildFill="True">
       <Button Name="ShowSession" Content="Detalhes   ▾" DockPanel.Dock="Right" FontSize="13" Padding="13,0" Height="32" Margin="8,0,0,0"/>
       <TextBlock Name="SessionLine" TextWrapping="Wrap" FontSize="13" LineHeight="19" VerticalAlignment="Center" Foreground="#A3AAC8"/>
      </DockPanel>
      <TextBlock Name="SessionFG" Visibility="Collapsed" TextWrapping="Wrap" FontSize="13" LineHeight="19" Margin="0,6,0,0" ToolTip="Média calculada pelas contagens do motor em primeiro plano. O monitor pode exibir menos quadros." Foreground="#A3AAC8"/>
      <StackPanel Name="CpuLoad" Visibility="Collapsed" Margin="0,10,0,2" ToolTip="Tempo médio de processador em jogo. Outros inclui o Windows e os demais aplicativos. Não identificamos esses programas.">
       <Grid Margin="0,0,0,5">
        <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
        <TextBlock Name="CpuTotal" FontWeight="SemiBold" TextWrapping="Wrap" FontSize="13"/>
        <TextBlock Name="CpuGame" Grid.Column="1" Margin="10,0" Foreground="#65F2F0" FontSize="13"/>
        <TextBlock Name="CpuOther" Grid.Column="2" Foreground="#D3AEFF" FontSize="13"/>
       </Grid>
       <Border Background="#262C4C" Height="5" CornerRadius="2.5" ClipToBounds="True">
        <Grid>
         <Grid.ColumnDefinitions>
          <ColumnDefinition Name="GameTime" Width="0*"/>
          <ColumnDefinition Name="OtherTime" Width="0*"/>
          <ColumnDefinition Name="FreeTime" Width="100*"/>
         </Grid.ColumnDefinitions>
         <Border Grid.Column="0" Background="#65F2F0" CornerRadius="2.5,0,0,2.5"/>
         <Border Grid.Column="1" Background="#D3AEFF" CornerRadius="0,2.5,2.5,0"/>
        </Grid>
       </Border>
      </StackPanel>
      <StackPanel Name="VideoMemory" Visibility="Collapsed" Margin="0,11,0,1" ToolTip="O orçamento de memória varia durante o jogo. A barra compara o uso com o menor valor entre o teto confirmado pelo motor e o orçamento do Windows em cada leitura. Mostra o maior percentual da campanha em foco. Confira em Detalhes.">
       <Grid Margin="0,0,0,6">
        <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
        <TextBlock Name="VideoPeak" TextWrapping="Wrap" FontWeight="SemiBold" FontSize="13"/>
        <TextBlock Grid.Column="1" Name="VideoFraction" VerticalAlignment="Center" Margin="8,0,0,0" FontWeight="SemiBold" FontSize="13" Foreground="#65F2F0"/>
       </Grid>
       <Border Background="#262C4C" Height="5" CornerRadius="2.5">
        <Border Name="VideoGauge" Background="#65F2F0" CornerRadius="2.5" RenderTransformOrigin="0,0.5"><Border.RenderTransform><ScaleTransform ScaleX="0"/></Border.RenderTransform></Border>
       </Border>
       <TextBlock Name="VideoTip" TextWrapping="Wrap" FontSize="12" LineHeight="18" Margin="0,5,0,0" Foreground="#A3AAC8"/>
      </StackPanel>
      <StackPanel Name="HeavyView" Visibility="Collapsed" Margin="0,10,0,0">
       <Border Background="#20253F" Height="1" Margin="0,0,0,8"/>
       <Grid>
        <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition/><ColumnDefinition/></Grid.ColumnDefinitions>
        <StackPanel ToolTip="Mediana dos FPS de base nos 20% dos trechos com mais chamadas de desenho. Inclui momentos com pipelines em construção.">
         <TextBlock Text="Carga alta" FontSize="12" FontWeight="SemiBold"/>
         <TextBlock Name="HeavyDense" FontSize="16" FontWeight="SemiBold" Foreground="#76ECE5" Margin="0,2,0,0"/>
        </StackPanel>
        <StackPanel Grid.Column="1" ToolTip="Menor média de FPS de base em um trecho de aproximadamente cinco segundos.">
         <TextBlock Text="Pior trecho" FontSize="12" FontWeight="SemiBold"/>
         <TextBlock Name="HeavyWorst" FontSize="16" FontWeight="SemiBold" Foreground="#F1EAFF" Margin="0,2,0,0"/>
        </StackPanel>
        <StackPanel Grid.Column="2" ToolTip="FPS calculado pela duração média do 1% de quadros de base mais lentos. Requer a gravação dos intervalos.">
         <TextBlock Text="1% mais lento" FontSize="12" FontWeight="SemiBold"/>
         <TextBlock Name="HeavySlow" FontSize="16" FontWeight="SemiBold" Foreground="#FFC899" Margin="0,2,0,0"/>
        </StackPanel>
       </Grid>
       <StackPanel Name="HeavyGoals" Visibility="Collapsed" Margin="0,9,0,0" ToolTip="Médias em trechos de cerca de 5 s em jogo, em primeiro plano, com ao menos 3 mil chamadas de desenho por quadro em média. Inclui compilação e quedas. A meta nativa exige que a cena e a saída tenham o mesmo tamanho, sem geração. Um traço indica falta de confirmação.">
        <Grid>
         <Grid.ColumnDefinitions><ColumnDefinition Width="45*"/><ColumnDefinition Width="20"/><ColumnDefinition Width="55*"/></Grid.ColumnDefinitions>
         <StackPanel Grid.Column="0">
          <DockPanel Margin="0,0,0,5">
           <TextBlock Name="HeavyBaseCount" Foreground="#65F2F0" FontSize="12" FontWeight="SemiBold" DockPanel.Dock="Right" Margin="6,0,0,0"/>
           <TextBlock Name="HeavyBaseLabel" Text="30 FPS reais" FontSize="12" TextWrapping="Wrap" Foreground="#A3AAC8"/>
          </DockPanel>
          <Border Height="5" Background="#262C4C" CornerRadius="2.5">
           <Border Name="HeavyBaseBar" Background="#65F2F0" CornerRadius="2.5" RenderTransformOrigin="0,0.5"><Border.RenderTransform><ScaleTransform ScaleX="0"/></Border.RenderTransform></Border>
          </Border>
         </StackPanel>
         <StackPanel Grid.Column="2">
          <DockPanel Margin="0,0,0,5">
           <TextBlock Name="HeavyBothCount" Foreground="#F6A9D6" FontSize="12" FontWeight="SemiBold" DockPanel.Dock="Right" Margin="6,0,0,0"/>
           <TextBlock Name="HeavyBothLabel" Text="30 reais e 60 de saída" FontSize="12" TextWrapping="Wrap" Foreground="#A3AAC8"/>
          </DockPanel>
          <Border Height="5" Background="#262C4C" CornerRadius="2.5">
           <Border Name="HeavyBothBar" Background="#F6A9D6" CornerRadius="2.5" RenderTransformOrigin="0,0.5"><Border.RenderTransform><ScaleTransform ScaleX="0"/></Border.RenderTransform></Border>
          </Border>
         </StackPanel>
        </Grid>
        <TextBlock Name="HeavyGoal" TextWrapping="Wrap" FontSize="12" LineHeight="18" Margin="0,7,0,0" Foreground="#A3AAC8"/>
       </StackPanel>
       <TextBlock Name="HeavyHint" TextWrapping="Wrap" FontSize="12" LineHeight="18" Margin="0,4,0,0" Foreground="#A3AAC8"/>
      </StackPanel>
      <TextBlock Name="SessionNotice" Foreground="#FFCC93" TextWrapping="Wrap" FontSize="13" LineHeight="19" Margin="0,7,0,0" Visibility="Collapsed"/>
     </StackPanel>
     <TextBlock Name="SessionReport" TextWrapping="Wrap" FontSize="13" LineHeight="21" Text="Procurando registros locais…" Foreground="#A3AAC8"/>
    </StackPanel>
   </Border>
     </StackPanel>
 </ScrollViewer>
<ScrollViewer Name="Tests" Grid.Row="1" Margin="32,0,20,0" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Visibility="Collapsed"><StackPanel Margin="0,0,12,18"><DockPanel Margin="0,0,0,8"><Button Name="GoTests" DockPanel.Dock="Right" Content="Escolher teste" Padding="14,0" FontSize="13" Height="34"/><TextBlock Name="TestsTitle" FontSize="19" FontWeight="Bold" VerticalAlignment="Center" Text="Testes desta placa"/></DockPanel>
   <Border BorderBrush="#20253F" BorderThickness="1" Background="#111428" CornerRadius="14" Padding="18,16" Margin="0,0,0,18">
    <StackPanel>
     <TextBlock Name="TestResults" TextWrapping="Wrap" FontSize="14" LineHeight="23" Text="Lendo sessões recentes…" Foreground="#A3AAC8"/>
     <TextBlock TextWrapping="Wrap" FontSize="13" LineHeight="19" Margin="0,7,0,0" Text="Use os três perfis sem alterar as opções. Jogue o mesmo trecho por 2 minutos com o jogo em primeiro plano. Saia entre os testes. O resumo usa resultados desta versão, placa e driver." Foreground="#A3AAC8"/>
    </StackPanel>
   </Border>
   <DockPanel Margin="0,0,0,9">
    <Button Name="CheckRuns" DockPanel.Dock="Right" Content="Conferir agora" Height="34" FontSize="13" Padding="14,0"/>
    <TextBlock Text="Estabilidade" FontSize="19" FontWeight="Bold" VerticalAlignment="Center"/>
   </DockPanel>
   <Border Background="#111428" CornerRadius="14" BorderBrush="#20253F" BorderThickness="1" Padding="18,16" Margin="0,0,0,18">
    <StackPanel>
     <UniformGrid Columns="3" Rows="1">
      <StackPanel Margin="0,0,9,0"><TextBlock Text="Inícios seguidos" FontSize="12" Foreground="#A3AAC8"/><TextBlock Name="StartsValue" FontSize="22" FontWeight="SemiBold" Margin="0,4,0,6" Text="—"/><ProgressBar Name="StartsBar" Height="4" Maximum="10" Background="#2B3050" Foreground="#BD89FF" BorderThickness="0"/></StackPanel>
      <StackPanel Margin="9,0"><TextBlock Text="Sem mods" FontSize="12" Foreground="#A3AAC8"/><TextBlock Name="CleanValue" FontSize="22" FontWeight="SemiBold" Margin="0,4,0,6" Text="—"/><ProgressBar Name="CleanBar" Height="4" Maximum="7200" Background="#2B3050" Foreground="#55F2E8" BorderThickness="0"/></StackPanel>
      <StackPanel Margin="9,0,0,0"><TextBlock Text="Com os dois mods" FontSize="12" Foreground="#A3AAC8"/><TextBlock Name="ModsValue" FontSize="22" FontWeight="SemiBold" Margin="0,4,0,6" Text="—"/><ProgressBar Name="ModsBar" Height="4" Maximum="7200" Background="#2B3050" Foreground="#FF70C2" BorderThickness="0"/></StackPanel>
     </UniformGrid>
     <TextBlock Name="RunNote" TextWrapping="Wrap" LineHeight="19" Margin="0,13,0,0" FontSize="13" Text="Confira até 30 partidas recentes desta versão, placa e driver. A leitura é feita neste PC." Foreground="#A3AAC8"/>
     <TextBlock Text="Para contar uma abertura, jogue 30 s em primeiro plano e saia normalmente. Para medir a sessão mais longa, ative o registro de quadros e jogue por 2 h com a janela ativa. Repita com Ciano noturno e Diagnóstico de quadros." TextWrapping="Wrap" Margin="0,7,0,11" LineHeight="18" FontSize="13" Foreground="#A3AAC8"/>
     <DockPanel>
      <Button Name="ExportRuns" Content="Exportar validação" DockPanel.Dock="Right" FontSize="13" Height="36" Padding="12,0" IsEnabled="False" Margin="15,0,0,0"/>
      <TextBlock TextWrapping="Wrap" Text="O arquivo inclui placa, driver e resultados. Saves, caminhos e logs ficam no PC." FontSize="12" LineHeight="17" VerticalAlignment="Center" Foreground="#A3AAC8"/>
     </DockPanel>
    </StackPanel>
   </Border>
   </StackPanel></ScrollViewer>
<ScrollViewer Name="Hardware" Grid.Row="1" Margin="32,0,20,0" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Visibility="Collapsed"><StackPanel Margin="0,0,12,18"><DockPanel Name="GraphicsTitle" Margin="0,0,0,10">
    <Button Name="PickGraphics" DockPanel.Dock="Right" Content="Ajustar gráficos" Height="32" FontSize="13" Padding="14,0"/>
    <TextBlock FontWeight="Bold" FontSize="20" VerticalAlignment="Center" Text="Recursos da placa"/>
   </DockPanel>
   <Border BorderBrush="#20253F" BorderThickness="1" Name="NrCard" Visibility="Collapsed" CornerRadius="14" Background="#111428" Padding="18,16" Margin="0,0,0,10">
    <StackPanel>
     <DockPanel>
      <Button Name="NrAction" DockPanel.Dock="Right" Content="Baixar" Height="31" FontSize="13" Padding="12,0"/>
      <ComboBox Name="NrScale" DockPanel.Dock="Right" Visibility="Collapsed" Width="140" Height="31" FontSize="13" Margin="0,0,8,0" AutomationProperties.Name="Qualidade do DLSS 5"/>
      <ComboBox Name="NrPower" DockPanel.Dock="Right" Visibility="Collapsed" Width="118" Height="31" FontSize="13" Margin="0,0,8,0" AutomationProperties.Name="Força do DLSS 5"/>
      <ComboBox Name="NrStyle" DockPanel.Dock="Right" Visibility="Collapsed" Width="190" Height="31" FontSize="13" Margin="0,0,8,0" AutomationProperties.Name="Estilo do DLSS 5"/>
      <TextBlock Text="DLSS 5 · imagem refeita por IA" VerticalAlignment="Center" FontWeight="SemiBold" FontSize="15"/>
     </DockPanel>
     <TextBlock Name="NrStatus" TextWrapping="Wrap" FontSize="13" LineHeight="19" Margin="0,5,0,0" Foreground="#A3AAC8"/>
     <ProgressBar Name="NrProgress" Visibility="Collapsed" Height="6" Minimum="0" Maximum="100" Margin="0,8,0,0" Foreground="#5AEADE" Background="#21232E"/>
    </StackPanel>
   </Border>
   <Border BorderBrush="#20253F" BorderThickness="1" Name="MfgCard" Visibility="Collapsed" CornerRadius="14" Background="#111428" Padding="18,16" Margin="0,0,0,10">
    <StackPanel>
     <DockPanel>
      <Button Name="MfgAction" DockPanel.Dock="Right" Content="Ver opção" Height="31" FontSize="13" Padding="12,0"/>
      <TextBlock Text="Universal MFG nas RTX 20, 30 e 40" VerticalAlignment="Center" FontWeight="SemiBold" FontSize="15"/>
     </DockPanel>
     <TextBlock Name="MfgStatus" TextWrapping="Wrap" FontSize="13" LineHeight="19" Margin="0,5,0,0" Foreground="#A3AAC8"/>
     <ProgressBar Name="MfgProgress" Visibility="Collapsed" Height="6" Minimum="0" Maximum="100" Margin="0,8,0,0" Foreground="#5AEADE" Background="#21232E"/>
    </StackPanel>
   </Border>
   <Border BorderBrush="#20253F" BorderThickness="1" Name="RtxCard" Visibility="Collapsed" CornerRadius="14" Background="#111428" Padding="18,16" Margin="0,0,0,10">
    <StackPanel>
     <DockPanel>
      <Button Name="RtxAction" DockPanel.Dock="Right" Content="Ver opção" Height="31" FontSize="13" Padding="12,0"/>
      <TextBlock Text="DLSS-G nas RTX 20 e 30" VerticalAlignment="Center" FontWeight="SemiBold" FontSize="15"/>
     </DockPanel>
     <TextBlock Name="RtxStatus" TextWrapping="Wrap" FontSize="13" LineHeight="19" Margin="0,5,0,0" Foreground="#A3AAC8"/>
     <ProgressBar Name="RtxProgress" Visibility="Collapsed" Height="6" Minimum="0" Maximum="100" Margin="0,8,0,0" Foreground="#5AEADE" Background="#21232E"/>
    </StackPanel>
   </Border>
   <Border CornerRadius="14" Background="#111428" BorderBrush="#20253F" BorderThickness="1" Padding="18,16" Margin="0,0,0,18">
    <StackPanel>
     <TextBlock Name="GraphicsName" FontSize="14" FontWeight="SemiBold" TextWrapping="Wrap"/>
     <TextBlock Text="O motor usa DirectX 12 em AMD e NVIDIA. Esta lista considera a placa detectada e os arquivos instalados. Confira o que funcionou em Última partida." FontSize="13" TextWrapping="Wrap" LineHeight="19" Margin="0,5,0,11" Foreground="#A3AAC8"/>
     <Grid>
      <Grid.ColumnDefinitions><ColumnDefinition Width="145"/><ColumnDefinition/></Grid.ColumnDefinitions>
      <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
      <Grid.Resources><Style TargetType="TextBlock"><Setter Property="FontSize" Value="13"/><Setter Property="LineHeight" Value="19"/><Setter Property="TextWrapping" Value="Wrap"/><Setter Property="Margin" Value="0,4,7,4"/><Setter Property="Foreground" Value="#EFF1FA"/></Style></Grid.Resources>
      <TextBlock FontWeight="SemiBold" Text="AMD FSR"/>
      <TextBlock Name="GraphicsAMD" Grid.Column="1" Foreground="#A3AAC8"/>
      <TextBlock Grid.Row="1" FontWeight="SemiBold" Text="NVIDIA DLSS"/>
      <TextBlock Name="GraphicsNVIDIA" Grid.Row="1" Grid.Column="1" Foreground="#A3AAC8"/>
      <TextBlock Grid.Row="2" FontWeight="SemiBold" Text="Latência"/>
      <TextBlock Name="GraphicsLatency" Grid.Row="2" Grid.Column="1" Foreground="#A3AAC8"/>
      <TextBlock Grid.Row="3" FontWeight="SemiBold" Text="DLSS 5 · Neural"/>
      <TextBlock Name="GraphicsNeural" Grid.Row="3" Grid.Column="1" Foreground="#A3AAC8"/>
     </Grid>
     <StackPanel Name="NvidiaProfileCard" Visibility="Collapsed" Margin="0,11,0,1">
      <CheckBox Name="NvidiaProfile" FontSize="13" Foreground="#E6F3FF" VerticalContentAlignment="Center" Content="Permitir ajuste de memória de shaders no perfil NVIDIA"/>
      <TextBlock TextWrapping="Wrap" FontSize="13" LineHeight="19" Margin="0,5,0,0" Text="Ao preparar shaders ou jogar, o motor pode ajustar o perfil deste programa no driver para evitar falhas. Desmarcar impede novas alterações e mantém o que já foi aplicado." Foreground="#A3AAC8"/>
     </StackPanel>
    </StackPanel>
   </Border>
   <DockPanel><Button Name="BrowseGame" DockPanel.Dock="Right" Height="32" FontSize="13" Padding="12,0" Content="Localizar jogo" ToolTip="Se moveu a pasta do jogo, escolha o executável novamente."/><TextBlock FontSize="20" VerticalAlignment="Center" FontWeight="Bold" Text="Hardware detectado"/></DockPanel>
   <TextBlock FontSize="13" Text="Consulta local, sem enviar dados do seu PC." Margin="0,4,0,15" Foreground="#A3AAC8"/>
   <StackPanel Name="Specs"/>
   <TextBlock Text="Como calculamos os FPS" FontSize="18" FontWeight="Bold" Margin="0,18,0,8"/>
   <TextBlock Name="Explanation" TextWrapping="Wrap" FontSize="14" LineHeight="21" Foreground="#A3AAC8"/>
</StackPanel></ScrollViewer>
<Border Name="General" Grid.Row="1" Margin="32,0,32,0" VerticalAlignment="Top" CornerRadius="14" Background="#111428" BorderBrush="#20253F" BorderThickness="1" Padding="22,20,22,4" Visibility="Collapsed"><Grid>
  <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="22"/><ColumnDefinition/></Grid.ColumnDefinitions>
  <Grid.RowDefinitions><RowDefinition Height="80"/><RowDefinition Height="80"/><RowDefinition Height="80"/><RowDefinition Height="80"/><RowDefinition Height="80"/></Grid.RowDefinitions>
  <StackPanel><TextBlock Style="{StaticResource Label}" Text="Perfil de console"/>
   <UniformGrid Rows="1" Columns="2" Height="43">
    <RadioButton Name="SeriesS" GroupName="ConsoleModel" Content="Xbox Series S" Margin="0,0,4,0"/>
    <RadioButton Name="SeriesX" GroupName="ConsoleModel" Content="Xbox Series X" Margin="4,0,0,0"/>
   </UniformGrid></StackPanel>
  <StackPanel Grid.Column="2"><TextBlock Style="{StaticResource Label}" Text="Resolução de saída"/><ComboBox Name="Resolution"/></StackPanel>
  <StackPanel Grid.Row="1"><TextBlock Style="{StaticResource Label}" Text="Modo de exibição"/><ComboBox Name="Display"/></StackPanel>
  <StackPanel Grid.Row="1" Grid.Column="2"><TextBlock Style="{StaticResource Label}" Text="Limite de FPS"/><ComboBox Name="Frames"/></StackPanel>
  <StackPanel Grid.Row="3"><TextBlock Style="{StaticResource Label}" Text="Qualidade de imagem"/><ComboBox Name="Scale"/></StackPanel>
  <StackPanel Grid.Row="3" Grid.Column="2"><TextBlock Style="{StaticResource Label}" Text="Geração de quadros"/><ComboBox Name="Generation" ToolTip="Em RTX 30 e 40, os testes de 3× e 4× dependem do que o Streamline aceitar. Confira os FPS de base e de saída em Desempenho. Se houver falhas, escolha 2× ou Desligada."/></StackPanel>
  <StackPanel Name="BrandRow" Grid.Row="2" Grid.ColumnSpan="3"><TextBlock Style="{StaticResource Label}" Text="Tecnologia gráfica"/><ComboBox Name="Brand"/></StackPanel>
  <StackPanel Name="FsrRow" Grid.Row="2" Grid.Column="2" Visibility="Collapsed">
   <TextBlock Style="{StaticResource Label}" Text="Versão da imagem FSR"/>
   <ComboBox Name="FsrVersion" AutomationProperties.Name="Versão da imagem FSR" ToolTip="Só para a imagem. Se a versão escolhida estiver indisponível, a AMD escolhe automaticamente. Confira em Desempenho após jogar. A geração de quadros é independente."/>
  </StackPanel>
  <StackPanel Grid.Row="4"><TextBlock Style="{StaticResource Label}" Text="Uso do processador"/><ComboBox Name="Engine"/></StackPanel>
  <StackPanel Grid.Row="4" Grid.Column="2"><TextBlock Style="{StaticResource Label}" Text="Diagnóstico"/><CheckBox Name="Record" Foreground="#BCF0E6" FontSize="13" Margin="0,1,0,0" Content="Registrar tempos de quadro" ToolTip="Grava os intervalos dos quadros em CSV neste PC. Os registros básicos de diagnóstico continuam ativos se você desmarcar esta opção."/>
     <CheckBox Name="AntiLag" Foreground="#E5CDFA" FontSize="13" Margin="0,7,0,0" Content="AMD Anti-Lag 2  ·  experimental" ToolTip="Disponível para teste em Radeon. Exige Reflex desligado e suporte do driver."/></StackPanel>
  
 </Grid></Border>
  <Rectangle Name="PageFade" Grid.Row="1" Height="30" Margin="0,0,34,0" VerticalAlignment="Bottom" IsHitTestVisible="False" Visibility="Collapsed"><Rectangle.Fill><LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Color="#00090B17"/><GradientStop Offset="1" Color="#FF090B17"/></LinearGradientBrush></Rectangle.Fill></Rectangle>
  <Border Grid.Row="2" BorderBrush="#1A1E36" BorderThickness="0,1,0,0" Padding="32,0" Background="#0B0D1B">
   <Grid>
    <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
    <StackPanel VerticalAlignment="Center" MinWidth="92"><TextBlock Name="Real" Text="…" FontSize="22" FontWeight="Bold" Foreground="#5CE1F2"/><TextBlock Text="FPS previstos" Foreground="#8A92B2" FontSize="12"/></StackPanel>
    <StackPanel Grid.Column="1" VerticalAlignment="Center" Margin="14,0,0,0" MinWidth="122"><TextBlock Name="WithFG" Text="…" FontSize="18" FontWeight="SemiBold" Foreground="#FF7DB6" Margin="0,3,0,2"/><TextBlock Name="GenLabel" Text="Com quadros extras" Foreground="#8A92B2" FontSize="12"/></StackPanel>
    <Border Grid.Column="2" BorderBrush="#20253F" BorderThickness="1,0,0,0" Margin="20,18,16,18" Padding="20,0,0,0">
     <StackPanel VerticalAlignment="Center">
      <Button Name="HomeAdjust" Style="{StaticResource Link}" ToolTip="Abrir Ajustes"><TextBlock Name="HomeSummary" FontSize="14" FontWeight="SemiBold" TextTrimming="CharacterEllipsis"/></Button>
      <TextBlock Name="HomeLimits" TextTrimming="CharacterEllipsis" FontSize="12.5" Foreground="#A3AAC8" Margin="0,3,0,0"/>
      <TextBlock Name="Info" TextTrimming="CharacterEllipsis" FontSize="12" Margin="0,2,0,0"/>
      <TextBlock Name="Confidence" Visibility="Collapsed" Text="Consultando hardware e sessões locais…"/>
     </StackPanel>
    </Border>
    <StackPanel Grid.Column="3" Orientation="Horizontal" VerticalAlignment="Center">
     <Button Name="Reset" Content="Descartar" ToolTip="Descartar edições e reler as configurações salvas" Padding="16,0"/>
     <Button Name="Save" Margin="8,0,12,0" Content="Salvar" Padding="18,0"/>
     <Grid>
      <Border Name="PlayGlow" CornerRadius="12" Margin="6,8,6,0" Opacity=".5" IsHitTestVisible="False" Background="#FF2E8B"><Border.Effect><BlurEffect Radius="22"/></Border.Effect></Border>
      <Button Name="Play" Content="Jogar campanha   ›" MinWidth="206" Height="52" FontSize="16"><Button.Background><LinearGradientBrush StartPoint="0,0" EndPoint="1,1"><GradientStop Color="#FF3B7F"/><GradientStop Offset="1" Color="#C21FA0"/></LinearGradientBrush></Button.Background></Button>
     </Grid>
    </StackPanel>
   </Grid>
  </Border>
 </Grid>
</Grid></Viewbox>
</Window>
"@
$win=[Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $layout))
function Read-Art([string]$path){
    $image=[Windows.Media.Imaging.BitmapImage]::new()
    $image.BeginInit()
    $image.CacheOption='OnLoad'
    $image.UriSource=[uri]::new($path)
    $image.EndInit()
    $image.Freeze()
    return $image
}
$win.FindName('LogoBrush').ImageSource=Read-Art "$PSScriptRoot\logo.png"
$win.FindName('Tema').Source=Read-Art "$PSScriptRoot\tema.png"
$win.Icon=Read-Art "$PSScriptRoot\logo.ico"
if(!$Teste){
    try{
        Add-Type -Namespace DimasVodka -Name Frame -MemberDefinition '[System.Runtime.InteropServices.DllImport("dwmapi.dll")] public static extern int DwmSetWindowAttribute(System.IntPtr h,int a,ref int v,int s);'
        $win.Add_SourceInitialized({
            $handle=[Windows.Interop.WindowInteropHelper]::new($win).Handle
            foreach($pair in @(20,1),@(35,0x120807)){
                $value=[int]$pair[1]
                [void][DimasVodka.Frame]::DwmSetWindowAttribute($handle,$pair[0],[ref]$value,4)
            }
        })
    }catch{}
    $area=[Windows.SystemParameters]::WorkArea
    $factor=[Math]::Min(1.0,[Math]::Min(($area.Width-16)/1296,($area.Height-16)/759))
    $win.Width=1296*$factor
    $win.Height=759*$factor
}
$labels=@{
 FsrNativeS=@('Desligado   ·   Usar Qualidade','Permitir 1080p nativo   ·   Experimental')
 HudMeter=@('Desligado','Ligado')
 HudWarnings=@('Desligados','Ligados')
 HudTrip=@('Desligado','Ligado')
 HudRevs=@('Desligado','Ligado')
 HudSprint=@('Desligado','Ligado')
 HudHost=@('Automática','Alternativa')
 CoreSpread=@('Padrão   ·   Recomendado','Equilibrado   ·   Experimental','Mais FPS   ·   Experimental')
 EngineBuild=@('Motor padrão','Motor novo','GTA6 RP')
 FsrPacing=@('Padrão','Recuperar quadros   ·   Experimental')
 FsrVersion=@('Automática','Preferir FSR 4','Preferir FSR 3.1')
 PipelineMode=@('Padrão   ·   Antecipado','Sob demanda   ·   Experimental','Sob demanda com histórico   ·   Experimental','Seletivo   ·   Experimental')
 PadBackend=@('Automático','XInput')
 PadTouch=@('Completo','Só mapa','Dividido','Desligado')
 PadTriggers=@('Automático','Desligados')
 CardBudget=@(foreach($mb in $cardMiB){if($mb){"$($mb/1024) GiB"}else{'Automático   ·   Máximo da placa'}})
 StreamBudget=@(foreach($mb in $streamMiB){if($mb){"$($mb/1024) GiB"}else{'Automático'}})
 Resolution=@('3840 × 2160   ·   4K','2560 × 1440   ·   QHD','1920 × 1080   ·   Full HD','1280 × 720   ·   HD','1280 × 800','1664 × 936','1680 × 1050','1920 × 1200','2560 × 1600','3440 × 1440   ·   Ultrawide','3840 × 2400')
 Display=@('Padrão do jogo','Sem bordas','Janela')
 Frames=@('Sem limite','60 FPS','40 FPS','30 FPS','120 FPS','20 FPS')
 Scale=@('DLSS   ·   Qualidade','DLSS   ·   Equilibrado','DLSS   ·   Desempenho','DLAA   ·   Nativa','Padrão do jogo · TAAU','Manter ajustes do painel','AMD FSR · Qualidade','AMD FSR · Equilibrado','AMD FSR · Desempenho','AMD FSR · Nativo','DLSS · Ultra qualidade','DLSS · Ultra desempenho','FSR · Ultra qualidade','FSR · Ultra desempenho')
 Generation=@('DLSS Frame Generation   ·   2×','Desligada','Manter ajustes do painel','AMD FSR · 2×','DLSS · 3× (RTX 50)','DLSS · 4× (RTX 50)','NVIDIA primeiro  ·  2×')
}
$engine=$win.FindName("Engine")
$engine.ItemsSource=@('Padrão   ·   Recomendado','Tarefas automáticas   ·   Teste','Envio antecipado   ·   Teste')
$engine.SelectedIndex=0
$script:graphics=Get-GraphicsInfo $PSScriptRoot
$script:optionalGraphics=Get-OptionalGraphics $script:graphics.GPU.Name
$initialGraphics=Get-InitialGraphics $script:graphics.GPU.Name
$win.FindName('GuideGpu').Text=if($script:graphics.GPU.Name){$script:graphics.GPU.Name}else{'Placa de vídeo ainda sem identificação'}
$guideScale=switch($initialGraphics.Scale){0{'DLSS Qualidade'}6{'FSR Qualidade'}default{'TAAU'}}
$win.FindName('GuidePreset').Text="Series S   ·   1080p   ·   $guideScale   ·   40 FPS"
$support=Get-GraphicsSupport $script:graphics.GPU.Name
$nativePlan=Get-NativeFramePlan $script:graphics.GPU -FullCity
$win.FindName('NativeSpec').Text=$nativePlan.note
$win.FindName('GuideNativeSpec').Text=$nativePlan.note
foreach($id in 'GuideNative','NativeTest'){
    $win.FindName($id).ToolTip='Imagem, distância, pedestres e trânsito a 100%. Texturas completas, sem geração nem mods. O FSR nativo no Series S é experimental. Se faltar memória, use Ajustes → Perfis → Testar leve. Confira a medição em Desempenho.'
    $win.FindName($id).IsEnabled=[bool]$nativePlan.profile
}
$win.FindName('NativeLight').IsEnabled=[bool]$nativePlan.profile
$win.FindName('Sim3060Native').IsEnabled=$support.DLSS
$win.FindName('Sim3060FG').IsEnabled=($support.DLSS -and $support.FSRFG)
if(!$support.DLSS){
    $win.FindName('Sim3060Hint').Text='A simulação usa a GPU deste PC e requer uma RTX com DLSS.'
}elseif(!$support.FSRFG){
    $win.FindName('Sim3060Hint').Text='Simula só o orçamento de VRAM. Falta o componente de geração FSR.'
}
$win.FindName('GuideFG').Text=$support.Hint
$script:nvidiaGenerators=@(Get-NvidiaGenerators $support)
if($support.Generation -eq 1){
    $win.FindName('GuideUseFG').Visibility='Collapsed'
    $win.FindName('CityFG').IsEnabled=$false
    $win.FindName('GuideCityFG').Visibility='Collapsed'
    $win.FindName('GuideCityFGRow').Visibility='Collapsed'
    $win.FindName('CitySpec').Text='Confira os componentes em Desempenho → Placa e PC.'
}else{
    $fastCity=Get-CityFramePlan $script:graphics.GPU
    $win.FindName('CitySpec').Text=$fastCity.note+'   ·   Sem mods'
    $win.FindName('GuideCitySpec').Text=$fastCity.note
    $win.FindName('GuideCityFG').ToolTip=$fastCity.note+'   ·   Sem mods. Salve ou jogue para aplicar.'
    if($support.FSR -and $script:graphics.GPU.Name -match 'Radeon'){$win.FindName('GuideCityRow').Visibility='Visible'}
    $win.FindName('GuideUseFG').Content=if($support.Generation -eq 6){'Testar RTX 2×'}elseif($support.Generation -eq 0){'Testar DLSS 2×'}else{'Testar FSR 2×'}
}
if($support.AutoFG){
    $win.FindName('Generation').ToolTip='NVIDIA primeiro tenta DLSS-G 2×. Se o runtime recusar, o motor tenta FSR 2×. Só DLSS não usa FSR. Veja o resultado em Desempenho.'
    $win.FindName('GenerationTest').Content.Children[1].Text='NVIDIA primeiro  ·  2×'
}elseif($support.TrialFG){
    $win.FindName('Generation').ToolTip='DLSS-G é experimental nesta RTX. A disponibilidade depende do runtime.'
    $win.FindName('GenerationTest').Content.Children[1].Text='Só DLSS 2×  ·  teste'
}elseif($support.OlderRtx -and $support.DLSS -and $support.FSRFG){
    $win.FindName('Generation').ToolTip='Para gerar quadros nesta RTX, combine DLSS ou DLAA com FSR 2×. Em Desempenho, confira se o jogo gerou quadros extras.'
    $win.FindName('GenerationTest').Content.Children[1].Text='DLSS Qualidade  +  FSR 2×'
}
$win.FindName('GraphicsName').Text=$win.FindName('GuideGpu').Text
$win.FindName('GraphicsAMD').Text=$support.AMD
$win.FindName('GraphicsNVIDIA').Text=$support.NVIDIA
$win.FindName('GraphicsLatency').Text=$support.Latency
$win.FindName('GraphicsNeural').Text=if($script:optionalGraphics.neural_rendering){'Pronto e desligado.'}
    elseif(!(Get-NrModel $script:graphics.GPU.Name)){'Indisponível. Requer GeForce RTX 20 ou mais nova.'}
    else{'Opcional. Baixe em Recursos da placa.'}
function Read-MenuOptions {
    $o=Read-Options
    if((!(Test-Path $prefs) -or $script:profileInvalid) -and $initialGraphics){
        $o.Resolution=2
        $o.Frames=2
        $o.Scale=$initialGraphics.Scale
        $o.Generation=$initialGraphics.Generation
    }
    if($SemFG){$o.Generation=1}
    return $o
}
$choice=Read-MenuOptions
$win.FindName('AntiLag').IsEnabled=$support.AntiLag
if(!$support.AntiLag){
    $win.FindName('AntiLag').Opacity=0.52
    [Windows.Controls.ToolTipService]::SetShowOnDisabled($win.FindName('AntiLag'),$true)
    $win.FindName('AntiLag').ToolTip='Requer uma Radeon RX compatível. Veja Desempenho → Placa e PC.'
}
if(!(Test-Path $prefs)){
    $win.FindName('Record').IsChecked=$false
    $win.FindName('SkipMods').IsChecked=$true
}
if($Estabilidade){
    $keepEngine=$choice.EngineBuild
    $choice=Get-SessionPlan 'base' $script:graphics.GPU.Name
    $choice.EngineBuild=$keepEngine
    $script:scenario='base'
    $win.FindName('Record').IsChecked=$true
    $win.FindName('SkipMods').IsChecked=$true
    $script:restoreDefaults=$true
    $win.Title='Dimas Vodka | Teste de estabilidade'
}
foreach($k in $fields.Keys){
    $ctrl=$win.FindName($k)
    $ctrl.ItemsSource=$labels[$k]
    $ctrl.SelectedIndex=$choice[$k]
}
$brand=$win.FindName('Brand')
$brand.ItemsSource=@('NVIDIA   ·   DLSS','AMD   ·   FSR','Todas as opções')
$mapping=@{}
function Sync-FsrSelector {
    $index=$win.FindName('Scale').SelectedIndex
    $available=$index -ge 0 -and $mapping.Scale[$index] -in 6,7,8,9,12,13
    $span=if($available){1}else{3}
    [Windows.Controls.Grid]::SetColumnSpan($win.FindName('BrandRow'),$span)
    $win.FindName('FsrRow').Visibility=if($available){'Visible'}else{'Collapsed'}
}
$win.FindName('Scale').Add_SelectionChanged({Sync-FsrSelector})
function Show-GpuOptions([int]$index,[int]$scale,[int]$generation){
    switch($index){
        0 {$mapping.Scale=@(10,0,1,2,11,3,4);$mapping.Generation=$script:nvidiaGenerators}
        1 {$mapping.Scale=@(12,6,7,8,13,9,4);$mapping.Generation=@(3,1)}
        2 {$mapping.Scale=@(0..13);$mapping.Generation=@(0..6)}
    }
    foreach($k in 'Scale','Generation'){
        $ctrl=$win.FindName($k)
        $ctrl.ItemsSource=@(foreach($i in $mapping[$k]){
            if($k -eq 'Generation' -and $support.MultiTrial -and $i -in 4,5){"Testar DLSS   ·   $($i-1)×"}
            elseif($k -eq 'Generation' -and $support.OlderRtx -and $i -eq 0){'Só DLSS 2×  ·  experimental'}
            elseif($index -eq 0 -and $k -eq 'Generation' -and $i -eq 3 -and $support.OlderRtx){'FSR  ·  2× na GeForce RTX'}
            else{$labels[$k][$i]}
        })
        $id=if($k -eq 'Scale'){$scale}else{$generation}
        $ctrl.SelectedIndex=[array]::IndexOf($mapping[$k],[int]$id)
    }
    Sync-FsrSelector
}
function Sync-Brand {
    $b=2
    if($choice.Scale -in 0,1,2,3,10,11 -and $choice.Generation -in $script:nvidiaGenerators){$b=0}
    if($choice.Scale -in 6,7,8,9,12,13 -and $choice.Generation -in 1,3){$b=1}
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
    $date=Get-LastSave 0
    $win.FindName('SaveDate').Text="Último save da campanha    $date"
}
Refresh-Save
$seriesS=$win.FindName('SeriesS')
$seriesX=$win.FindName('SeriesX')
function Set-ConsoleChoice($options){
    if($options.ConsoleModel -eq 'series-x'){$seriesX.IsChecked=$true}else{$seriesS.IsChecked=$true}
}
function Get-ConsoleChoice {
    if($seriesX.IsChecked){return 'series-x'}
    return 'series-s'
}
Set-ConsoleChoice $choice
$win.FindName('Reset').Add_Click({$script:restoreDefaults=$false;$script:settingsStamp=Get-SettingsStamp;$savedOptions=Read-MenuOptions;Set-ConsoleChoice $savedOptions;foreach($k in $fields.Keys){$choice[$k]=$savedOptions[$k]};Sync-Brand;foreach($k in 'Resolution','Display','Frames','CardBudget','StreamBudget','PadBackend','PadTouch','PadTriggers','PipelineMode','FsrVersion','FsrPacing','FsrNativeS','CoreSpread','HudMeter','HudWarnings','HudTrip','HudRevs','HudSprint','HudHost','EngineBuild'){$win.FindName($k).SelectedIndex=$choice[$k]}})
function Update-OutputHint {
    $idx=$win.FindName('Scale').SelectedIndex
    $size=$win.FindName('Resolution').SelectedIndex
    $fsrS=$size -eq 2 -and $win.FindName('FsrNativeS').SelectedIndex -eq 1
    $native4k=$idx -ge 0 -and (($mapping.Scale[$idx] -eq 9 -and !$fsrS) -or ($mapping.Scale[$idx] -eq 3 -and $size -notin 1,2,3,4,5,6,7))
    $info=$win.FindName('Info')
    if($script:scenario -in 'sim3060','sim3060fg'){
       $info.Text='Simulação de 12 GB   ·   FPS da GPU instalada'
       $info.Foreground='#7DF4E4'
    }elseif($idx -ge 0 -and $mapping.Scale[$idx] -eq 9 -and $seriesS.IsChecked -and $fsrS){
       $info.Text='FSR nativo em 1080p   ·   Experimental'
       $info.Foreground='#7DF4E4'
    }elseif($native4k -and $seriesS.IsChecked){
       $info.Text='Series S usará Qualidade nesta combinação nativa.'
       $info.Foreground='#FFE09C'
    }else{
       $info.Text='Abra o painel com F4 ou F10'
       $info.Foreground='#A3AAC8'
    }
    $info.Visibility=if($info.Text -match '^Abra o painel'){'Collapsed'}else{'Visible'}
}
$seriesS.Add_Checked({Update-OutputHint})
$seriesX.Add_Checked({Update-OutputHint})
$win.FindName('Resolution').Add_SelectionChanged({Update-OutputHint})
$win.FindName('Scale').Add_SelectionChanged({Update-OutputHint})
$win.FindName('FsrNativeS').Add_SelectionChanged({Update-OutputHint})
Update-OutputHint

$inGame=[bool](Get-Process vodka -ErrorAction SilentlyContinue)
Set-DimasMouseControl $PSScriptRoot ([bool]$Teste) $inGame
if($inGame){
    $win.FindName('Play').Content='Feche o jogo para testar'
    $win.FindName('Play').IsEnabled=$false
    Update-OutputHint
}
function Select-GameFile {
    $picker=[Microsoft.Win32.OpenFileDialog]::new()
    $picker.Title='Abra a pasta Game\game e escolha o arquivo da campanha'
    $picker.Filter='Arquivo do jogo|game_scarlett_master.exe'
    if(!$picker.ShowDialog($win)){return $false}
    Save-GamePath $picker.FileName
    $win.FindName('BrowseGame').Content='Jogo localizado'
    return $true
}
$win.FindName('BrowseGame').IsEnabled=!$inGame
$win.FindName('BrowseGame').Add_Click({
    try{[void](Select-GameFile)}catch{[void][Windows.MessageBox]::Show($win,$_.Exception.Message,'Dimas Vodka')}
})
function Invoke-Options([bool]$saveOnly){
    $script:saveSucceeded=$false
    $saveLock=$null
    $updateLock=$null
    try{
        if($script:rtxTask.job){throw 'Aguarde o componente RTX ou cancele o download em Desempenho.'}
        if(!$saveOnly -and !$Teste){
            $script:titlePath=Read-GamePath
            if(![IO.File]::Exists($script:titlePath) -or [IO.Path]::GetFileName($script:titlePath) -ine 'game_scarlett_master.exe'){
                if(!(Select-GameFile)){return}
            }
        }
        $updateLock=Lock-Local $PSScriptRoot 'update'
        $saveLock=Lock-Local $PSScriptRoot
        if($script:settingsStamp -ne (Get-SettingsStamp)){throw 'Outra janela alterou as configurações. Clique em Descartar antes de salvar.'}
        $script:skipNativeMods=$script:onceClean -or [bool]$win.FindName("SkipMods").IsChecked
        $choice.ConsoleModel=Get-ConsoleChoice
        $choice.AntiLag=[bool]$win.FindName('AntiLag').IsChecked
        if($choice.AntiLag){$script:edits['reflex']='off'}
        $script:mode=1+$engine.SelectedIndex
        $script:record=[bool]$win.FindName("Record").IsChecked
        foreach($k in $fields.Keys){$choice[$k]=$win.FindName($k).SelectedIndex}
        $choice.Scale=$mapping.Scale[$choice.Scale]
        $choice.Generation=$mapping.Generation[$choice.Generation]
        if($choice.Scale -eq 4 -and $choice.Generation -in 0,3,4,5,6){throw "Escolha uma qualidade de imagem para usar geração de quadros."}
        if(Get-Process vodka -ErrorAction SilentlyContinue){throw 'Feche o jogo antes de aplicar os ajustes de abertura.'}
        if($choice.Scale -in 0,1,2,3 -and !(Test-Path "$runner\dlss\nvngx_dlss.dll")){throw 'DLSS indisponível neste PC. Escolha AMD FSR.'}
        if($choice.Generation -eq 0 -and !(Test-Path "$runner\streamline\nvngx_dlssg.dll")){throw 'Geração de quadros DLSS indisponível. Escolha FSR ou desligue a geração.'}
        Confirm-RequestedGraphics $choice
        if($saveOnly){
            if($script:modPlan.dirty){Test-ModPlan}
            $settings=Get-LaunchSettings $choice -BeforeInstall
            Save-LocalProfile $choice $settings
            $script:restoreDefaults=$false
            $script:modPlan.dirty=$false
            Update-ModNotice
            $script:edits.Clear()
            Read-Advanced
            if($ui.stage -eq 'Advanced'){Show-Options}
            $debounce.Stop()
            Update-Forecast
            $win.FindName('Save').Content='Salvo'
            $script:saveSucceeded=$true
        }else{
            [void](Start-Campaign $choice)
            $win.Close()
        }
    }catch{
        if($Teste){throw}
        [void][Windows.MessageBox]::Show($win,$_.Exception.Message,'Dimas Vodka')
    }finally{
        if($saveLock){$saveLock.Dispose()}
        if($updateLock){$updateLock.Dispose()}
    }
}
$win.FindName('Play').Add_Click({Invoke-Options $false})
$win.FindName('Save').Add_Click({Invoke-Options $true})
# Native WPF clocks keep the UI responsive while controls are in use.
$fillScale=$win.FindName('FillBar').RenderTransform
$motionButton=$win.FindName('Motion')
$percent=$win.FindName('Percent')
$introLabel=$win.FindName('IntroLabel')
$introBox=$win.FindName('IntroBox')
$motionState=@{Enabled=([Windows.SystemParameters]::ClientAreaAnimation -and ![IO.File]::Exists("$PSScriptRoot\sem-animacao.txt"));Active=$false}
$opacityProperty=[Windows.UIElement]::OpacityProperty
$xProperty=[Windows.Media.TranslateTransform]::XProperty
$yProperty=[Windows.Media.TranslateTransform]::YProperty
$scaleProperty=[Windows.Media.ScaleTransform]::ScaleXProperty
$textProperty=[Windows.Controls.TextBlock]::TextProperty
function Start-Loop($target,$property,[double[]]$points,[bool]$smooth=$false){
    $anim=[Windows.Media.Animation.DoubleAnimationUsingKeyFrames]::new()
    $anim.RepeatBehavior=[Windows.Media.Animation.RepeatBehavior]::Forever
    for($i=0;$i -lt $points.Length;$i+=2){
        $frame=[Windows.Media.Animation.SplineDoubleKeyFrame]::new()
        $frame.KeyTime=[Windows.Media.Animation.KeyTime]::FromTimeSpan([TimeSpan]::FromSeconds($points[$i]))
        $frame.Value=$points[$i+1]
        if($smooth){$frame.KeySpline=[Windows.Media.Animation.KeySpline]::new(.42,0,.58,1)}
        [void]$anim.KeyFrames.Add($frame)
    }
    $target.BeginAnimation($property,$anim)
}
function Show-Intro([bool]$animate){
    $fillScale.BeginAnimation($scaleProperty,$null)
    $percent.BeginAnimation($textProperty,$null)
    $introLabel.BeginAnimation($textProperty,$null)
    $introLabel.Text='PAINEL PRONTO'
    $percent.Text='100%'
    $fillScale.ScaleX=1
    $introBox.BeginAnimation($opacityProperty,$null)
    if(!$animate){return}
    $veil=[Windows.Media.Animation.DoubleAnimationUsingKeyFrames]::new()
    foreach($k in @(0,1),@(3.8,1),@(4.6,0)){[void]$veil.KeyFrames.Add([Windows.Media.Animation.LinearDoubleKeyFrame]::new($k[1],[Windows.Media.Animation.KeyTime]::FromTimeSpan([TimeSpan]::FromSeconds($k[0]))))}
    $introBox.BeginAnimation($opacityProperty,$veil)
    $label=[Windows.Media.Animation.StringAnimationUsingKeyFrames]::new()
    $counter=[Windows.Media.Animation.StringAnimationUsingKeyFrames]::new()
    $bar=[Windows.Media.Animation.DoubleAnimationUsingKeyFrames]::new()
    foreach($i in 0..100){
        $time=[Windows.Media.Animation.KeyTime]::FromTimeSpan([TimeSpan]::FromSeconds(3.6*($i/100)+.16))
        [void]$counter.KeyFrames.Add([Windows.Media.Animation.DiscreteStringKeyFrame]::new("$i%",$time))
        [void]$bar.KeyFrames.Add([Windows.Media.Animation.LinearDoubleKeyFrame]::new(($i/100),$time))
        if($i -in 0,100){
            $caption=if($i -eq 0){'INICIANDO PAINEL'}else{'PAINEL PRONTO'}
            [void]$label.KeyFrames.Add([Windows.Media.Animation.DiscreteStringKeyFrame]::new($caption,$time))
        }
    }
    $zero=[Windows.Media.Animation.KeyTime]::FromTimeSpan([TimeSpan]::Zero)
    foreach($a in $label,$counter,$bar){$a.KeyFrames[0].KeyTime=$zero}
    $percent.BeginAnimation($textProperty,$counter)
    $introLabel.BeginAnimation($textProperty,$label)
    $fillScale.BeginAnimation($scaleProperty,$bar)
}
function Set-Motion([bool]$on){
    if(!$on -and $driveState -and $driveState.playing){Close-Drive}
    $motionState.Active=$on
    $dust=$win.FindName('Dust')
    $dust.Children.Clear()
    $light=$win.FindName('Light')
    $glow=$win.FindName('Neon')
    $motionButton.Content=if($motionState.Enabled){'Ⅱ  Animação'}else{'▶  Animação'}
    if(!$on){
        $light.BeginAnimation($opacityProperty,$null)
        $win.FindName('PlayGlow').BeginAnimation($opacityProperty,$null)
        $glow.BeginAnimation($opacityProperty,$null)
        Show-Intro $false
        return
    }
    Start-Loop $win.FindName('PlayGlow') $opacityProperty @(0,.38,1.6,.78,3.2,.38) $true
    Start-Loop $light $opacityProperty @(0,.45,6,.8,12,.45) $true
    Start-Loop $glow $opacityProperty @(0,.2,2.6,.75,5.2,.2) $true
    $rand=[Random]::new(61)
    foreach($i in 1..23){
        $dot=[Windows.Shapes.Ellipse]::new()
        $dot.Height=$rand.Next(1,4)
        $dot.Width=$dot.Height
        $dot.Fill=if($i%2){[Windows.Media.Brushes]::Aqua}else{[Windows.Media.Brushes]::HotPink}
        [Windows.Controls.Canvas]::SetLeft($dot,$rand.Next(430,1060))
        [Windows.Controls.Canvas]::SetTop($dot,$rand.Next(60,300))
        $dot.RenderTransform=[Windows.Media.TranslateTransform]::new()
        [void]$dust.Children.Add($dot)
        $cycle=$rand.Next(4,14)
        Start-Loop $dot.RenderTransform $yProperty @(0,32,$cycle,-82)
        Start-Loop $dot.RenderTransform $xProperty @(0,0,$cycle,22)
        Start-Loop $dot $opacityProperty @(0,0,($cycle*.32),.78,($cycle*.75),.32,$cycle,0)
    }
    Show-Intro $true
}
$motionButton.Add_Click({
    $motionState.Enabled=!$motionState.Enabled
    Set-Motion $motionState.Enabled
    if(!$Teste){
        try{
            $motionPath=Get-LocalPath $PSScriptRoot 'sem-animacao.txt'
            if($motionState.Enabled){[IO.File]::Delete($motionPath)}else{Write-LocalText $motionPath '1'}
        }catch{$motionButton.ToolTip='A preferência de animação não pôde ser salva.'}
    }
})
$win.Add_StateChanged({
    if($win.WindowState -eq 'Minimized'){Set-Motion $false}
    elseif($motionState.Enabled -and !$motionState.Active){Set-Motion $true}
})
$win.FindName('Reset').Add_Click({Show-Intro $motionState.Active})

$win.FindName('Privacy').Add_Click({[void](Show-DiagnosticNotice Consultar $win)})
. "$PSScriptRoot\Personalizar.ps1"
. "$PSScriptRoot\ModsUI.ps1"
. "$PSScriptRoot\Perfis.ps1"
. "$PSScriptRoot\Conta.ps1"
. "$PSScriptRoot\AtualizacaoUI.ps1"
. "$PSScriptRoot\ContaUI.ps1"
. "$PSScriptRoot\Shaders.ps1"
Initialize-RtxOptions
Initialize-MfgOptions
Initialize-NrOptions
Initialize-ShaderControls
. "$PSScriptRoot\Controles.ps1"
. "$PSScriptRoot\RPUI.ps1"
. "$PSScriptRoot\Assistente.ps1"
if($Teste){
    foreach($model in 'series-x','series-s'){
        Set-ConsoleChoice @{ConsoleModel=$model}
        $probe=@{ConsoleModel=(Get-ConsoleChoice)}
        if((Get-RunArguments $probe) -cne ('run "'+$titlePath+'" --execute --console '+$model)){throw "Console: $model"}
    }
    Set-ConsoleChoice $choice
    'Xbox Series S e X OK'
    foreach($case in @(
        @('AMD Radeon RX 7600',6,1),
        @('NVIDIA GeForce RTX 4090',0,1),
        @('NVIDIA GeForce RTX 3060',0,1),
        @('Intel UHD',6,1)
    )){
        $preset=Get-InitialGraphics $case[0]
        if($preset.Scale -ne $case[1] -or $preset.Generation -ne $case[2]){throw "Perfil inicial incorreto para $($case[0])"}
    }
    'Perfis AMD, NVIDIA e fallback OK'
    if($Estabilidade){
        if($engine.SelectedIndex -ne 0 -or !$win.FindName('Record').IsChecked -or !$win.FindName('SkipMods').IsChecked -or
           $win.FindName('Resolution').SelectedIndex -ne 2 -or $win.FindName('Frames').SelectedIndex -ne 0 -or
           $mapping.Generation[$win.FindName('Generation').SelectedIndex] -ne 1 -or $mapping.Scale[$win.FindName('Scale').SelectedIndex] -ne 4 -or (Get-ConsoleChoice) -ne 'series-s'){throw 'Perfil divergente'}
        'Perfil OK'
    }
    $brand.SelectedIndex=1
    if($win.FindName("Scale").Items.Count -ne 7 -or $win.FindName("Generation").Items[0] -notlike "AMD*"){throw "AMD"}
    $brand.SelectedIndex=0
    if($win.FindName("Scale").Items.Count -ne 7 -or ($mapping.Generation -join ',') -ne ($script:nvidiaGenerators -join ',') -or (Get-FormProfile).Generation -ne 1){throw "NVIDIA"}
    $brand.SelectedIndex=2
    $win.ShowInTaskbar=$false
    $win.ShowActivated=$false
    $win.Opacity=0
    $win.Show()
    Set-Motion $false
    $win.Content.Child.Background=$win.Background
    $win.Measure([Windows.Size]::new(1296,759))
    $win.Arrange([Windows.Rect]::new(0,0,1296,759))
    $win.UpdateLayout()
    foreach($key in $fields.Keys){
        if($win.FindName($key).Items.Count -ne $fields[$key]){throw $key}
    }
    Sync-Brand
    $win.UpdateLayout()
    $bmp=[Windows.Media.Imaging.RenderTargetBitmap]::new(1296,759,96,96,[Windows.Media.PixelFormats]::Pbgra32)
    $bmp.Render($win.Content)
    $enc=[Windows.Media.Imaging.PngBitmapEncoder]::new()
    $enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp))
    $out=[IO.File]::Create("$PSScriptRoot\teste.png")
    try{$enc.Save($out)}finally{$out.Dispose()}

    $win.FindName('SaveDate').Text
    Open-Page 'Advanced'
    if($catalog.Count -ne 124 -or $options.Children.Count -lt 1){throw 'Catálogo de opções'}
    $category.SelectedIndex=1
    if($options.Children.Count -lt 1){throw 'Filtro de reinício'}
    Open-Page 'Pc'
    if(!$win.FindName('Real').Text){throw 'Previsão de desempenho'}
    Open-Page 'Home'
    Set-Motion $true
    if($win.FindName('Dust').Children.Count -ne 23){throw 'Animação indisponível'}
    Set-Motion $false
    if($percent.Text -ne '100%' -or $fillScale.ScaleX -ne 1){throw 'Pausa incompleta'}
    if($startup -eq 'opening'){Complete-LocalWrite $PSScriptRoot;$bootLock.Dispose()}
    $win.Close()
    return
}
$drive=$win.FindName('Drive')
$driveLayer=$win.FindName('DriveLayer')
$replay=$win.FindName('Replay')
$drivePath=Join-Path $PSScriptRoot 'NightDrive.mp4'
$driveState=@{playing=$false;ending=$false;started=$false}
$watchDrive=[Windows.Threading.DispatcherTimer]::new()
$watchDrive.Interval=[timespan]::FromSeconds(16)
$fadeDrive=[Windows.Threading.DispatcherTimer]::new()
$fadeDrive.Interval=[timespan]::FromMilliseconds(430)
function Set-DriveOpacity([double]$from,[double]$to){
    $anim=[Windows.Media.Animation.DoubleAnimation]::new($from,$to,[Windows.Duration]::new([timespan]::FromMilliseconds(400)))
    $driveLayer.BeginAnimation($opacityProperty,$anim)
}
function Close-Drive {
    $watchDrive.Stop()
    $fadeDrive.Stop()
    $driveState.playing=$false
    $driveState.ending=$false
    $driveLayer.Visibility='Collapsed'
    $driveLayer.BeginAnimation($opacityProperty,$null)
    $drive.Close()
    $replay.Content='▶  Rever abertura'
}
function Finish-Drive {
    if(!$driveState.playing -or $driveState.ending){return}
    $driveState.ending=$true
    $watchDrive.Stop()
    Show-Intro $false
    Set-DriveOpacity 1 0
    $fadeDrive.Start()
}
function Start-Drive {
    if($driveState.playing -or !(Test-Path -LiteralPath $drivePath)){return}
    $driveState.playing=$true
    $replay.Content='Pular  ›'
    $driveLayer.Opacity=0
    $driveLayer.Visibility='Visible'
    try{
        $drive.Source=[uri]::new($drivePath)
        $drive.Position=[timespan]::Zero
        $drive.Play()
        $watchDrive.Start()
    }catch{Close-Drive}
}
$drive.Add_MediaOpened({
    if($driveState.playing){Set-DriveOpacity 0 1}
})
$drive.Add_MediaEnded({Finish-Drive})
$drive.Add_MediaFailed({
    Close-Drive
    $replay.Visibility='Collapsed'
})
$watchDrive.Add_Tick({Close-Drive})
$fadeDrive.Add_Tick({Close-Drive})
$replay.Add_Click({
    if($driveState.playing){Finish-Drive}
    else{
        if(!$motionState.Enabled){$motionState.Enabled=$true;Set-Motion $true}
        Start-Drive
    }
})
if(!(Test-Path -LiteralPath $drivePath)){$replay.Visibility='Collapsed'}
$win.Add_Closed({Close-Drive})
$win.Add_ContentRendered({
    if($startup -eq 'opening' -and !$driveState.started){
        try{Complete-LocalWrite $PSScriptRoot}finally{$bootLock.Dispose()}
    }
    if(!$driveState.started){
        $driveState.started=$true
        Set-Motion $motionState.Enabled
        if([IO.File]::Exists("$PSScriptRoot\RP\voltar.json")){[void]$win.Dispatcher.BeginInvoke([Action]{Resume-MpCity})}
        elseif($motionState.Enabled){Start-Drive}
    }
})

# Aberto pelo Dimas Vodka Online: a pessoa já está na cidade, então a partida começa sem mostrar o painel.
if($Cidade){
    if($startup -eq 'opening'){try{Complete-LocalWrite $PSScriptRoot}finally{$bootLock.Dispose()}}
    if(!(Get-MpRoom $PSScriptRoot)){return}
    $win.FindName('EngineBuild').SelectedIndex=2
    Invoke-Options $false
    if(!(Get-Process vodka -ErrorAction SilentlyContinue)){Set-MpReady $PSScriptRoot 0}
    return
}
[void]$win.ShowDialog()
