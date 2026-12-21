# Teste em uma pasta descartável. Não toca no aviso da instalação em uso.
param([switch]$Capturas)
$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
. "$repo\Transacao.ps1"
. "$repo\Aviso.ps1"
function Check($condition,$label){if(!$condition){throw $label}}
$base=Join-Path ([IO.Path]::GetTempPath()) ('DV-Aviso-'+[guid]::NewGuid().ToString('N'))
try{
    [void][IO.Directory]::CreateDirectory($base)
    Check (!(Test-DiagnosticNotice $base)) 'Primeira abertura deveria exibir o aviso'
    Save-DiagnosticNotice $base
    Check ((Test-DiagnosticNotice $base) -and ([IO.File]::ReadAllText("$base\.dimas-aviso") -ceq 'v1')) 'Marcador local mínimo'
    foreach($bad in 'v0','V1','v1 extra',''){
        [IO.File]::WriteAllText("$base\.dimas-aviso",$bad)
        Check (!(Test-DiagnosticNotice $base)) 'Marcador inválido não deve ocultar o aviso'
    }
    foreach($mode in 'Instalar','Abrir','Consultar'){
        $dialog=New-DiagnosticNotice $mode
        $dialog.ShowInTaskbar=$false
        $dialog.ShowActivated=$false
        $dialog.WindowStartupLocation='Manual'
        $dialog.Left=-30000;$dialog.Top=-30000
        Check ($dialog.FindName('LocalData').Text -match 'FPS' -and (@($dialog.FindName('TraceOption').Inlines|ForEach-Object Text) -join '') -match 'Registrar tempos' -and $dialog.FindName('Network').Text -match 'GitHub' -and $dialog.FindName('NoUpload').Text -match 'não envia' -and (@($dialog.FindName('Sharing').Inlines|ForEach-Object Text) -join '') -match 'Exportar resumo') 'Informações de diagnóstico incompletas'
        Check ((@($dialog.FindName('DriverInfo').Inlines|ForEach-Object Text) -join '') -match 'NVIDIA.*driver.*Recursos da placa') 'Falta o aviso sobre o perfil local do driver'
        Check ($dialog.FindName('Back').IsCancel -and ($dialog.FindName('Back').Visibility -eq 'Collapsed') -eq ($mode -eq 'Consultar')) 'Cancelar'
        Check ($dialog.FindName('Forward').Content -eq @{Instalar='Instalar ou atualizar';Abrir='Abrir painel';Consultar='Fechar'}[$mode]) 'Botão principal'
        $dialog.Add_ContentRendered({
            $button=$this.FindName('Forward')
            $this.UpdateLayout()
            $button.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Button]::ClickEvent,$button))
        })
        Check ($dialog.ShowDialog() -eq $true) 'Confirmação do aviso'
        Check (!(Test-DiagnosticNotice $base)) 'Mostrar o diálogo não pode gravar o marcador'
        foreach($height in 392,768){
            $dialog=New-DiagnosticNotice $mode
            $dialog.ShowInTaskbar=$false
            $dialog.ShowActivated=$false
            $dialog.WindowStartupLocation='Manual'
            $dialog.Left=-30000;$dialog.Top=-30000
            $dialog.MaxHeight=[math]::Min($dialog.MaxHeight,$height)
            $dialog.Show()
            try{
                $dialog.UpdateLayout()
                $scroll=$dialog.FindName('NoticeScroll')
                $button=$dialog.FindName('Forward')
                $pos=$button.TranslatePoint([Windows.Point]::new(0,0),$dialog.Content)
                Check ($button.ActualWidth -ge 90 -and $pos.Y -ge 0 -and $pos.Y+$button.ActualHeight -le $dialog.Content.ActualHeight+1) 'Botões precisam caber na janela'
                Check ($scroll.ViewportHeight -gt 100 -and $scroll.ScrollableWidth -eq 0) 'Texto visível'
                if($height -lt 400){Check ($scroll.ScrollableHeight -gt 0) 'Tela baixa precisa de rolagem'}
                if($height -ge 760){
                    Write-Host "$mode • tamanho $($dialog.Content.ActualWidth) × $($dialog.Content.ActualHeight) • rolagem $($scroll.ScrollableHeight)"
                    if($Capturas){
                        $image=[Windows.Media.Imaging.RenderTargetBitmap]::new([int]$dialog.Content.ActualWidth,[int]$dialog.Content.ActualHeight,96,96,[Windows.Media.PixelFormats]::Pbgra32)
                        $image.Render($dialog.Content)
                        $png=[Windows.Media.Imaging.PngBitmapEncoder]::new()
                        $png.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($image))
                        $file=[IO.File]::Create((Join-Path $repo ("docs\aviso-"+$mode.ToLowerInvariant()+'.png')))
                        try{$png.Save($file)}finally{$file.Dispose()}
                    }
                }
            }finally{$dialog.Close()}
        }
    }
    $start=[IO.File]::ReadAllText("$repo\Menu.ps1")
    Check ($start.IndexOf('Show-DiagnosticNotice Abrir') -ge 0 -and $start.IndexOf('Show-DiagnosticNotice Abrir') -lt $start.IndexOf('Campanha.ps1') -and $start.IndexOf('Show-DiagnosticNotice Abrir') -lt $start.IndexOf('AtualizacaoUI.ps1')) 'Aviso precisa vir antes da detecção e da rede'
    foreach($name in 'Facil.ps1','Instalar.ps1'){
        $s=[IO.File]::ReadAllText("$repo\$name")
        Check ($s.Contains('Show-DiagnosticNotice Instalar') -and $s.Contains('Save-DiagnosticNotice ')) "Aviso ausente em $name"
    }
    # A chamada do canal principal vem de um runspace que pode ser MTA.
    $body=[IO.File]::ReadAllText("$repo\Aviso.ps1")
    $hook='    return $dialog.ShowDialog() -eq $true'
    Check ($body.Contains($hook)) 'Aviso sem confirmação'
    $inject=@'
    if([Threading.Thread]::CurrentThread.GetApartmentState() -ne 'STA'){throw 'Modo de janela'}
    $dialog.Close()
    return $mode -eq 'Instalar'
'@
    [IO.File]::WriteAllText("$base\Aviso.ps1",$body.Replace($hook,$inject),[Text.UTF8Encoding]::new($true))
    foreach($case in 'Instalar','Abrir'){
        $returned=powershell.exe -NoProfile -MTA -File "$base\Aviso.ps1" -MostrarAviso $case
        Check ($LASTEXITCODE -eq 0 -and "$returned" -ceq [string]($case -eq 'Instalar')) 'Resposta em outro runspace'
    }
    Write-Host 'Instalação, primeira abertura, consulta, telas pequenas e marcador OK'
}finally{
    if([IO.Directory]::Exists($base) -and [IO.Path]::GetDirectoryName($base) -eq [IO.Path]::GetTempPath().TrimEnd('\') -and [IO.Path]::GetFileName($base) -match '^DV-Aviso-[0-9a-f]{32}$'){Remove-Item -LiteralPath $base -Recurse -Force}
}
