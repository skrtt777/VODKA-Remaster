# Janela de fim de partida, em uma pasta descartável. Não abre o jogo nem envia nada.
param([switch]$Capturas)
$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
. "$repo\Transacao.ps1"
. "$repo\Diagnostico.ps1"
. "$repo\Resultado.ps1"
Add-Type -AssemblyName PresentationFramework
function Check($ok,[string]$name){if(!$ok){throw $name}}
$base=Join-Path ([IO.Path]::GetTempPath()) ('DV-FIM-'+[guid]::NewGuid().ToString('N'))
try{
    foreach($d in 'resultados','RP'){[void][IO.Directory]::CreateDirectory("$base\$d")}
    Copy-Item "$repo\versao.txt","$repo\logo.ico" $base
    $v=[IO.File]::ReadAllText("$base\versao.txt").Trim()
    # Que tipo de fim foi.
    Check ((Get-ResultKind $null 1) -eq 'normal') 'Sem resumo'
    Check ((Get-ResultKind ([pscustomobject]@{encerramento='concluida';janelas=9}) 20) -eq 'normal') 'Saída normal'
    Check ((Get-ResultKind ([pscustomobject]@{encerramento='pendente';janelas=0}) 1) -eq 'normal') 'Sem confirmação não é erro'
    Check ((Get-ResultKind ([pscustomobject]@{encerramento='erro';janelas=0}) 1) -eq 'abertura') 'Erro ao abrir'
    Check ((Get-ResultKind ([pscustomobject]@{encerramento='erro';janelas=30}) 12) -eq 'falha') 'Erro jogando'
    Check ((Get-ResultKind ([pscustomobject]@{encerramento='concluida';falhaGraficaLocal=$true;janelas=30}) 12) -eq 'falha') 'Falha da placa'
    # Quando perguntar.
    Check (!(Test-ResultQuestion $base 'normal' $true 2)) 'Partida curta não pergunta'
    Check (Test-ResultQuestion $base 'normal' $true 9) 'Primeira partida pergunta'
    Save-ResultMark $base $true;Save-ResultMark $base $true
    Check (@([IO.File]::ReadAllLines("$base\.dimas-opiniao")).Count -eq 1) 'Marcador sem repetição'
    Check (!(Test-ResultQuestion $base 'normal' $true 9)) 'Uma vez por versão'
    Check (Test-ResultQuestion $base 'normal' $false 9) 'A campanha pergunta à parte'
    Check (Test-ResultQuestion $base 'falha' $true 1) 'Falha sempre aparece'
    [IO.File]::WriteAllText("$base\sem-pergunta.txt",'1')
    Check (!(Test-ResultQuestion $base 'falha' $true 1)) 'Não perguntar mais'
    [IO.File]::Delete("$base\sem-pergunta.txt")
    # Privacidade das linhas do motor.
    $lines=@("2026 ERROR open C:\Users\$env:USERNAME\Jogos\GTAVI\x.bin: falhou","WARN \\?\D:\Meus Jogos\Game\game a","ERROR pc $env:COMPUTERNAME sem rede","INFO comum","ERROR alguem@exemplo.com em 192.168.0.12:443")
    [IO.File]::WriteAllLines("$base\jogo.log",$lines)
    [IO.File]::WriteAllLines("$base\RP\vise.log",@('[INFO] Dimas RP: pronto (F3), cidadão João Teste da Silva','[INFO] outro','[ERROR] falha em C:/Jogos/a.luau'))
    $text=New-ResultReport $base ([pscustomobject]@{schema=1;gpu='NVIDIA GeForce RTX 3060';janelas=0;falhaGraficaLocal=$true}) 'abertura' $true 0.42 'problema' @('Fechou ou travou') '  Tela preta  '
    $r=$text|ConvertFrom-Json
    Check ($r.tipo -ceq 'Dimas-Vodka-teste-1' -and $r.versao -ceq $v -and $r.modo -ceq 'GTA6 RP' -and $r.comentario -ceq 'Tela preta' -and $r.partida.gpu -match '3060') 'Conteúdo'
    Check (@($r.motor).Count -eq 4 -and @($r.rp).Count -eq 2) 'Linhas úteis'
    foreach($bad in $env:USERNAME,$env:COMPUTERNAME,'Meus Jogos','GTAVI','Jogos/a','João','exemplo.com','192.168'){if($bad){Check (!$text.ToLower().Contains($bad.ToLower())) "Dado pessoal no arquivo: $bad"}}
    # A janela: respostas, arquivo e textos.
    foreach($case in @('normal',$true),@('abertura',$true),@('falha',$false)){
        $w=New-ResultWindow $base ([pscustomobject]@{schema=1;medianaFPS=41.6;janelas=9}) $case[0] $case[1] 23
        $script:result.folder=$base;$script:result.quiet=$true
        $w.ShowInTaskbar=$false;$w.ShowActivated=$false;$w.Opacity=0;$w.Show()
        $click={param($id)$w.FindName($id).RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))}
        if($case[0] -eq 'normal'){
            Check ($w.FindName('Safe').Visibility -eq 'Collapsed' -and $w.FindName('Make').Visibility -eq 'Collapsed') 'Só a pergunta'
            & $click 'Good';Check ($w.FindName('Problems').Visibility -eq 'Collapsed' -and $w.FindName('Make').Visibility -eq 'Visible') 'Foi bem'
            & $click 'Bad'
        }else{Check ($w.FindName('Safe').Visibility -eq 'Visible' -and $w.FindName('Problems').Visibility -eq 'Visible') 'Ajuda na falha'}
        $w.UpdateLayout()
        if($Capturas){
            $b=[Windows.Media.Imaging.RenderTargetBitmap]::new([int]$w.ActualWidth,[int]$w.ActualHeight,96,96,[Windows.Media.PixelFormats]::Pbgra32);$b.Render($w.Content)
            $e=[Windows.Media.Imaging.PngBitmapEncoder]::new();$e.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($b))
            $o=[IO.File]::Create((Join-Path ([IO.Path]::GetTempPath()) "Dimas-Testes-Painel\tela-fim-$($case[0]).png"));try{$e.Save($o)}finally{$o.Dispose()}
        }
        $w.FindName('Words').Text='Teste'
        & $click 'Create'
        Check ([IO.File]::Exists($script:result.file) -and ([IO.File]::ReadAllText($script:result.file)|ConvertFrom-Json).comentario -ceq 'Teste') "Arquivo criado: $($case[0]) $($w.FindName('Note').Text)"
        if($case[0] -eq 'falha'){$w.FindName('Never').IsChecked=$true}
        $w.Close();[IO.File]::Delete($script:result.file)
    }
    Check ([IO.File]::Exists("$base\sem-pergunta.txt")) 'Escolha de não perguntar'
    'Fim de partida: decisão, privacidade, arquivo e janela OK'
}finally{
    if([IO.Path]::GetFileName($base) -match '^DV-FIM-[0-9a-f]{32}$' -and [IO.Directory]::Exists($base)){Remove-Item -LiteralPath $base -Recurse -Force}
}
