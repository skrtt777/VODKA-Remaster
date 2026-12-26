# Janela do GTA6 RP: guia, teste de teclas, estado das peças e cópias do progresso.
$script:rpUi=@{win=$null;page='';keys=@{};pads=@{};hit=@{};timer=$null;play=$false}
$rpPages=[ordered]@{
    Start=@('Começar',0xE768,'Quatro passos até a sua primeira entrega.')
    Friends=@('Jogar com amigos',0xE716,'Cada um com seu personagem, igual na tela de todos. O servidor guarda o progresso.')
    Citizen=@('Painel do cidadão',0xE77B,'Aperte F3 no jogo. O jogo continua, mas a câmera fica parada.')
    Hotkeys=@('Teclas',0xE765,'Aperte cada tecla aqui para conferir se o seu teclado envia o comando.')
    Street=@('Na rua',0xE804,'O que muda no volante e no mapa.')
    Maker=@('Criador',0xE710,'Carros, pessoas e objetos do jogo, para testar e brincar.')
    Progress=@('Progresso',0xE81C,'O RP tem save próprio. Sua campanha normal não muda.')
}
$rpKeyGroups=@(
    @('A qualquer hora','Left',@(
        @(0x72,'F3','Abre e fecha o painel do cidadão'),
        @(0x73,'F4','Ajustes de imagem do Dimas Vodka'),
        @(0x74,'F5','Criador de carros, pessoas e objetos'),
        @(0x75,'F6','Solta ou prende o mouse'),
        @(0x76,'F7','Primeira pessoa'),
        @(0x79,'F10','Menu do motor'))),
    @('No carro','Left',@(
        @(0xBC,',','Seta para a esquerda'),
        @(0xBE,'.','Seta para a direita'),
        @(0x4D,'M','Pisca-alerta'))),
    @('Com o painel F3 aberto','Right',@(
        @(0x51,'Q','Aba anterior'),
        @(0x45,'E','Próxima aba'),
        @(0x26,'↑ ↓ ← →','Movem a seleção'),
        @(0x0D,'Enter','Escolhe'),
        @(0x46,'F','Joga o item fora, na mochila'),
        @(0x08,'Backspace','Volta e fecha')))
)
$rpPadGroup=@(
    @(0x300,'LB / RB','Trocam de aba'),
    @(0x000F,'Direcional','Move a seleção'),
    @(0x1000,'A','Escolhe'),
    @(0x8000,'Y','Joga o item fora'),
    @(0x2000,'B','Volta e fecha')
)
$rpCitizen=@(
    @(0xE80F,'Início','Nome e RG, fome, sede e o botão que salva o jogo.'),
    @(0xE7B8,'Mochila','Leva até 10 kg. Escolha um item para comer, beber ou jogar fora.'),
    @(0xE719,'Pedir comida','Paga o preço mais $ 5 de taxa. O pedido chega em menos de 1 minuto.'),
    @(0xE821,'Trabalho','Vire Entregador e bata o ponto. Entrega rápida rende gorjeta.'),
    @(0xE8C7,'Contas','Chegam a cada 45 minutos. Pague em até 20 minutos ou leve 10% de multa.'),
    @(0xE804,'Veículo','Tanque, motor e lataria. Também liga o pisca-alerta e pede um galão.'),
    @(0xE717,'Emergência','Chame polícia, ambulância ou bombeiros. O 911 também está nos contatos do celular.')
)
$rpStreet=@(
    @(0xEC4A,'Velocímetro completo','Velocidade, marcha, giro, gasolina e saúde do motor aparecem sozinhos ao dirigir.'),
    @(0xE7BA,'Avisos','A tela avisa com 15% de gasolina ou com o motor em 65%.'),
    @(0xE72A,'Setas e pisca-alerta','A seta desliga depois da curva. O alerta fica até você apertar M de novo.'),
    @(0xE945,'Gasolina de verdade','O tanque esvazia. Vá a um posto ou peça um galão por $ 60, que enche 30%.'),
    @(0xE916,'0 a 100 e hodômetro','Segure o freio de mão, acelere e solte. O hodômetro mostra a autonomia.'),
    @(0xEB51,'Fome e sede','A sede acaba em 35 minutos e a fome em 50. Sem comer nem beber, a saúde cai.'),
    @(0xE730,'Polícia e ficha','Fugir: $ 60 por estrela. Prisão: fiança e ficha. Limpar a ficha: $ 500.'),
    @(0xE95E,'Ambulância e hospital','Ambulância: $ 90. Hospital, se desmaiar: $ 180. Tudo vai para Contas.')
)
$rpMaker=@(
    @('F5','Abre e fecha'),@('↑ ↓ ← →','Escolhem categoria e modelo'),@('Letras','Buscam pelo nome ou ID'),@('Enter','Cria na sua frente'),
    @('F6','Marca como favorito'),@('Delete','Apaga o último criado'),@('PgUp / PgDn','Pulam uma página'),@('Esc','Fecha')
)
[xml]$rpLayout=@'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
    Title="Dimas Vodka · GTA6 RP" Width="1056" Height="699" ResizeMode="CanMinimize" WindowStartupLocation="CenterOwner"
    Background="#090B17" Foreground="#F2F5FC" FontFamily="Segoe UI" UseLayoutRounding="True">
 <Window.Resources>
  <Style TargetType="TextBlock"><Setter Property="Foreground" Value="#F2F5FC"/></Style>
  <Style x:Key="Rail" TargetType="Button">
   <Setter Property="Height" Value="44"/><Setter Property="Margin" Value="12,0,12,4"/><Setter Property="Background" Value="Transparent"/><Setter Property="Foreground" Value="#A3AAC8"/><Setter Property="Cursor" Value="Hand"/><Setter Property="FocusVisualStyle" Value="{x:Null}"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
    <Grid Background="Transparent">
     <Border CornerRadius="10" Background="{TemplateBinding Background}"/><Border Name="Over" CornerRadius="10" Background="#FFFFFF" Opacity="0"/>
     <StackPanel Orientation="Horizontal" Margin="14,0" VerticalAlignment="Center">
      <TextBlock Text="{TemplateBinding Tag}" FontFamily="Segoe MDL2 Assets" FontSize="16" Width="30" VerticalAlignment="Center" Foreground="{TemplateBinding Foreground}"/>
      <TextBlock Text="{TemplateBinding Content}" FontSize="14.5" FontWeight="SemiBold" VerticalAlignment="Center" Foreground="{TemplateBinding Foreground}"/>
     </StackPanel>
    </Grid>
    <ControlTemplate.Triggers>
     <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Over" Property="Opacity" Value=".07"/></Trigger>
     <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Over" Property="BorderBrush" Value="#FFFFFF"/><Setter TargetName="Over" Property="BorderThickness" Value="1"/><Setter TargetName="Over" Property="Opacity" Value=".16"/></Trigger>
    </ControlTemplate.Triggers>
   </ControlTemplate></Setter.Value></Setter>
  </Style>
 </Window.Resources>
 <Viewbox Stretch="Uniform">
 <Grid Width="1040" Height="660" Background="#090B17">
  <Grid.ColumnDefinitions><ColumnDefinition Width="236"/><ColumnDefinition/></Grid.ColumnDefinitions>
  <Border Background="#070812" BorderBrush="#1A1E36" BorderThickness="0,0,1,0">
   <DockPanel LastChildFill="False">
    <Border DockPanel.Dock="Top" Height="3"><Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="1,0"><GradientStop Color="#FFB02E"/><GradientStop Offset="1" Color="#FF1584"/></LinearGradientBrush></Border.Background></Border>
    <StackPanel DockPanel.Dock="Top" Margin="26,24,20,22">
     <TextBlock Text="GTA6 RP" FontSize="29" FontWeight="Black"/>
     <TextBlock Text="Uma vida em Leonida, só sua" FontSize="13" Foreground="#A3AAC8" Margin="0,2,0,0"/>
    </StackPanel>
    <StackPanel Name="Rail" DockPanel.Dock="Top"/>
    <Border DockPanel.Dock="Bottom" Margin="16,0,16,18" Padding="14,12" CornerRadius="12" Background="#111428" BorderBrush="#20253F" BorderThickness="1">
     <StackPanel>
      <TextBlock Text="Seu cidadão" FontSize="12" Foreground="#8A92B2"/>
      <TextBlock Name="Who" FontSize="16" FontWeight="SemiBold" Margin="0,3,0,0" TextTrimming="CharacterEllipsis"/>
      <TextBlock Name="When" FontSize="12" Foreground="#A3AAC8" Margin="0,3,0,0" TextWrapping="Wrap"/>
     </StackPanel>
    </Border>
   </DockPanel>
  </Border>
  <Grid Grid.Column="1">
   <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition/><RowDefinition Height="78"/></Grid.RowDefinitions>
   <StackPanel Margin="34,24,34,16">
    <TextBlock Name="Heading" FontSize="26" FontWeight="Bold"/>
    <TextBlock Name="Lead" FontSize="14" Foreground="#A3AAC8" Margin="0,3,0,0" TextWrapping="Wrap"/>
   </StackPanel>
   <Grid Grid.Row="1" Margin="34,0,24,0">
    <ScrollViewer Name="Start" VerticalScrollBarVisibility="Auto"><StackPanel Margin="0,0,10,12">
     <UniformGrid Name="Steps" Columns="2"/>
     <TextBlock Text="Está tudo pronto?" FontSize="16" FontWeight="SemiBold" Margin="0,14,0,8"/>
     <StackPanel Name="Checks"/>
    </StackPanel></ScrollViewer>
    <ScrollViewer Name="Friends" VerticalScrollBarVisibility="Auto" Visibility="Collapsed"><StackPanel Margin="0,0,10,12">
     <StackPanel Name="MpIdle">
      <Grid><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="14"/><ColumnDefinition/></Grid.ColumnDefinitions>
      <StackPanel><TextBlock Text="Seu nome na cidade" FontSize="13.5" Foreground="#A3AAC8" Margin="0,0,0,6"/>
      <TextBox Name="MpName" MaxLength="24" Height="40" FontSize="15.5" Padding="10,0" VerticalContentAlignment="Center" Background="#111428" Foreground="#F2F5FC" CaretBrush="#F2F5FC" BorderBrush="#3A4270"/></StackPanel>
      <StackPanel Grid.Column="2"><TextBlock Text="Seu personagem" FontSize="13.5" Foreground="#A3AAC8" Margin="0,0,0,6"/>
       <DockPanel Height="40"><Button Name="MpPrev" DockPanel.Dock="Left" Content="‹" ToolTip="Personagem anterior" Width="40" Padding="0" FontSize="20" Background="#1C2140"/><Button Name="MpNext" DockPanel.Dock="Right" Content="›" ToolTip="Próximo personagem" Width="40" Padding="0" FontSize="20" Background="#1C2140"/>
       <TextBlock Name="MpLook" FontSize="15" HorizontalAlignment="Center" VerticalAlignment="Center" TextTrimming="CharacterEllipsis"/></DockPanel></StackPanel></Grid>
      <Grid Margin="0,16,0,0">
       <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="14"/><ColumnDefinition/></Grid.ColumnDefinitions>
       <Border CornerRadius="14" Background="#111428" BorderBrush="#20253F" BorderThickness="1" Padding="20,18"><DockPanel>
        <Button Name="MpCreate" DockPanel.Dock="Bottom" Content="Abrir minha cidade" Height="44" FontSize="15" Background="#F0246B"/>
        <StackPanel><TextBlock Name="MpMine" Text="Minha cidade" FontSize="18" FontWeight="SemiBold"/><TextBlock Name="MpMineText" Text="Este PC guarda a cidade, que fica aberta mesmo com o jogo fechado. Cabem 8 jogadores e o código é sempre o mesmo." FontSize="13.5" Foreground="#A3AAC8" TextWrapping="Wrap" LineHeight="20" Margin="0,6,0,16"/></StackPanel>
       </DockPanel></Border>
       <Border Grid.Column="2" CornerRadius="14" Background="#111428" BorderBrush="#20253F" BorderThickness="1" Padding="20,18"><DockPanel>
        <Button Name="MpJoin" DockPanel.Dock="Bottom" Content="Entrar" Height="44" FontSize="15" Background="#1C2140"/>
        <StackPanel><TextBlock Text="Entrar na cidade de um amigo" FontSize="18" FontWeight="SemiBold"/>
         <TextBox Name="MpCode" MaxLength="40" CharacterCasing="Upper" Height="40" Margin="0,12,0,14" FontSize="16" FontFamily="Consolas" Padding="10,0" VerticalContentAlignment="Center" Background="#090B17" Foreground="#F2F5FC" CaretBrush="#F2F5FC" BorderBrush="#3A4270"/></StackPanel>
       </DockPanel></Border>
      </Grid>
      <DockPanel Margin="0,14,0,0"><Button Name="MpNewCode" DockPanel.Dock="Right" Content="Trocar código" Height="34" MinWidth="120" FontSize="13" Background="#1C2140"/><Button Name="MpFolder" DockPanel.Dock="Right" Content="Mudar pasta" Height="34" MinWidth="110" FontSize="13" Margin="0,0,10,0" Background="#1C2140"/>
       <StackPanel><TextBlock Text="Pasta da minha cidade" FontSize="12.5" Foreground="#A3AAC8"/><TextBlock Name="MpWhere" FontSize="13.5" TextTrimming="CharacterEllipsis" Margin="0,2,12,0"/></StackPanel></DockPanel>
     </StackPanel>
     <Border Name="MpRoom" Visibility="Collapsed" CornerRadius="14" Background="#111428" BorderBrush="#2F9C82" BorderThickness="1.5" Padding="22,20"><StackPanel>
      <StackPanel Name="MpCodeBox"><TextBlock Text="Código da cidade" FontSize="13.5" Foreground="#A3AAC8"/>
       <DockPanel Margin="0,6,0,14"><Button Name="MpCopy" DockPanel.Dock="Right" Content="Copiar" Height="44" MinWidth="110" FontSize="15" Background="#F0246B"/><TextBlock Name="MpShow" FontSize="29" FontWeight="Bold" FontFamily="Consolas" VerticalAlignment="Center"/></DockPanel></StackPanel>
      <TextBlock Name="MpCity" Text="Na cidade" FontSize="13.5" Foreground="#A3AAC8" Margin="0,0,0,8"/>
      <UniformGrid Name="MpPeople" Columns="2" Margin="0,0,-10,0"/>
      <DockPanel Margin="0,8,0,0"><Button Name="MpLeave" DockPanel.Dock="Right" Content="Sair" Height="36" MinWidth="80" FontSize="13.5" Background="#1C2140"/><Button Name="MpClose" DockPanel.Dock="Right" Content="Fechar a cidade" Height="36" FontSize="13.5" Margin="0,0,10,0" Background="#1C2140"/><TextBlock Name="MpState" FontSize="15" Foreground="#FFDFA8" VerticalAlignment="Center" TextWrapping="Wrap" Margin="0,0,16,0"/></DockPanel>
     </StackPanel></Border>
     <TextBlock Name="MpError" FontSize="13.5" Foreground="#FFB02E" TextWrapping="Wrap" Margin="0,12,0,0"/>
     <StackPanel Name="MpHelp"><TextBlock Text="Como funciona hoje" FontSize="16" FontWeight="SemiBold" Margin="0,10,0,6"/>
     <TextBlock FontSize="13.5" Foreground="#C3C9E2" TextWrapping="Wrap" LineHeight="20" Text="O servidor guarda nome, emprego, dinheiro, mochila, contas e lugar de cada um. O RP de jogar sozinho não muda. Hora, clima, trânsito, pedestres e os carros que vocês dirigem são os mesmos para quem está perto, e tiros ferem na tela de todos. As missões da história ficam de fora. Todos precisam desta versão."/>
     <TextBlock FontSize="12.5" Foreground="#8A92B2" TextWrapping="Wrap" LineHeight="18" Margin="0,10,0,0" Text="Mande o código só para quem você confia: os PCs falam direto entre si, e quem entra pode ver o seu endereço de internet. Para se acharem, usam serviços públicos (ntfy.sh, Cloudflare e Google), que veem esse endereço, mas não o código nem a conversa. Se o Windows perguntar, permita dimas-sala.exe e dimas-servidor.exe."/></StackPanel>
    </StackPanel></ScrollViewer>
    <ScrollViewer Name="Citizen" VerticalScrollBarVisibility="Auto" Visibility="Collapsed"><StackPanel Margin="0,0,10,12">
     <UniformGrid Name="Tabs" Columns="2"/>
     <Border CornerRadius="12" Background="#2A1E10" Padding="16,12" Margin="0,4,10,0"><TextBlock FontSize="13.5" Foreground="#FFDFA8" TextWrapping="Wrap" Text="Sem teclado por perto? Abra o celular do jogo e escolha o aplicativo Cidadão. O mouse também funciona no painel."/></Border>
    </StackPanel></ScrollViewer>
    <Grid Name="Hotkeys" Visibility="Collapsed">
     <Grid.RowDefinitions><RowDefinition Height="84"/><RowDefinition/></Grid.RowDefinitions>
     <Border Name="Stage" CornerRadius="14" Background="#111428" BorderBrush="#20253F" BorderThickness="1.5" Margin="0,0,10,0" Padding="18,0">
      <DockPanel>
       <StackPanel DockPanel.Dock="Right" VerticalAlignment="Center" Margin="16,0,0,0">
        <TextBlock Name="Score" FontSize="22" FontWeight="Bold" HorizontalAlignment="Right" Foreground="#FFB02E"/>
        <Button Name="Again" Content="Recomeçar" Height="28" Padding="12,0" FontSize="12.5" Background="#1C2140" Margin="0,5,0,0"/>
       </StackPanel>
       <Border Name="BigKey" DockPanel.Dock="Left" MinWidth="64" Height="52" CornerRadius="10" Background="#090B17" BorderBrush="#3A4270" BorderThickness="1.5" Padding="14,0" VerticalAlignment="Center"><TextBlock Name="BigKeyText" Text="?" FontSize="20" FontWeight="Bold" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
       <StackPanel VerticalAlignment="Center" Margin="16,0,0,0">
        <TextBlock Name="Said" Text="Aperte uma tecla" FontSize="17" FontWeight="SemiBold" TextTrimming="CharacterEllipsis"/>
        <TextBlock Name="Hint" FontSize="12.5" Foreground="#A3AAC8" Margin="0,3,0,0" TextWrapping="Wrap" Text="Não acendeu? Em notebook, segure Fn junto. Outro programa também pode estar usando a tecla."/>
       </StackPanel>
      </DockPanel>
     </Border>
     <Grid Grid.Row="1" Margin="0,8,10,0">
      <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="20"/><ColumnDefinition/></Grid.ColumnDefinitions>
      <StackPanel Name="KeysLeft"/><StackPanel Name="KeysRight" Grid.Column="2"/>
     </Grid>
    </Grid>
    <ScrollViewer Name="Street" VerticalScrollBarVisibility="Auto" Visibility="Collapsed"><UniformGrid Name="StreetCards" Columns="2" Margin="0,0,10,12" VerticalAlignment="Top"/></ScrollViewer>
    <ScrollViewer Name="Maker" VerticalScrollBarVisibility="Auto" Visibility="Collapsed"><StackPanel Margin="0,0,10,12">
     <TextBlock FontSize="14.5" Foreground="#C3C9E2" TextWrapping="Wrap" LineHeight="22" Text="O criador mostra o que o jogo tem, separado por tipo e com o ID de cada modelo. Escolha um e ele aparece na sua frente. Entre nos carros normalmente."/>
     <UniformGrid Name="MakerKeys" Columns="2" Margin="0,14,0,0"/>
     <Border CornerRadius="12" Background="#2A1E10" Padding="16,12" Margin="0,10,10,0"><TextBlock FontSize="13.5" Foreground="#FFDFA8" TextWrapping="Wrap" LineHeight="20" Text="Salve antes de criar muita coisa. Crie um item por vez, em lugar plano: itens grandes ou em excesso podem fechar o jogo. O ID muda a cada abertura do jogo; o nome não."/></Border>
     <TextBlock Name="NamesNote" FontSize="13" Foreground="#A3AAC8" TextWrapping="Wrap" Margin="0,12,10,0"/>
    </StackPanel></ScrollViewer>
    <ScrollViewer Name="Progress" VerticalScrollBarVisibility="Auto" Visibility="Collapsed"><StackPanel Margin="0,0,10,12">
     <TextBlock FontSize="14.5" Foreground="#C3C9E2" TextWrapping="Wrap" LineHeight="22" Text="Na primeira vez, o RP copia a sua campanha e segue daí. Depois disso, cada modo grava no seu próprio lugar. O save e os dados do cidadão são copiados antes e depois de cada partida."/>
     <Border CornerRadius="12" Background="#111428" BorderBrush="#20253F" BorderThickness="1" Padding="16,12" Margin="0,14,10,0"><TextBlock FontSize="13.5" Foreground="#C3C9E2" TextWrapping="Wrap" LineHeight="20" Text="Para salvar: aperte F3, abra Início e escolha salvar o jogo. Espere o aviso de jogo salvo antes de fechar."/></Border>
     <TextBlock Text="Voltar a uma cópia" FontSize="16" FontWeight="SemiBold" Margin="0,18,0,8"/>
     <StackPanel Name="Copies"/>
    </StackPanel></ScrollViewer>
   </Grid>
   <Border Grid.Row="2" BorderBrush="#1A1E36" BorderThickness="0,1,0,0" Background="#66090713" Padding="34,0">
    <DockPanel LastChildFill="False" VerticalAlignment="Center">
     <TextBlock Name="Ready" VerticalAlignment="Center" FontSize="13.5" Foreground="#C3C9E2" MaxWidth="420" TextWrapping="Wrap"/>
     <Button Name="Go" DockPanel.Dock="Right" Content="Jogar GTA6 RP   ›" MinWidth="196" Height="50" FontSize="16"><Button.Background><LinearGradientBrush StartPoint="0,0" EndPoint="1,1"><GradientStop Color="#FF8A1F"/><GradientStop Offset=".55" Color="#F0246E"/><GradientStop Offset="1" Color="#B0168E"/></LinearGradientBrush></Button.Background></Button>
     <Button Name="Back" DockPanel.Dock="Right" Content="Fechar" Background="#1C2140" Margin="0,0,10,0"/>
    </DockPanel>
   </Border>
  </Grid>
 </Grid>
 </Viewbox>
</Window>
'@
function Get-RpBrush([string]$c){return [Windows.Media.BrushConverter]::new().ConvertFromString($c)}
function New-RpText([string]$text,[double]$size,[string]$color='#F2F5FC',[string]$weight='Normal'){
    $t=[Windows.Controls.TextBlock]::new()
    $t.Text=$text;$t.FontSize=$size;$t.Foreground=Get-RpBrush $color;$t.FontWeight=$weight;$t.TextWrapping='Wrap'
    return $t
}
function New-RpCard($icon,[string]$title,[string]$about,[string]$accent='#FFB02E'){
    $card=[Windows.Controls.Border]::new()
    $card.CornerRadius=12;$card.Background=Get-RpBrush '#111428';$card.BorderBrush=Get-RpBrush '#20253F';$card.BorderThickness=1
    $card.Padding='16,14';$card.Margin='0,0,10,10'
    $dock=[Windows.Controls.DockPanel]::new()
    $mark=New-RpText $(if($icon -is [int]){[string][char]$icon}else{[string]$icon}) 21 $accent 'Bold'
    if($icon -is [int]){$mark.FontFamily='Segoe MDL2 Assets';$mark.FontWeight='Normal'}
    $mark.Width=36;$mark.VerticalAlignment='Top';$mark.Margin='0,1,0,0'
    $stack=[Windows.Controls.StackPanel]::new()
    [void]$stack.Children.Add((New-RpText $title 15.5 '#F2F5FC' 'SemiBold'))
    $body=New-RpText $about 13.5 '#A3AAC8';$body.LineHeight=19;$body.Margin='0,4,0,0'
    [void]$stack.Children.Add($body)
    [void]$dock.Children.Add($mark);[void]$dock.Children.Add($stack)
    $card.Child=$dock
    return $card
}
function New-RpKeyRow([string]$cap,[string]$about){
    $row=[Windows.Controls.DockPanel]::new();$row.Height=28
    $key=[Windows.Controls.Border]::new()
    $key.Width=84;$key.Height=24;$key.CornerRadius=6;$key.BorderThickness=1.5;$key.BorderBrush=Get-RpBrush '#3A4270';$key.Background=Get-RpBrush '#111428'
    $label=New-RpText $cap 13 '#F2F5FC' 'SemiBold';$label.HorizontalAlignment='Center';$label.VerticalAlignment='Center'
    $key.Child=$label
    $tick=New-RpText '' 14 '#46F8C0';$tick.FontFamily='Segoe MDL2 Assets';$tick.Width=22;$tick.VerticalAlignment='Center'
    [Windows.Controls.DockPanel]::SetDock($tick,'Right')
    $text=New-RpText $about 13.5 '#C3C9E2';$text.VerticalAlignment='Center';$text.Margin='12,0,0,0';$text.TextWrapping='NoWrap';$text.TextTrimming='CharacterEllipsis'
    foreach($x in $key,$tick,$text){[void]$row.Children.Add($x)}
    return @{row=$row;key=$key;tick=$tick;label=$cap;about=$about}
}
function Update-RpScore {
    $total=$script:rpUi.keys.Count
    $done=@($script:rpUi.hit.Keys|Where-Object{$_ -like 'k*'}).Count
    $script:rpUi.win.FindName('Score').Text="$done de $total"
    if($done -eq $total){$script:rpUi.win.FindName('Hint').Text='Todas as teclas funcionam. Pode jogar.'}
}
function Set-RpKey($entry,[string]$id,[bool]$down){
    $entry.key.Background=Get-RpBrush $(if($down){'#FFB02E'}elseif($script:rpUi.hit[$id]){'#12352F'}else{'#111428'})
    $entry.key.BorderBrush=Get-RpBrush $(if($down){'#FFE3AE'}elseif($script:rpUi.hit[$id]){'#2F9C82'}else{'#3A4270'})
    $entry.key.Child.Foreground=Get-RpBrush $(if($down){'#1A1005'}else{'#F2F5FC'})
    $entry.tick.Text=if($script:rpUi.hit[$id]){[string][char]0xE73E}else{''}
}
function Show-RpPress([string]$cap,[string]$about,[bool]$known){
    $w=$script:rpUi.win
    $w.FindName('BigKeyText').Text=$cap
    $w.FindName('Said').Text=$about
    $w.FindName('BigKey').BorderBrush=Get-RpBrush $(if($known){'#FFB02E'}else{'#3A4270'})
    $w.FindName('Stage').BorderBrush=Get-RpBrush $(if($known){'#FFB02E'}else{'#20253F'})
}
# Devolve se a tecla foi usada pelo teste.
function Invoke-RpKey([int]$vk,[bool]$down){
    if($script:rpUi.page -ne 'Hotkeys'){return $false}
    if($vk -in 0x25,0x27,0x28){$vk=0x26}
    $entry=$script:rpUi.keys[$vk]
    if(!$entry){
        if($down -and $vk -notin 0x09,0x10,0x11,0x12,0x1B,0xA0,0xA1,0xA2,0xA3,0xA4,0xA5){Show-RpPress '–' 'Esta tecla não tem função especial no RP' $false}
        return $false
    }
    if($down){$script:rpUi.hit["k$vk"]=$true;Show-RpPress $entry.label $entry.about $true;Update-RpScore}
    Set-RpKey $entry "k$vk" $down
    return $true
}
function Update-RpPad([int]$buttons){
    foreach($mask in @($script:rpUi.pads.Keys)){
        $entry=$script:rpUi.pads[$mask]
        $down=[bool]($buttons -band $mask)
        if($down -eq [bool]$entry.down){continue}
        $entry.down=$down
        if($down){$script:rpUi.hit["p$mask"]=$true;Show-RpPress $entry.label $entry.about $true}
        Set-RpKey $entry "p$mask" $down
    }
}
function Start-RpPad {
    if($script:rpUi.timer){$script:rpUi.timer.Start();return}
    if(!('DimasVodka.Pad' -as [type])){
        Add-Type -TypeDefinition 'using System.Runtime.InteropServices;namespace DimasVodka{public static class Pad{[StructLayout(LayoutKind.Sequential)]struct S{public uint n;public ushort b;public byte l,r;public short a,c,d,e;}[DefaultDllImportSearchPaths(DllImportSearchPath.System32)][DllImport("xinput1_4.dll")]static extern uint XInputGetState(uint i,out S s);public static int Read(){int b=-1;for(uint i=0;i<4;i++){S s;if(XInputGetState(i,out s)==0)b=(b<0?0:b)|s.b;}return b;}}}'
    }
    $script:rpUi.timer=[Windows.Threading.DispatcherTimer]::new()
    $script:rpUi.timer.Interval=[timespan]::FromMilliseconds(50)
    $script:rpUi.timer.Add_Tick({
        if(!$script:rpUi.win.IsActive){return}
        # Procurar controles desconectados a cada leitura custa caro ao Windows.
        if($script:rpUi.padWait -gt 0){$script:rpUi.padWait--;return}
        $b=[DimasVodka.Pad]::Read()
        $script:rpUi.padNote.Text=if($b -lt 0){'Nenhum controle Xbox encontrado. O teste não vê controles PlayStation.'}else{'Controle conectado. Aperte os botões.'}
        if($b -lt 0){$script:rpUi.padWait=40;$b=0}
        Update-RpPad $b
    })
    $script:rpUi.timer.Start()
}
function Open-RpPage([string]$name){
    $w=$script:rpUi.win
    $script:rpUi.page=$name
    foreach($id in $rpPages.Keys){
        $on=$id -ceq $name
        $w.FindName($id).Visibility=if($on){'Visible'}else{'Collapsed'}
        $script:rpUi.rail[$id].Background=Get-RpBrush $(if($on){'#3A1233'}else{'#00000000'})
        $script:rpUi.rail[$id].Foreground=Get-RpBrush $(if($on){'#FFFFFF'}else{'#A3AAC8'})
    }
    $w.FindName('Heading').Text=$rpPages[$name][0]
    $w.FindName('Lead').Text=$rpPages[$name][2]
    if($name -eq 'Friends'){Update-MpPage -Force}
    if($name -eq 'Hotkeys'){Start-RpPad}elseif($script:rpUi.timer){$script:rpUi.timer.Stop()}
}
function Update-MpPage([switch]$Force){
    $w=$script:rpUi.win
    $s=Get-MpStatus $PSScriptRoot
    # A largada vale uma vez, e só para quem está pronto nesta janela.
    if($s.go -gt $script:rpUi.mpGo){
        $script:rpUi.mpGo=$s.go
        if($script:rpUi.mpReady){Start-MpGame;return}
    }
    $script:rpUi.mpGo=$s.go
    if($s.on -and ++$script:rpUi.mpTick -ge 60){$script:rpUi.mpTick=0;Set-MpReady $PSScriptRoot ([int]$script:rpUi.mpReady)}
    if(!$s.on){$script:rpUi.mpReady=$false}
    $key="$($s.on)|$($s.code)|$($s.text)|$($script:rpUi.mpReady)|"+(@($s.people|ForEach-Object{"$($_.state)$($_.name)"}) -join '|')
    if(!$Force -and $key -ceq $script:rpUi.mpKey){return}
    $script:rpUi.mpKey=$key
    $w.FindName('MpIdle').Visibility=if($s.on){'Collapsed'}else{'Visible'}
    $w.FindName('MpRoom').Visibility=if($s.on){'Visible'}else{'Collapsed'}
    $w.FindName('MpHelp').Visibility=if($s.on){'Collapsed'}else{'Visible'}
    Update-RpGo $s
    $w.FindName('MpLook').Text=$mpLooks[(Get-MpLook $PSScriptRoot)]
    $w.FindName('MpWhere').Text=Get-MpServer $PSScriptRoot;$w.FindName('MpWhere').ToolTip=$w.FindName('MpWhere').Text
    $w.FindName('MpNewCode').IsEnabled=[IO.File]::Exists("$(Get-MpServer $PSScriptRoot)\cidade.db")
    $city=Get-MpHost $PSScriptRoot
    $w.FindName('MpMine').Text=if($city){'Minha cidade está aberta'}else{'Minha cidade'}
    $w.FindName('MpCreate').Content=if($city){'Entrar na minha cidade'}else{'Abrir minha cidade'}
    $w.FindName('MpClose').Visibility=if($s.own -and $city){'Visible'}else{'Collapsed'}
    if(!$s.on){if($s.text){$w.FindName('MpError').Text=$s.text};return}
    $w.FindName('MpCity').Text=if($s.city){$s.city}else{'Na cidade'}
    $w.FindName('MpCodeBox').Visibility=if($s.own){'Visible'}else{'Collapsed'}
    $w.FindName('MpShow').Text=if($s.code){$s.code}else{'Criando...'}
    $w.FindName('MpCopy').IsEnabled=[bool]$s.code
    $w.FindName('MpState').Text=$s.text
    $box=$w.FindName('MpPeople');$box.Children.Clear()
    foreach($i in 0..([Math]::Max(1,$s.people.Count)-1)){
        $x=if($i -lt $s.people.Count){$s.people[$i]}
        $card=[Windows.Controls.Border]::new();$card.CornerRadius=12;$card.Padding='14,11';$card.Margin='0,0,10,10';$card.BorderThickness=1.5
        $card.Background=Get-RpBrush '#090B17';$card.BorderBrush=Get-RpBrush $(if(!$x){'#1A1E36'}elseif($x.state){'#2F9C82'}else{'#3A4270'})
        $row=[Windows.Controls.DockPanel]::new()
        $tag=New-RpText $(if(!$x){''}else{@('No menu','Entrando','Jogando')[$x.state]}) 13.5 $(if($x -and $x.state){'#46F8C0'}else{'#FFB02E'}) 'SemiBold';$tag.VerticalAlignment='Center'
        [Windows.Controls.DockPanel]::SetDock($tag,'Right')
        $who=New-RpText $(if(!$x){'Entrando...'}elseif($x.me){"$($x.name) (você)"}else{$x.name}) 15.5 $(if($x){'#F2F5FC'}else{'#5C6486'}) 'SemiBold';$who.TextWrapping='NoWrap';$who.TextTrimming='CharacterEllipsis'
        [void]$row.Children.Add($tag);[void]$row.Children.Add($who);$card.Child=$row
        [void]$box.Children.Add($card)
    }
}
# Dentro da cidade, o botão grande entra na hora, sem esperar os outros.
function Update-RpGo($s){
    $w=$script:rpUi.win
    $w.FindName('Go').Content=if(!$s.on){'Jogar GTA6 RP   ›'}elseif($script:rpUi.mpReady){'Abrindo...'}else{'Entrar na cidade   ›'}
    $w.FindName('Go').IsEnabled=$script:rpUi.ok -and (!$s.on -or $s.canReady -or $script:rpUi.mpReady)
    if($s.on -and $script:rpUi.ok){$w.FindName('Ready').Text=if($script:rpUi.mpReady){'O jogo abre em instantes.'}elseif($s.canReady){'Seu personagem chegou. É só entrar.'}else{'O botão libera quando o seu personagem chegar.'}}
    elseif($script:rpUi.ok){$w.FindName('Ready').Text='Tudo pronto. Os mods ligam sozinhos e saem quando você fecha o jogo.'}
}
function Start-MpGame {
    Set-MpReady $PSScriptRoot 2
    $script:rpUi.play=$true
    $script:rpUi.win.Close()
}
function Invoke-RpGo {
    if(!(Get-MpRoom $PSScriptRoot)){$script:rpUi.play=$true;$script:rpUi.win.Close();return}
    $script:rpUi.mpReady=!$script:rpUi.mpReady
    Set-MpReady $PSScriptRoot ([int]$script:rpUi.mpReady)
    Update-MpPage -Force
}
function Invoke-MpRoom([string]$mode){
    $w=$script:rpUi.win
    $w.FindName('MpError').Text=''
    try{Start-MpRoom $PSScriptRoot $mode $w.FindName('MpName').Text $w.FindName('MpCode').Text}catch{$w.FindName('MpError').Text=$_.Exception.Message}
    Update-MpPage -Force
}
function Update-RpState {
    $w=$script:rpUi.win
    $s=Get-RpStatus $PSScriptRoot
    $busy=[bool](Get-Process vodka -ErrorAction SilentlyContinue)
    $w.FindName('Who').Text=if($s.name){$s.name}else{'Ainda sem documento'}
    $w.FindName('When').Text=if($s.own){'Último save do RP: '+$s.ownDate.ToString('dd/MM/yyyy HH:mm')}else{'Aperte F3 no jogo para criar.'}
    $rows=@(
        @($s.engine,$(if($s.engine){'Motor novo instalado'}else{'Falta o motor novo. Reinstale a beta.'})),
        @($s.parts,$(if($s.parts){'Mod do RP, setas, painel e VISE instalados'}else{$s.partsNote})),
        @(($s.own -or $s.campaign),$(if($s.own){'Save do RP pronto'}elseif($s.campaign){'Campanha encontrada. O RP começa a partir dela.'}else{'Sem save. O RP abre no começo da história.'}))
    )
    if($s.uno){$rows+=,@($true,'Fiat Uno ligado. Ele aparece na rua no lugar do Akane. Modelo de LucasPresoto.')}
    $checks=$w.FindName('Checks');$checks.Children.Clear()
    foreach($r in $rows){
        $line=[Windows.Controls.DockPanel]::new();$line.Margin='0,0,10,7'
        $mark=New-RpText ([string][char]$(if($r[0]){0xE73E}else{0xE7BA})) 14 $(if($r[0]){'#46F8C0'}else{'#FFB02E'});$mark.FontFamily='Segoe MDL2 Assets';$mark.Width=28;$mark.VerticalAlignment='Center'
        [void]$line.Children.Add($mark);[void]$line.Children.Add((New-RpText $r[1] 14 '#C3C9E2'))
        [void]$checks.Children.Add($line)
    }
    $ok=$s.engine -and $s.parts -and !$busy;$script:rpUi.ok=$ok
    $w.FindName('Go').IsEnabled=$ok
    $w.FindName('Ready').Text=if($busy){'Feche o jogo para começar outra partida.'}elseif(!$ok){'Falta uma peça. Veja a página Começar.'}else{'Tudo pronto. Os mods ligam sozinhos e saem quando você fecha o jogo.'}
    $w.FindName('NamesNote').Text=if($s.names){'Este PC tem a lista de nomes: a busca aceita o nome do modelo.'}else{'Sem a lista de nomes, o criador mostra o código de cada modelo.'}
    $box=$w.FindName('Copies');$box.Children.Clear()
    $copies=@(Get-RpCopies $PSScriptRoot)
    if(!$copies.Count){[void]$box.Children.Add((New-RpText 'As cópias aparecem aqui depois da primeira partida.' 14 '#A3AAC8'))}
    foreach($c in $copies){
        $line=[Windows.Controls.DockPanel]::new();$line.Margin='0,0,10,8'
        $b=[Windows.Controls.Button]::new();$b.Content='Voltar para esta';$b.Tag=$c.Name;$b.Height=32;$b.FontSize=13;$b.Padding='14,0';$b.Background=Get-RpBrush '#1C2140';$b.IsEnabled=!$busy
        [Windows.Controls.DockPanel]::SetDock($b,'Right')
        $b.Add_Click({Invoke-RpRestore $this.Tag})
        $when=[datetime]::ParseExact($c.Name,'yyyyMMdd-HHmmss-fff',[Globalization.CultureInfo]::InvariantCulture)
        $t=New-RpText $when.ToString('dd/MM/yyyy   HH:mm') 14.5;$t.VerticalAlignment='Center'
        [void]$line.Children.Add($b);[void]$line.Children.Add($t)
        [void]$box.Children.Add($line)
    }
}
function Invoke-RpRestore([string]$name){
    $when=[datetime]::ParseExact($name,'yyyyMMdd-HHmmss-fff',[Globalization.CultureInfo]::InvariantCulture).ToString('dd/MM/yyyy HH:mm')
    if([Windows.MessageBox]::Show($script:rpUi.win,"Voltar o RP para a cópia de $when`?`n`nO progresso atual do RP será guardado em RP\trocados.",'Dimas Vodka','YesNo') -ne 'Yes'){return}
    $gate=$null
    try{
        $gate=Lock-Local $PSScriptRoot 'update'
        Remove-RpRuntime $PSScriptRoot
        Restore-RpProgress $PSScriptRoot $name
        $script:rpUi.win.FindName('Ready').Text='Cópia aplicada.'
    }catch{[void][Windows.MessageBox]::Show($script:rpUi.win,$_.Exception.Message,'Dimas Vodka')}
    finally{if($gate){$gate.Dispose()}}
    Update-RpState
}
function New-RpWindow {
    $w=[Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $rpLayout))
    $script:rpUi=@{win=$w;page='';keys=@{};pads=@{};hit=@{};timer=$null;play=$false;rail=@{};padWait=0;ok=$false;mpReady=$false;mpGo=0;mpTick=0;mpKey=''}
    foreach($t in [Windows.Controls.Button],[Windows.Controls.Primitives.ScrollBar],[Windows.Controls.ToolTip]){if($win.Resources.Contains($t)){$w.Resources[$t]=$win.Resources[$t]}}
    foreach($k in 'ScrollThumb','ScrollPage'){$w.Resources[$k]=$win.Resources[$k]}
    $w.Icon=$win.Icon
    foreach($id in $rpPages.Keys){
        $b=[Windows.Controls.Button]::new();$b.Style=$w.Resources['Rail'];$b.Content=$rpPages[$id][0];$b.Tag=[string][char]$rpPages[$id][1]
        $b.Name="Go$id"
        $b.Add_Click({Open-RpPage $this.Name.Substring(2)})
        $script:rpUi.rail[$id]=$b
        [void]$w.FindName('Rail').Children.Add($b)
    }
    $n=0
    foreach($s in @('Clique em Jogar GTA6 RP','O jogo abre pelo motor novo, com os mods já ligados.'),@('Entre na cidade','Continue o jogo e espere poder andar pela rua.'),@('Aperte F3 e faça seu documento','Digite seu nome. O painel do cidadão guarda tudo.'),@('Comece a trabalhar','Em Trabalho, escolha Entregador e bata o ponto. A rota aparece no mapa.')){
        $n++;[void]$w.FindName('Steps').Children.Add((New-RpCard "$n" $s[0] $s[1]))
    }
    foreach($c in $rpCitizen){[void]$w.FindName('Tabs').Children.Add((New-RpCard $c[0] $c[1] $c[2]))}
    foreach($c in $rpStreet){[void]$w.FindName('StreetCards').Children.Add((New-RpCard $c[0] $c[1] $c[2] '#46F8F6'))}
    foreach($c in $rpMaker){[void]$w.FindName('MakerKeys').Children.Add((New-RpKeyRow $c[0] $c[1]).row)}
    foreach($g in $rpKeyGroups){
        $box=$w.FindName("Keys$($g[1])")
        $title=New-RpText $g[0] 14 '#FFB02E' 'SemiBold';$title.Margin='0,6,0,3';[void]$box.Children.Add($title)
        foreach($k in $g[2]){$e=New-RpKeyRow $k[1] $k[2];$script:rpUi.keys[[int]$k[0]]=$e;[void]$box.Children.Add($e.row)}
    }
    $box=$w.FindName('KeysRight')
    $title=New-RpText 'Controle, com o painel aberto' 14 '#FFB02E' 'SemiBold';$title.Margin='0,6,0,3';[void]$box.Children.Add($title)
    foreach($k in $rpPadGroup){$e=New-RpKeyRow $k[1] $k[2];$script:rpUi.pads[[int]$k[0]]=$e;[void]$box.Children.Add($e.row)}
    $script:rpUi.padNote=New-RpText '' 12.5 '#A3AAC8';$script:rpUi.padNote.Margin='0,10,0,0'
    [void]$w.FindName('KeysLeft').Children.Add($script:rpUi.padNote)
    $w.Add_PreviewKeyDown({
        param($sender,$e)
        $key=if($e.Key -eq 'System'){$e.SystemKey}else{$e.Key}
        if([Windows.Input.Keyboard]::Modifiers -band [Windows.Input.ModifierKeys]::Alt){return}
        if($key -eq 'Escape'){$script:rpUi.win.Close();return}
        if(Invoke-RpKey ([Windows.Input.KeyInterop]::VirtualKeyFromKey($key)) $true){$e.Handled=$true}
    })
    $w.Add_PreviewKeyUp({
        param($sender,$e)
        $key=if($e.Key -eq 'System'){$e.SystemKey}else{$e.Key}
        if(Invoke-RpKey ([Windows.Input.KeyInterop]::VirtualKeyFromKey($key)) $false){$e.Handled=$true}
    })
    $w.FindName('Again').Add_Click({
        $script:rpUi.hit.Clear()
        foreach($k in $script:rpUi.keys.Keys){Set-RpKey $script:rpUi.keys[$k] "k$k" $false}
        foreach($k in $script:rpUi.pads.Keys){Set-RpKey $script:rpUi.pads[$k] "p$k" $false}
        Show-RpPress '?' 'Aperte uma tecla' $false;Update-RpScore
    })
    $script:rpUi.mpTimer=[Windows.Threading.DispatcherTimer]::new();$script:rpUi.mpTimer.Interval=[timespan]::FromMilliseconds(500);$script:rpUi.mpTimer.Add_Tick({Update-MpPage})
    $script:rpUi.mpGo=(Get-MpStatus $PSScriptRoot).go
    foreach($b in 'MpPrev','MpNext'){$w.FindName($b).Add_Click({
        $n=$mpLooks.Count;$i=((Get-MpLook $PSScriptRoot)+$(if($this.Name -eq 'MpNext'){1}else{$n-1}))%$n
        try{Set-MpLook $PSScriptRoot $i;$w.FindName('MpLook').Text=$mpLooks[$i]}catch{$w.FindName('MpError').Text=$_.Exception.Message}
    })}
    $w.FindName('MpFolder').Add_Click({
        $script:rpUi.win.FindName('MpError').Text=''
        Add-Type -AssemblyName System.Windows.Forms
        $d=[Windows.Forms.FolderBrowserDialog]::new();$d.Description='Onde guardar o banco de dados do servidor';$d.SelectedPath=Get-MpServer $PSScriptRoot
        try{if($d.ShowDialog() -eq 'OK'){Set-MpServer $PSScriptRoot $d.SelectedPath}}catch{$script:rpUi.win.FindName('MpError').Text=$_.Exception.Message}finally{$d.Dispose()}
        Update-MpPage -Force
    })
    $w.FindName('MpNewCode').Add_Click({
        if([Windows.MessageBox]::Show($script:rpUi.win,'O código atual deixa de valer e seus amigos vão precisar do novo. Os personagens continuam. Trocar?','Dimas Vodka','YesNo') -ne 'Yes'){return}
        try{Reset-MpCode $PSScriptRoot;$script:rpUi.win.FindName('MpError').Text='Código trocado. Abra o servidor para ver o novo.'}catch{$script:rpUi.win.FindName('MpError').Text=$_.Exception.Message}
        Update-MpPage -Force
    })
    $w.FindName('MpCreate').Add_Click({Invoke-MpRoom 'criar'})
    $w.FindName('MpJoin').Add_Click({Invoke-MpRoom 'entrar'})
    $w.FindName('MpLeave').Add_Click({Stop-MpRoom $PSScriptRoot;Update-MpPage -Force})
    $w.FindName('MpClose').Add_Click({
        if([Windows.MessageBox]::Show('Fechar a cidade tira todos que estão nela. O progresso já está salvo. Fechar?','Dimas Vodka','YesNo','Question') -eq 'Yes'){Stop-MpRoom $PSScriptRoot;Stop-MpHost $PSScriptRoot;Update-MpPage -Force}
    })
    $w.FindName('MpCopy').Add_Click({try{[Windows.Clipboard]::SetText($script:rpUi.win.FindName('MpShow').Text);$script:rpUi.win.FindName('MpCopy').Content='Copiado'}catch{$script:rpUi.win.FindName('MpError').Text='Não consegui copiar. Tente de novo.'}})
    $w.FindName('MpName').Text=ConvertTo-MpName (Get-RpStatus $PSScriptRoot).name
    $w.FindName('Back').Add_Click({$script:rpUi.win.Close()})
    $w.FindName('Go').Add_Click({Invoke-RpGo})
    $w.Add_Closed({$script:rpUi.mpTimer.Stop();if(!$script:rpUi.play){Set-MpReady $PSScriptRoot 0};if($script:rpUi.timer){$script:rpUi.timer.Stop()}})
    Update-RpScore
    Update-RpState
    Open-RpPage 'Start'
    Update-MpPage -Force;$script:rpUi.mpTimer.Start()
    return $w
}
function Show-RpWindow([string]$page='Start'){
    $w=New-RpWindow
    Open-RpPage $page
    $w.Owner=$win
    $area=[Windows.SystemParameters]::WorkArea
    $factor=[Math]::Min(1.0,[Math]::Min(($area.Width-16)/1056,($area.Height-16)/699))
    $w.Width=1056*$factor;$w.Height=699*$factor
    if('DimasVodka.Frame' -as [type]){
        $w.Add_SourceInitialized({
            $h=[Windows.Interop.WindowInteropHelper]::new($script:rpUi.win).Handle
            foreach($pair in @(20,1),@(35,0x120807)){$v=[int]$pair[1];[void][DimasVodka.Frame]::DwmSetWindowAttribute($h,$pair[0],[ref]$v,4)}
        })
    }
    [void]$w.ShowDialog()
    if($script:rpUi.play){
        $win.FindName('EngineBuild').SelectedIndex=2
        Invoke-Options $false
        # O jogo não abriu: volta para o lobby sem estar pronto.
        if(!(Get-Process vodka -ErrorAction SilentlyContinue)){Set-MpReady $PSScriptRoot 0}
    }
}
# Sem jogo aberto, fechar o painel fecha a sala.
$win.Add_Closed({if(!(Get-Process vodka -ErrorAction SilentlyContinue)){Stop-MpRoom $PSScriptRoot}})
$win.FindName('RpProgress').Add_Click({
    try{Show-RpWindow 'Progress'}catch{[void][Windows.MessageBox]::Show($win,$_.Exception.Message,'Dimas Vodka')}
})
foreach($id in 'RpOpen','RpTab'){$win.FindName($id).Add_Click({
    try{Show-RpWindow}catch{[void][Windows.MessageBox]::Show($win,$_.Exception.Message,'Dimas Vodka')}
})}
