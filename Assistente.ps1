# Primeira abertura: confere o PC, prepara os ajustes e deixa só uma escolha.
[xml]$setupLayout=@'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="Dimas Vodka · Primeira vez" Width="776" SizeToContent="Height" ResizeMode="NoResize" WindowStartupLocation="CenterOwner" Background="#090B17" Foreground="#F5F2FF" FontFamily="Segoe UI" ShowInTaskbar="False">
<Window.Resources>
 <Style TargetType="Button"><Setter Property="Foreground" Value="#F5F2FF"/><Setter Property="Background" Value="#1C2140"/><Setter Property="BorderBrush" Value="#30365C"/><Setter Property="BorderThickness" Value="1"/><Setter Property="FontSize" Value="14"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Height" Value="42"/><Setter Property="Padding" Value="20,0"/><Setter Property="Cursor" Value="Hand"/>
  <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border Name="B" CornerRadius="9" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}" VerticalAlignment="Center"/></Border>
   <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Opacity" Value=".88"/></Trigger><Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="B" Property="BorderBrush" Value="#FFFFFF"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter TargetName="B" Property="Opacity" Value=".4"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter>
 </Style>
 <Style TargetType="CheckBox"><Setter Property="Foreground" Value="#D5DAF0"/><Setter Property="FontSize" Value="14"/><Setter Property="VerticalContentAlignment" Value="Center"/><Setter Property="Margin" Value="0,5,18,5"/></Style>
</Window.Resources>
<ScrollViewer VerticalScrollBarVisibility="Auto"><StackPanel Margin="32,26,32,26">
 <TextBlock Text="Tudo pronto em um clique" FontSize="28" FontWeight="Bold"/>
 <TextBlock Name="Lead" FontSize="14.5" Foreground="#A3AAC8" TextWrapping="Wrap" Margin="0,6,0,18" Text="Já conferi este PC e escolhi ajustes seguros para começar. Você muda quando quiser em Ajustes."/>
 <Border Background="#111428" BorderBrush="#20253F" BorderThickness="1" CornerRadius="12" Padding="18,14"><StackPanel>
  <TextBlock Name="CardLine" FontSize="14.5" TextWrapping="Wrap"/>
  <TextBlock Name="PartsLine" FontSize="14.5" TextWrapping="Wrap" Margin="0,9,0,0"/>
  <DockPanel Margin="0,9,0,0"><Button Name="Find" DockPanel.Dock="Right" Content="Localizar jogo" Height="32" FontSize="13" Padding="14,0"/><TextBlock Name="GameLine" FontSize="14.5" TextWrapping="Wrap" VerticalAlignment="Center"/></DockPanel>
 </StackPanel></Border>
 <TextBlock Text="O que você quer jogar?" FontSize="16" FontWeight="SemiBold" Margin="0,20,0,10"/>
 <UniformGrid Columns="2">
  <Button Name="PickRp" Height="104" Margin="0,0,6,0" HorizontalContentAlignment="Left" BorderThickness="2"><StackPanel Width="300"><TextBlock Text="GTA6 RP" FontSize="18" FontWeight="Bold" Foreground="#FFB02E"/><TextBlock Text="Viva como um cidadão: documento, emprego, fome e contas. O jogo ensina os primeiros passos." FontSize="13" FontWeight="Normal" Foreground="#C3C9E2" TextWrapping="Wrap" Margin="0,5,0,0"/></StackPanel></Button>
  <Button Name="PickStory" Height="104" Margin="6,0,0,0" HorizontalContentAlignment="Left" BorderThickness="2"><StackPanel Width="300"><TextBlock Text="Campanha" FontSize="18" FontWeight="Bold" Foreground="#5CE1F2"/><TextBlock Text="A história do jogo, com velocímetro, gasolina e avisos do carro na tela." FontSize="13" FontWeight="Normal" Foreground="#C3C9E2" TextWrapping="Wrap" Margin="0,5,0,0"/></StackPanel></Button>
 </UniformGrid>
 <TextBlock Name="Hint" FontSize="13.5" Foreground="#A3AAC8" TextWrapping="Wrap" MinHeight="38" Margin="0,12,0,0"/>
 <DockPanel Margin="0,14,0,0" LastChildFill="False"><Button Name="Go" DockPanel.Dock="Right" Content="Jogar agora   ›" IsDefault="True" Height="48" FontSize="16" Padding="30,0" BorderThickness="0"><Button.Background><LinearGradientBrush StartPoint="0,0" EndPoint="1,0"><GradientStop Color="#FF2E8B"/><GradientStop Offset="1" Color="#C224A8"/></LinearGradientBrush></Button.Background></Button><Button Name="Later" IsCancel="True" Content="Só ver o painel" Height="48"/></DockPanel>
</StackPanel></ScrollViewer></Window>
'@
$setupMark='.dimas-assistente'
$hudExtras='HudMeter','HudWarnings','HudTrip','HudRevs','HudSprint'
# Quem já jogou por este painel não precisa do assistente.
function Test-SetupNeeded([string]$base){
    return ![IO.File]::Exists((Get-LocalPath $base $setupMark)) -and !(Get-SessionId $base)
}
function Find-GameFile($roots=$null){
    if($null -eq $roots){$roots=@([IO.DriveInfo]::GetDrives()|Where-Object {$_.DriveType -eq 'Fixed' -and $_.IsReady}|ForEach-Object {$_.RootDirectory.FullName})}
    $tail='Game\game\game_scarlett_master.exe'
    foreach($root in $roots){
        # A raiz, as pastas dela e um nível abaixo. Mais fundo que isso demora.
        $level=@($root)
        foreach($depth in 0..2){
            foreach($dir in $level){$file=Join-Path $dir $tail;if([IO.File]::Exists($file)){return $file}}
            if($depth -eq 2){break}
            $next=[Collections.Generic.List[string]]::new()
            foreach($dir in $level){
                if([IO.Path]::GetFileName($dir) -in 'Windows','ProgramData','$Recycle.Bin','System Volume Information'){continue}
                try{foreach($d in [IO.Directory]::EnumerateDirectories($dir)){$next.Add($d)}}catch{}
            }
            $level=$next
        }
    }
}
function Set-HudExtras([bool]$on){
    foreach($id in $hudExtras){$win.FindName($id).SelectedIndex=if($on){1}else{0}}
}
function Update-Setup {
    $w=$script:setup.win
    $gpu=[string]$script:graphics.GPU.Name
    $ok=[string][char]0x2713;$bad='!'
    $w.FindName('CardLine').Text=if($gpu){"$ok   $gpu. "+$(if((Get-DefaultEngine $gpu) -eq 0){'Vou usar o motor novo.'}else{'Na campanha, vou usar o motor antigo, o mais testado nesta marca.'})}else{"$bad   Não reconheci a placa de vídeo. Vou usar ajustes leves."}
    $rp=Get-RpStatus $PSScriptRoot
    $w.FindName('PartsLine').Text=if($rp.engine -and $rp.parts){"$ok   Motor e mods instalados."}elseif($rp.partsNote){"$bad   $($rp.partsNote)"}else{"$bad   Falta o motor novo. Reinstale a beta."}
    $path=Read-GamePath
    $found=[IO.File]::Exists($path) -and [IO.Path]::GetFileName($path) -ieq 'game_scarlett_master.exe'
    $w.FindName('GameLine').Text=if($found){"$ok   Jogo encontrado."}else{"$bad   Não achei o jogo. Aponte o arquivo game_scarlett_master.exe, na pasta Game\game."}
    $w.FindName('Find').Visibility=if($found){'Collapsed'}else{'Visible'}
    $canRp=$rp.engine -and $rp.parts
    $w.FindName('PickRp').IsEnabled=$canRp
    if(!$canRp -and $script:setup.pick -eq 'rp'){$script:setup.pick='story'}
    foreach($pair in @('PickRp','rp','#FFB02E'),@('PickStory','story','#5CE1F2')){
        $on=$script:setup.pick -ceq $pair[1]
        $w.FindName($pair[0]).BorderBrush=if($on){$pair[2]}else{'#30365C'}
        $w.FindName($pair[0]).Background=if($on){'#1B2342'}else{'#111428'}
    }
    $w.FindName('Hint').Text=if($script:setup.pick -eq 'rp'){
        if($rp.own -or $rp.campaign){'O progresso do RP fica separado da campanha. Na primeira vez, o jogo mostra na tela o que fazer: comece apertando F3. Se a abertura do jogo parar em uma tela escura, aperte Enter.'}
        else{'Este PC não tem save: o RP abre no começo da história. Os passos do RP aparecem quando você estiver livre na cidade.'}
    }else{'Os mods do carro ficam ligados. Desligue quando quiser em Mods, Painel do carro.'}
    $w.FindName('Go').IsEnabled=$found
}
function New-SetupWindow {
    $w=[Windows.Markup.XamlReader]::Load([Xml.XmlNodeReader]::new($setupLayout))
    $script:setup=@{win=$w;pick='rp';play=$false}
    $w.Icon=$win.Icon
    $w.MaxHeight=[math]::Max(300,[Windows.SystemParameters]::WorkArea.Height-16)
    $w.FindName('PickRp').Add_Click({$script:setup.pick='rp';Update-Setup})
    $w.FindName('PickStory').Add_Click({$script:setup.pick='story';Update-Setup})
    $w.FindName('Find').Add_Click({
        try{[void](Select-GameFile)}catch{[void][Windows.MessageBox]::Show($script:setup.win,$_.Exception.Message,'Dimas Vodka')}
        Update-Setup
    })
    $w.FindName('Go').Add_Click({$script:setup.play=$true;$script:setup.win.Close()})
    Update-Setup
    return $w
}
# Leva a escolha para o painel. Os seletores continuam sendo a única fonte das opções.
function Set-SetupChoice([string]$pick){
    Invoke-ProfileAction 'recommended'
    # A escolha do modo faz parte do perfil: não vira um ajuste personalizado.
    $ui.settingProfile=$true
    try{
        $win.FindName('EngineBuild').SelectedIndex=if($pick -eq 'rp'){2}else{Get-DefaultEngine $script:graphics.GPU.Name}
        Set-HudExtras ($pick -ne 'rp' -and $win.FindName('EngineBuild').SelectedIndex -eq 0)
    }finally{$ui.settingProfile=$false}
    Open-Page 'Home'
    Update-Home
}
function Show-Setup {
    if(!(Read-GamePath)){try{$file=Find-GameFile;if($file){Save-GamePath $file}}catch{}}
    $w=New-SetupWindow
    $w.Owner=$win
    [void]$w.ShowDialog()
    if(!$Teste){try{Write-LocalText (Get-LocalPath $PSScriptRoot $setupMark) $appVersion}catch{}}
    if($script:setup.play){
        Set-SetupChoice $script:setup.pick
        Invoke-Options $false
    }
}
$win.FindName('SetupAgain').Add_Click({
    try{Show-Setup}catch{[void][Windows.MessageBox]::Show($win,$_.Exception.Message,'Dimas Vodka')}
})
$win.FindName('HudAll').Add_Click({Set-HudExtras $true})
$win.FindName('HudNone').Add_Click({Set-HudExtras $false})
$win.FindName('TestFile').Add_Click({Start-SessionReport $PSScriptRoot (Get-SessionId $PSScriptRoot)})
$win.FindName('TestFile').IsEnabled=!$inGame -and [bool](Get-SessionId $PSScriptRoot)
# Aberto pela janela de fim de partida, depois de uma falha.
function Set-SafeReopen([bool]$rp){
    if($rp){
        Invoke-ProfileAction 'recommended'
        $win.FindName('EngineBuild').SelectedIndex=2
        $win.FindName('Display').SelectedIndex=2
    }else{Invoke-ProfileAction 'safe'}
    Open-Page 'Home'
    Update-Home
    $win.FindName('EngineNote').Text='Ajustes seguros prontos: 1080p, em janela. Clique em '+$(if($rp){'Jogar GTA6 RP'}else{'Jogar campanha'})+' para tentar de novo.'
}
if(!$Teste){
    if($Seguro){$win.Add_ContentRendered({if(!$script:reopened){$script:reopened=$true;Set-SafeReopen $Rp}})}
    elseif(!$inGame -and (Test-SetupNeeded $PSScriptRoot)){
        $win.Add_ContentRendered({
            if($script:setupShown){return}
            $script:setupShown=$true
            [void]$win.Dispatcher.BeginInvoke([Windows.Threading.DispatcherPriority]::ApplicationIdle,[action]{
                try{Show-Setup}catch{[void][Windows.MessageBox]::Show($win,$_.Exception.Message,'Dimas Vodka')}
            })
        })
    }
}
