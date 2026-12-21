param([ValidateSet('Instalar','Abrir','Consultar')][string]$MostrarAviso)
# O marcador diz apenas qual texto já foi exibido nesta instalação.
# Nunca contém data, nome de usuário, informações do computador ou do jogo.
function Test-DiagnosticNotice([string]$base){
    try{
        $file=[IO.FileInfo]::new((Join-Path $base '.dimas-aviso'))
        return $file.Exists -and !($file.Attributes -band [IO.FileAttributes]::ReparsePoint) -and $file.Length -eq 2 -and [IO.File]::ReadAllText($file.FullName) -ceq 'v1'
    }catch{return $false}
}
function Save-DiagnosticNotice([string]$base){
    $marker=Join-Path $base '.dimas-aviso'
    $new=$marker+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
    try{
        $stream=[IO.File]::Open($new,'CreateNew','Write','None')
        try{$stream.Write([Text.Encoding]::ASCII.GetBytes('v1'),0,2);$stream.Flush($true)}finally{$stream.Dispose()}
        if([IO.File]::Exists($marker)){
            if([IO.File]::GetAttributes($marker) -band [IO.FileAttributes]::ReparsePoint){throw 'Redirecionamento'}
            [IO.File]::Replace($new,$marker,[NullString]::Value)
        }else{[IO.File]::Move($new,$marker)}
    }
    catch{Write-Warning 'Não foi possível salvar a confirmação local. O aviso aparecerá novamente.'}
    finally{if([IO.File]::Exists($new)){[IO.File]::Delete($new)}}
}
function New-DiagnosticNotice([ValidateSet('Instalar','Abrir','Consultar')][string]$mode){
    Add-Type -AssemblyName PresentationFramework
    [xml]$view=@'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
    Title="Dimas Vodka • Diagnóstico e privacidade" Width="594" Height="594" WindowStartupLocation="CenterScreen"
    ResizeMode="NoResize" Background="#100D1C" Foreground="#F5F2FF" FontFamily="Segoe UI" UseLayoutRounding="True">
 <Window.Resources>
  <Style x:Key="Label" TargetType="TextBlock">
   <Setter Property="FontWeight" Value="SemiBold"/><Setter Property="FontSize" Value="16"/>
   <Setter Property="Margin" Value="0,13,0,4"/>
  </Style>
  <Style x:Key="Body" TargetType="TextBlock">
   <Setter Property="TextWrapping" Value="Wrap"/><Setter Property="LineHeight" Value="20"/>
   <Setter Property="FontSize" Value="14"/><Setter Property="Foreground" Value="#D5D3E7"/>
  </Style>
  <Style TargetType="Button">
   <Setter Property="FontSize" Value="14"/><Setter Property="FontWeight" Value="SemiBold"/>
   <Setter Property="MinWidth" Value="90"/><Setter Property="Height" Value="37"/>
   <Setter Property="Padding" Value="16,0"/><Setter Property="Cursor" Value="Hand"/>
   <Setter Property="Template">
    <Setter.Value>
     <ControlTemplate TargetType="Button">
      <Border Name="Fill" Background="{TemplateBinding Background}" CornerRadius="6" BorderThickness="2" BorderBrush="Transparent" Padding="{TemplateBinding Padding}">
       <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
      </Border>
      <ControlTemplate.Triggers>
       <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Fill" Property="Opacity" Value="0.86"/></Trigger>
       <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Fill" Property="BorderBrush" Value="#FF80AD"/></Trigger>
      </ControlTemplate.Triggers>
     </ControlTemplate>
    </Setter.Value>
   </Setter>
  </Style>
 </Window.Resources>
 <Grid Background="#100D1C">
  <Grid.RowDefinitions><RowDefinition Height="4"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
  <Border>
   <Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="1,0"><GradientStop Color="#FF478B" Offset="0"/><GradientStop Color="#945CFF" Offset=".6"/><GradientStop Color="#46E5DB" Offset="1"/></LinearGradientBrush></Border.Background>
  </Border>
  <ScrollViewer Name="NoticeScroll" Grid.Row="1" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Padding="26,18,26,14">
   <StackPanel>
    <TextBlock Name="Context" Foreground="#73EAE1" FontSize="12" FontWeight="Bold"/>
    <TextBlock Text="Coleta de dados de diagnóstico" FontSize="25" FontWeight="SemiBold" Margin="0,4,0,6" TextWrapping="Wrap"/>
    <TextBlock Name="Purpose" Style="{StaticResource Body}"/>
    <TextBlock Style="{StaticResource Label}" Text="O que fica neste PC"/>
    <TextBlock Style="{StaticResource Body}" Name="LocalData" Text="O painel consulta o hardware para sugerir ajustes. Os registros locais podem incluir informações da placa e da memória, opções gráficas, FPS, erros, caminhos de arquivos e seu nome de usuário do Windows."/>
    <TextBlock Style="{StaticResource Body}" Name="TraceOption" Margin="0,6,0,0"><Run Text="Para desativar o registro opcional dos tempos de cada quadro, desmarque "/><Run FontWeight="SemiBold" Foreground="#FFFFFE" Text="Geral → Registrar tempos de quadro"/><Run Text="."/></TextBlock>
    <TextBlock Style="{StaticResource Label}" Text="Quando o painel usa a internet"/>
    <TextBlock Style="{StaticResource Body}" Name="Network" Text="Ao abrir, o painel busca atualizações no GitHub. Ao consultar ou baixar arquivos, o GitHub recebe o IP da sua conexão."/>
    <Border Background="#192633" CornerRadius="8" Padding="13,10" Margin="0,14,0,0">
     <StackPanel>
      <TextBlock Name="NoUpload" Foreground="#73EAE1" FontWeight="SemiBold" FontSize="15" TextWrapping="Wrap" Text="O painel não envia diagnósticos automaticamente."/>
      <TextBlock Name="Sharing" Style="{StaticResource Body}" Margin="0,3,0,0"><Run Text="O arquivo "/><Run FontWeight="SemiBold" Text="Resumo.cmd"/><Run Text=" na pasta da instalação gera um resumo local. Revise o conteúdo e compartilhe só se quiser."/></TextBlock>
     </StackPanel>
    </Border>
    <TextBlock Name="Where" Style="{StaticResource Body}" Margin="0,13,0,0" Text="Na pasta da instalação, os registros ficam em resultados, jogo.log, saida.log e painel.log. Gerar o resumo não apaga esses arquivos. Mods de terceiros podem ter práticas próprias."/>
   </StackPanel>
  </ScrollViewer>
  <Border Grid.Row="2" BorderBrush="#32283F" BorderThickness="0,1,0,0" Background="#181326" Padding="24,13">
   <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
    <Button Name="Back" IsCancel="True" Foreground="#F5F2FF" Background="#31283F" Margin="0,0,10,0"/>
    <Button Name="Forward" IsDefault="True" Foreground="#0E1E28" Background="#6CE7DE"/>
   </StackPanel>
  </Border>
 </Grid>
</Window>
'@
    $dialog=[Windows.Markup.XamlReader]::Load([Xml.XmlNodeReader]::new($view))
    $context=$dialog.FindName('Context')
    $purpose=$dialog.FindName('Purpose')
    $back=$dialog.FindName('Back')
    $forward=$dialog.FindName('Forward')
    $context.Text='DIMAS VODKA    •    CANAL PRINCIPAL'
    if($mode -eq 'Instalar'){
        $context.Text+='    /    INSTALAÇÃO'
        $purpose.Text='Um só instalador para AMD e NVIDIA. Você precisa ter o jogo neste PC. Feche o jogo antes de continuar.'
        $back.Content='Cancelar'
        $forward.Content='Instalar ou atualizar'
    }elseif($mode -eq 'Abrir'){
        $context.Text+='    /    ANTES DE ABRIR'
        $purpose.Text='Este aviso também vale para quem já usava o painel. Você pode consultá-lo de novo em Meu PC → Privacidade.'
        $back.Content='Sair'
        $forward.Content='Abrir painel'
    }else{
        $dialog.Height=648
        $purpose.Text='O diagnóstico ajuda a entender como o jogo roda neste computador.'
        $back.Visibility='Collapsed'
        $forward.Content='Fechar'
    }
    if($mode -ne 'Consultar'){$dialog.FindName('Where').Visibility='Collapsed'}
    $dialog.MaxHeight=[math]::Max(200,[Windows.SystemParameters]::WorkArea.Height-16)
    $dialog.MaxWidth=[math]::Max(290,[Windows.SystemParameters]::WorkArea.Width-16)
    $forward.Add_Click({[Windows.Window]::GetWindow($this).DialogResult=$true})
    return $dialog
}
function Show-DiagnosticNotice([ValidateSet('Instalar','Abrir','Consultar')][string]$mode,$owner=$null){
    # A migração a partir do canal principal pode chegar em um runspace MTA.
    if([Threading.Thread]::CurrentThread.GetApartmentState() -ne 'STA'){
        $space=[runspacefactory]::CreateRunspace()
        $job=[PowerShell]::Create()
        try{
            $space.ApartmentState='STA'
            $space.ThreadOptions='ReuseThread'
            $space.Open()
            $job.Runspace=$space
            [void]$job.AddCommand($MyInvocation.MyCommand.ScriptBlock.File).AddParameter('MostrarAviso',$mode)
            $answer=$job.Invoke()
            if($job.HadErrors -or $answer.Count -ne 1){throw 'Não foi possível abrir o aviso de diagnóstico.'}
            return $answer[0] -eq $true
        }finally{$job.Dispose();$space.Dispose()}
    }
    $dialog=New-DiagnosticNotice $mode
    if($owner){
        $dialog.Owner=$owner
        $dialog.WindowStartupLocation='CenterOwner'
    }
    return $dialog.ShowDialog() -eq $true
}
if($MostrarAviso){Show-DiagnosticNotice $MostrarAviso}
