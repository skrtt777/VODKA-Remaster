# Janela "Entrar no GitHub" e a linha da conta em Ajuda.
[xml]$ghLayout=@'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="Dimas Vodka · GitHub" Width="520" SizeToContent="Height" ResizeMode="NoResize" WindowStartupLocation="CenterOwner" ShowInTaskbar="False" Background="#0B0D1A" Foreground="#F5F2FF" FontFamily="Segoe UI">
<StackPanel Margin="30,24,30,24">
 <TextBlock Text="Entrar no GitHub" FontSize="25" FontWeight="Bold"/>
 <TextBlock Name="GhLead" FontSize="14.5" Foreground="#A3AAC8" TextWrapping="Wrap" LineHeight="21" Margin="0,6,0,16" Text="Use a conta que recebeu o convite do projeto. É só uma vez. Sua senha não passa por aqui, e o painel só consegue ler este projeto."/>
 <Border Background="#111428" BorderBrush="#20253F" BorderThickness="1" CornerRadius="12" Padding="18,14">
  <StackPanel><TextBlock Text="Seu código" FontSize="13" Foreground="#A3AAC8" HorizontalAlignment="Center"/><TextBlock Name="GhCode" Text="···· - ····" FontFamily="Consolas" FontSize="36" FontWeight="Bold" Foreground="#5CE1F2" HorizontalAlignment="Center" Margin="0,4,0,2"/></StackPanel>
 </Border>
 <TextBlock Name="GhStatus" FontSize="14" TextWrapping="Wrap" LineHeight="20" MinHeight="42" Margin="0,14,0,12" Text="Pedindo um código ao GitHub…"/>
 <DockPanel LastChildFill="False"><Button Name="GhGo" DockPanel.Dock="Right" Content="Copiar código e abrir o GitHub" IsEnabled="False" Height="42" FontSize="14.5" Padding="20,0"/><Button Name="GhClose" DockPanel.Dock="Left" Content="Cancelar" IsCancel="True" Height="42" FontSize="14.5" Padding="20,0"/></DockPanel>
</StackPanel></Window>
'@
function New-GhWindow{
    $w=[Windows.Markup.XamlReader]::Load([Xml.XmlNodeReader]::new($ghLayout))
    $w.Resources.MergedDictionaries.Add($win.Resources)
    return $w
}
function Update-GhWindow($w,$s){
    $go=$w.FindName('GhGo');$status=$w.FindName('GhStatus')
    if($s.login){
        $w.FindName('GhCode').Text='✓'
        $status.Text=if($s.access){"Pronto, $($s.login). As próximas versões chegam pelo botão de atualização."}else{"Você entrou como $($s.login). $($s.note)"}
        $go.IsEnabled=!$s.access;$go.Content='Abrir o convite';$w.FindName('GhClose').Content='Fechar'
    }elseif($s.error){
        $status.Text=$s.error;$go.IsEnabled=$false;$w.FindName('GhClose').Content='Fechar'
    }elseif($s.code -and !$go.IsEnabled){
        $w.FindName('GhCode').Text=$s.code
        $status.Text='Clique abaixo, cole o código na página do GitHub e confirme. Esta janela percebe sozinha.'
        $go.IsEnabled=$true
    }
}
function Show-GhLogin{
    $w=New-GhWindow
    $w.Owner=$win
    $s=[hashtable]::Synchronized(@{code='';login='';access=$false;note='';error='';cancel=$false})
    $job=[PowerShell]::Create()
    [void]$job.AddScript({param($base,$s)
        $ErrorActionPreference='Stop'
        try{. "$base\Transacao.ps1";. "$base\Conta.ps1";Connect-GhAccount $base $s}
        catch{$s.error=if($_.Exception.GetBaseException() -is [Net.WebException]){'Sem resposta do GitHub. Confira a internet e tente de novo.'}else{$_.Exception.Message}}
    }).AddArgument($PSScriptRoot).AddArgument($s)
    $w.Tag=@{s=$s;handle=$null}
    $w.Tag.handle=$job.BeginInvoke()
    $timer=[Windows.Threading.DispatcherTimer]::new()
    $timer.Interval=[timespan]::FromMilliseconds(250)
    $timer.Tag=$w
    $timer.Add_Tick({Update-GhWindow $this.Tag $this.Tag.Tag.s;if($this.Tag.Tag.handle.IsCompleted){$this.Stop();Update-GhWindow $this.Tag $this.Tag.Tag.s}})
    $w.FindName('GhGo').Tag=$s
    $w.FindName('GhGo').Add_Click({
        $page=if($this.Tag.login){"https://github.com/$ghRepo/invitations"}else{$ghDevicePage}
        if(!$this.Tag.login){try{[Windows.Clipboard]::SetText($this.Tag.code)}catch{}}
        try{Start-Process $page}catch{[void][Windows.MessageBox]::Show("Abra no navegador: $page",'Dimas Vodka')}
    })
    $timer.Start()
    try{[void]$w.ShowDialog()}finally{
        $timer.Stop();$s.cancel=$true
        [void]$job.BeginStop($null,$null)
    }
    Update-GhCard
    return [bool]$s.login
}
function Update-GhCard{
    $win.FindName('GhCard').Visibility=if(Test-GhReady){'Visible'}else{'Collapsed'}
    if(!(Test-GhReady)){return}
    $doc=Read-GhAccount $PSScriptRoot
    $win.FindName('GhLine').Text=if($doc){"Você entrou como $($doc.login). As versões de teste chegam pelo botão de atualização."}else{'Entre uma vez para receber as versões de teste direto no painel.'}
    $win.FindName('GhAction').Content=if($doc){'Sair'}else{'Entrar no GitHub'}
    $win.FindName('GhAction').Tag=[bool]$doc
}
$win.FindName('GhAction').Add_Click({
    if($updateState.busy){return}
    if($this.Tag){
        Remove-GhAccount $PSScriptRoot
        Update-GhCard
        Reset-UpdateButton
    }elseif(Show-GhLogin){Start-UpdateCheck $false}
})
Update-GhCard
