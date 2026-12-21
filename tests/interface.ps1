# Trecho executado só no ambiente descartável de tests/painel.ps1.
if(!$Teste -or [IO.Path]::GetFileName($PSScriptRoot) -notmatch '^DV-WPF-[0-9a-f]{32}$'){throw 'Requer instalação descartável'}
function Check($ok,$label){if(!$ok){throw $label}}
function Capture([string]$name){
    $win.UpdateLayout()
    $im=[Windows.Media.Imaging.RenderTargetBitmap]::new(1160,640,96,96,[Windows.Media.PixelFormats]::Pbgra32)
    $im.Render($win.Content)
    $png=[Windows.Media.Imaging.PngBitmapEncoder]::new()
    $png.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($im))
    $stream=[IO.File]::Create("$PSScriptRoot\tela-$name.png")
    try{$png.Save($stream)}finally{$stream.Dispose()}
}
function SimulateClick($name){
    $b=$win.FindName($name)
    $b.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent,$b))
}
Check $script:profileInvalid 'Preferências corrompidas'
SimulateClick 'ProfilesTab'
Capture 'perfis'
SimulateClick 'StandardTest'
Check ((Get-FormProfile).Scale -eq 4 -and $script:scenario -eq 'base') 'Perfil comum'
SimulateClick 'QualityTest'
Check ((Get-FormProfile).Generation -eq 1) 'Sem FG'
SimulateClick 'SafeMode'
$o=Get-FormProfile
Check ($o.Scale -eq 4 -and $o.Display -eq 2 -and $o.Frames -eq 3 -and $o.SkipMods -and $o.Generation -eq 1) 'Modo seguro'
$win.FindName('ProfileName').Text='Teste portátil'
SimulateClick 'StoreProfile'
Check ($ui.profilePaths.Count -eq 1) 'Guardar'
$p=Read-PortableProfile $ui.profilePaths[0]
Check ($p.profile.Display -eq 2 -and $p.ini.Count -eq 122) 'Perfil portátil'
Invoke-Options $true
Check ((Read-Preferences).Display -eq 2) 'Persistência'
Check ((Read-IniMap "$runner\data\7952987A\settings.ini").upscaler -eq 'off') 'INI'
$win.FindName('Resolution').SelectedIndex=10
Invoke-Options $true
Check ((Read-MenuOptions).Resolution -eq 10) 'Resolução de dois dígitos'
SimulateClick 'LoadProfile'
Check ($win.FindName('Resolution').SelectedIndex -eq 2) 'Restauração'
$before=[IO.File]::ReadAllText($prefs)
[IO.File]::WriteAllText($prefs,$before+' ')
$blocked=$false
try{Invoke-Options $true}catch{$blocked=$_.Exception.Message -match 'Outra janela'}
Check $blocked 'Gravação concorrente'
SimulateClick 'Reset'
SimulateClick 'RemoveProfile'
Check (!$ui.profilePaths.Count) 'Arquivar'
Open-Page 'Advanced'
$category.SelectedIndex=0
Capture 'avancado'
$star=$options.Children[0].Children[0].Children[0]
Set-OptionFavorite $star
$category.SelectedItem='Favoritos'
Check ($options.Children.Count -eq 1) 'Favoritos'
Reset-VisibleOptions
$category.SelectedIndex=0
$search.Text='campo de visao'
Show-Options
Check ($options.Children.Count -eq 1 -and $options.Children[0].Children[1].Items.Count -eq 52) 'Campo de visão'
$search.Text=''
Move-MenuTab 1
Check ($ui.stage -eq 'Profiles') 'Atalho'
Open-Page 'Pc'
Capture 'pc'
Open-Page 'Mods'
Capture 'mods'
Check ($script:modPlan.index.Count -eq 2) 'Dois pacotes'
foreach($row in $win.FindName('ModRows').Children){
    $box=$row.Child.Children[0].Children[3]
    $box.IsChecked=$true
    Change-ModRow $box
}
Check ($script:modPlan.data.Count -eq 2 -and !$win.FindName('SkipMods').IsChecked) 'Ativação de pacotes'
Invoke-Options $true
Reset-ModRows
Check ($script:modPlan.data.Count -eq 2 -and !$script:modPlan.invalid) 'Persistência de pacotes'
$win.FindName('ProfileName').Text='Meu HUD'
SimulateClick 'StoreProfile'
SimulateClick 'ClearMods'
SimulateClick 'LoadProfile'
Check ($script:modPlan.data.Count -eq 2 -and !$win.FindName('SkipMods').IsChecked) 'Pacotes por perfil'
Invoke-Options $true
Set-SessionDataMods $false
Check ($env:REMASTER_HUD_THEME -eq 'cyan' -and $env:REMASTER_DIAGNOSTICS -eq '1') 'Carregamento de pacotes'
Set-SessionDataMods $true
Check (!$env:REMASTER_HUD_THEME -and !$env:REMASTER_DIAGNOSTICS -and $script:modPlan.data.Count -eq 2) 'Ignorar uma vez'
SimulateClick 'ClearMods'
Invoke-Options $true
Reset-ModRows
Check (!$script:modPlan.data.Count -and !$script:modPlan.invalid) 'Desativar pacotes'
Remove-ModVersion 'dimas-ciano' '1.0.0'
Check ($script:modPlan.index.Count -eq 1) 'Remoção de mod'
Open-Page 'General'
Capture 'inicio'
'Perfis, persistência, resolução, conflito de escrita e abas OK'
