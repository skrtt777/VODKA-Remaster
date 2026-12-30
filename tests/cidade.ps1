# Cidade numa versão mais nova: baixa os mods, atualiza o painel sozinho e volta para ela. Sem rede, sem jogo e fora da área de trabalho.
param([string]$Fotos)
$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
$base=Join-Path ([IO.Path]::GetTempPath()) ('DV-City-'+[guid]::NewGuid().ToString('N'))
try{
    foreach($sub in 'runtime\data\7952987A\saves','resultados','Mods','Padrao','RP'){[void][IO.Directory]::CreateDirectory("$base\$sub")}
    # Entrar na cidade exige um save da campanha: aqui, um de mentira com as partes que o painel confere.
    $save="$base\runtime\data\7952987A\saves\1\SARC0015\v1";[void][IO.Directory]::CreateDirectory($save);foreach($n in 'manifest','blobs','0','1'){[IO.File]::WriteAllText("$save\$n",'x')}
    foreach($n in 'runtime\data\7952987A','Padrao'){Copy-Item "$repo\Padrao\settings.ini" "$base\$n\settings.ini"}
    Copy-Item "$repo\Pacotes" $base -Recurse
    Copy-Item "$repo\*.ps1","$repo\opcoes.json","$repo\versao.txt","$repo\tema.png","$repo\logo.ico","$repo\logo.png","$repo\assinatura.pub" $base
    [IO.File]::WriteAllText("$base\Atualizar.ps1",@"
param([string]`$Instalar,[hashtable]`$Progresso)
if(!`$Instalar){return [pscustomobject]@{available=`$true;version='9.9.9'}}
if([IO.File]::Exists("`$PSScriptRoot\falhar.txt")){throw 'Conexão recusada.'}
`$Progresso.total=100;`$Progresso.received=40;Start-Sleep -Milliseconds 1500
`$Progresso.installing=`$true;Start-Sleep -Milliseconds 700
[pscustomobject]@{version=`$Instalar;count=1;bytes=100}
"@,[Text.UTF8Encoding]::new($true))
    . "$base\Transacao.ps1"
    . "$base\Aviso.ps1"
    Save-DiagnosticNotice $base
    [IO.File]::WriteAllText("$base\.dimas-assistente",'teste')
    [IO.File]::WriteAllText("$base\sem-animacao.txt",'1')
    [IO.File]::WriteAllText("$base\fotos.txt",$Fotos)
    $menu=[IO.File]::ReadAllText("$base\Menu.ps1")
    $key='[void]$win.ShowDialog()'
    if(!$menu.Contains($key)){throw 'Método de abertura alterado.'}
    [IO.File]::WriteAllText("$base\Menu.ps1",$menu.Replace($key,@'
$win.WindowStartupLocation='Manual';$win.ShowActivated=$false;$win.ShowInTaskbar=$false
$win.Left=[Windows.SystemParameters]::VirtualScreenLeft-3000;$win.Top=[Windows.SystemParameters]::VirtualScreenTop-1500
$fotos=[IO.File]::ReadAllText("$PSScriptRoot\fotos.txt")
function Get-Process {}
function Start-Process {$script:t.opened=$true}
function Get-MpRoom {$script:room}
function Get-MpHost {}
function Start-MpSearch {[IO.File]::WriteAllText("$PSScriptRoot\RP\servidores.txt","servidor NNNN-PPPP-QQQQ-RRRR 1 5 8 1.0.23 4 Vice Total`nservidor SSSS-TTTT-UUUU-VVVV 1 2 12 1.0.23 0 Leonida Livre`nservidor EEEE-FFFF-GGGG-HHHH 0 3 8 1.0.23 1 Cidade da Maria`nfim 3`n");return [Diagnostics.Process]::Start([Diagnostics.ProcessStartInfo]@{FileName='cmd.exe';Arguments='/c exit';UseShellExecute=$false;CreateNoWindow=$true})}
function Stop-MpRoom {$script:room=$null}
function Set-MpReady {}
function Start-MpRoom($b,$mode,$name,$code){$script:t.joined="$mode $code";$script:room=[pscustomobject]@{id=1;mode='entrar';name=$name;own=$false;code=$code}}
$script:t=@{step=0;tries=0;error='';opened=$false;joined='';seen=@{}}
$script:room=$null
$make=(Get-Command New-RpWindow).ScriptBlock
function New-RpWindow {$w=& $make;$w.ShowActivated=$false;$w.ShowInTaskbar=$false;return $w}
function Say([string]$x){[IO.File]::WriteAllText("$PSScriptRoot\RP\sala.txt","dentro`nlobby 1|2Vice City|0Teste`n"+$x)}
function Photo([string]$n){
    $w=$script:rpUi.win;$w.UpdateLayout();if(!$fotos){return}
    $bmp=[Windows.Media.Imaging.RenderTargetBitmap]::new([int]$w.ActualWidth,[int]$w.ActualHeight,96,96,[Windows.Media.PixelFormats]::Pbgra32);$bmp.Render($w.Content)
    $enc=[Windows.Media.Imaging.PngBitmapEncoder]::new();$enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp))
    $o=[IO.File]::Create("$fotos\$n.png");try{$enc.Save($o)}finally{$o.Dispose()}
}
$tick=[Windows.Threading.DispatcherTimer]::new();$tick.Interval=[timespan]::FromMilliseconds(250)
$tick.Add_Tick({
    $t=$script:t
    try{
        if(++$t.tries -gt 100){throw "Parou na etapa $($t.step): $($updateState.note)"}
        if(!$driveState.started -or $updateState.busy -and $t.step -lt 5){return}
        switch($t.step){
            0{
                if(!$t.asked){$t.asked=1;Save-MpVisit $PSScriptRoot 'EEEE-FFFF-GGGG-HHHH' 'Cidade da Maria';Save-MpVisit $PSScriptRoot 'JJJJ-KKKK-LLLL-MMMM' 'Do Zé';[void]$win.Dispatcher.BeginInvoke([Action]{Show-RpWindow 'Friends'});return}
                $w=$script:rpUi.win;if(!$w -or !$w.IsVisible){return}
                Update-MpPage
                if(!$t.made){
                    if(!$script:rpUi.search.done){return}
                    if($w.FindName('MpCities').Children.Count -ne 4 -or $w.FindName('MpMine').Children.Count -ne 1){throw "Lista: $($w.FindName('MpCities').Children.Count)"}
                    $w.FindName('MpFind').Text='leonida';if($w.FindName('MpCities').Children.Count -ne 1){throw 'Busca'};$w.FindName('MpFind').Text=''
                    Photo 'lista'
                    $w.FindName('MpName').Text='';Invoke-MpRoom 'entrar';if($t.joined -or $w.FindName('MpError').Text -notmatch 'nome'){throw 'Entrou sem nome'};$w.FindName('MpName').Text='Teste'
                    Open-MpForm
                    Save-MpForm;if($w.FindName('MpError').Text -notmatch 'nome'){throw 'Aceitou servidor sem nome'}
                    Show-MpError '';$w.FindName('MpCityName').Text='Vice Real';Set-MpChoice 'MpPublic' 'sim';Set-MpChoice 'MpStreet' 'viva';$w.UpdateLayout();Photo 'criar'
                    if($w.FindName('MpFormNote').Text -notmatch 'endereço de internet'){throw 'Aviso de servidor aberto'}
                    Save-MpForm;$t.made=1
                    if($t.joined -notmatch '^criar' -or $w.FindName('MpError').Text){throw "Criar: $($t.joined) $($w.FindName('MpError').Text)"}
                    $script:room=$null;Update-MpPage -Force
                    $c=@(Get-MpCities $PSScriptRoot)[0];$x=Read-MpConfig $c.folder
                    if($x.nome -cne 'Vice Real' -or $x.publica -ne 'sim' -or $x.carros_andando -ne '12' -or $x.vagas -ne '8'){throw 'Configuração do servidor novo'}
                    Open-MpForm $c;Set-MpChoice 'MpPublic' 'nao';Photo 'configurar';Save-MpForm
                    if((Read-MpConfig $c.folder).publica -ne 'nao'){throw 'Configurar'}
                    if($w.FindName('MpMine').Children.Count -ne 1){throw 'Meu servidor'};if((Get-MpList $PSScriptRoot $script:rpUi.search.found)[0].public){throw 'Dono fora da lista'}
                    Photo 'lista2';return
                }
                $w.Close();$t.joined='';$t.step=1;Save-Return;[void]$win.Dispatcher.BeginInvoke([Action]{Resume-MpCity});return
            }
            1{
                if($t.joined -cne 'entrar ABCD-EFGH-JKLM-NPQR'){throw "Volta à cidade: $($t.joined)"}
                Say "cidade-versao 1.0.0`nmods 3 9437184`nbaixando 3145728 9437184`ndados`n";$t.step=2
            }
            2{
                Update-MpPage;$w=$script:rpUi.win
                if($w.FindName('MpState').Text -notmatch '3,0 MB de 9,0 MB' -or $w.FindName('MpBar').Visibility -ne 'Visible' -or [int]$w.FindName('MpBar').Value -ne 33 -or $w.FindName('Go').IsEnabled -and $script:rpUi.ok){throw "Baixando: $($w.FindName('MpState').Text)"}
                Photo 'baixando';[IO.File]::WriteAllText("$PSScriptRoot\falhar.txt",'1')
                Say "cidade-versao 9.9.0`nmods 0 0`nmods-prontos 0`ndados`n";$t.step=3
            }
            3{
                Update-MpPage
                if(!$updateState.note){return}
                Update-MpPage -Force
                if($script:rpUi.win.FindName('MpState').Text -notmatch 'Conexão recusada' -or !(Get-MpStatus $PSScriptRoot).canReady){throw "Falha contada: $($script:rpUi.win.FindName('MpState').Text)"}
                [IO.File]::Delete("$PSScriptRoot\falhar.txt");$script:rpUi.mpAsked='';$t.step=5
            }
            5{
                Update-MpPage;$x=$script:rpUi.win.FindName('MpState').Text
                if($x -match '(\d+)%' -and !$t.seen.p){$t.seen.p=1;if($script:rpUi.win.FindName('MpLeave').IsEnabled -or $script:rpUi.win.FindName('Go').IsEnabled){throw 'Botões livres durante a troca'};Photo 'atualizando'}
                if($x -match 'reabre sozinho'){$t.seen.i=1}
            }
        }
    }catch{$t.error=$_.Exception.Message+' '+$_.InvocationInfo.ScriptLineNumber;$tick.Stop();if($script:rpUi){$script:rpUi.win.Close()};$updateState.install=$false;$win.Close()}
})
function Save-Return {$script:room=[pscustomobject]@{own=$false;code='ABCD-EFGH-JKLM-NPQR';name='Teste'};Save-MpReturn $PSScriptRoot;$script:room=$null}
$tick.Start()
[void]$win.ShowDialog()
$tick.Stop()
if($script:t.error){throw $script:t.error}
if(!$script:t.opened -or !$script:t.seen.p -or !$script:t.seen.i){throw "Atualização: $($script:t.seen.Keys) $($script:t.opened)"}
$r=Read-MpReturn $PSScriptRoot
if($r.code -cne 'ABCD-EFGH-JKLM-NPQR'){throw 'Não guardou a cidade para voltar'}
'@),[Text.UTF8Encoding]::new($true))
    & "$base\Menu.ps1"
    'Cidade: mods, atualização automática e volta OK'
}finally{
    if([IO.Path]::GetDirectoryName($base) -eq [IO.Path]::GetTempPath().TrimEnd('\') -and [IO.Path]::GetFileName($base) -match '^DV-City-[0-9a-f]{32}$'){Remove-Item -LiteralPath $base -Recurse -Force}
}
