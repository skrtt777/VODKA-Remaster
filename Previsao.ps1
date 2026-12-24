# Rendering estimate. Coefficients are explicit simulation assumptions, not GPU specifications.
function Measure-Load($cfg){
    $size=$cfg.resolution -split 'x'
    $pixels=([double]$size[0]*[double]$size[1])/8294400
    $ratio=switch($cfg.upscaler_mode){'performance'{.5}'balanced'{.58}'native'{1}'ultra performance'{.333}'ultra quality'{.77}default{.667}}
    if($cfg.upscaler -eq 'off'){$ratio=1}
    if($cfg.upscaler -eq 'dlss' -and $cfg.console -eq 'series-s' -and $pixels -ge 1 -and $ratio -eq 1){$ratio=.667}
    $quality=1.0
    foreach($key in 'volumetrics_quality','local_shadow_quality','global_illumination_quality','directional_shadow_quality','reflection_quality','water_quality','mirror_quality','lighting_quality','rt_local_shadows','rt_directional_shadows','particle_quality'){
        $quality+=switch($cfg[$key]){'low'{-.024}'medium'{-.01}'high'{.023}'ultra'{.055}default{0}}
    }
    if($cfg.ray_reconstruction -eq 'on'){$quality+=.1}
    if($cfg.texture_detail -eq 'full'){$quality+=.08}
    $world=1.0
    foreach($k in 'draw_scale','crowd_density','traffic_density'){
        if($cfg[$k] -match '^(\d+)%$'){$world+=.12*([int]$Matches[1]/100-1)}
    }
    $cost=(.42+.58*$pixels*[math]::Pow($ratio/.667,2))*$quality*$world
    if($cfg.console -eq 'series-x'){$cost*=1.17}
    if($cfg.frame_generation -notin 'default','off'){$cost*=1.05}
    return $cost
}
function Get-Forecast($hw,$cfg,[switch]$WithMods){
    if(!$hw.GPU){return @{real='—';generated='—';note='Sem dados da GPU';why='O Windows não informou o adaptador.'}}
    $values=[Collections.Generic.List[double]]::new()
    $shown=[Collections.Generic.List[double]]::new()
    $compatible=0
    $load=Measure-Load $cfg
    $limited=$cfg.frame_rate -match '^\d+$'
    foreach($session in $hw.History){
        if($WithMods){break}
        $prior=$session.config
        $same=$true
        foreach($k in $cfg.Keys){
            if($prior[$k] -ne $cfg[$k]){$same=$false;break}
        }
        if(!$same){continue}
        if($cfg.scene -and $session.scenario -ne $cfg.scene){continue}
        $compatible++
        foreach($p in $session.presented){$shown.Add($p)}
        foreach($v in $session.fps){$values.Add($v)}
    }
    if($values.Count -ge 6){
        $values.Sort()
        $low=$values[[math]::Floor(($values.Count-1)*.20)]
        $high=$values[[math]::Floor(($values.Count-1)*.80)]
        $note="Histórico local · $($values.Count) amostras · $compatible $(if($compatible -eq 1){'sessão'}else{'sessões'})"
        $why='Faixa central (P20 a P80) dos FPS base registrados com o mesmo adaptador e as mesmas opções iniciais. Só entram janelas com 3.000 ou mais desenhos por quadro e sem descarte por pipeline. Cenas, mudanças durante o jogo e travadas podem alterar o resultado.'
    }else{
        $samples=@()
        foreach($session in $hw.History){
            if($session.config.fsrNativeS -or $session.config.fsrPacing -or $session.config.fsrVersion -or $session.config.pipelineMode -or $session.config.cardMiB -or $session.config.streamMiB){continue}
            if($session.config.frame_rate -notin 'default','1000'){continue}
            $weight=Measure-Load $session.config
            $sorted=@($session.fps|Sort-Object)
            $samples+=($sorted[[math]::Floor($sorted.Count/2)]*$weight)
        }
        if($samples.Count){
            $ref=($samples|Sort-Object)[[math]::Floor($samples.Count/2)]
            $margin=.32
            $note='Projeção do histórico local · baixa confiança'
            $why='Medianas de sessões sem limitador neste PC, ajustadas por uma simulação de carga. As relações entre as opções ainda não foram medidas isoladamente.'
        }else{
            $tier=switch -Regex ($hw.GPU){
                'RTX 4090'{1;break}
                '\bRX 7600\b'{.31;break}
                'Intel.*UHD|Vega [378]\b'{.09;break}
                default{if($hw.VRAM -ge 15){.74}elseif($hw.VRAM -ge 10){.5}elseif($hw.VRAM -ge 6){.32}else{.17}}
            }
            $ref=40*$tier
            $margin=.5
            $note='Simulação inicial · confiança muito baixa'
            $why="Sem histórico compatível. Referência aproximada de 40 FPS em 4K com RTX 4090 e DLSS Qualidade. Fator de GPU hipotético de $tier por modelo ou memória. Não é um teste desta placa. Jogue sem limite de FPS para calibrar."
        }
        $cpuLimit=if($hw.Cores -gt 0){[math]::Min(95,12+5*$hw.Cores)}else{75}
        $middle=[math]::Min($cpuLimit,$ref/$load)
        if($hw.RAM -gt 0 -and $hw.RAM -lt 16){$middle*=.75}
        $low=$middle*(1-$margin);$high=$middle*(1+$margin)
        if($cfg.fsrPacing){$why+=' A projeção não inclui o efeito da cadência experimental do FSR.'}
        if($cfg.fsrNativeS -and $cfg.upscaler -eq 'fsr' -and $cfg.upscaler_mode -eq 'native'){$why+=' O teste de FSR nativo depende da confirmação de 1080p pelo motor.'}
        if($cfg.fsrVersion){$why+=' A projeção não inclui diferenças de desempenho entre versões do FSR.'}
        if($cfg.pipelineMode -eq 3){$why+=' No modo seletivo, algumas variações podem ser preparadas na primeira visita a uma área.'}
        elseif($cfg.pipelineMode){$why+=' O modo sob demanda pode alterar o tempo das primeiras cenas.'}
        if($cfg.cardMiB -or $cfg.streamMiB){$why+=' Os limites manuais de memória não são modelados nesta projeção.'}
        $why+=' Simulação com resolução, escala, perfil de console, geração, núcleos, RAM e alguns ajustes de qualidade e mundo. Opções experimentais podem não ter efeito.'
    }
    if($limited){$low=[math]::Min($low,[double]$cfg.frame_rate);$high=[math]::Min($high,[double]$cfg.frame_rate)}
    function Format-Range([double]$a,[double]$b){
        $min=[math]::Round($a);$max=[math]::Round($b)
        if($min -eq $max){return "$max"}
        return "$min–$max"
    }
    $genLabel='Com quadros extras'
    $gen='Desligado'
    if($cfg.frame_generation -match '^([234])x$'){
        $mult=[int]$Matches[1]
        $gen=Format-Range ([math]::Round($low)*$mult) ([math]::Round($high)*$mult)
        $why+=" Com FG é o total teórico a $mult×, incluindo os quadros reais. Depende da ativação, do driver e do monitor. Não reduz a latência na mesma proporção."
    }elseif($cfg.frame_generation -eq 'default'){$gen='Auto'}
    if($cfg.frame_generation -match '^[234]x$' -and $shown.Count -ge 6 -and $shown.Count -eq $values.Count){
        $shown.Sort()
        $gen=Format-Range $shown[[math]::Floor(($shown.Count-1)*.20)] $shown[[math]::Floor(($shown.Count-1)*.80)]
        $genLabel='FPS de saída'
        $why=($why -split ' Com FG é o total teórico')[0]+' A saída usa os quadros apresentados pelo motor, incluindo os gerados. O monitor pode exibir outro total.'
    }
    if($WithMods){
        $note='Estimativa sem o efeito dos mods'
        $why+=' O histórico usa apenas partidas sem mods. O custo dos pacotes ativos pode variar.'
    }
    return @{genLabel=$genLabel;real=(Format-Range $low $high);generated=$gen;note=$note;why=$why}
}
