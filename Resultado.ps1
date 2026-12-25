# O que a janela de fim de partida decide, mostra e grava.
[xml]$resultLayout=@'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="Dimas Vodka · Como foi?" Width="640" SizeToContent="Height" ResizeMode="NoResize" WindowStartupLocation="CenterScreen" Background="#090B17" Foreground="#F5F2FF" FontFamily="Segoe UI">
<Window.Resources>
 <Style TargetType="Button"><Setter Property="Foreground" Value="#F5F2FF"/><Setter Property="Background" Value="#1C2140"/><Setter Property="BorderBrush" Value="#30365C"/><Setter Property="BorderThickness" Value="1"/><Setter Property="FontSize" Value="14"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Height" Value="42"/><Setter Property="Padding" Value="20,0"/><Setter Property="Cursor" Value="Hand"/>
  <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border Name="B" CornerRadius="9" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}" VerticalAlignment="Center"/></Border>
   <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Opacity" Value=".88"/></Trigger><Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="B" Property="BorderBrush" Value="#FFFFFF"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter TargetName="B" Property="Opacity" Value=".4"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter>
 </Style>
 <Style TargetType="CheckBox"><Setter Property="Foreground" Value="#D5DAF0"/><Setter Property="FontSize" Value="14"/><Setter Property="VerticalContentAlignment" Value="Center"/><Setter Property="Margin" Value="0,5,18,5"/></Style>
</Window.Resources>
<ScrollViewer VerticalScrollBarVisibility="Auto"><StackPanel Margin="30,24,30,24">
 <TextBlock Name="Title" FontSize="25" FontWeight="Bold" TextWrapping="Wrap"/>
 <TextBlock Name="Lead" FontSize="14.5" Foreground="#A3AAC8" TextWrapping="Wrap" Margin="0,6,0,0"/>
 <Button Name="Safe" Content="Tentar de novo com ajustes seguros   ›" Height="46" Margin="0,18,0,0" BorderThickness="0" Visibility="Collapsed"><Button.Background><LinearGradientBrush StartPoint="0,0" EndPoint="1,0"><GradientStop Color="#FF2E8B"/><GradientStop Offset="1" Color="#C224A8"/></LinearGradientBrush></Button.Background></Button>
 <UniformGrid Name="Answers" Columns="2" Margin="0,18,0,0"><Button Name="Good" Content="Funcionou bem" Margin="0,0,6,0" Height="50"/><Button Name="Bad" Content="Tive um problema" Margin="6,0,0,0" Height="50"/></UniformGrid>
 <StackPanel Name="Problems" Visibility="Collapsed" Margin="0,16,0,0">
  <TextBlock Text="O que aconteceu?" FontSize="15" FontWeight="SemiBold" Margin="0,0,0,4"/>
  <WrapPanel><CheckBox Name="Crash" Content="Fechou ou travou"/><CheckBox Name="Image" Content="Imagem com defeito"/><CheckBox Name="Slow" Content="FPS baixo"/><CheckBox Name="Mod" Content="Um mod não funcionou"/><CheckBox Name="Input" Content="Teclado ou controle"/><CheckBox Name="Sound" Content="Som"/></WrapPanel>
  <TextBox Name="Words" MaxLength="600" Height="66" Margin="0,8,0,0" Padding="9,7" TextWrapping="Wrap" AcceptsReturn="True" VerticalScrollBarVisibility="Auto" FontSize="14" Background="#111428" Foreground="#F5F2FF" CaretBrush="White" BorderBrush="#30365C" AutomationProperties.Name="Conte o que aconteceu, se quiser"/>
  <TextBlock Text="Conte com suas palavras, se quiser." FontSize="12.5" Foreground="#A3AAC8" Margin="0,4,0,0"/>
 </StackPanel>
 <StackPanel Name="Make" Visibility="Collapsed" Margin="0,16,0,0">
  <Button Name="Create" Content="Criar arquivo de teste" Height="46" BorderThickness="0"><Button.Background><LinearGradientBrush StartPoint="0,0" EndPoint="1,0"><GradientStop Color="#FF2E8B"/><GradientStop Offset="1" Color="#C224A8"/></LinearGradientBrush></Button.Background></Button>
  <TextBlock Name="Note" FontSize="13" Foreground="#A3AAC8" TextWrapping="Wrap" Margin="0,10,0,0" Text="O arquivo leva a placa, o FPS, os ajustes da partida, os últimos avisos do motor e a sua resposta. Não leva seu nome, pastas nem saves. Nada é enviado sozinho."/>
 </StackPanel>
 <DockPanel Margin="0,18,0,0"><Button Name="Quit" DockPanel.Dock="Right" IsCancel="True" Content="Agora não" Height="36" FontSize="13"/><CheckBox Name="Never" Content="Não perguntar mais" FontSize="13"/></DockPanel>
</StackPanel></ScrollViewer></Window>
'@
$resultMark='.dimas-opiniao'
$resultOff='sem-pergunta.txt'
# abertura: caiu antes de jogar; falha: caiu jogando; normal: saiu como devia.
function Get-ResultKind($summary,[double]$minutes){
    if(!$summary){return 'normal'}
    $failed=$summary.encerramento -in 'erro','gravacao' -or $summary.falhaGraficaLocal
    if(!$failed){return 'normal'}
    if(!$summary.janelas -and $minutes -lt 6){return 'abertura'}
    return 'falha'
}
# Falha sempre aparece. Partida normal pergunta uma vez por versão e modo, após uns minutos.
function Test-ResultQuestion([string]$base,[string]$kind,[bool]$rp,[double]$minutes){
    if([IO.File]::Exists((Get-LocalPath $base $resultOff))){return $false}
    if($kind -ne 'normal'){return $true}
    if($minutes -lt 5){return $false}
    $key="$([IO.File]::ReadAllText("$base\versao.txt").Trim()) $(if($rp){'rp'}else{'campanha'})"
    $file=Get-LocalPath $base $resultMark
    return !([IO.File]::Exists($file) -and @([IO.File]::ReadAllLines($file)) -ccontains $key)
}
function Save-ResultMark([string]$base,[bool]$rp){
    $key="$([IO.File]::ReadAllText("$base\versao.txt").Trim()) $(if($rp){'rp'}else{'campanha'})"
    $file=Get-LocalPath $base $resultMark
    $old=if([IO.File]::Exists($file)){@([IO.File]::ReadAllLines($file))}else{@()}
    if($old -cnotcontains $key){Write-LocalText $file ((@($old|Select-Object -Last 20)+$key) -join "`r`n")}
}
# Tira pastas, usuário, nome do PC, endereços e o nome do cidadão das linhas do motor.
function Hide-Personal([string]$line){
    $line=$line -replace '\x1b\[[0-9;]*m','' -replace '(?i)(?:\\\\[?.]\\)?[a-z]:[\\/][^"''|<>]*','<pasta>' -replace '\\\\[^\s"'']+','<pasta>'
    $line=$line -replace '(?i)(cidadão ).*$','$1<nome>' -replace '[\w.+-]+@[\w.-]+','<endereço>' -replace '\b\d{1,3}(?:\.\d{1,3}){3}\b(?=:\d)','<ip>'
    foreach($name in $env:USERNAME,$env:COMPUTERNAME){if($name -and $name.Length -ge 3){$line=$line -replace [regex]::Escape($name),'<nome>'}}
    if($line.Length -gt 300){$line=$line.Substring(0,300)}
    return $line
}
function Get-ResultLines([string]$file,[string]$pattern,[int]$most){
    if(![IO.File]::Exists($file)){return ,@()}
    return ,@(Get-Content -LiteralPath $file -Encoding UTF8 -Tail 4000|Where-Object {$_ -match $pattern}|Select-Object -Last $most|ForEach-Object {Hide-Personal $_})
}
function New-ResultReport([string]$base,$summary,[string]$kind,[bool]$rp,[double]$minutes,[string]$answer,[string[]]$problems,[string]$words){
    $x=[ordered]@{
        schema=1;tipo='Dimas-Vodka-teste-1'
        versao=[IO.File]::ReadAllText("$base\versao.txt").Trim()
        modo=$(if($rp){'GTA6 RP'}else{'Campanha'})
        encerrou=$kind;resposta=$answer;problemas=@($problems);comentario=$words.Trim()
        minutos=[math]::Round($minutes,1)
        motor=Get-ResultLines "$base\jogo.log" '\b(?:ERROR|WARN)\b|panick|fatal' 40
        rp=$(if($rp){Get-ResultLines "$base\RP\vise.log" 'Dimas RP|\[(?:ERROR|WARN)' 40}else{@()})
        partida=$null
    }
    if($rp -and [IO.File]::Exists("$base\RP\ultimo-erro.txt")){$x.erroRp=Hide-Personal ([IO.File]::ReadAllText("$base\RP\ultimo-erro.txt"))}
    if($summary){$x.partida=ConvertTo-SessionJson $summary|ConvertFrom-Json}
    return ($x|ConvertTo-Json -Depth 8)
}
function Save-ResultReport([string]$folder,[string]$text){
    $file=Join-Path $folder ('Dimas-Vodka-teste-'+[datetime]::Now.ToString('yyyyMMdd-HHmmss')+'.json')
    [IO.File]::WriteAllText($file,$text,[Text.UTF8Encoding]::new($false))
    return $file
}
function New-ResultWindow([string]$base,$summary,[string]$kind,[bool]$rp,[double]$minutes){
    Add-Type -AssemblyName PresentationFramework
    $w=[Windows.Markup.XamlReader]::Load([Xml.XmlNodeReader]::new($resultLayout))
    $script:result=@{win=$w;base=$base;summary=$summary;kind=$kind;rp=$rp;minutes=$minutes;answer='';file='';folder=[Environment]::GetFolderPath('Desktop')}
    $w.MaxHeight=[math]::Max(300,[Windows.SystemParameters]::WorkArea.Height-16)
    try{$w.Icon=[Windows.Media.Imaging.BitmapFrame]::Create([uri]::new("$base\logo.ico"),'None','OnLoad')}catch{}
    $mode=if($rp){'GTA6 RP'}else{'campanha'}
    if($kind -eq 'normal'){
        $w.FindName('Title').Text='Funcionou bem?'
        $fps=if($summary.medianaFPS){" Média de $([math]::Round($summary.medianaFPS)) FPS reais."}else{''}
        $w.FindName('Lead').Text="Você jogou $(if($rp){'o GTA6 RP'}else{'a campanha'}) por $([math]::Max(1,[math]::Round($minutes))) min.$fps Sua resposta ajuda quem está fazendo o Dimas Vodka."
    }else{
        $w.FindName('Title').Text=if($kind -eq 'abertura'){'O jogo não abriu direito'}else{'O jogo fechou com erro'}
        $w.FindName('Lead').Text=if($kind -eq 'abertura'){'Quase sempre ajustes mais leves resolvem. Seu progresso está guardado.'}else{'Seu último save está guardado. Você pode tentar com ajustes mais leves.'}
        $w.FindName('Safe').Visibility='Visible'
        $w.FindName('Answers').Visibility='Collapsed'
        $w.FindName('Crash').IsChecked=$true
        Set-ResultAnswer 'problema'
    }
    $w.FindName('Good').Add_Click({Set-ResultAnswer 'bem'})
    $w.FindName('Bad').Add_Click({Set-ResultAnswer 'problema'})
    $w.FindName('Create').Add_Click({Complete-Result})
    $w.FindName('Safe').Add_Click({
        $again='-NoProfile -STA -ExecutionPolicy RemoteSigned -File "'+$script:result.base+'\Menu.ps1" -Seguro'
        if($script:result.rp){$again+=' -Rp'}
        Start-Process -FilePath (Join-Path ([Environment]::SystemDirectory) 'WindowsPowerShell\v1.0\powershell.exe') -WindowStyle Hidden -WorkingDirectory $script:result.base -ArgumentList $again
        $script:result.win.Close()
    })
    $w.Add_Closed({
        try{
            if($script:result.win.FindName('Never').IsChecked){Write-LocalText (Get-LocalPath $script:result.base $resultOff) '1'}
            if($script:result.kind -eq 'normal'){Save-ResultMark $script:result.base $script:result.rp}
        }catch{}
    })
    return $w
}
function Set-ResultAnswer([string]$answer){
    $w=$script:result.win
    $script:result.answer=$answer
    $w.FindName('Good').BorderBrush=if($answer -eq 'bem'){'#46F8C0'}else{'#30365C'}
    $w.FindName('Bad').BorderBrush=if($answer -eq 'problema'){'#FFB02E'}else{'#30365C'}
    $w.FindName('Problems').Visibility=if($answer -eq 'problema'){'Visible'}else{'Collapsed'}
    $w.FindName('Make').Visibility='Visible'
}
function Complete-Result {
    $r=$script:result;$w=$r.win
    try{
        $names=@()
        if($r.answer -eq 'problema'){foreach($id in 'Crash','Image','Slow','Mod','Input','Sound'){if($w.FindName($id).IsChecked){$names+=[string]$w.FindName($id).Content}}}
        $words=if($r.answer -eq 'problema'){$w.FindName('Words').Text}else{''}
        $r.file=Save-ResultReport $r.folder (New-ResultReport $r.base $r.summary $r.kind $r.rp $r.minutes $r.answer $names $words)
        $w.FindName('Create').Content='Arquivo criado';$w.FindName('Create').IsEnabled=$false
        $w.FindName('Quit').Content='Fechar'
        $w.FindName('Note').Text="Está na Área de Trabalho: $([IO.Path]::GetFileName($r.file)). Mande esse arquivo para quem te passou o Dimas Vodka."
        if(!$r.quiet){Start-Process -FilePath "$env:windir\explorer.exe" -ArgumentList ('/select,"'+$r.file+'"')}
    }catch{$w.FindName('Note').Text='Não consegui gravar na Área de Trabalho. '+$_.Exception.Message}
}
function Show-ResultWindow([string]$base,$summary,[string]$kind,[bool]$rp,[double]$minutes){
    $w=New-ResultWindow $base $summary $kind $rp $minutes
    $w.Add_ContentRendered({[void]$script:result.win.Activate()})
    [void]$w.ShowDialog()
}
