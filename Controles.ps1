# Navegação local. O controle só é consultado enquanto a janela tem foco.
function Move-MenuTab([int]$direction){
    $tabs=@('General','Advanced','Profiles','Mods','Pc','Guide')
    $index=([array]::IndexOf($tabs,$ui.stage)+$direction+$tabs.Count)%$tabs.Count
    Open-Page $tabs[$index]
    [void]$win.FindName($tabs[$index]+'Tab').Focus()
}
function Send-MenuButton([int]$pressed){
    if(!$win.IsActive -or !$win.IsEnabled -or $updateState.install){return}
    $focus=[Windows.Input.Keyboard]::FocusedElement
    if($pressed -band 256){Move-MenuTab -1;return}
    if($pressed -band 512){Move-MenuTab 1;return}
    if($pressed -band 8192){
        if($focus -is [Windows.Controls.ComboBox] -and $focus.IsDropDownOpen){$focus.IsDropDownOpen=$false}
        elseif($ui.stage -ne 'General'){Open-Page 'General';[void]$win.FindName('GeneralTab').Focus()}
        return
    }
    if($pressed -band 4096){
        if($focus -is [Windows.Controls.ComboBox]){$focus.IsDropDownOpen=!$focus.IsDropDownOpen}
        elseif($focus -is [Windows.Controls.Primitives.ButtonBase] -and $focus.IsEnabled){
            $peer=[Windows.Automation.Peers.UIElementAutomationPeer]::CreatePeerForElement($focus)
            if($peer -is [Windows.Automation.Provider.IInvokeProvider]){([Windows.Automation.Provider.IInvokeProvider]$peer).Invoke()}
            elseif($focus -is [Windows.Controls.RadioButton]){$focus.IsChecked=$true}
            elseif($focus -is [Windows.Controls.CheckBox]){$focus.IsChecked=!$focus.IsChecked;$focus.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent,$focus))}
        }else{[void]$win.FindName('GeneralTab').Focus()}
        return
    }
    if($pressed -band 15){
        $dir=if($pressed -band 5){-1}else{1}
        if($focus -is [Windows.Controls.ComboBox] -and $focus.IsDropDownOpen){
            $focus.SelectedIndex=[math]::Min($focus.Items.Count-1,[math]::Max(0,$focus.SelectedIndex+$dir))
            return
        }
        $move=if($dir -lt 0){'Previous'}else{'Next'}
        if($focus -is [Windows.UIElement]){[void]$focus.MoveFocus([Windows.Input.TraversalRequest]::new([Windows.Input.FocusNavigationDirection]$move))}
        else{[void]$win.FindName('GeneralTab').Focus()}
    }
}
$win.Add_PreviewKeyDown({
    param($sender,$eventArgs)
    if($updateState.install){return}
    if($eventArgs.KeyboardDevice.Modifiers -eq 'Control'){
        if($eventArgs.Key -in 'D1','D2','D3','D4','D5','D6'){
            $index=[int]$eventArgs.Key-[int][Windows.Input.Key]::D1
            Open-Page @('General','Advanced','Profiles','Mods','Pc','Guide')[$index]
        }elseif($eventArgs.Key -eq 'F'){
            Open-Page 'Advanced'
            [void]$search.Focus()
            $search.SelectAll()
        }elseif($eventArgs.Key -eq 'S' -and $win.FindName('Save').IsEnabled){Invoke-Options $true}
        else{return}
        $eventArgs.Handled=$true
    }
})
$padTimer=[Windows.Threading.DispatcherTimer]::new()
$padTimer.Interval=[timespan]::FromMilliseconds(80)
$padState=@{last=-1;scan=0}
$padTimer.Add_Tick({
    if(!$win.IsActive -or $win.WindowState -eq 'Minimized'){$padState.last=-1;return}
    if($padState.scan -gt 0){$padState.scan--;return}
    try{
        $buttons=[DimasMenuPad]::Read()
        if($buttons -lt 0){$padState.scan=20;$padState.last=-1;return}
        $pressed=$buttons -band (-bnot $padState.last)
        $padState.last=$buttons
        if($pressed){Send-MenuButton $pressed}
    }catch{$padTimer.Stop();$win.FindName('GeneralTab').ToolTip='Controle indisponível. Use mouse ou teclado.'}
})
if(!$Teste){
    try{
        if(!('DimasMenuPad' -as [type])){
            Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class DimasMenuPad {
    [StructLayout(LayoutKind.Sequential)]
    struct State { public uint packet; public ushort buttons; public byte left, right; public short lx,ly,rx,ry; }
    [DllImport(@"$([Environment]::SystemDirectory)\xinput1_4.dll", EntryPoint="XInputGetState")]
    static extern uint StateFor(uint id, out State state);
    public static int Read() {
        State s;
        for(uint id=0;id<4;id++) if(StateFor(id,out s)==0) return s.buttons;
        return -1;
    }
}
"@
        }
        $padTimer.Start()
        $win.Add_Closed({$padTimer.Stop()})
    }catch{$win.FindName('GeneralTab').ToolTip='Controle indisponível. Use mouse ou teclado.'}
}
