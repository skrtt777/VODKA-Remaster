# Ensaios do Dimas Vodka

[Guia para testar na RX 7600](VALIDACAO.md) · [Roteiro da 1.0](ROADMAP.md) · [Voltar ao painel](README.md)

## Motor padrão e motor novo na 1.0.24 RC

i9-14900K e RTX 4090, 2560 × 1440, DLAA, sem geração e sem mods. Mesma rota a pé e de dia. Janela de 116 segundos por passagem.

| Motor | FPS por passagem | P99 | Diferença típica entre quadros seguidos |
|---|---|---:|---:|
| Padrão | 49,50 · 49,53 · 49,63 · 49,54 | 23,5 a 23,8 ms | 1,3 ms |
| Novo, otimizado para o processador | 49,06 · 48,65 · 48,74 | 23,1 ms | 0,4 ms |

O FPS ficou praticamente igual, e o motor novo foi mais regular. Os dois são limitados pelo processador nessa cena. Nenhum chega a 60 FPS constantes. Faltam testes ao dirigir, à noite, em interiores e em outras placas.

Com a nova reserva de texturas, o uso de memória de vídeo passou de cerca de 8,9 GB para 9,0 a 9,5 GB no mesmo lugar e chegou a 10,8 GB em uma caminhada longa, ainda subindo.

## Núcleos do processador na 1.0.5 RC

i9-14900K e RTX 4090, 2560 × 1440, DLAA, sem geração e sem mods. Mesma rota a pé e de dia, passagens alternadas. Cada opção foi comparada ao padrão medido na mesma série.

| Opção | Passagens válidas | FPS | P99 | 1% low | Variação acima de 12 ms |
|---|---:|---:|---:|---:|---:|
| Padrão, série 1 | 2 | 48,2 | 24,9 ms | 37,4 | 0,1% |
| Mais FPS | 3 | 49,7 | 26,9 ms | 35,2 | 1,2% |
| Padrão, série 2 | 3 | 48,6 | 24,8 ms | 37,7 | 0,1% |
| Equilibrado | 3 | 49,0 | 25,2 ms | 37,5 | 0,2% |

Em outra medição, só 0,1% dos desenhos se repetiu por completo em relação aos três quadros anteriores. Reaproveitar a tradução pronta de um quadro para o outro não é viável. Nenhuma opção chega a 60 FPS constantes. Faltam testes ao dirigir, à noite, em interiores e em outros processadores.

## Universal MFG na 1.0.4 RC

RTX 4090, motor novo, saída em 1920 × 1080, DLSS Qualidade, sem mods. Uma passagem por modo, com o personagem parado na mesma cena por cerca de um minuto. É um teste de funcionamento, não uma comparação de desempenho.

| Modo | FPS reais | FPS de saída |
|---|---:|---:|
| Sem geração | 45,2 | 45,2 |
| DLSS 2×, sem componente | 42,4 | 84,8 |
| Pedido de 3×, sem componente | 45,7 | 91,4 |
| 3× com Universal MFG 1.7.3 | 45,4 | 136,1 |
| 4× com Universal MFG 1.7.3 | 43,7 | 174,8 |

Sem o componente, o Streamline limitou o pedido de 3× a 2×. Nenhuma passagem falhou. Não medimos latência nem testamos RTX 20 ou 30.

## Motor novo na 1.0.3 RC

RTX 4090, Series X, 2560 × 1440, DLAA, sem geração de quadros e sem mods. Uma rota densa, a pé e de dia. São duas séries separadas, cada uma comparada com a sua própria referência.

| Medida | Referência | Gravação direta | Referência com gravação direta | Mais corte sem espera |
|---|---:|---:|---:|---:|
| FPS médio | 44,6 | 47,7 | 47,6 | 47,8 |
| 1% low | 30,0 | 35,0 | 33,9 | 37,1 |
| P99 | 31,7 ms | 26,8 ms | 27,4 ms | 25,5 ms |

Na primeira série, uma das passagens de referência foi anulada por um descarte de pipeline. Nenhuma janela chegou a 60 FPS. Conferimos 27 imagens sem defeito visível. Não testamos direção, noite, interiores, sessões longas, AMD, Intel, outras GeForce ou PCs sem Resizable BAR.

## Geração de quadros e cidade na 1.0.1 RC

**PC de teste** • RTX 4090, Core i9-14900K e 32 GiB de RAM. A versão do jogo, a hora e o trânsito influenciam o resultado. O ensaio com FSR mede a implementação na GeForce. A RX 7600 física ainda precisa de validação.

### O que motivou o perfil de cidade

Uma partida da 1.0.0 RC em Series X com saída 4K, DLSS Qualidade e DLSS 2× registrou 121 trechos de carga alta. Destes, 97 chegaram a 30 FPS reais e 96 confirmaram ao mesmo tempo 30 reais e 60 de saída. Três trechos ficaram sem medição da saída. Nos 12 trechos com pelo menos oito mil chamadas de desenho por quadro, só seis confirmaram as duas metas.

A menor média de base foi 22,64 FPS, com 8.889 chamadas por quadro, P99 de 75,17 ms e 24 intervalos acima de 50 ms. Nesse trecho o motor registrou zero descartes e fila de compilação vazia. Os registros de pausas mostraram trabalho na preparação e na tradução de listas de comandos. Essa partida serve para identificar sintomas. Uma nova passagem com outro trânsito não mede o ganho exato em relação a ela.

### Como comparar

As passagens curtas usam uma cópia do mesmo progresso, sem mods. Repetimos uma caminhada curta e uma série de giros de câmera. Contamos os lotes encerrados após 112 s e até 233 s do início do registro, com a campanha e a janela ativas, inclusive lotes com quedas ou compilação. Cada lote cobre cerca de cinco segundos. Os FPS médios são ponderados pela duração. O 1% low usa o inverso da média dos intervalos mais lentos de cada linha. Nas linhas agrupadas, reunimos os intervalos de ambas as passagens. P99 e contagem acima de 33,33 ms usam os intervalos reais gravados. **30/60** indica quantos lotes atingiram as duas metas simultaneamente. O motor conta as apresentações, sem medir a varredura do monitor nem a latência do mouse.

### DLSS 2× na RTX 4090

Series X, Reflex e DLSS Qualidade. O modo 4K ampliou de 2560 × 1440 para 3840 × 2160. A saída em 1440p partiu de 1712 × 960. A referência manteve os 128 valores do arquivo de ajustes da partida analisada. O perfil **Cidade com FG 2×** escolheu 1440p, distância, pedestres e trânsito a 75%, com texturas completas. A única alteração ao perfil para coleta foi ligar o registro de intervalos. Repetimos a ordem inversa depois da terceira passagem.

| Passagem | Ajustes | Base → saída | Pior base → pior saída | 1% low | P99 | Acima de 33,33 ms | CPU de outros programas | 30/60 |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| 1 | Original 4K | 34,95 → 69,91 | 27,53 → 55,06 | 16,91 | 43,24 ms | 325 de 4.258 | 19,9% | 23/24 |
| 2 | Original 1440p | 31,29 → 62,58 | 28,37 → 56,74 | 16,59 | 47,38 ms | 1.277 de 3.658 | 41,0% | 20/23 |
| 3 | Cidade 1440p | 45,60 → 91,21 | 42,96 → 85,92 | 33,19 | 28,58 ms | 1 de 5.530 | 17,3% | 24/24 |
| 4 | Cidade 1440p | 46,26 → 92,52 | 44,42 → 88,84 | 33,62 | 28,22 ms | 0 de 5.380 | 16,6% | 23/23 |
| 5 | Original 1440p | 45,64 → 91,27 | 43,76 → 87,53 | 32,69 | 28,16 ms | 2 de 5.309 | 16,4% | 23/23 |
| 6 | Original 4K | 37,37 → 74,75 | 35,47 → 70,94 | 28,01 | 33,32 ms | 45 de 4.548 | 16,0% | 24/24 |

O perfil Cidade entregou **45,93 FPS reais e 91,85 de saída** em 237,56 s, com 10.910 quadros reais e 10.910 extras. O P99 conjunto foi 28,45 ms e o 1% low foi 33,38 FPS. Em 4K os valores conjuntos foram **36,16 e 72,33 FPS**, P99 de 39,38 ms e 1% low de 20,01 FPS. Em uma pausa de 456,5 ms, 409,7 ms ocorreram à espera de espaço na fila de listas de comandos.

A quarta e a quinta passagens mostram resultados próximos na mesma resolução. A diferença entre as duas passagens em 1440p com os ajustes originais coincidiu com uma mudança importante na ocupação de CPU por outros programas. Na segunda passagem também foi feita uma consulta adicional de uso da CPU. Essa passagem fica na tabela para mostrar a variação observada. Os números não isolam um ganho por reduzir o trânsito. Nenhuma dessas seis passagens chegou à carga de oito mil chamadas por quadro em média em um lote.

### FSR 2× na RTX 4090

Series S com FSR 3.1.6, de 1280 × 720 para 1920 × 1080, gerador FSR e Reflex desligado. Testamos primeiro o padrão, depois a recuperação de quadros adiantados e por último a recuperação junto com a economia de trabalho atrasado. Repetimos em ordem inversa.

| Modo | Desenhos por quadro | Base → saída | Extras por 100 reais | Pior base → pior saída | 1% low | P99 | Acima de 33,33 ms | 30/60 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Padrão | 4.716 | 52,17 → 94,96 | 82,0 | 47,92 → 87,28 | 32,93 | 28,80 ms | 4 de 12.643 | 48/48 |
| Recuperação isolada | 4.583 | 52,29 → 97,93 | 87,3 | 45,41 → 80,76 | 31,88 | 29,39 ms | 18 de 12.678 | 48/48 |
| Recuperação com economia | 4.608 | 52,69 → 99,04 | 88,0 | 50,33 → 91,66 | 34,06 | 28,06 ms | 1 de 12.764 | 48/48 |

O pior lote de base e o pior lote de saída podem ser diferentes. O primeiro controle usou uma compilação de desenvolvimento anterior à revisão da contagem de recuperação, com os dois ajustes desligados. As outras cinco passagens usaram o mesmo motor. Com os dois ajustes, o motor apresentou 11.228 quadros extras, registrou 625 pares recuperados e evitou 708 pedidos de interpolação atrasados. Os últimos dois contadores não se somam aos quadros gerados.

A opção **Recuperar quadros** combina os dois ajustes. A diferença de carga média entre os extremos foi de 2,3%. A cena não chegou a oito mil chamadas por quadro e as medições não bastam para prever a resposta dos comandos. Em particular, o par recuperado pode apresentar a imagem real meio intervalo depois da interpolada.

### Cena diurna com alta densidade de objetos

Começamos de outro ponto da campanha e repetimos os mesmos movimentos de câmera perto de veículos, trânsito e vegetação. O personagem ficou a pé. O tráfego e o enquadramento variaram. Para comparar carga parecida, a tabela usa só os lotes com **média de pelo menos 8.000 chamadas de desenho por quadro**, dentro da janela de 112 a 233 segundos. Lotes com preparação de pipelines ou descartes continuam no cálculo. Cada linha reúne duas passagens sem captura de vídeo e sem mods. A geração foi DLSS 2× em Series X. A saída média e a pior saída usam somente os lotes com contagem disponível.

| Perfil | Desenhos por quadro | Base → saída | Pior base → pior saída | 1% low | P99 | Acima de 33,33 ms | 30/60 |
|---|---:|---:|---:|---:|---:|---:|---:|
| Original 1440p | 9.531 | 44,11 → 88,67 | 39,26 → 81,89 | 26,08 | 34,58 ms | 179 de 8.929 | 37/40 |
| Cidade 1440p | 9.353 | 46,08 → 92,17 | 43,28 → 86,55 | 28,65 | 32,64 ms | 41 de 7.228 | 31/31 |
| Cidade 1440p com seis tarefas | 9.526 | 44,51 → 89,01 | 42,75 → 85,51 | 28,67 | 31,75 ms | 55 de 10.801 | 48/48 |

No original em 1440p, os 40 lotes alcançaram 30 FPS reais. Três ficaram sem leitura da saída. No perfil Cidade com oito tarefas de tradução, os 7.228 quadros reais tiveram 7.228 extras confirmados. Em seis tarefas, a média caiu e o 1% low mudou só 0,02 FPS. Mantivemos a escolha automática de tarefas.

Sem o filtro de 8.000 chamadas, Cidade em 1440p registrou 45 lotes ativos nas duas passagens, com 46,35 FPS de base e 92,71 de saída. Três lotes ficaram fora por perda de foco. Os intervalos individuais acima de 33,33 ms e o 1% low abaixo de 30 FPS deixam claro que atingir as duas médias por lote ainda permite travadas curtas.

As passagens em 4K tiveram perda de foco e ficaram fora da comparação da cena densa. A série anterior em 4K usa outra rota.

### Recuperação de quadros com FSR em cena densa

Repetimos a rota diurna em Series S, de 1280 × 720 para 1920 × 1080, com FSR 3.1.6 e o gerador FSR 2×. Nos quatro testes, os 128 valores do arquivo de opções eram iguais, incluindo a preferência por texturas próximas. Alternamos a cadência em **Padrão, Recuperar quadros, Recuperar quadros, Padrão**. A recuperação altera o agendamento no motor. Cada passagem confirmou 24 lotes de campanha em primeiro plano.

| Cadência | Desenhos por quadro | Base → saída | Pior base → pior saída | Extras a cada 100 reais | 1% low | P99 | Acima de 33,33 ms | 30/60 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Padrão | 8.292 | 50,90 → 92,28 | 49,20 → 86,90 | 81,28 | 32,22 | 28,91 ms | 11 de 12.337 | 48/48 |
| Recuperar quadros | 8.291 | 51,17 → 96,81 | 50,02 → 92,80 | 89,17 | 32,90 | 28,71 ms | 8 de 12.407 | 48/48 |

Na ordem de execução, a saída foi de 92,77, 96,49, 97,12 e 91,79 FPS. A média subiu 4,53 FPS, cerca de 4,9%. O padrão entregou 10.027 quadros extras em 242,36 s, com três pausas acima de 50 ms. A recuperação entregou 11.063 extras em 242,44 s, com uma pausa acima de 50 ms. Nenhum intervalo ultrapassou 100 ms e não houve descarte de desenho.

O modo experimental recuperou 1.130 pares e evitou 654 pedidos atrasados. A maior taxa de saída se repetiu nas duas ordens com a **RTX 4090**. Ainda precisamos avaliar o atraso dos comandos e os artefatos em movimento na RX 7600. Para testar, primeiro escolha **Cidade com FG 2×**. Depois ajuste **Perfis → Cadência da geração FSR 2×** e inicie a partida. O botão da cidade repõe a cadência padrão.

### Referência em resolução nativa

O teste nativo da **1.0.1 RC** usou a cidade leve. A meta é 60 FPS de base com a cena e a saída no tamanho solicitado e sem geração. Para repetir esse perfil no painel novo, escolha **Perfis → Testar leve**. O orçamento por quadro é de 16,67 ms. Usamos a **RTX 4090 nas duas passagens**. A segunda exercita o caminho do FSR com o orçamento do motor em 8.192 MiB. A validação em uma RX 7600 física continua pendente.

Repetimos a rota diurna com giro de câmera entre carros e pedestres. Cada passagem contém 24 janelas em foco, terminadas entre 112 e 233 segundos. Contamos todos os intervalos da rota, inclusive os mais lentos. O registro detalhado ficou ativo, os mods e a captura de vídeo ficaram desligados. A contagem de 60 nativos exige [evidência da resolução em cada janela](DESENVOLVIMENTO.md#resolução-nativa-e-cobertura-de-amostras).

| Perfil | Cena e saída | Desenhos por quadro | Média | Pior janela | 1% low | P99 | Acima de 16,67 ms | 100% confirmado | 60 nativos |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Series S · DLAA | 2560 × 1440 | 8.273 | 51,14 | 49,51 | 31,80 | 29,68 ms | 4.877 de 6.197 | 24/24 | 0/24 |
| Series X · FSR Native AA | 1920 × 1080 | 9.247 | 47,25 | 45,52 | 26,24 | 34,31 ms | 4.706 de 5.732 | 23/24 | 0/24 |

Em 1440p, cinco intervalos passaram de 33,33 ms e um passou de 50 ms. Em 1080p foram 109 e três, respectivamente. Nenhum passou de 100 ms. Uma janela do FSR ficou sem confirmação suficiente da geometria. Não houve descarte de desenho ou fila de compilação pendente durante a medição. O perfil de console e a carga da cena mudaram junto com o filtro. O teste não isola o custo de cada técnica.

### Cidade em 1440p com distância, pedestres e trânsito a 100%

O novo perfil **Cidade a 100%** reproduziu em teste de configuração as 128 opções da referência deste trecho na RTX 4090. A medição abaixo precede a mudança no painel. O perfil mantém a escrita direta experimental desligada.

Na RTX 4090, usamos **Series X, DLAA em 2560 × 1440 e texturas completas**. Desligamos a geração de quadros, o limite de FPS, os mods e a captura. Repetimos a mesma rota diurna com giros de câmera. Essa configuração é mais exigente que a do teste nativo no Guia da 1.0.1 RC.

Comparamos a 1.0.1 RC com uma opção experimental que grava parte dos dados de objetos diretamente na memória da placa. A sequência foi referência, experimento, experimento, referência. Mantivemos os 128 ajustes do jogo. As quatro passagens confirmaram a resolução nativa em todas as janelas e não registraram descartes de desenho.

| Medida | 1.0.1 RC | Escrita direta em teste |
|---|---:|---:|
| Intervalos medidos | 10.783 | 11.177 |
| Chamadas de desenho por quadro | 9.503 | 9.525 |
| FPS médios | 44,39 | 46,04 |
| Pior janela de cinco segundos | 42,40 FPS | 43,71 FPS |
| Tempo médio por quadro | 22,53 ms | 21,72 ms |
| 1% low | 27,41 FPS | 27,93 FPS |
| P99 | 33,55 ms | 33,49 ms |
| Variação entre quadros no P95 | 14,88 ms | 16,55 ms |
| Variações acima de 12 ms | 12,4% | 15,5% |
| Quadros acima de 16,67 ms | 86,86% | 82,96% |
| Janelas com 60 FPS reais | 0 de 48 | 0 de 48 |

O FPS médio subiu 3,7%, com pouca mudança no P99. O ritmo ficou mais irregular nos dois pares. Calculamos a variação pela diferença absoluta de duração entre quadros consecutivos da mesma passagem. Usamos 12 ms como referência para comparar as duas versões.

Na opção experimental, 90,1% do atraso acumulado veio dos quadros com mais de 20 ms e até 33,33 ms. Para esse cálculo, somamos apenas o tempo de cada quadro que excedeu o limite de 1/60 de segundo. Por isso, melhorar os quadros comuns tem mais impacto na média do que eliminar apenas os picos raros.

O ganho de FPS foi maior no primeiro par. No segundo, o 1% low piorou. Um terceiro par ficou incompleto por perda do dispositivo gráfico durante a abertura. Excluímos as duas passagens desse par. A causa permanece em investigação.

**A opção continua desativada.** As leituras são preliminares. Faltam repetições com a placa recuperada, comparação visual em movimento e testes de estabilidade. A meta exige 16,67 ms por quadro em média em cada janela. O experimento ainda excede esse tempo em 5,05 ms na média da rota.

### FSR Native AA em 1080p com limite de 8 GB

Comparamos Series S e Series X **na RTX 4090**, com o motor limitado a 8.192 MiB. Usamos FSR 3.1.6 e três passagens de cada perfil em uma compilação de teste. A sequência foi S, X, X, S, X, S. As 128 opções do arquivo eram idênticas. O modelo de console altera a carga da cena.

| Perfil | Média nas três passagens | Média conjunta | Pior janela | 1% low | P99 | Pico do processo | Nativo confirmado |
|---|---|---:|---:|---:|---:|---:|---:|
| Series S | 51,21 / 52,25 / 51,89 | 51,78 | 49,39 | 30,10 | 30,41 ms | 6.139 MiB | 71/71 |
| Series X | 48,52 / 47,67 / 47,70 | 47,97 | 45,97 | 26,97 | 34,32 ms | 6.771 MiB | 67/70 |

Na janela de teste, o pico de VRAM do processo foi 632 MiB menor no Series S. O motor registrou 8.284 chamadas de desenho por quadro em S e 9.312 em X. Em S, 33 de 18.562 intervalos passaram de 33,33 ms. Em X foram 302 de 16.969. Os dois perfis tiveram seis intervalos acima de 50 ms e nenhum acima de 100 ms. Três janelas de X não tiveram cobertura suficiente para atestar a resolução. Nenhuma janela alcançou 60 FPS nativos. Os dados não medem o desempenho da RX 7600.

A opção **Guia → Testar nativo** na Radeon escolhe Series S e permite o teste em 1920 × 1080. Essa opção é experimental. A Series X permanece disponível para quem preferir comparar a cena mais detalhada.

### Testes de compilação e qualidade em 1440p

Na mesma rua em 1440p com DLAA, repetimos quatro compilações do motor em ordem inversa na segunda rodada. As 128 opções eram iguais nas oito passagens. O registro detalhado continuou habilitado e os arquivos de shader já estavam preparados. As duas médias individuais mostram a variação entre partidas. O 1% low e o P99 usam todos os intervalos das duas passagens juntos.

| Motor | FPS na 1ª passagem | FPS na 2ª passagem | Quadros reais | 1% low | P99 | 60 nativos |
|---|---:|---:|---:|---:|---:|---:|
| Referência portátil | 52,31 | 52,11 | 12.644 | 33,40 | 28,51 ms | 0/48 |
| Instruções x86-64-v3 | 52,67 | 51,27 | 12.350 | 32,82 | 28,89 ms | 0/47 |
| Reuso de memória temporária ao traduzir comandos | 52,63 | 51,10 | 12.312 | 33,17 | 28,86 ms | 0/47 |
| Compilação guiada por quatro partidas | 52,50 | 52,96 | 12.780 | 33,59 | 28,68 ms | 0/48 |

O número de janelas varia conforme o encerramento de cada lote dentro do período de 112 a 233 segundos. A compilação guiada teve média de 52,73 FPS contra 52,21 na referência. Em outras duas passagens de controle, a referência chegou a 52,94 e 52,90. A amostra é pequena e o trânsito variou. Mantivemos a compilação portátil. O instalador não inclui o coletor usado para orientar a compilação.

Também testamos nove combinações de distância de desenho, texturas, vegetação, sombras, iluminação e efeitos. Mantivemos pedestres em 50% e trânsito em 45%. As nove médias ficaram entre 51,1 e 52,8 FPS, com 56.771 quadros medidos. Todas as 215 janelas confirmaram a resolução nativa e nenhuma atingiu 60 FPS. Gravar uma opção no arquivo não prova que ela mudou a imagem. Esses ensaios não justificam reduzir os detalhes por padrão.

### Simulação de orçamento da RTX 3060 de 12 GB

Os dois cenários rodaram em uma **RTX 4090**, com o mesmo driver e o processador do PC de teste. Confirmamos no motor um orçamento de 12.288 MiB. A identificação da placa no resumo permaneceu RTX 4090. O limite considera também o orçamento menor que o Windows possa impor. A memória, a largura de banda e a capacidade de processamento de uma RTX 3060 física ainda precisam de validação.

Usamos Series S, a mesma rota diurna a pé e movimentos de câmera em volta de veículos. Uma passagem de cada perfil. Lotes completos em foco de 112 a 233 segundos após o início. Nos dois casos foram 24 trechos e cerca de 121 segundos medidos, sem mods nem captura de vídeo, com o registro local de intervalos habilitado para a análise.

| Perfil | Imagem → saída | FPS reais → saída | Pior média real | 1% low real | P99 | Pico de VRAM |
|---|---|---:|---:|---:|---:|---:|
| DLAA sem FG | 1920 × 1080 → 1920 × 1080 | 52,35 → 52,35 | 51,43 | 33,43 | 28,61 ms | 7.043 MiB |
| DLSS Qualidade + FSR 2× | 1280 × 720 → 1920 × 1080 | 51,00 → 91,22 | 50,21 | 31,73 | 29,87 ms | 6.710 MiB |

Sem geração, os 24 trechos confirmaram resolução nativa. Foram 6.342 quadros reais e 4.913 intervalos acima de 16,67 ms. Nenhum trecho chegou a 60 FPS reais. No segundo teste houve 6.181 quadros reais e 4.874 extras. A menor média de saída foi 88,92 FPS. O piso auxiliar de 30 reais e 60 de saída foi atingido em 24 de 24 trechos. As opções de imagem e geração mudaram juntas, então a diferença de desempenho não isola o custo do gerador. Nenhum dos testes atingiu o orçamento de memória. Considerando toda a campanha em foco, inclusive fora da janela de comparação, o pico com DLAA foi de 7.057 MiB. Isso equivale a 57,4% dos 12.288 MiB confirmados pelo motor. O Windows informava 21.840 MiB nesse instante. Esses resultados descrevem a execução na placa de teste e não estimam os FPS de uma RTX 3060.

### Repetição com o instalador da 1.0.1 RC

Após a correção da contagem de quadros no diagnóstico do Motor 3 e a seleção explícita de FSR Native AA em Series S, repetimos os quatro perfis com o Motor 1. Cada linha usa a mesma partida diurna no i9-14900K e na **RTX 4090**. Todos os testes abaixo tiveram 24 janelas de aproximadamente cinco segundos em primeiro plano, entre 112 s e 233 s após o início do registro. Usamos o cache já preparado, sem capturar imagens durante a medição.

| Series S · imagem e orçamento | FPS reais → saída | Pior janela de base | 1% low | P99 | Intervalos > 50 ms | Meta da linha |
|---|---:|---:|---:|---:|---:|---:|
| 1440p DLAA, automático | 50,59 → 50,59 | 48,96 | 32,33 | 29,59 ms | 0 | 0/24 a 60 nativos |
| 1080p FSR Native AA, 8 GB | 51,29 → 51,29 | 49,40 | 29,43 | 30,66 ms | 2 | 0/24 a 60 nativos |
| 1080p DLAA, 12 GB | 52,96 → 52,96 | 51,04 | 33,77 | 28,33 ms | 0 | 0/24 a 60 nativos |
| 1080p DLSS Qualidade e FSR 2×, 12 GB | 50,36 → 90,52 | 49,06 | 32,42 | 29,95 ms | 0 | 24/24 a 30 reais e 60 de saída |

Nos três modos nativos, a imagem em 100% foi confirmada nos 72 trechos. A fração de intervalos acima de 16,67 ms foi de 78,98%, 82,03% e 75,38%, respectivamente. Uma tentativa anterior com 12 GB e DLAA perdeu o foco em sete janelas de 24 e foi refeita. A linha com geração partiu de 1280 × 720. O motor confirmou 6.108 quadros reais e 4.871 extras. A menor média de saída foi 87,04 FPS. O pedido de 2× não garante que cada quadro real ganhe um extra.

As medidas acima usam apenas o trecho comparável. **Meu PC** e **Ler resumos** mostram a mediana da sessão inteira entre as janelas válidas. No perfil de 12 GB com geração, por exemplo, o resumo registrou 50,61 FPS reais e 90,85 de saída em 34 janelas. O diagnóstico continuou identificando a 4090. A simulação ajusta opções e orçamento de memória do motor. Ainda faltam medições em uma RTX 3060 e em uma RX 7600 reais.

Em uma execução separada do Motor 3, a contagem do diagnóstico de envio de comandos coincidiu com a contagem do motor em 47 de 47 janelas, ante zero de 47 antes da correção. A falha afetava a média do custo por quadro indicada nesse diagnóstico. O contador de FPS usa outro cálculo.

A revisão visual usou duas referências e uma candidata por modo, em corridas separadas com FSR AA em 1080p e DLAA em 1440p. Os clipes de sete segundos mostraram a mesma cena, com variação de trânsito e posição da câmera. Houve diferenças locais e temporais nos mapas de comparação. Essa inspeção não comprova equivalência visual em outras cenas ou placas.

## Escolha do gerador nas RTX

Na preparação da 1.0.0 RC, testamos o pedido **NVIDIA primeiro** em uma RTX 4090. Para simular a indisponibilidade de DLSS-G, duas partidas receberam uma pasta vazia como origem do Streamline, sem mover ou alterar bibliotecas do usuário. As três partidas mantiveram DLSS Qualidade para reconstruir a imagem de 1280 × 720 para 1920 × 1080, com o perfil Series S.

| Pedido | Streamline | Gerador observado | Tempo aceito | Quadros base | Extras por 100 | FPS base | Saída do motor |
|---|---|---|---:|---:|---:|---:|---:|
| NVIDIA primeiro | Disponível | DLSS-G | 434,96 s | 19.519 | 100 | 46,115 | 92,225 |
| NVIDIA primeiro | Ausente | FSR 3.1.6 | 309,45 s | 11.872 | 79,8 | 39,93 | 71,92 |
| Só DLSS 2× | Ausente | Nenhum | 198,02 s | 6.550 | 0 | 32,63 | 32,63 |

O primeiro teste registrou 19.519 quadros adicionais e ativou Reflex. O segundo registrou 9.473 adicionais. O terceiro registrou indisponibilidade da geração solicitada e zero quadro extra. A versão exata da biblioteca NVIDIA em uso não foi informada pelo provedor. O ensaio foi feito sem a camada opcional para RTX 20 e 30. Nessas placas, a presença dos componentes e a aceitação do recurso pelo driver ainda precisam de confirmação física.

O número de extras usa as somas de quadros nas janelas aceitas. Os FPS são medianas das taxas de cada janela. O motor mede as apresentações que solicitou. A composição do Windows e a atualização do monitor também influenciam o que aparece na tela. A carga de CPU dos outros programas variou bastante e a terceira partida incluiu preparação de shaders novos. Use a tabela para verificar a escolha do gerador. Para comparar velocidade, repita o mesmo percurso com a mesma carga de fundo.

### Pedido e saída medidos

Na releitura das três partidas, o painel encontrou 86 intervalos válidos com DLSS-G, 61 com FSR e 39 com o gerador indisponível. O fator medido foi 2,00× no primeiro caso e 1,80× no segundo. No terceiro não houve contagem positiva para confirmar FG. A maior capacidade informada pelo Streamline durante geração confirmada na RTX 4090 foi um quadro extra por quadro de base. Os pedidos manuais de 3× e 4× na linha RTX 30 e 40 precisam de verificação específica.

## Carregamento seletivo e cenas com geometria densa

Ensaios de desenvolvimento na RTX 4090 com Series X, 1440p, DLSS Qualidade, Reflex e sem FG. O modo seletivo mantém as 83.529 preparações de base e usa o histórico para escolher variações de geometria. Em uma partida, preparou 2.480 das 11.683 variações possíveis e adiou 9.203. A fila inicial passou de 95.212 para 86.009 itens. Foram usadas cópias de um cache parcial, sem os índices de aquecimento.

| Execução | Modo | Fila pronta | Primeira amostra válida | Descartes nos primeiros 120 s |
|---|---|---:|---:|---:|
| 1 | Seletivo | 124,54 s | 150,89 s | 26 |
| 2 | Padrão | 150,61 s | 176,11 s | 7 |

A primeira execução teve mais chamadas de desenho descartadas. Com o sistema aquecido, a fila ficou pronta em 52,18 s no padrão e 40,13 s no seletivo, mas houve perda de foco. Essas passagens não servem para estimar ganho de FPS. O modo padrão permanece antecipado. **Perfis → Carregamento ao iniciar a partida → Seletivo** permite comparar o custo no seu PC. Volte ao padrão se aparecerem pausas ou falhas visuais.

Em outro trajeto, a carga chegou a 9.406 chamadas de desenho por quadro. Restringir tradutores aos núcleos de desempenho não melhorou o resultado em dez pares de intervalos comparáveis. A taxa observada caiu de 46,43 para 42,43 FPS e o P99 subiu de 29,63 para 36,64 ms. Em dois testes adicionais, esperar por uma etapa de geometria não entregou nenhuma das 12 preparações a tempo. Descartamos as duas mudanças. Esses números são dos ensaios de desenvolvimento e não medem o pacote final em Radeon.

## Preparação de pipelines na 1.0.0 RC

Após a primeira busca da versão, repetimos oito preparações completas no perfil Series S, em Windows 11, Core i9-14900K, 32 GiB de RAM, RTX 4090 e driver 621.47. O motor usou seis tarefas em todas as passagens. Com **Repetir verificações no driver** ligado, o motor pediu uma criação para cada candidato aceito. No modo normal, ele pôde aproveitar um resultado já confirmado para o mesmo estágio, código e recursos dentro da própria execução. O teste de prontidão do cache do driver não autorizou pular nenhuma etapa com base em outra execução.

| Passagem | Repetir verificações | Desde a abertura | Dentro do motor | Verificações evitadas | Criações solicitadas |
|---|---|---:|---:|---:|---:|
| A | Sim | 21,83 s | 15,783 s | 0 | 25.758 |
| B | Não | 15,02 s | 9,267 s | 9.117 | 16.641 |
| C | Não | 15,53 s | 9,640 s | 9.096 | 16.662 |
| D | Sim | 18,45 s | 12,643 s | 0 | 25.758 |
| E | Não | 15,97 s | 10,188 s | 9.103 | 16.655 |
| F | Sim | 19,09 s | 13,354 s | 0 | 25.758 |
| G | Sim | 17,91 s | 11,906 s | 0 | 25.758 |
| H | Não | 16,12 s | 10,406 s | 9.079 | 16.679 |

A média desde a abertura caiu de **19,32 s para 15,66 s**, cerca de **19%**. A etapa dentro do motor caiu de 13,42 s para 9,88 s em média. Houve cerca de 35% menos criações. Duas tarefas ainda podem enviar o mesmo trabalho se a primeira não tiver terminado. Assim nenhuma depende de uma verificação em curso.

Cada passagem confirmou 25.758 dos 25.985 candidatos, com 25.752 acertos no cache de tradução, zero traduções novas, oito verificações de integridade e 59 arquivos sem shaders dispensados pelo índice. Foram ignorados 198 contêineres sem um programa aceito e 29 sem DXIL. O tempo mede a preparação repetida pelo painel com cache local. O primeiro preparo, o carregamento da campanha e o FPS exigem medições separadas.

## Ritmo do FSR na 1.0.0 RC

Testamos o gerador FSR 2× junto de DLSS Qualidade, no Series S em 1080p e sem Reflex, usando a mesma RTX 4090. A cada par de quadros, o motor agenda quando deve apresentar a imagem que ficou na fila. Agora a espera tem uma etapa final de até 2 ms. A tarefa libera o bloqueio antes de dormir e, ao acordar, confere se a imagem ainda vale. Assim a mudança de tamanho, uma troca de gerador ou a própria partida podem ter resolvido a fila nesse intervalo.

A medição compara a hora agendada com a entrada na chamada de apresentação do DXGI. O valor é o atraso médio dessa chamada em cada passagem. O teste não mede a latência do controle nem o instante de exibição no monitor.

| Passagem em ordem | Espera | Pares medidos | Atraso médio | Acima de 2 ms | FPS base | Saída do motor | P99 base global | Quadros acima de 50 ms |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| 1 | Nova | 13.510 | 0,730 ms | 1,13% | 46,86 | 87,58 | 33,99 ms | 1 |
| 2 | Anterior | 13.134 | 1,056 ms | 4,00% | 47,68 | 87,33 | 33,14 ms | 1 |
| 3 | Anterior | 13.274 | 1,079 ms | 4,05% | 46,25 | 85,22 | 33,15 ms | 0 |
| 4 | Nova | 13.573 | 0,727 ms | 0,94% | 46,36 | 87,22 | 33,43 ms | 3 |

Usamos os lotes inteiros entre 150 e 490 s de cada abertura, cerca de 333 s por passagem. Dividimos os 340 s em 17 trechos de 20 s e comparamos as duas repetições de cada modo no mesmo trecho. Em sete trechos, a diferença entre a maior e a menor mediana de desenhos por quadro ficou em até 8% e a carga externa de CPU variou até seis pontos percentuais entre as quatro passagens.

Nesses sete trechos, a mediana dos atrasos médios caiu de **1,080 para 0,727 ms** e a fração acima de 2 ms passou de **4,36% para 1,04%**. A direção da melhora nos dois indicadores foi a mesma nos 17 trechos. Nos sete comparáveis, a mediana do FPS base passou de 46,71 para 46,26 e a saída do motor de 84,17 para 86,17. Ainda houve pausas longas. O resultado apoia o ajuste de ritmo e não permite prever ganho de FPS na Radeon.

## Preparação repetida na 0.9.2 RC

Com a mesma RTX 4090, driver 621.47 e perfil Series S, foram feitas quatro preparações completas seguidas com seis tarefas de compilação. As traduções já estavam em cache. Nas passagens A e D a opção **Reler todos os arquivos** estava ligada. B e C reutilizaram o índice construído em A. Os números vêm de uma instalação de teste em NTFS e não representam a primeira compilação.

| Passagem | Tempo com a abertura da ferramenta | Etapa interna do motor | Busca de shaders | Leitura evitada |
|---|---:|---:|---:|---:|
| A • releitura | 136,06 s | 128,618 s | 92,228 s | 0 |
| B • índice | 20,28 s | 14,456 s | 0,792 s | 40,78 GiB |
| C • índice | 19,77 s | 14,107 s | 0,772 s | 40,78 GiB |
| D • releitura | 123,33 s | 117,592 s | 91,988 s | 0 |

A média total passou de **129,70 s para 20,03 s** neste teste, uma redução de **84,6%**. O primeiro tempo inclui o carregamento dos scripts e a abertura do motor. Dentro do motor, busca e preparação podem ocorrer ao mesmo tempo. A economia de leitura é a soma dos tamanhos dos 59 arquivos sem shaders, independente dos blocos que já estavam na memória do Windows.

Nas quatro passagens o motor contabilizou 25.985 candidatos, 25.758 preparados, 25.752 acertos de cache, zero novas traduções, 25.758 verificações de pipeline com criação e oito verificações de integridade. Continuaram de fora 198 contêineres sem estágio de programa aceito e 29 sem a parte DXIL. O ganho medido se refere à busca antes da partida. Os tempos de quadro em jogo são medidos separadamente.

[Como repetir a busca](DESENVOLVIMENTO.md#conferir-a-busca-de-shaders)

## Carga em campanha na 0.9.1

Duas passagens no perfil S a 1080p, DLSS Qualidade e geração DLSS 2× tiveram quedas que merecem investigação. A ferramenta de diagnóstico da 0.9.2 analisou as gravações da 0.9.1 entre 210 e 1.110 segundos da execução. O recorte considera janelas completas em primeiro plano com pelo menos 3.000 chamadas de desenho por quadro em média e inclui descartes.

| Passagem | Janelas | Mediana de base | 1% low | P99 de todos os intervalos | Pior intervalo | Acima de 50 ms |
|---|---:|---:|---:|---:|---:|---:|
| Primeira | 177 | 45,76 FPS | 24,42 FPS | 36,89 ms | 76,90 ms | 9 |
| Repetição | 176 | 36,97 FPS | 20,80 FPS | 45,26 ms | 82,19 ms | 48 |

Os dois piores quadros registraram respectivamente 51,9 ms e 53,3 ms de trabalho e espera associados às listas de comandos, com 0 ms de espera explícita por compilação de pipeline. A segunda partida teve menos FPS. As condições de CPU de outros programas ainda não eram registradas pelo motor nessas partidas. Uma medição de fila isolada não permite concluir qual componente limitou a execução.

## Referência da 0.9.0 Beta

### Como interpretar

Estes resultados vêm de um único PC com GeForce RTX 4090, driver 621.47, Core i9-14900K, 32 GiB de RAM, Windows 11 x64 e monitor de 2560 × 1440 a 170 Hz. A comparação de FSR e DLSS usa o mesmo adaptador. **A RX 7600 ainda precisa de medições próprias.** Nenhum desses números foi usado como promessa de desempenho na Radeon.

Cada partida começa com a mesma cópia de progresso. A sequência de comandos dentro do motor entra na campanha, faz uma breve caminhada e movimenta a câmera periodicamente em uma rua à noite. Há trânsito, mudanças de iluminação e pequenas diferenças de enquadramento entre partidas. O PC também executou tarefas de desenvolvimento e testes do painel. A comparação serve para verificar a execução e a contagem de quadros. Não há base para classificar tecnologias por diferenças pequenas.

Nove partidas atenderam ao critério dos três trechos. Cada configuração foi verificada com o registro do motor e as contagens do CSV. Os testes cobrem uma rua e um computador. Somar o tempo de várias sessões não comprova a estabilidade em uma partida de duas horas.

### Critério dos três trechos

A referência é o início do registro da sessão. Os primeiros 210 segundos ficam fora da análise. Depois, três trechos consecutivos de cinco minutos usam apenas janelas completas dentro dos intervalos de 210 a 510, 510 a 810 e 810 a 1.110 segundos. A movimentação de câmera se repete. **São três trechos da mesma sessão.** Ainda é preciso repetir a prova em rotas de trânsito intenso, direção rápida e chuva à noite.

Cada janela deve ter 4 a 6,5 segundos, registro de foco em primeiro plano, pelo menos 3.000 chamadas de desenho por quadro, fila de preparação vazia, nenhum descarte por falta de pipeline e contagens compatíveis com o CSV. O tempo válido pode ficar abaixo dos 900 segundos. Para entrar nas tabelas de desempenho, cada um dos três trechos precisa ter pelo menos 240 segundos válidos. O P99 resume os intervalos do motor, em milissegundos. Valores menores são melhores. Para cada indicador usamos a mediana das janelas de cada trecho e depois a mediana dos três resultados.

## Series S ou Series X

No teste comum em 1080p, **o Series X foi mais pesado**. A mediana de FPS de base caiu 9,3% em relação ao S. O P99 subiu 4,0% e o pico de memória de vídeo registrado pelo motor aumentou 712 MiB. A escolha padrão para começar na RX 7600 continua sendo o **Series S**. O tamanho dessa diferença precisa ser medido na própria Radeon.

| Perfil | FPS base | P99 (ms) | Segundos válidos | Pico de vídeo (MiB) | Pico de RAM (MiB) | Pausas > 50 ms |
|---|---:|---:|---:|---:|---:|---:|
| S | 49,32 | 29,16 | 868,67 | 6.603 | 10.456 | 0 |
| X | 44,72 | 30,33 | 874,66 | 7.315 | 10.718 | 0 |

O arquivo de configurações tinha o mesmo SHA-256 nas duas execuções. O modelo de console é passado na abertura do motor. A janela DirectX apresentou em 1920 × 1080 nas duas partidas. Com o ampliador externo desligado, a resolução de renderização interna ficou sem informação. Não é possível afirmar que o jogo desenhou cada quadro na resolução de saída. A geração de quadros, os mods e o limite de FPS estavam desligados. Os picos de memória abrangem toda a execução, inclusive o carregamento. Os valores são contadores do motor e não representam o consumo total do PC.

## Comparação em 1080p

Perfil Series S com cache aquecido, sem limite de FPS e sem mods. Em Qualidade, o motor informou **1280 × 720 → 1920 × 1080**. O FSR utilizado nesta GeForce foi o 3.1.6, inclusive na geração. Com DLSS 2× o motor ativou o Reflex automaticamente. Os testes de DLSS não incluem renderização neural DLSS 5.

| Imagem e geração | FPS base | FPS de saída do motor | P99 (ms) | Segundos válidos | Quadros extras | Pausas > 50 ms |
|---|---:|---:|---:|---:|---:|---:|
| DLSS Qualidade sem geração | 47,98 | 47,98 | 29,20 | 874,35 | 0 | 0 |
| DLSS Qualidade + DLSS 2× | 49,19 | 98,38 | 29,14 | 858,64 | 42.234 | 0 |
| DLSS Qualidade + FSR 2× | 48,18 | 91,88 | 29,57 | 884,28 | 38.345 | 0 |
| FSR Qualidade sem geração | 48,36 | 48,36 | 29,59 | 879,22 | 0 | 0 |
| FSR Qualidade + FSR 2× | 48,33 | 91,35 | 29,63 | 874,02 | 37.214 | 0 |

Com ampliação e geração por FSR 2× foram contados 42.357 quadros de base e 37.214 adicionais nas janelas aceitas. Com DLSS Qualidade e geração por FSR 2×, o motor registrou 42.313 quadros de base e 38.345 adicionais. A combinação de tecnologias foi testada na RTX 4090. Uma RTX 30 precisa de validação própria. A opção 2× indica o objetivo do gerador. O ritmo de produção e a apresentação afetam quantos quadros adicionais o motor consegue entregar.

### FSR com os dois mods de referência

Nesta partida em Series S e 1080p, o limite de base foi **40 FPS**. O motor confirmou FSR Qualidade, geração FSR 2×, tema Ciano e Diagnóstico de quadros. O painel usou os dois pacotes de dados. Os módulos nativos ficaram desligados. O [teste de integração do F4](VALIDACAO.md#conferência-dos-dois-mods-no-f4) ocorreu durante o aquecimento.

Os três trechos tiveram a mesma mediana de **40,00 FPS de base e 80,00 FPS de saída do motor**. Nas 173 janelas aceitas, totalizando 877,29 segundos, foram registrados 35.091 quadros de base e 35.091 adicionais. O P99 ficou em 25,20 ms, sem pausas acima de 50 ms nessas janelas. O pico do contador de memória de vídeo foi 6.926 MiB na sessão.

Esta partida verifica a combinação de limite, geração e mods na RTX 4090. Para medir o custo isolado dos mods ainda é preciso repetir com o mesmo limite, no mesmo PC, desativando apenas os pacotes.

### Conferência independente de movimento

Fora dos três trechos, a captura da janela pelo Windows com FFmpeg coletou uma amostra de cerca de 12 s e outra de 15 s. Comparamos imagens consecutivas em uma área central reduzida em tons de cinza. O resultado é a taxa de imagens com conteúdo diferente por segundo. A composição do Windows, as repetições, a região analisada e o próprio custo de captura afetam a contagem. Esse método não distingue a origem de cada quadro nem mede latência ou a frequência efetiva no monitor.

| Perfil | Mudanças/s na primeira amostra | Mudanças/s na segunda amostra |
|---|---:|---:|
| S sem ampliador externo e sem geração | 48,11 | 47,21 |
| X sem ampliador externo e sem geração | 43,96 | 43,34 |
| X em 1440p, DLSS Qualidade e Reflex, sem geração | 43,00 | 41,40 |
| DLSS Qualidade sem geração | 48,16 | 44,50 |
| DLSS Qualidade + DLSS 2× | 71,16 | 76,40 |
| DLSS Qualidade + FSR 2× | 83,42 | 76,87 |
| FSR Qualidade + FSR 2× | 75,71 | 76,60 |
| FSR Qualidade sem geração | 46,92 | 44,07 |
| FSR 2× com limite de 40 FPS e os dois mods | 67,45 | 70,76 |

### Foco da janela

Na primeira execução em Series X, 1440p, DLSS Qualidade e Reflex, a janela perdeu o foco no terceiro trecho. Os dois primeiros acumularam 293,43 e 293,30 segundos aceitos. O último reteve 192,05 segundos. Para aceitar a medição completa, exigimos ao menos 240 segundos em cada trecho de cinco minutos. A execução ficou fora da comparação.

Na abertura seguinte, a janela permaneceu em segundo plano. O painel preservou a leitura mais recente para diagnóstico e mostrou um aviso. As oito janelas de jogo em segundo plano ficaram fora da calibração e dos testes comparáveis. Ambas as sessões responderam ao fechamento normal.

### Repetição válida em 1440p

O mesmo perfil **Series X, DLSS Qualidade e Reflex** permaneceu em primeiro plano. O motor confirmou renderização em 1712 × 960, apresentação em 2560 × 1440 e geração desligada. A campanha apareceu no registro aos 76,87 s com o cache aquecido. A saída do processo foi 0. A fila de gravações foi concluída depois do prazo de suspensão. O teste não verificou um novo save.

| Trecho | Segundos aceitos | FPS base e de saída do motor | P99 (ms) |
|---|---:|---:|---:|
| 1 | 288,52 | 42,30 | 31,64 |
| 2 | 293,06 | 43,33 | 28,73 |
| 3 | 298,66 | 43,27 | 28,09 |

Mediana de **43,27 FPS**, P99 de **28,73 ms** e 880,24 s de amostras válidas. O motor registrou 37.239 quadros de base. Três intervalos ultrapassaram 50 ms e nenhum passou de 100 ms. O pico de memória de vídeo do motor foi de 8.072 MiB. A configuração usa outra resolução e outro ampliador, o que impede atribuir uma diferença só ao modelo de console.

### Incidente de abertura do F4

Na partida com FSR sem geração, o processo do painel saiu uma vez antes de registrar os atalhos. Reabri o painel durante o aquecimento. A campanha continuou respondendo. A correção posterior confirma o executável da própria instalação sem depender da lista de módulos em carregamento. A causa da exceção inicial não tinha registro de pilha. As verificações da nova versão incluem o início com o motor ainda indisponível, a saída antecipada, o limite de espera e a rejeição de outra instalação. Na partida seguinte com DLSS sem geração, o painel atualizado iniciou junto com o jogo e registrou F4 e Insert. As partidas anteriores à correção usaram o mesmo executável do motor.

### Encerramento

Os testes usaram o fechamento normal da janela do jogo pelo Windows. Quando o prazo de suspensão de um segundo foi atingido, o registro confirmou o esvaziamento da fila de gravações já aceitas. Esse sinal não confirma que a campanha pediu um novo save. O programa separa os dois estados em **Meu PC → Detalhes**. Salve antes de fechar e confira a data do progresso.

### Reproduzir a análise

No checkout da beta, use o registro local da última partida com **Registrar tempos de quadro** ligado. Troque o diretório de instalação se necessário.

~~~powershell
python -B -X utf8 relatorio.py --instalacao "$env:LOCALAPPDATA\VODKA-Remaster-Beta" --inicio 210 --duracao 300 --quantidade 3
~~~

O comando lê os registros locais. Compartilhe somente os números que desejar. O programa não precisa de acesso ao jogo para analisar uma sessão já gravada.
