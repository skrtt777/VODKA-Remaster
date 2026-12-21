# Ensaios do Dimas Vodka

[Guia para testar na RX 7600](VALIDACAO.md) · [Roteiro da 1.0](ROADMAP.md) · [Voltar ao painel](README.md)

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
