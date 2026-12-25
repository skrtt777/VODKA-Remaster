# Exercita uma janela WPF fora da área de trabalho, sem rede ou gravações na instalação.
param([ValidateSet('video','sem-video','pausado','corrompido','interrompida','assistente')][string]$Caso='video')
$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
$base=Join-Path ([IO.Path]::GetTempPath()) ('DV-Start-'+[guid]::NewGuid().ToString('N'))
try{
    foreach($sub in 'runtime\data\7952987A\saves','resultados','Mods','Padrao'){
        [void][IO.Directory]::CreateDirectory("$base\$sub")
    }
    Copy-Item "$repo\Padrao\settings.ini" "$base\runtime\data\7952987A\settings.ini"
    Copy-Item "$repo\Padrao\settings.ini" "$base\Padrao\settings.ini"
    Copy-Item "$repo\Pacotes" $base -Recurse
    Copy-Item "$repo\*.ps1","$repo\opcoes.json","$repo\versao.txt","$repo\tema.png","$repo\logo.ico","$repo\logo.png","$repo\assinatura.pub" $base
    [IO.File]::WriteAllText("$base\Atualizar.ps1","throw 'offline'")
    # A primeira leitura do aviso é testada em aviso.ps1.
    . "$base\Transacao.ps1"
    . "$base\Aviso.ps1"
    Save-DiagnosticNotice $base
    if(!(Test-DiagnosticNotice $base)){throw 'Marcador de teste não gravado'}
    # Só o caso próprio vê o assistente da primeira vez. Ele fecha sozinho para o teste seguir.
    if($Caso -eq 'assistente'){
        $wizard=[IO.File]::ReadAllText("$base\Assistente.ps1")
        $show='[void]$w.ShowDialog()'
        if(!$wizard.Contains($show)){throw 'Abertura do assistente alterada.'}
        [IO.File]::WriteAllText("$base\Assistente.ps1",$wizard.Replace($show,'$w.Add_ContentRendered({[IO.File]::WriteAllText("$PSScriptRoot\visto.txt",$script:setup.win.Title);$script:setup.win.Close()});'+$show),[Text.UTF8Encoding]::new($true))
    }else{[IO.File]::WriteAllText("$base\.dimas-assistente",'teste')}
    if($Caso -in 'video','pausado'){Copy-Item "$repo\NightDrive.mp4" $base}
    if($Caso -eq 'pausado'){[IO.File]::WriteAllText("$base\sem-animacao.txt",'1')}
    if($Caso -eq 'corrompido'){[IO.File]::WriteAllText("$base\NightDrive.mp4",'fixture')}
    if($Caso -eq 'interrompida'){
        # Partida fechada à força: o painel abre em Perfis com o aviso de recuperação.
        $id='20261224-100000-001-modo1'
        [IO.File]::WriteAllText("$base\ultima.txt",$id)
        [IO.File]::WriteAllText("$base\resultados\$id.pending",'Aguardando encerramento da partida')
        [IO.File]::WriteAllText("$base\resultados\$id.exit",'-1073741510')
    }
    [IO.File]::WriteAllText("$base\caso.txt",$Caso)
    $menu=[IO.File]::ReadAllText("$base\Menu.ps1")
    $key='[void]$win.ShowDialog()'
    if(!$menu.Contains($key)){throw 'Método de abertura alterado.'}
    $exercise=[IO.File]::ReadAllText("$repo\tests\janela.ps1")
    [IO.File]::WriteAllText("$base\Menu.ps1",$menu.Replace($key,$exercise),[Text.UTF8Encoding]::new($true))
    & "$base\Menu.ps1"
    if($Caso -eq 'assistente'){
        if(![IO.File]::Exists("$base\visto.txt") -or ![IO.File]::Exists("$base\.dimas-assistente")){throw 'O assistente não abriu na primeira vez.'}
        'Assistente aberto uma vez e marcado'
    }elseif([IO.File]::Exists("$base\visto.txt")){throw 'O assistente abriu para quem já o viu.'}
}finally{
    if([IO.Directory]::Exists($base) -and [IO.Path]::GetDirectoryName($base) -eq [IO.Path]::GetTempPath().TrimEnd('\') -and [IO.Path]::GetFileName($base) -match '^DV-Start-[0-9a-f]{32}$'){Remove-Item -LiteralPath $base -Recurse -Force}
}
