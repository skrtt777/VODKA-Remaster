# Ensaios sem jogo, rede ou gravação em disco. O maior uso e a menor
# margem podem ocorrer em momentos diferentes, inclusive após o menu.
$ErrorActionPreference='Stop'
. "$PSScriptRoot\..\Diagnostico.ps1"
function Assert-MemoryCase([bool]$ok,[string]$label){if(!$ok){throw $label}}
function New-Reading([string]$used,[string]$budget,[string]$focus='active',[string]$gameplay='playing',[bool]$valid=$true){
    $g=ConvertFrom-GpuLine "vram_mib=$used budget_mib=$budget focus=$focus gameplay=$gameplay"
    [pscustomobject]@{GPU=$g;Valid=$valid}
}
$excluded=@(
    New-Reading '999999' '1000' 'background'
    New-Reading '8000' '3000' 'unknown'
    New-Reading '8000' '3000' 'active' 'inactive'
    New-Reading '8000' '3000' 'active' 'mixed'
    New-Reading '8000' '3000' 'active' 'unknown'
    New-Reading '8000' '3000' 'active' 'playing' $false
    New-Reading '8000' '0'
    New-Reading '8000' 'unknown'
    New-Reading 'unknown' '3000'
    New-Reading '0' '1000'
    New-Reading '101.3' '1024'
)
Assert-MemoryCase ($null -eq (Get-VideoMemoryReport $excluded)) 'Sem medições válidas'
$pc=@(
    New-Reading '6673' '21840'
    New-Reading '6480' '21840'
)
$m=Get-VideoMemoryReport ($excluded+$pc)
Assert-MemoryCase ($m.amostras -eq 2 -and $m.picoMiB -eq 6673 -and $m.orcamentoNoPicoMiB -eq 21840 -and $m.menorFolgaMiB -eq 15167 -and $m.maiorPercentual -eq 30.6) 'Memória em primeiro plano'
$ack="2026-12-22T01:15:36.453792Z  INFO larp_gpu::cardmem: card memory: budget 12288 MB (--card-budget); the lower of it and the system's holds"
$cap=Get-EngineVideoLimit ("entrada`r`n$ack`r`nsaída")
Assert-MemoryCase ($cap -eq 12288) 'Teto de 12 GiB informado pelo motor'
foreach($badHeader in @('', "outra origem $ack", "$ack`n$ack", $ack.Replace('12288','12345'), $ack.Replace('INFO','WARN'), $ack.Replace('12288','12288.0'))){
    Assert-MemoryCase ($null -eq (Get-EngineVideoLimit $badHeader)) 'Sem confirmação inequívoca do teto'
}
$none=Get-EngineVideoLimit 'sem teto manual'
$json=[pscustomobject]@{cap=$none;memoria=Get-VideoMemoryReport $excluded -EngineLimit $cap} | ConvertTo-Json | ConvertFrom-Json
Assert-MemoryCase ($null -eq $json.cap -and $null -eq $json.memoria) 'Leituras ausentes permanecem nulas no arquivo exportado'
$sim=Get-VideoMemoryReport ($excluded+$pc) -EngineLimit $cap
Assert-MemoryCase ($sim.amostras -eq 2 -and $sim.orcamentoNoPicoMiB -eq 12288 -and $sim.menorFolgaMiB -eq 5615 -and $sim.maiorPercentual -eq 54.3) 'Cálculo com 12 GiB na placa de 24 GiB'
$mix=@(New-Reading '11500' '21840'
       New-Reading '8800' '9000'
       New-Reading '9900' '8600')
$sim=Get-VideoMemoryReport ($mix+$excluded) -EngineLimit $cap
Assert-MemoryCase ($sim.amostras -eq 3 -and $sim.picoMiB -eq 11500 -and $sim.orcamentoNoPicoMiB -eq 12288 -and $sim.menorOrcamentoMiB -eq 8600 -and $sim.menorFolgaMiB -eq -1300 -and $sim.pertoDoLimite -eq 2 -and $sim.acimaDoLimite -eq 1) 'O orçamento menor do Windows prevalece por leitura'
Assert-MemoryCase ((Get-VideoMemoryReport $pc).menorFolgaMiB -eq 15167) 'As leituras originais do sistema ficam intactas'
$near=@(
    New-Reading '7600' '8100'
    New-Reading '6300' '7000'
    New-Reading '6500' '6500'
    New-Reading '6000' '5800'
    New-Reading '7300' '7000'
)
$m=Get-VideoMemoryReport ($excluded+$pc+$near)
Assert-MemoryCase ($m.amostras -eq 7 -and $m.picoMiB -eq 7600 -and $m.orcamentoNoPicoMiB -eq 8100) 'Valor no instante do pico'
Assert-MemoryCase ($m.menorOrcamentoMiB -eq 5800 -and $m.menorFolgaMiB -eq -300 -and $m.maiorPercentual -eq 104.3) 'Orçamento variável'
Assert-MemoryCase ($m.pertoDoLimite -eq 3 -and $m.acimaDoLimite -eq 2) 'Inclusão das duas bordas sem contar o excesso duas vezes'
'Vídeo • foco, menus, ausência de dados, orçamento variável, pico e margem OK'
function New-CPUReading($total,$game,$other,$seconds=5,$focus='active',$stage='playing'){
    [pscustomobject]@{GPU=ConvertFrom-GpuLine "cpu_total=$total cpu_game=$game cpu_other=$other gameplay=$stage focus=$focus";Valid=$true;Seconds=$seconds}
}
$omit=@(
    New-CPUReading 100 60 41
    New-CPUReading 110 80 30
    New-CPUReading 80 46 34 5 'background'
    New-CPUReading 80 46 34 5 'active' 'mixed'
    New-CPUReading 70 'unknown' 30
    New-CPUReading 'unknown' 50 20
    New-CPUReading 70 50 'unknown'
    New-CPUReading 60 70 0
    New-CPUReading 60 40 20 7
)
Assert-MemoryCase (!(Get-CpuReport $omit)) 'CPU sem dados válidos'
$usable=@(
    New-CPUReading 80 50 30 4
    New-CPUReading 90 40 50 6
)
$cpu=Get-CpuReport ($omit+$usable)
Assert-MemoryCase ($cpu.total -eq 86 -and $cpu.jogo -eq 44 -and $cpu.outros -eq 42 -and $cpu.amostras -eq 2 -and $cpu.segundos -eq 10) 'Tempo de CPU ponderado por duração'
Assert-MemoryCase ((Get-CpuReport @(New-CPUReading '75.00' '45.86' '29.13')).amostras -eq 1) 'Arredondamento do motor'
'CPU • intervalos, foco, consistência dos tempos e arredondamento OK'
