# O Dimas Vodka Online começa a partida pelo Menu.ps1 -Cidade. Sem rede, sem jogo e sem janela.
param([string]$Fotos)
$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
$base=Join-Path ([IO.Path]::GetTempPath()) ('DV-Onl-'+[guid]::NewGuid().ToString('N'))
try{
    foreach($sub in 'runtime\data\7952987A\saves','resultados','Mods','Padrao','RP'){[void][IO.Directory]::CreateDirectory("$base\$sub")}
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
    foreach($k in "if(`$Cidade){",'[void](Start-Campaign $choice)','[void]$win.ShowDialog()'){if(@([regex]::Matches($menu,[regex]::Escape($k))).Count -ne 1){throw "Método de abertura alterado: $k"}}
    # Troca só o que abriria o jogo ou o painel. O caminho até lá é o de verdade.
    $menu=$menu.Replace('[void](Start-Campaign $choice)','if($choice.EngineBuild -ne 2){throw "Não é o RP: $($choice.EngineBuild)"};[IO.File]::WriteAllText("$PSScriptRoot\partida.txt",[string]$script:mode);$script:jogo=$true')
    $menu=$menu.Replace('[void]$win.ShowDialog()','[IO.File]::WriteAllText("$PSScriptRoot\painel.txt","1")')
    $stub='function Get-MpRoom {if([IO.File]::Exists("$PSScriptRoot\com-sala.txt")){[pscustomobject]@{name="Teste";own=$false;code="ABCD-EFGH-JKLM-NPQR"}}};function Get-Process {if($script:jogo){1}};function Set-MpReady($b,$n){[IO.File]::WriteAllText("$PSScriptRoot\pronto.txt",[string]$n)}'
    $menu=$menu.Replace('if($Cidade){',"$stub`nif(`$Cidade){")
    # Uma janela aqui prenderia o teste: vira erro com o texto dela.
    $menu=[regex]::Replace($menu,'\[void\]\[Windows\.MessageBox\]::Show\(\$win,\$_\.Exception\.Message','throw ("Janela: "+$$_.Exception.Message+$$_.ScriptStackTrace);[void][Windows.MessageBox]::Show($$win,$$_.Exception.Message')
    $menu=$menu.Replace('if(!(Select-GameFile)){return}','throw "Pediu o jogo: $script:titlePath"')
    [IO.File]::WriteAllText("$base\Menu.ps1",$menu,[Text.UTF8Encoding]::new($true))
    [IO.File]::WriteAllText("$base\game_scarlett_master.exe",'teste')
    [IO.File]::WriteAllText("$base\jogo.txt","$base\game_scarlett_master.exe")
    & "$base\Menu.ps1" -Cidade
    if([IO.File]::Exists("$base\partida.txt") -or [IO.File]::Exists("$base\painel.txt")){throw 'Sem ligação com a cidade, nada pode abrir'}
    [IO.File]::WriteAllText("$base\com-sala.txt",'1')
    & "$base\Menu.ps1" -Cidade
    if(![IO.File]::Exists("$base\partida.txt")){throw 'A partida não começou'}
    if([IO.File]::Exists("$base\painel.txt")){throw 'O painel apareceu'}
    if([IO.File]::Exists("$base\pronto.txt")){throw 'Avisou que o jogo não abriu, com o jogo aberto'}
    'Online: o app começa a partida sem mostrar o painel OK'
}finally{
    if([IO.Path]::GetDirectoryName($base) -eq [IO.Path]::GetTempPath().TrimEnd('\') -and [IO.Path]::GetFileName($base) -match '^DV-Onl-[0-9a-f]{32}$'){
        for($i=0;$i -lt 10 -and [IO.Directory]::Exists($base);$i++){try{Remove-Item -LiteralPath $base -Recurse -Force -EA Stop}catch{Start-Sleep -Milliseconds 300}} # o antivírus segura o arquivo recém-criado
    }
}
