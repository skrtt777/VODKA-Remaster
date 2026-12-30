# Janela do GTA6 RP: guia, teste de teclas, estado das peças e cópias do progresso.
$script:rpUi=@{win=$null;page='';keys=@{};pads=@{};hit=@{};timer=$null;play=$false}
$rpPages=[ordered]@{
    Start=@('Começar',0xE768,'Quatro passos para entrar na cidade.')
    Friends=@('Servidores',0xE716,'Entre em uma cidade ou crie a sua. O servidor guarda o progresso de cada um.')
    Citizen=@('Celular',0xE8EA,'Aperte F3 no jogo: o personagem pega o celular, e os aplicativos do RP estão nele.')
    Hotkeys=@('Teclas',0xE765,'Aperte cada tecla aqui para conferir se o seu teclado envia o comando.')
    Street=@('Na rua',0xE804,'O que muda no volante e no mapa.')
    Maker=@('Criador',0xE710,'Carros, pessoas e objetos do jogo, para testar e brincar.')
    Progress=@('Progresso',0xE81C,'O RP tem save próprio. Sua campanha normal não muda.')
}
$rpKeyGroups=@(
    @('A qualquer hora','Left',@(
        @(0x72,'F3','Pega e guarda o celular'),
        @(0x73,'F4','Ajustes de imagem do Dimas Vodka'),
        @(0x74,'F5','Criador de carros, pessoas e objetos'),
        @(0x75,'F6','Solta ou prende o mouse'),
        @(0x76,'F7','Primeira pessoa'),
        @(0x79,'F10','Menu do motor'))),
    @('No carro','Left',@(
        @(0xBC,',','Seta para a esquerda'),
        @(0xBE,'.','Seta para a direita'),
        @(0x4D,'M','Pisca-alerta'))),
    @('Com o celular aberto','Right',@(
        @(0x26,'↑ ↓ ← →','Movem a seleção'),
        @(0x0D,'Enter','Escolhe'),
        @(0x08,'Backspace','Volta e fecha')))
)
$rpPadGroup=@(
    @(0x000F,'Direcional','Move a seleção'),
    @(0x1000,'A','Escolhe'),
    @(0x2000,'B','Volta e fecha')
)
$rpCitizen=@(
    @(0xE779,'Documento','RG e passaporte. Dá para mostrar a quem está a até 5 metros.'),
    @(0xE8C7,'Banco','Deposite, saque e veja o extrato. Em um servidor, transfira para outra pessoa.'),
    @(0xE77B,'Agenda','O seu número e os contatos. Adicione alguém pelo número para poder conversar.'),
    @(0xE8BD,'WhatUp','Converse com os seus contatos. Quem está fora do servidor recebe quando voltar.'),
    @(0xE804,'Garagem','Só em servidores. Guarde o carro que você criou no F5 e chame de volta quando quiser.'),
    @(0xE713,'Configurações','Papel de parede, toques e avisos do celular. É aqui também que se salva o jogo.')
)
$rpStreet=@(
    @(0xEC4A,'Velocímetro completo','Velocidade, marcha, giro, gasolina e saúde do motor aparecem sozinhos ao dirigir.'),
    @(0xE7BA,'Avisos','A tela avisa com 15% de gasolina ou com o motor em 65%.'),
    @(0xE72A,'Setas e pisca-alerta','A seta desliga depois da curva. O alerta fica até você apertar M de novo.'),
    @(0xE945,'Gasolina de verdade','O tanque esvazia. Quando estiver no fim, vá a um posto.'),
    @(0xE916,'0 a 100 e hodômetro','Segure o freio de mão, acelere e solte. O hodômetro mostra a autonomia.'),
    @(0xEB51,'Fome e sede','A sede acaba em 60 minutos e a fome em 90. Compre comida nas lojas do jogo ou beba água de graça em um bebedouro.')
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
      <Border CornerRadius="14" Background="#111428" BorderBrush="#20253F" BorderThickness="1" Padding="20,16">
       <Grid><Grid.ColumnDefinitions><ColumnDefinition Width="200"/><ColumnDefinition Width="22"/><ColumnDefinition/></Grid.ColumnDefinitions>
        <StackPanel><TextBlock Text="1. Seu nome na cidade" FontSize="13" Foreground="#A3AAC8" Margin="0,0,0,6"/><Grid><TextBox Name="MpName" MaxLength="24" Height="40" FontSize="15" Padding="10,0" VerticalContentAlignment="Center" Background="#090B17" Foreground="#F2F5FC" CaretBrush="#F2F5FC" BorderBrush="#3A4270"/><TextBlock Name="MpNameHint" Text="Como vão te chamar" FontSize="14" Foreground="#5C6486" Margin="13,0" VerticalAlignment="Center" IsHitTestVisible="False" Visibility="Collapsed"/></Grid></StackPanel>
        <StackPanel Grid.Column="2"><TextBlock Text="2. Código que o seu amigo mandou" FontSize="13" Foreground="#A3AAC8" Margin="0,0,0,6"/>
         <DockPanel><Button Name="MpJoin" DockPanel.Dock="Right" Content="Entrar" Height="40" MinWidth="104" FontSize="15" Margin="8,0,0,0" Background="#F0246B"/><Grid><TextBox Name="MpCode" MaxLength="40" CharacterCasing="Upper" FontFamily="Consolas" Height="40" FontSize="15" Padding="10,0" VerticalContentAlignment="Center" Background="#090B17" Foreground="#F2F5FC" CaretBrush="#F2F5FC" BorderBrush="#3A4270"/><TextBlock Name="MpCodeHint" Text="XXXX-XXXX-XXXX-XXXX" FontFamily="Consolas" FontSize="15" Foreground="#3A4270" Margin="13,0" VerticalAlignment="Center" IsHitTestVisible="False"/></Grid></DockPanel></StackPanel></Grid></Border>
      <DockPanel Margin="0,20,0,10"><Button Name="MpNew" DockPanel.Dock="Right" Content="+  Criar servidor" Height="36" MinWidth="140" FontSize="13.5" Background="#1C2140"/><TextBlock Text="Meus servidores" FontSize="17" FontWeight="SemiBold" VerticalAlignment="Center"/></DockPanel>
      <StackPanel Name="MpMine"/>
      <DockPanel Margin="0,16,0,10"><Button Name="MpRefresh" DockPanel.Dock="Right" Content="Atualizar" Height="36" MinWidth="104" FontSize="13.5" Background="#1C2140"/><Button Name="MpApp" DockPanel.Dock="Right" Content="Abrir o aplicativo" Height="36" MinWidth="150" Margin="0,0,8,0" FontSize="13.5" Background="#1C2140" ToolTip="Servidores em uma janela própria, com atalho na área de trabalho"/>
       <Grid DockPanel.Dock="Right" Width="230" Margin="12,0,8,0"><TextBox Name="MpFind" MaxLength="24" Height="36" FontSize="14" Padding="10,0" VerticalContentAlignment="Center" Background="#111428" Foreground="#F2F5FC" CaretBrush="#F2F5FC" BorderBrush="#3A4270" AutomationProperties.Name="Buscar servidor"/><TextBlock Name="MpFindHint" Text="Buscar pelo nome" FontSize="14" Foreground="#5C6486" Margin="13,0" VerticalAlignment="Center" IsHitTestVisible="False"/></Grid>
       <TextBlock Text="Lista de servidores" FontSize="17" FontWeight="SemiBold" VerticalAlignment="Center"/></DockPanel>
      <StackPanel Name="MpCities"/>
     </StackPanel>
     <Border Name="MpForm" Visibility="Collapsed" CornerRadius="14" Background="#111428" BorderBrush="#20253F" BorderThickness="1" Padding="22,18"><StackPanel>
      <TextBlock Name="MpFormTitle" Text="Criar servidor" FontSize="18" FontWeight="SemiBold" Margin="0,0,0,12"/>
      <Grid><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="22"/><ColumnDefinition/></Grid.ColumnDefinitions>
       <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="14"/><RowDefinition Height="Auto"/><RowDefinition Height="14"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
       <StackPanel><TextBlock Text="Nome do servidor" FontSize="13.5" Foreground="#A3AAC8" Margin="0,0,0,6"/><TextBox Name="MpCityName" MaxLength="24" Height="40" FontSize="15" Padding="10,0" VerticalContentAlignment="Center" Background="#111428" Foreground="#F2F5FC" CaretBrush="#F2F5FC" BorderBrush="#3A4270"/></StackPanel>
       <Border Grid.Column="2"><StackPanel><TextBlock Text="Vagas" FontSize="13.5" Foreground="#A3AAC8" Margin="0,0,0,6"/><UniformGrid Rows="1"><Button Name="MpSeats4" Content="4" Height="38" FontSize="13.5" Margin="0,0,8,0" Background="#1C2140"/><Button Name="MpSeats8" Content="8" Height="38" FontSize="13.5" Margin="0,0,8,0" Background="#1C2140"/><Button Name="MpSeats12" Content="12" Height="38" FontSize="13.5" Margin="0,0,8,0" Background="#1C2140"/></UniformGrid></StackPanel></Border>
       <Border Grid.Row="2"><StackPanel><TextBlock Text="Aparece na lista de servidores?" FontSize="13.5" Foreground="#A3AAC8" Margin="0,0,0,6"/><UniformGrid Rows="1"><Button Name="MpPublicconvite" Content="Com código" Height="38" FontSize="13.5" Margin="0,0,8,0" Background="#1C2140"/><Button Name="MpPublicnao" Content="Não aparece" Height="38" FontSize="13.5" Margin="0,0,8,0" Background="#1C2140"/><Button Name="MpPublicsim" Content="Aberto" Height="38" FontSize="13.5" Margin="0,0,8,0" Background="#1C2140"/></UniformGrid></StackPanel></Border>
       <Border Grid.Row="2" Grid.Column="2"><StackPanel><TextBlock Text="Rua" FontSize="13.5" Foreground="#A3AAC8" Margin="0,0,0,6"/><UniformGrid Rows="1"><Button Name="MpStreetvazia" Content="Vazia" Height="38" FontSize="13.5" Margin="0,0,8,0" Background="#1C2140"/><Button Name="MpStreetviva" Content="Com movimento" Height="38" FontSize="13.5" Margin="0,0,8,0" Background="#1C2140"/></UniformGrid></StackPanel></Border>
       <Border Grid.Row="4"><StackPanel><TextBlock Text="Jogadores podem se ferir" FontSize="13.5" Foreground="#A3AAC8" Margin="0,0,0,6"/><UniformGrid Rows="1"><Button Name="MpPvpsim" Content="Sim" Height="38" FontSize="13.5" Margin="0,0,8,0" Background="#1C2140"/><Button Name="MpPvpnao" Content="Não" Height="38" FontSize="13.5" Margin="0,0,8,0" Background="#1C2140"/></UniformGrid></StackPanel></Border>
       <StackPanel Name="MpPlace" Grid.Row="4" Grid.Column="2"><TextBlock Text="Onde guardar" FontSize="13.5" Foreground="#A3AAC8" Margin="0,0,0,6"/>
        <DockPanel><Button Name="MpFolder" DockPanel.Dock="Right" Content="Escolher" Height="38" MinWidth="92" FontSize="13.5" Margin="0,0,8,0" Background="#1C2140"/><TextBlock Name="MpWhere" FontSize="13.5" VerticalAlignment="Center" TextTrimming="CharacterEllipsis" Margin="0,0,10,0"/></DockPanel></StackPanel></Grid>
      <TextBlock Name="MpFormNote" FontSize="13" Foreground="#FFDFA8" TextWrapping="Wrap" LineHeight="19" Margin="0,16,0,0"/>
      <DockPanel Margin="0,16,0,0" LastChildFill="False"><Button Name="MpFormOk" DockPanel.Dock="Right" Content="Criar servidor" Height="42" MinWidth="150" FontSize="15" Background="#F0246B"/><Button Name="MpFormBack" DockPanel.Dock="Right" Content="Voltar" Height="42" MinWidth="90" FontSize="14" Margin="0,0,10,0" Background="#1C2140"/>
       <Button Name="MpImport" Content="Já tenho uma pasta" Height="42" FontSize="13.5" Background="#1C2140"/><Button Name="MpNewCode" Content="Trocar código" Height="42" FontSize="13.5" Background="#1C2140"/><Button Name="MpDrop" Content="Esquecer servidor" Height="42" FontSize="13.5" Margin="10,0,0,0" Background="#1C2140"/></DockPanel>
     </StackPanel></Border>
     <Border Name="MpRoom" Visibility="Collapsed" CornerRadius="14" Background="#111428" BorderBrush="#2F9C82" BorderThickness="1.5" Padding="22,20"><StackPanel>
      <StackPanel Name="MpCodeBox"><TextBlock Text="Código da cidade" FontSize="13.5" Foreground="#A3AAC8"/>
       <DockPanel Margin="0,6,0,14"><Button Name="MpCopy" DockPanel.Dock="Right" Content="Copiar" Height="44" MinWidth="110" FontSize="15" Background="#F0246B"/><TextBlock Name="MpShow" FontSize="29" FontWeight="Bold" FontFamily="Consolas" VerticalAlignment="Center"/></DockPanel></StackPanel>
      <TextBlock Name="MpCity" Text="Na cidade" FontSize="13.5" Foreground="#A3AAC8" Margin="0,0,0,8"/>
      <UniformGrid Name="MpPeople" Columns="2" Margin="0,0,-10,0"/>
      <DockPanel Margin="0,8,0,0"><Button Name="MpLeave" DockPanel.Dock="Right" Content="Sair" Height="36" MinWidth="80" FontSize="13.5" Background="#1C2140"/><Button Name="MpClose" DockPanel.Dock="Right" Content="Fechar a cidade" Height="36" FontSize="13.5" Margin="0,0,10,0" Background="#1C2140"/><TextBlock Name="MpState" FontSize="15" Foreground="#FFDFA8" VerticalAlignment="Center" TextWrapping="Wrap" Margin="0,0,16,0"/></DockPanel>
      <ProgressBar Name="MpBar" Visibility="Collapsed" Height="8" Margin="0,14,0,0" Minimum="0" Maximum="100" Foreground="#46F8C0" Background="#090B17" BorderThickness="0" AutomationProperties.Name="Progresso do download"/>
     </StackPanel></Border>
     <TextBlock Name="MpError" FontSize="13.5" Foreground="#FFB02E" TextWrapping="Wrap" Margin="0,12,0,0"/>
     <Expander Name="MpHelp" Header="Como funciona e privacidade" FontSize="14" Foreground="#A3AAC8" Margin="0,14,0,0"><StackPanel Margin="4,10,0,0">
     <TextBlock FontSize="13.5" Foreground="#C3C9E2" TextWrapping="Wrap" LineHeight="20" Text="O servidor guarda nome, dinheiro, banco, mensagens, carros, roupas, fome, sede e lugar de cada um. O RP de jogar sozinho não muda. Hora, clima, trânsito, pedestres e os carros que vocês dirigem são os mesmos para quem está perto, e tiros ferem na tela de todos. As missões da história ficam de fora. Os mods e as atualizações da cidade chegam sozinhos quando você entra."/>
     <TextBlock FontSize="12.5" Foreground="#8A92B2" TextWrapping="Wrap" LineHeight="18" Margin="0,10,0,0" Text="Os PCs falam direto entre si: quem entra na sua cidade pode ver o seu endereço de internet, e o servidor em que você entra pode ver o seu. Para se acharem, usam serviços públicos (ntfy.sh, Cloudflare e Google), que veem esse endereço, mas não a conversa. O código de uma cidade aberta a todos também fica visível. Se o Windows perguntar, permita dimas-sala.exe e dimas-servidor.exe."/></StackPanel></Expander>
    </StackPanel></ScrollViewer>
    <ScrollViewer Name="Citizen" VerticalScrollBarVisibility="Auto" Visibility="Collapsed"><StackPanel Margin="0,0,10,12">
     <UniformGrid Name="Tabs" Columns="2"/>
     <Border CornerRadius="12" Background="#2A1E10" Padding="16,12" Margin="0,4,10,0"><TextBlock FontSize="13.5" Foreground="#FFDFA8" TextWrapping="Wrap" Text="Se o jogo não deixar pegar o celular na hora, o F3 abre uma tela com os mesmos aplicativos."/></Border>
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
     <Border CornerRadius="12" Background="#111428" BorderBrush="#20253F" BorderThickness="1" Padding="16,12" Margin="0,14,10,0"><TextBlock FontSize="13.5" Foreground="#C3C9E2" TextWrapping="Wrap" LineHeight="20" Text="Para salvar: aperte F3, abra Configurações e escolha Salvar jogo. Espere o aviso de jogo salvo antes de fechar."/></Border>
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
    if(!$s.on -and $script:rpUi.page -eq 'Friends' -and !$script:rpUi.mpForm){Update-MpSearch}
    if($s.on -and ++$script:rpUi.mpTick -ge 60){$script:rpUi.mpTick=0;Set-MpReady $PSScriptRoot ([int]$script:rpUi.mpReady)}
    if(!$s.on){$script:rpUi.mpReady=$false}
    # A cidade está numa versão mais nova: este painel se atualiza sozinho e volta para ela.
    if($s.newer -and !$script:rpUi.mpReady -and $script:rpUi.mpAsked -ne $s.newer){$script:rpUi.mpAsked=$s.newer;Start-CityUpdate $s.newer}
    $up=Get-CityUpdate
    if($s.newer -and $up.text -and ($up.busy -or !$s.loading)){$s.text=$up.text}
    if($up.busy){$s.canReady=$false}
    $key="$($s.on)|$($s.code)|$($s.text)|$($up.busy)|$($s.canReady)|$($script:rpUi.mpReady)|"+(@($s.people|ForEach-Object{"$($_.state)$($_.name)"}) -join '|')
    if(!$Force -and $key -ceq $script:rpUi.mpKey){return}
    $script:rpUi.mpKey=$key
    $form=[bool]$script:rpUi.mpForm
    $w.FindName('MpIdle').Visibility=if($s.on -or $form){'Collapsed'}else{'Visible'}
    $w.FindName('MpForm').Visibility=if($form -and !$s.on){'Visible'}else{'Collapsed'}
    $w.FindName('MpRoom').Visibility=if($s.on){'Visible'}else{'Collapsed'}
    $w.FindName('MpHelp').Visibility=if($s.on -or $form){'Collapsed'}else{'Visible'}
    Update-RpGo $s
    $w.FindName('MpClose').Visibility=if($s.own -and (Get-MpHost $PSScriptRoot)){'Visible'}else{'Collapsed'}
    if($s.on -and !$s.own -and $s.city){$room=Get-MpRoom $PSScriptRoot;if($room){try{Save-MpVisit $PSScriptRoot $room.code $s.city}catch{}}}
    if(!$s.on){Update-MpCities}
    if(!$s.on){if($s.text){$w.FindName('MpError').Text=$s.text};return}
    $w.FindName('MpCity').Text=if($s.city){$s.city}else{'Na cidade'}
    $w.FindName('MpCodeBox').Visibility=if($s.own){'Visible'}else{'Collapsed'}
    $w.FindName('MpShow').Text=if($s.code){$s.code}else{'Criando...'}
    $w.FindName('MpCopy').IsEnabled=[bool]$s.code
    $w.FindName('MpState').Text=$s.text
    $bar=$w.FindName('MpBar')
    $bar.Visibility=if($up.busy -or $s.loading){'Visible'}else{'Collapsed'}
    $bar.Value=if($up.busy){$up.percent}elseif($s.total){[Math]::Min(100,100*$s.got/$s.total)}else{0}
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
# A lista é pedida à parte, ao abrir a página e a cada dois minutos com ela na tela.
function Update-MpSearch([switch]$Now){
    $q=$script:rpUi.search
    if($q.job){
        if(!$q.job.HasExited){if($q.watch.Elapsed.TotalSeconds -gt 15){try{$q.job.Kill()}catch{}};return}
        $q.job.Dispose();$q.job=$null
        try{$got=Read-MpSearch ([IO.File]::ReadAllText("$PSScriptRoot\RP\servidores.txt"))}catch{$got=[pscustomobject]@{online=$false;rows=@()}}
        if($got.online){$q.found=$got}else{$q.found=[pscustomobject]@{online=$false;rows=@()}}
        $q.done=$true;$q.watch.Restart();Update-MpCities;return
    }
    # Pedidos seguidos seriam recusados pelo quadro de avisos.
    $gap=if($Now){10}else{120}
    if($q.done -and $q.watch.Elapsed.TotalSeconds -lt $gap){return}
    try{$q.job=Start-MpSearch $PSScriptRoot;$q.watch.Restart()}catch{$q.done=$true;$q.watch.Restart()}
    Update-MpCities
}
function New-MpButton([string]$text,$tag,[string]$color,[scriptblock]$go){
    $b=[Windows.Controls.Button]::new();$b.Content=$text;$b.Tag=$tag;$b.Height=36;$b.MinWidth=84;$b.FontSize=13.5;$b.Padding='14,0';$b.Margin='8,0,0,0';$b.Background=Get-RpBrush $color
    $b.Add_Click($go);return $b
}
function New-MpTag([string]$text,[string]$color,[string]$back){
    $b=[Windows.Controls.Border]::new();$b.CornerRadius=9;$b.Padding='9,2,9,3';$b.Margin='0,0,8,0';$b.Background=Get-RpBrush $back;$b.VerticalAlignment='Center'
    $b.Child=New-RpText $text 12.5 $color 'SemiBold';return $b
}
function New-MpRow($c){
    $own=$c.kind -eq 'own';$q=$script:rpUi.search
    $card=[Windows.Controls.Border]::new();$card.CornerRadius=12;$card.Padding='18,13';$card.Margin='0,0,0,8';$card.BorderThickness=1
    $card.Background=Get-RpBrush '#111428';$card.BorderBrush=Get-RpBrush $(if($own -and $c.open){'#2F9C82'}else{'#20253F'})
    $row=[Windows.Controls.DockPanel]::new()
    $side=[Windows.Controls.StackPanel]::new();$side.Orientation='Horizontal';$side.VerticalAlignment='Center';[Windows.Controls.DockPanel]::SetDock($side,'Right')
    if($own){
        if($c.open){[void]$side.Children.Add((New-MpButton 'Fechar' $c '#1C2140' {Close-MpCity $this.Tag}))}
        [void]$side.Children.Add((New-MpButton 'Configurar' $c '#1C2140' {Open-MpForm $this.Tag}))
    }elseif($c.kind -eq 'saved' -and !$c.open){[void]$side.Children.Add((New-MpButton 'Tirar' $c '#1C2140' {Remove-MpVisit $PSScriptRoot $this.Tag.code;Update-MpCities}))}
    elseif($c.seats){
        # Os números ficam sempre na mesma coluna.
        $n=New-RpText "$($c.players)/$($c.seats)" 17 $(if($c.players -ge $c.seats){'#FFB02E'}else{'#F2F5FC'}) 'SemiBold';$n.TextAlignment='Right'
        $u=New-RpText 'jogadores' 11.5 '#8A92B2';$u.TextAlignment='Right'
        $box=[Windows.Controls.StackPanel]::new();$box.Width=70;$box.Margin='0,0,10,0';$box.VerticalAlignment='Center';[void]$box.Children.Add($n);[void]$box.Children.Add($u);[void]$side.Children.Add($box)
    }
    [void]$side.Children.Add((New-MpButton $(if($own -and !$c.open){'Abrir'}else{'Entrar'}) $c $(if($c.open -or $own){'#F0246B'}else{'#3A1233'}) {Enter-MpCity $this.Tag}))
    $body=[Windows.Controls.StackPanel]::new();$body.VerticalAlignment='Center'
    $name=New-RpText $c.name 16.5 '#F2F5FC' 'SemiBold';$name.TextWrapping='NoWrap';$name.TextTrimming='CharacterEllipsis'
    $tags=[Windows.Controls.StackPanel]::new();$tags.Orientation='Horizontal';$tags.Margin='0,6,0,0'
    [void]$tags.Children.Add($(if($c.open){New-MpTag 'Aberto' '#46F8C0' '#0F2B2A'}elseif($own -or $q.done -and $q.found.online){New-MpTag 'Fechado' '#A3AAC8' '#1C2140'}elseif(!$q.done){New-MpTag 'Procurando' '#A3AAC8' '#1C2140'}else{New-MpTag 'Sem resposta' '#FFB02E' '#2A1E10'}))
    if($own){[void]$tags.Children.Add($(if($c.public){New-MpTag $(if($c.look -eq 'sim'){'Na lista, aberto'}else{'Na lista, com código'}) '#46F8C0' '#0F2B2A'}else{New-MpTag 'Fora da lista' '#FFB02E' '#2A1E10'}))}
    $bits=@()
    if($own){$bits+=if($c.open -and $null -ne $c.players){"$($c.players) de $($c.seats) jogadores"}else{"até $($c.seats) jogadores"}}
    elseif($c.kind -eq 'locked'){$bits+='Pede código'}
    elseif($c.kind -eq 'saved'){$bits+='Você já entrou'}
    if($c.mods){$bits+=if($c.mods -eq 1){'1 arquivo de mod'}else{"$($c.mods) arquivos de mods"}}
    if($bits){$about=New-RpText ($bits -join '   ·   ') 13 '#A3AAC8';$about.VerticalAlignment='Center';$about.TextWrapping='NoWrap';[void]$tags.Children.Add($about)}
    [void]$body.Children.Add($name);[void]$body.Children.Add($tags)
    foreach($x in $side,$body){[void]$row.Children.Add($x)}
    if(!$own){$card.Child=$row;return $card}
    # Quem é dono precisa saber por que os amigos não veem o servidor, e como chamá-los.
    $all=[Windows.Controls.StackPanel]::new();[void]$all.Children.Add($row)
    $line=[Windows.Controls.Border]::new();$line.Height=1;$line.Background=Get-RpBrush '#20253F';$line.Margin='0,13,0,11';[void]$all.Children.Add($line)
    $foot=[Windows.Controls.DockPanel]::new()
    $acts=[Windows.Controls.StackPanel]::new();$acts.Orientation='Horizontal';[Windows.Controls.DockPanel]::SetDock($acts,'Right')
    if($c.code){[void]$acts.Children.Add((New-MpButton 'Copiar código' $c '#1C2140' {try{[Windows.Clipboard]::SetText($this.Tag.code);$this.Content='Copiado'}catch{Show-MpError 'Não consegui copiar. Tente de novo.'}}))}
    if(!$c.public){[void]$acts.Children.Add((New-MpButton 'Mostrar na lista' $c '#1C2140' {Show-MpCityToAll $this.Tag}))}
    $why=New-RpText $(if($c.look -eq 'convite'){'Aparece na lista enquanto estiver aberto. Para entrar, seus amigos precisam do código.'}elseif($c.public){'Aparece na lista enquanto estiver aberto. Qualquer pessoa entra.'}else{'Seus amigos não veem este servidor na lista. Mande o código ou mostre na lista.'}) 13 $(if($c.public){'#A3AAC8'}else{'#FFDFA8'});$why.VerticalAlignment='Center'
    [void]$foot.Children.Add($acts);[void]$foot.Children.Add($why);[void]$all.Children.Add($foot)
    $card.Child=$all;return $card
}
# Só o dono decide mostrar, e sabendo o que isso expõe.
function Show-MpCityToAll($c){
    if([Windows.MessageBox]::Show($script:rpUi.win,"Mostrar `"$($c.name)`" na lista?`n`nTodos vão ver o nome e quantos jogam. Só entra quem tiver o código, e o seu endereço de internet não aparece.",'Dimas Vodka','YesNo','Question') -ne 'Yes'){return}
    try{
        Write-MpConfig $c.folder ([ordered]@{publica='convite'})
        $script:rpUi.search.key='';Update-MpCities
        Show-MpError $(if($c.open){'Pronto. Feche e abra o servidor para ele aparecer na lista.'}else{'Pronto. Ele aparece na lista quando você abrir.'})
    }catch{Show-MpError $_.Exception.Message}
}
function Update-MpCities {
    $w=$script:rpUi.win;$q=$script:rpUi.search
    $find=$w.FindName('MpFind').Text;$w.FindName('MpFindHint').Visibility=if($find){'Collapsed'}else{'Visible'}
    $w.FindName('MpRefresh').Content=if($q.job){'Buscando...'}else{'Atualizar'}
    # A busca vale para a lista; os meus ficam sempre à vista.
    $mine=@((Get-MpList $PSScriptRoot $q.found)|Where-Object kind -eq 'own')
    $list=@((Get-MpList $PSScriptRoot $q.found $find)|Where-Object kind -ne 'own')
    $key="$($q.done)|$($q.found.online)|$find|"+(ConvertTo-Json @($mine+$list) -Compress -Depth 3)
    if($key -ceq $q.key){return}
    $q.key=$key
    $own=$w.FindName('MpMine');$own.Children.Clear()
    foreach($c in $mine){[void]$own.Children.Add((New-MpRow $c))}
    if(!$mine.Count){$t=New-RpText 'Você ainda não tem um servidor. Crie um para jogar com os seus amigos.' 13.5 '#A3AAC8';$t.Margin='2,0,0,4';[void]$own.Children.Add($t)}
    $box=$w.FindName('MpCities');$box.Children.Clear()
    foreach($c in $list){[void]$box.Children.Add((New-MpRow $c))}
    $say=if($q.done -and !$q.found.online){'A lista não respondeu agora. Entrar com o código continua funcionando.'}
        elseif(!$q.done){'Procurando servidores...'}
        elseif(!$list.Count){if($find){"Nenhum servidor com `"$($find.Trim())`"."}else{'Nenhum servidor na lista agora. Servidores fora da lista só entram com o código.'}}
    if($say){$t=New-RpText $say 13.5 '#A3AAC8';$t.Margin='2,2,0,8';[void]$box.Children.Add($t)}
}
function Show-MpError([string]$text){$script:rpUi.win.FindName('MpError').Text=$text}
function Enter-MpCity($c){
    Show-MpError ''
    if($c.kind -eq 'locked'){Show-MpError "`"$($c.name)`" pede o código. Peça a quem abriu o servidor e escreva aqui em cima.";[void]$script:rpUi.win.FindName('MpCode').Focus();return}
    if($c.kind -ne 'own'){$script:rpUi.win.FindName('MpCode').Text=$c.code;Invoke-MpRoom 'entrar';return}
    try{
        $open=Get-MpHost $PSScriptRoot
        if($open -and $open.folder -ne $c.folder){
            if([Windows.MessageBox]::Show($script:rpUi.win,'Só um servidor fica aberto por vez neste PC. Abrir este fecha o outro e tira quem estiver nele. Continuar?','Dimas Vodka','YesNo','Question') -ne 'Yes'){return}
            Stop-MpHost $PSScriptRoot
        }
        Select-MpCity $PSScriptRoot $c.folder
        Invoke-MpRoom 'criar'
    }catch{Show-MpError $_.Exception.Message}
}
function Close-MpCity($c){
    if([Windows.MessageBox]::Show($script:rpUi.win,'Fechar o servidor tira todos que estão nele. O progresso já está salvo. Fechar?','Dimas Vodka','YesNo','Question') -ne 'Yes'){return}
    Stop-MpRoom $PSScriptRoot;Stop-MpHost $PSScriptRoot;Update-MpPage -Force
}
# O mesmo formulário cria e configura. Ao configurar, só muda o que a pessoa escolher.
$mpChoices=[ordered]@{MpSeats=@('4','8','12');MpPublic=@('convite','nao','sim');MpStreet=@('vazia','viva');MpPvp=@('sim','nao')}
function Set-MpChoice([string]$group,[string]$value){
    $script:rpUi.mpForm.pick[$group]=$value
    foreach($v in $mpChoices[$group]){
        $b=$script:rpUi.win.FindName("$group$v");$on=$v -ceq $value
        $b.Background=Get-RpBrush $(if($on){'#8A1650'}else{'#1C2140'})
        [Windows.Automation.AutomationProperties]::SetItemStatus($b,$(if($on){'Escolhido'}else{''}))
    }
    Update-MpFormNote
}
function Update-MpFormNote {
    $f=$script:rpUi.mpForm
    $text=if($f.pick.MpPublic -eq 'sim'){'Na lista: qualquer pessoa vê o nome do servidor, entra sem convite e pode ver o seu endereço de internet. Você pode expulsar e banir.'}
        elseif($f.pick.MpPublic -eq 'convite'){'Com código: todos veem o nome na lista, com cadeado. Só entra quem receber o código, e o seu endereço de internet não aparece.'}
        else{'Não aparece: seus amigos não vão ver o servidor. Só entra quem receber o código de você.'}
    if($f.folder){$text+=' As mudanças valem na próxima vez que o servidor abrir.'}
    $script:rpUi.win.FindName('MpFormNote').Text=$text
}
function Open-MpForm($c=$null){
    $w=$script:rpUi.win;Show-MpError ''
    $script:rpUi.mpForm=@{folder=$(if($c){$c.folder});root='';pick=@{}}
    $cfg=if($c){Read-MpConfig $c.folder}else{@{}}
    $w.FindName('MpFormTitle').Text=if($c){"Configurar $($c.name)"}else{'Criar servidor'}
    $w.FindName('MpFormOk').Content=if($c){'Salvar'}else{'Criar e abrir'}
    $w.FindName('MpCityName').Text=if($c){$c.name}else{''}
    foreach($n in 'MpPlace','MpImport'){$w.FindName($n).Visibility=if($c){'Collapsed'}else{'Visible'}}
    foreach($n in 'MpNewCode','MpDrop'){$w.FindName($n).Visibility=if($c){'Visible'}else{'Collapsed'}}
    $w.FindName('MpNewCode').IsEnabled=[bool]($c -and [IO.File]::Exists("$($c.folder)\cidade.db"))
    $w.FindName('MpWhere').Text='Pasta do Dimas Vodka';$w.FindName('MpWhere').ToolTip=$null
    $street=@('carros_andando','carros_parados','pedestres','populacao_total'|ForEach-Object{[string]$cfg[$_]}) -join ','
    Set-MpChoice 'MpSeats' $(if($c){[string]$c.seats}else{'8'})
    Set-MpChoice 'MpPublic' $(if($c){$c.look}else{'convite'})
    Set-MpChoice 'MpStreet' $(if(!$c -or $street -eq '0,0,0,0'){'vazia'}elseif($street -in '28,14,26,240','12,8,12,96'){'viva'}else{''})
    Set-MpChoice 'MpPvp' $(if($cfg.pvp -in 'nao','não'){'nao'}else{'sim'})
    $script:rpUi.mpForm.was=$script:rpUi.mpForm.pick.Clone();$script:rpUi.mpForm.name=$w.FindName('MpCityName').Text
    Update-MpPage -Force
    [void]$w.FindName('MpCityName').Focus()
}
function Close-MpForm {$script:rpUi.mpForm=$null;$script:rpUi.search.key='';Update-MpPage -Force}
function Save-MpForm {
    $f=$script:rpUi.mpForm;$name=$script:rpUi.win.FindName('MpCityName').Text.Trim();Show-MpError ''
    try{
        $set=[ordered]@{}
        if(!$f.folder -or $name -cne $f.name){if(!($name -replace '[^\p{L}\p{Nd}]','')){throw 'Escolha um nome para o servidor.'};$set.nome=ConvertTo-MpName $name}
        $map=@{MpSeats='vagas';MpPublic='publica';MpPvp='pvp'}
        foreach($g in $mpChoices.Keys){
            $v=$f.pick[$g];if(!$v -or $f.folder -and $v -ceq $f.was[$g]){continue}
            if($g -eq 'MpStreet'){$n=if($v -eq 'viva'){28,14,26,240}else{0,0,0,0};$set.carros_andando=$n[0];$set.carros_parados=$n[1];$set.pedestres=$n[2];$set.populacao_total=$n[3]}
            else{$set[$map[$g]]=$v}
        }
        if($f.folder){if($set.Count){Write-MpConfig $f.folder $set};Close-MpForm;return}
        $dir=New-MpCity $PSScriptRoot $f.root $set
        Close-MpForm
        Enter-MpCity ([pscustomobject]@{kind='own';folder=$dir})
    }catch{Show-MpError $_.Exception.Message}
}
function Select-MpFolder([string]$text){
    Add-Type -AssemblyName System.Windows.Forms
    $d=[Windows.Forms.FolderBrowserDialog]::new();$d.Description=$text
    try{if($d.ShowDialog() -eq 'OK'){return $d.SelectedPath}}finally{$d.Dispose()}
}
# Dentro da cidade, o botão grande entra na hora, sem esperar os outros.
function Update-RpGo($s){
    $w=$script:rpUi.win
    $w.FindName('Go').Content=if(!$s.on){'Jogar GTA6 RP   ›'}elseif($script:rpUi.mpReady){'Abrindo...'}else{'Entrar na cidade   ›'}
    $busy=(Get-CityUpdate).busy
    $w.FindName('MpLeave').IsEnabled=!$busy;$w.FindName('Back').IsEnabled=!$busy
    $w.FindName('Go').IsEnabled=!$busy -and $script:rpUi.ok -and (!$s.on -or $s.canReady -or $script:rpUi.mpReady)
    if($s.on -and $script:rpUi.ok){$w.FindName('Ready').Text=if($script:rpUi.mpReady){'O jogo abre em instantes.'}elseif($s.canReady){'Seu personagem chegou. É só entrar.'}else{'O botão libera quando tudo desta cidade chegar.'}}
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
    # Sem isto a pessoa entrava como "Jogador" e ninguém sabia quem era.
    $who=$w.FindName('MpName');if((ConvertTo-MpName $who.Text) -eq 'Jogador'){$w.FindName('MpError').Text='Escreva o seu nome antes de entrar.';[void]$who.Focus();return}
    try{if(!$Teste){Assert-MpSave $PSScriptRoot};Start-MpRoom $PSScriptRoot $mode $w.FindName('MpName').Text $w.FindName('MpCode').Text}catch{$w.FindName('MpError').Text=$_.Exception.Message}
    Update-MpPage -Force
}
function Update-RpState {
    $w=$script:rpUi.win
    $s=Get-RpStatus $PSScriptRoot
    $busy=[bool](Get-Process vodka -ErrorAction SilentlyContinue)
    $w.FindName('Who').Text=if($s.name){$s.name}else{'Ainda sem documento'}
    $w.FindName('When').Text=if($s.own){'Último save do RP: '+$s.ownDate.ToString('dd/MM/yyyy HH:mm')}else{'Aperte F3 no jogo para criar.'}
    $rows=@(
        @($s.engine,$(if($s.engine){'Motor instalado'}else{'Falta o motor. Reinstale a beta.'})),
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
    $script:rpUi=@{win=$w;page='';keys=@{};pads=@{};hit=@{};timer=$null;play=$false;rail=@{};padWait=0;ok=$false;mpReady=$false;mpGo=0;mpTick=0;mpKey='';mpAsked='';mpForm=$null;search=@{job=$null;done=$false;key='-';watch=[Diagnostics.Stopwatch]::StartNew();found=[pscustomobject]@{online=$false;rows=@()}}}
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
    foreach($s in @('Clique em Jogar GTA6 RP','O jogo abre pelo motor padrão, com os mods já ligados.'),@('Entre na cidade','Continue o jogo e espere poder andar pela rua.'),@('Aperte F3 e faça seu documento','Digite seu nome. Depois disso, o F3 abre o celular.'),@('Cuide da fome e da sede','Os medidores ficam no canto da tela. Coma, beba e use os aplicativos do celular.')){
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
    $w.FindName('MpNew').Add_Click({Open-MpForm})
    $w.FindName('MpRefresh').Add_Click({Update-MpSearch -Now})
    if(![IO.File]::Exists("$PSScriptRoot\dimas-online.exe")){$w.FindName('MpApp').Visibility='Collapsed'}
    $w.FindName('MpApp').Add_Click({try{Add-MpShortcut $PSScriptRoot;Start-Process -FilePath "$PSScriptRoot\dimas-online.exe" -WorkingDirectory $PSScriptRoot}catch{Show-MpError $_.Exception.Message}})
    $w.FindName('MpFind').Add_TextChanged({Update-MpCities})
    $w.FindName('MpFormBack').Add_Click({Show-MpError '';Close-MpForm})
    $w.FindName('MpFormOk').Add_Click({Save-MpForm})
    foreach($g in $mpChoices.Keys){foreach($v in $mpChoices[$g]){$b=$w.FindName("$g$v");$b.Tag=@($g,$v);$b.Add_Click({Set-MpChoice $this.Tag[0] $this.Tag[1]})}}
    $w.FindName('MpFolder').Add_Click({
        $d=Select-MpFolder 'Em que pasta guardar o servidor novo'
        if($d){$script:rpUi.mpForm.root=$d;$script:rpUi.win.FindName('MpWhere').Text=$d;$script:rpUi.win.FindName('MpWhere').ToolTip=$d}
    })
    $w.FindName('MpImport').Add_Click({
        $d=Select-MpFolder 'Pasta de um servidor que você já tem'
        if($d){try{[void](Add-MpCity $PSScriptRoot $d);Close-MpForm}catch{Show-MpError $_.Exception.Message}}
    })
    $w.FindName('MpDrop').Add_Click({
        try{Remove-MpCity $PSScriptRoot $script:rpUi.mpForm.folder;Close-MpForm;Show-MpError 'Saiu da lista. A pasta do servidor continua no disco.'}catch{Show-MpError $_.Exception.Message}
    })
    $w.FindName('MpNewCode').Add_Click({
        if([Windows.MessageBox]::Show($script:rpUi.win,'O código atual deixa de valer e seus amigos vão precisar do novo. Os personagens continuam. Se o servidor estiver aberto, ele fecha. Trocar?','Dimas Vodka','YesNo') -ne 'Yes'){return}
        try{Select-MpCity $PSScriptRoot $script:rpUi.mpForm.folder;Reset-MpCode $PSScriptRoot;Close-MpForm;Show-MpError 'Código trocado. Abra o servidor para ver o novo.'}catch{Show-MpError $_.Exception.Message}
    })
    $w.FindName('MpJoin').Add_Click({Invoke-MpRoom 'entrar'})
    $w.FindName('MpLeave').Add_Click({Stop-MpRoom $PSScriptRoot;Update-MpPage -Force})
    $w.FindName('MpClose').Add_Click({
        if([Windows.MessageBox]::Show('Fechar a cidade tira todos que estão nela. O progresso já está salvo. Fechar?','Dimas Vodka','YesNo','Question') -eq 'Yes'){Stop-MpRoom $PSScriptRoot;Stop-MpHost $PSScriptRoot;Update-MpPage -Force}
    })
    $w.FindName('MpCopy').Add_Click({try{[Windows.Clipboard]::SetText($script:rpUi.win.FindName('MpShow').Text);$script:rpUi.win.FindName('MpCopy').Content='Copiado'}catch{$script:rpUi.win.FindName('MpError').Text='Não consegui copiar. Tente de novo.'}})
    $hint={foreach($n in 'MpName','MpCode'){$script:rpUi.win.FindName("$($n)Hint").Visibility=if($script:rpUi.win.FindName($n).Text){'Collapsed'}else{'Visible'}}}
    $w.FindName('MpName').Add_TextChanged($hint);$w.FindName('MpCode').Add_TextChanged($hint)
    $was=[string](Get-RpStatus $PSScriptRoot).name;$w.FindName('MpName').Text=if($was){ConvertTo-MpName $was}else{''};& $hint
    $w.FindName('Back').Add_Click({$script:rpUi.win.Close()})
    $w.FindName('Go').Add_Click({Invoke-RpGo})
    $w.Add_Closed({$script:rpUi.mpTimer.Stop();if($script:rpUi.search.job){try{$script:rpUi.search.job.Kill()}catch{}};if(!$script:rpUi.play){Set-MpReady $PSScriptRoot 0};if($script:rpUi.timer){$script:rpUi.timer.Stop()}})
    Update-RpScore
    Update-RpState
    Open-RpPage 'Start'
    Update-MpPage -Force;$script:rpUi.mpTimer.Start()
    return $w
}
function Show-RpWindow([string]$page='Start',$return=$null){
    $w=New-RpWindow
    Open-RpPage $page
    if($return){
        $w.FindName('MpName').Text=$return.name
        if(!$return.own){$w.FindName('MpCode').Text=$return.code}
        Invoke-MpRoom $(if($return.own){'criar'}else{'entrar'})
    }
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
# O painel acabou de se atualizar para entrar numa cidade: volta para ela.
function Resume-MpCity {
    $back=Read-MpReturn $PSScriptRoot
    if($back){try{Show-RpWindow 'Friends' $back}catch{[void][Windows.MessageBox]::Show($win,$_.Exception.Message,'Dimas Vodka')}}
}
# Sem jogo aberto, fechar o painel fecha a sala.
$win.Add_Closed({if(!(Get-Process vodka -ErrorAction SilentlyContinue)){Stop-MpRoom $PSScriptRoot}})
$win.FindName('RpProgress').Add_Click({
    try{Show-RpWindow 'Progress'}catch{[void][Windows.MessageBox]::Show($win,$_.Exception.Message,'Dimas Vodka')}
})
foreach($id in 'RpOpen','RpTab'){$win.FindName($id).Add_Click({
    try{Show-RpWindow}catch{[void][Windows.MessageBox]::Show($win,$_.Exception.Message,'Dimas Vodka')}
})}
