# Dimas Vodka 0.9.0 Beta • testes e limites

[Como começar](README.md) · [Resultados na RTX 4090](RESULTADOS.md) · [Plano da 1.0](ROADMAP.md) · [Reproduzir os testes](DESENVOLVIMENTO.md)

Esta é uma versão de teste. A manutenção 0.5.7 do canal principal oferece o botão **Testar beta** e preserva o motor da 0.5.6. A promoção à 1.0 depende dos resultados físicos nas duas placas de referência e dos critérios do [roadmap](ROADMAP.md#critérios-da-10).

## Primeiro teste na Radeon RX 7600

1. Abra **Dimas Vodka Beta**. Em **Guia**, veja se a placa aparece como RX 7600. Clique em **Usar recomendado** e em **Jogar campanha**. Comece no perfil S, a 1080p, com FSR Qualidade, limite de 40 FPS e sem geração.
2. Aguarde a preparação da imagem. A contagem de shaders pode iniciar outra etapa quando a campanha carregar. Na tela de seleção do jogador local, use **Enter** ou **A** com os comandos padrão.
3. Saia do jogo normalmente e abra o painel. Em **Perfis**, escolha **01 Teste comum**. Clique em **Jogar campanha**. Aguarde a fila terminar. Percorra um trajeto por pelo menos dois minutos. Durante a medição, mantenha a janela do jogo em primeiro plano. Feche o F4. Evite abrir menus.
4. Faça o mesmo em **02 Teste de qualidade** e em **03 Teste com FG**, um por vez. Volte ao mesmo local, horário e clima. Esses testes preparam as opções de partida. Deixe o limite de FPS, o registro de tempos e os demais ajustes como o painel selecionar.
5. Abra **Meu PC** e confira os três resultados. **Exportar resumo** salva um JSON local. Por padrão ficam de fora o modelo do processador, a memória e os dados do monitor. Use a caixa opcional para incluí-los. Revise o arquivo antes de compartilhar. O programa não envia o relatório.
6. Se o jogo não iniciar, use **Guia → Modo seguro**. Se o problema só ocorre com mods, experimente **Jogar uma vez sem mods**. Mantenha uma cópia independente do progresso antes de testar mods que alteram a campanha.

Não mande pastas do jogo, configurações completas, dumps ou saves para uma discussão pública. Ao relatar um problema, informe a versão, o perfil, quando aconteceu e como repetir.

Para quem vai receber os resultados, há um [comparador local para um ou dois resumos](DESENVOLVIMENTO.md#ler-um-resumo-de-teste-da-rx-7600). Quem joga faz tudo pelo painel.

## Como ler o resultado

- **FPS base** conta os quadros que o motor renderizou. **Saída do motor** inclui os quadros adicionais informados pelo provedor. O monitor, a sincronização e a composição do Windows podem produzir outro resultado.
- **FG teórico** é uma previsão. Ela usa a faixa de FPS base multiplicada pelo fator escolhido. A indicação de geração aplicada depende dos dados devolvidos durante o jogo. A taxa de resposta dos controles não duplica com FG 2×.
- **P99 em ms** mostra o intervalo abaixo do qual ficaram 99% dos tempos entre apresentações dentro de uma janela. O resumo apresenta a mediana dos percentis das janelas aceitas. É diferente de calcular um percentil único sobre uma sessão inteira.
- O filtro exclui o primeiro lote, janelas fora de 4 a 6,5 segundos, janelas com menos de 3.000 desenhos por quadro, descarte de pipelines, fila em preparação e divergências entre número de quadros e intervalos. Quando o perfil exige CSV, ele precisa bater com o lote do motor.
- O painel informa quando o jogo ficou em segundo plano. O motor verifica o foco aproximadamente uma vez por segundo. Nas sessões com foco registrado, só entram na comparação janelas inteiras em primeiro plano. Se nenhuma restar, a última sessão continua visível, com aviso. O estado não contém nomes de aplicativos, identificadores ou títulos de janela.
- O botão **Detalhes** distingue a saída no prazo de suspensão do esvaziamento da fila de gravações. O motor permite um segundo para suspender e até três segundos para concluir atualizações aceitas. O esvaziamento da fila não garante que uma gravação foi solicitada pelo jogo. Se aparecer erro de gravação, verifique a data do progresso e guarde uma cópia independente antes de continuar.
- O teste requer pelo menos seis janelas válidas, cerca de 30 segundos. A triagem usa a mesma versão, GPU e driver, perfil de fábrica S em 1080p, sem mods, limites experimentais de memória ou carregamento sob demanda. O teste de geração exige evidência de quadros adicionais. A exibição de um resultado não comprova a rota nem a estabilidade de duas horas.
- O histórico de sessões recentes usa a faixa P20 a P80 para estimar a mesma configuração. Na ausência de dados compatíveis, o painel explica quando usa uma projeção. A simulação inicial usa fatores hipotéticos. Não serve como benchmark da RX 7600.
- O relatório separa a última leitura do motor, que pode incluir menus, da última amostra válida em jogo. Se o processo terminar no limite de suspensão, há um aviso. Em caso de falha, volte ao modo seguro.

## O que foi verificado

| Área | Resultado da verificação |
|---|---|
| Painel | Abertura em Windows x64 com vídeo reproduzido até o fim, ausente, corrompido e movimento pausado. Navegação nas seis abas em escalas diferentes e início sem rede. |
| Catálogo de opções | 122 opções, 815 escolhas, 24 com reinício e 81 no grupo experimental. A análise estática ainda não encontrou leitor para `desired_fps`, `graphics_quality_preset`, `texture_quality` e `sharpen_intensity`. O painel sinaliza esses casos. |
| Abertura do F4 | Doze ciclos com processos descartáveis em cada canal. A conexão a outro diretório foi recusada. A verificação usa o mesmo caminho do motor em que o painel está instalado. |
| Controles | Mapeamento de touchpad, gatilhos e alternativa XInput testados com perfis. SDL3 3.4.20 carregado pelo motor na máquina de referência. Ainda falta testar um controle físico com reconexão. |
| Perfis e recuperação | Testes de arquivo travado, concorrência, gravação interrompida, preferência inválida, restauração, falta de espaço e reinício. As cópias de saves foram testadas em cinco pontos de interrupção da troca, com verificação de conteúdo e retorno à versão anterior. |
| Mods | Instalação, ativação combinada, seleção de versões, dependências, conflito, assinatura, caminhos inválidos e geração de tema RGB. Dois pacotes de dados de exemplo. Mods nativos desconhecidos requerem revisão própria. |
| Instalação e atualização | Ensaios local e online com os arquivos públicos. Migração 0.5.6 → 0.5.7 com sete arquivos, 202.818 bytes. Para entrar na beta, a instalação de teste reaproveitou 215 arquivos e transferiu 32 mais o script de instalação, 13.277.061 bytes. Os tamanhos dependem dos arquivos existentes. Foram validados os caminhos com e sem cópia de progresso. Ensaio da migração com dados fictícios e rejeição de índice alterado, cancelamento, trecho inválido e versão anterior. |
| Gráficos | A seleção de GPU considera o adaptador físico usado na última partida. As telas do guia e de recursos foram exercitadas com RX 7600, RTX 3060, RTX 4090 e RTX 5090 simuladas, inclusive com testes de componentes ausentes. A existência da biblioteca não comprova que o recurso ficou ativo. |

### Verificação da publicação

Os downloads públicos dos dois instaladores conferiram com o SHA-256 das compilações. O link [principal](https://github.com/skrtt777/VODKA-Remaster/releases/latest/download/Dimas-Vodka.exe) entregou a manutenção 0.5.7 e a [prévia 0.9.0](https://github.com/skrtt777/VODKA-Remaster/releases/download/v0.9.0-beta/Dimas-Vodka.exe) ficou separada. O catálogo online passou pela validação de assinatura, download, instalação e combinação dos dois exemplos na pasta de teste.

A instalação real da 0.5.6 foi conferida antes de mudar de versão. O atualizador distribuído na 0.5.6 baixou sete arquivos. Em outra pasta, o instalador público da 0.5.5 também passou pela atualização direta para a 0.5.7, com oito arquivos e 3.877.049 bytes, e pela instalação opcional da beta. O atualizador da 0.5.7 montou a beta no segundo diretório. Ao final, o conteúdo de 229 arquivos da principal e 247 da beta coincidiu com os índices de cada versão. Os arquivos de progresso foram conferidos um por um após a importação. Os atalhos apontaram para os canais correspondentes e os dois menus passaram no autoteste. A verificação executou os comandos dos atualizadores. Também houve um ensaio em pastas temporárias pela mesma chamada assíncrona usada pelos botões do painel.

O código da ramificação beta passou pelo teste de métricas usando os fontes do motor extraídos do instalador público. A conferência com a árvore limpa do motor e o patch reproduziu a mesma matriz de opções.

### Preparação do cache

Máquina de ensaio com Windows 11 x64, Core i9-14900K, 32 GiB de RAM, RTX 4090 e driver 621.47. Monitor configurado em 2560 × 1440 a 170 Hz. A indicação de saída usa a cadeia de apresentação DXGI. A resolução simulada pelo perfil do console pode ser diferente.

| Ensaio de desenvolvimento em S, 1080p | Observação |
|---|---|
| Preparação completa inicial | 24 min 45 s. O motor preparou 25.758 de 25.985 entradas. O motor pulou 198 entradas sem um programa suportado e 29 sem DXIL. |
| Segunda preparação completa | 2 min 03 s. Houve 25.752 acertos no cache de tradução e nenhuma tradução nova. O contador de reutilização de pipelines da preparação continuou em zero. |
| Primeira abertura após preparar | Cerca de 10 min até esvaziar a fila inicial de 60.619 etapas. Houve 117 buscas de shader sem resultado e nenhuma recusa do driver nesse ponto. |
| Reinício separado | Cerca de 12 s até esvaziar a fila inicial. Foram 58.960 buscas com sucesso, zero faltas, 4.722 criações com dados em disco e 55.897 etapas puladas com cache. |

Em outra instalação neste mesmo PC, a preparação completa reaproveitou 25.752 shaders do cache local da mesma versão. O motor ainda gerou 25.758 pipelines, em 21 min 7 s de preparação total. Os mesmos 227 itens foram ignorados. Não copie o cache de uma máquina para outra. O programa e o driver verificam recursos locais que mudam de acordo com a máquina.

Os tempos acima foram observados durante o desenvolvimento com outras tarefas no PC. A segunda abertura usou a mesma compilação do motor com a biblioteca de controle atualizada. A campanha ainda pôde pedir mais de 22 mil etapas em outra fila. O tempo até a primeira fila terminar não representa o tempo até poder jogar. O instalador não contém caches, saves nem arquivos do jogo.

### Durante a revisão

- O leitor de histórico passou de 2,45 s para 0,98 s ao processar os mesmos três arquivos com 524 amostras e os respectivos CSVs. Os 22.598 campos comparados coincidiram. É uma medição local do leitor. A detecção do PC e o desenho da janela têm custos separados.
- O trecho de validação reproduziu gravação interrompida, erro de dispositivo, mudança de foco ao sair, geração sem evidência, medições em segundo plano e configuração por outra versão do driver. O painel manteve dados sem foco fora da calibração e detectou a falha mesmo seguida de mais de mil linhas do registro.
- A compilação otimizada manteve a chave de shaders. O patch foi reaplicado na revisão limpa e os 36 arquivos alterados coincidiram. Passaram 240 testes selecionados da biblioteca gráfica e 35 testes de fechamento e gravação, além dos testes da interface e do instalador. Os números se referem aos grupos executados.

### Tecnologias e limitações

O painel inclui bibliotecas para AMD FSR e NVIDIA DLSS. A [AMD descreve o FSR Upscaling 4.1.2](https://gpuopen.com/learn/amd-fsr-sdk-2-4-rx-6000-ryzen-apus/) para a série RX 7000. O alvo de geração na RX 7600 é FSR 3.1, sujeito à escolha efetiva do provedor. A versão da biblioteca distribuída pode diferir da versão do recurso usado. FSR em uma GeForce verifica o caminho de software e deixa o teste físico da Radeon pendente.

A [NVIDIA descreve o DLSS 5](https://developer.nvidia.com/blog/whats-new-for-game-developers-dlss-5-with-3d-guided-neural-rendering-nvidia-ace-updates-and-new-rtx-kit-capabilities/) para a família RTX 50. Renderização neural, Ray Reconstruction e Frame Warp dependem de componentes opcionais ausentes. Anti-Lag 2 requer validação em uma Radeon. O painel trata esses estados separadamente.

### Conferência dos dois mods no F4

A partida usou os pacotes `dimas-ciano` e `dimas-telemetria` 1.0.0, sem módulos nativos. Um teste de integração leu a seleção gravada, conferiu os hashes e reproduziu a abertura e o fechamento do painel em memória por dez ciclos, incluindo as nove abas. A comunicação usou o motor da partida. O F4 confirmou o tema e o diagnóstico ativos. O ajuste de opacidade foi aplicado na hora. A vinheta entrou como pendente de reinício. Ambos foram restaurados e o arquivo de configurações manteve o mesmo SHA-256.

As [imagens dos dois mods](MODS.md#conferir-os-mods-na-partida) foram desenhadas pelo próprio painel durante esse teste. Os atalhos F4 e Insert foram registrados pelo programa instalado no ambiente de teste. A sequência automatizada não comprova a recepção de dez pressionamentos físicos.

### Recuperação em modo seguro

Em um teste curto com progresso isolado, o motor entrou na campanha em janela 1920 × 1080, Series S, com XInput, limite de 30 FPS e geração desligada. O F4 indicou que os dois mods estavam inativos e a lista de seleção manteve os pacotes. Os dez ciclos de comunicação e desenho se repetiram sem alterações residuais no arquivo de configuração. As 23 janelas de jogo em primeiro plano totalizaram 117,23 segundos válidos com mediana de 30 FPS. Essa verificação de recuperação fica fora da comparação de três trechos. O uso de XInput foi confirmado no registro. Falta reconectar um controle físico durante a partida.

### Antes da 1.0

Aprovar cada placa exige dez inicializações, duas sessões de duas horas, três passagens por cena, controles físicos e testes com e sem mods. Registre travamentos, perda de dispositivo, pausas, integridade do progresso e comportamento após a atualização. Confira a apresentação em uma captura independente. Um teste de abertura, um trecho parado ou uma única medição não satisfazem o conjunto. Consulte o [protocolo completo](ROADMAP.md#protocolo-de-teste).
