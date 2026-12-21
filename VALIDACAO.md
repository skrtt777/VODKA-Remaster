# Dimas Vodka 0.9.2 RC • testes e limites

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

## Estabilidade no painel

1. Comece com **Sem mods** marcado e registro de quadros ligado. Jogue normalmente em primeiro plano. Para o teste longo, reserve um pouco mais de duas horas. O carregamento e os menus ficam de fora.
2. Feche a janela do jogo e espere o F4 encerrar. Abra a beta de novo, entre em **Meu PC** e, em **Estabilidade**, clique em **Conferir agora**.
3. Para o outro teste longo, ative apenas **Ciano noturno** e **Diagnóstico de quadros** na aba **Mods**. Desmarque **Sem mods** e confirme as duas mudanças no F4. Repita a partida.
4. Clique em **Exportar validação**. O arquivo traz a versão, placa, driver, tempos, estado de saída, totais de leitura e gravação e indicadores de desempenho. Não inclui datas, IDs de sessão, pastas, nomes de arquivos ou conteúdo dos saves. Nada é publicado automaticamente.

A conferência lê até 30 tentativas recentes. Cada medição precisa pertencer à versão, à placa e ao driver em uso. O adaptador e a saída também devem corresponder ao registro do motor. A partir da 0.9.1, só entram na sequência partidas com pelo menos 30 s aceitos em primeiro plano, encerramento registrado, código de saída zero, fila concluída e relatório de gravações sem erro. Um registro incompleto interrompe a sequência. Na contagem de duas horas, o CSV é obrigatório e cada barra usa a duração válida de uma única partida. Um jogo que começou antes da instalação dessa versão não fornece todas essas informações.

A conferência ajuda a reproduzir problemas. As três barras não certificam a versão. Ainda é preciso confirmar manualmente o conteúdo do save, a cena, os controles, o efeito dos mods, a fluidez e qualquer aviso do motor.

### O que aconteceu com os saves

Abra **Meu PC → Última partida → Detalhes**. Uma leitura confirma acesso a dados de campanha. Uma gravação conta uma operação publicada pelo motor que incluía dados da campanha. Opções do jogo e metadados ficam separados. Um pedido nunca enviado pelo jogo não pode aparecer nesses números. Se o jogo atingiu o prazo de suspensão ou você esperava um save que não apareceu, confira a data no início do painel e carregue a campanha antes de substituir qualquer cópia.

## Como ler o resultado

- **FPS base** conta os quadros que o motor renderizou. **Saída do motor** inclui os quadros adicionais informados pelo provedor. O monitor, a sincronização e a composição do Windows podem produzir outro resultado.
- **FG teórico** é uma previsão. Ela usa a faixa de FPS base multiplicada pelo fator escolhido. A indicação de geração aplicada depende dos dados devolvidos durante o jogo. A taxa de resposta dos controles não duplica com FG 2×.
- **P99 em ms** mostra o intervalo abaixo do qual ficaram 99% dos tempos entre apresentações dentro de uma janela. O resumo apresenta a mediana dos percentis das janelas aceitas. É diferente de calcular um percentil único sobre uma sessão inteira.
- A partir da 0.9.1, o motor também consulta o estado da campanha em cada leitura. Pausa, mapa, ausência do jogador e transições ficam fora do tempo válido mesmo quando há milhares de desenhos por quadro. Sem esse sinal o teste atual não valida a janela. A leitura dos registros antigos preserva o critério da versão que os gerou.
- O filtro exclui o primeiro lote, janelas fora de 4 a 6,5 segundos, janelas com menos de 3.000 desenhos por quadro, descarte de pipelines, fila em preparação e divergências entre número de quadros e intervalos. Quando o perfil exige CSV, ele precisa bater com o lote do motor.
- O painel informa quando o jogo ficou em segundo plano. O motor verifica o foco aproximadamente uma vez por segundo. Nas sessões com foco registrado, só entram na comparação janelas inteiras em primeiro plano. Se nenhuma restar, a última sessão continua visível, com aviso. O estado não contém nomes de aplicativos, identificadores ou títulos de janela.
- O botão **Detalhes** distingue a saída no prazo de suspensão do esvaziamento da fila de gravações. O motor permite um segundo para suspender e até três segundos para concluir atualizações aceitas. O esvaziamento da fila não garante que uma gravação foi solicitada pelo jogo. Se aparecer erro de gravação, verifique a data do progresso e guarde uma cópia independente antes de continuar.
- O teste requer pelo menos seis janelas válidas, cerca de 30 segundos. A triagem usa a mesma versão, GPU e driver, perfil de fábrica S em 1080p, sem mods, limites experimentais de memória ou carregamento sob demanda. O teste de geração exige evidência de quadros adicionais. A exibição de um resultado não comprova a rota nem a estabilidade de duas horas.
- O histórico de sessões recentes usa a faixa P20 a P80 para estimar a mesma configuração. Na ausência de dados compatíveis, o painel explica quando usa uma projeção. A simulação inicial usa fatores hipotéticos. Não serve como benchmark da RX 7600.
- O relatório separa a última leitura do motor, que pode incluir menus, da última amostra válida em jogo. Se o processo terminar no limite de suspensão, há um aviso. Em caso de falha, volte ao modo seguro.

### CPU e carga alta

O indicador **CPU média** calcula, nas janelas válidas da campanha em primeiro plano, o percentual de tempo ocupado em todos os processadores lógicos. **Jogo** representa o processo do motor. **Outros** é a diferença para o total ocupado e inclui o trabalho do sistema. Nenhum programa externo é identificado. Cada trecho contribui proporcionalmente à sua duração. A barra desaparece se não houver leituras coerentes. No Windows, [GetSystemTimes](https://learn.microsoft.com/en-us/windows/win32/api/processthreadsapi/nf-processthreadsapi-getsystemtimes) pode se limitar ao grupo atual de processadores. Por isso a coleta só funciona com um único grupo. [GetProcessTimes](https://learn.microsoft.com/en-us/windows/win32/api/processthreadsapi/nf-processthreadsapi-getprocesstimes) fornece os tempos do processo.

A linha **Carga alta** precisa de pelo menos cinco janelas de campanha em primeiro plano. Conta janelas completas de 4 a 6,5 segundos com média a partir de 3.000 chamadas de desenho por quadro, inclusive com compilação ou descartes. A primeira janela, carregamentos, menus e trocas de foco ficam fora. O relatório registra os trechos com pipelines em construção e as chamadas sem pipeline pronto. A coincidência desses sinais com uma queda de FPS, por si só, não identifica sua causa.

| Leitura | Como interpretar |
|---|---|
| Carga alta | Mediana dos FPS de base no quinto das janelas com mais chamadas de desenho por quadro, arredondado para cima. Essa contagem indica trabalho de desenho, sem contar diretamente os objetos visíveis. |
| Pior trecho | Menor média de FPS de base entre todas as janelas usadas nessa análise. |
| 1% low | Média dos tempos do 1% de intervalos de base mais lentos, convertida em FPS. A conta usa pelo menos 100 intervalos e arredonda o tamanho do grupo para cima. Um traço indica ausência de dados suficientes ou completos. |
| Maior intervalo | Duração em milissegundos do pior intervalo de base dessas janelas. Não inclui o tempo de carregamento inicial. |

Os resultados dos três perfis e as estimativas continuam seguindo o critério de calibração mais restrito. Para comparar partidas, mantenha a rota, o horário, o clima e o perfil. Confira se o percentual de **Outros** foi parecido. Quedas concentradas em uma esquina podem aparecer no **1% low** mesmo quando a mediana quase não muda.

### Reaproveitar a busca de shaders

Em **Perfis → Preparar shaders**, a primeira busca pode criar um índice local de arquivos sem shaders. A partir da próxima busca, o motor pode evitar a leitura de arquivos NTFS de 1 MiB a 2 GiB quando a identidade e os metadados permanecem iguais. O número de GiB economizados no painel indica a soma dos tamanhos desses arquivos. O resultado da preparação informa separadamente os shaders em cache, novos e ignorados.

O índice contém apenas identificadores derivados dos [dados do arquivo e do volume](https://learn.microsoft.com/en-us/windows/win32/api/winbase/ns-winbase-file_id_info), tamanho, atributos e [horários de criação, escrita e alteração](https://learn.microsoft.com/en-us/windows/win32/api/winbase/ns-winbase-file_basic_info), com verificação de integridade. Arquivos com qualquer shader, inclusive duplicado, passam novamente pela busca. Uma leitura parcial, acesso concorrente de gravação ou metadados insuficientes não geram uma nova entrada. Se o índice estiver ausente ou corrompido, a busca começa do zero.

Use **Reler todos os arquivos** se houver dúvida depois de substituir ou restaurar arquivos. Essa opção ignora o índice de busca sem excluir shaders e pipelines compatíveis. O tempo de busca e o tempo de trabalho dos compiladores podem se sobrepor. Uma busca mais curta pode reduzir a espera antes de jogar. O FPS durante a campanha depende de medições próprias.

### Memória de vídeo em jogo

Em **Meu PC → Última partida**, confira a barra de VRAM. Cada leitura compara o uso local do processo com o orçamento que o Windows concedeu a ele naquele instante. O maior percentual e o pico de uso podem ocorrer em momentos diferentes. O [DXGI da Microsoft](https://learn.microsoft.com/en-us/windows/win32/api/dxgi1_4/ns-dxgi1_4-dxgi_query_video_memory_info) explica a diferença entre esse orçamento e o consumo. O total físico da placa aparece separadamente em **Meu PC**.

- **Pico** indica a maior leitura aceita. A medição é periódica e pode perder variações breves.
- **Margem mínima** é a menor diferença entre orçamento e uso do mesmo instante. Valor negativo indica quanto o jogo passou do orçamento. Um aplicativo aberto em segundo plano também pode mudar esse orçamento.
- **Amarelo** indica que pelo menos uma leitura atingiu de 90% a 100% do orçamento. É uma referência do painel. **Rosa** indica que o consumo ultrapassou o orçamento. Se perceber travadas, feche aplicativos que usam a placa ou experimente Series S em 1080p. Mude uma opção por vez e compare a mesma cena.
- A barra fica oculta se faltarem medições válidas de uso e orçamento em campanha ativa e em primeiro plano. Em **Detalhes**, confira o número de leituras. Esses valores entram no resumo local e no relatório de estabilidade. Capacidade instalada, processador, RAM, Windows e monitor continuam opcionais no resumo.

O histórico confere o nome e o driver da placa selecionada pelo motor na mesma linha do registro. Diferenças aparecem na última partida. São excluídas das previsões e dos três testes de perfil, assim como medições com foco ou estado de jogo ausentes nas versões com acompanhamento.


## O que foi verificado

A tabela abaixo mantém as referências da 0.9.0. As seções seguintes detalham as mudanças e os ensaios de cada versão.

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

### Candidata 0.9.2

A compilação partiu de uma cópia limpa do código base com o patch da candidata aplicado. A comparação verificou 41 arquivos do motor. A suíte do executável passou em 206 testes e manteve dois casos desativados. As seleções de GPU e de campanha passaram em 35 e 95 testes. O painel foi exercitado em Series S e X, com placas simuladas e sem vídeo de abertura. As 12 aberturas e fechamentos do F4 no ambiente descartável são testes de processo, separados das partidas de estabilidade.

A leitura do [ensaio de preparação](RESULTADOS.md#preparação-repetida-na-092-rc) separa o custo da busca do total de trabalho no driver. Os testes incluem troca e regravação de arquivos do mesmo tamanho, índice corrompido, compartilhamento de escrita, candidatos duplicados, fila interrompida e leitura curta. O relatório de carga foi comparado em PowerShell e Python com dados de teste e com uma gravação de 46.376 intervalos de base.

Em duas execuções de investigação o encerramento aguardou até oito segundos, uma vez durante a abertura e outra depois de jogar. A primeira rotina de suspensão continuou sem concluir. A fila de gravações aceitas terminou sem falhas. A versão distribuída mantém o prazo normal. Antes de sair, salve dentro da campanha e aguarde o término da gravação.

Partindo da beta 0.9.1, a atualização incremental usou oito arquivos e cerca de 12,1 MB. A migração pelo canal principal reaproveitou 215 arquivos e precisou de aproximadamente 13,3 MB incluindo o instalador da beta. Os testes conservaram os 15 arquivos pessoais de referência e os dados das duas instalações de laboratório. Foram recusados índice inválido, conteúdo adulterado, versão anterior e destino já ocupado.

No primeiro ensaio em Series X com a 0.9.2, a RTX 4090 usou DLSS Qualidade, saída 2560 × 1440, Reflex ativo e geração de quadros desligada. Entre 90 e 290 segundos, 39 janelas de carga alta tiveram mediana de 36,54 FPS de base, 1% low de 23,47 FPS e três intervalos acima de 50 ms. O registro não acusou bloqueio de compilação nesse trecho. A mediana das leituras de uso da GPU foi 93%. O teste é curto e fica fora da calibração.

Em 65 janelas de campanha, o sensor interno e um segundo processo que leu os tempos do Windows estimaram médias de 47,30% e 47,27% de CPU para o jogo. Para as demais tarefas, as duas médias foram de 25,27%. As coletas começaram em instantes diferentes. Com as leituras externas ponderadas pelo tempo de sobreposição, a diferença absoluta média por janela foi de 0,87 e 0,56 ponto percentual, respectivamente.

### Tempo real de campanha na 0.9.1

Na RTX 4090 em Series S, 1080p, FSR Qualidade, FSR 2× e os dois mods de referência, alternamos entre a rua, **Jogo → Salvar**, a rua e **Jogo → Carregar**. O motor marcou 25 janelas válidas de campanha (127,05 s) e descartou 38 janelas fora de jogo ou em transição. Outras três ficaram abaixo da carga mínima de desenho. A contagem parou e voltou a avançar nas duas trocas.

Durante os dois menus, 16 janelas ainda tinham pelo menos 3.000 chamadas de desenho por quadro. A pausa continuava em primeiro plano e com o cenário visível. O novo sinal de campanha barrou todas as 16. Isso evita superestimar o tempo de teste e os FPS sem tirar o diagnóstico de carregamento do registro local. O F4 confirmou os dois mods. Em dez ciclos de leitura e desenho, a opacidade mudou imediatamente, a vinheta indicou reinício e a reversão preservou o arquivo de opções.

### Retorno ao save manual

Em uma instalação isolada com cópia do progresso, uma compilação de teste da 0.9.1 gravou uma partida **em um espaço vazio**. A compilação distribuída voltou a exibir esse save junto ao antigo e ao automático. No menu **Jogo → Carregar**, selecionamos o manual pela data e confirmamos a leitura. A campanha voltou à rua e respondeu ao movimento do personagem e da câmera.

Na partida de retorno, a RTX 4090 usou DLSS Qualidade sem geração e sem mods. O registro confirmou 42 leituras e três gravações de campanha na sessão, sem erros. A revisão do save automático avançou três vezes. Os conteúdos dos dois saves manuais permaneceram idênticos, conferidos por SHA-256 antes e depois de jogar. O F4 indicou os dois mods inativos durante o teste. Foram 182,36 segundos válidos.

Os dois testes da compilação distribuída terminaram com código zero e a fila de gravações concluída. A suspensão atingiu o prazo de um segundo em ambos. A fila concluída informa o resultado das gravações já aceitas. Continue usando **Salvar** antes de sair. Os testes curtos acima verificam funcionamento e não entram na tabela de três trechos nem na meta de duas horas.

### Migração para a 0.9.1

O teste local usou os atualizadores das instalações anteriores e 15 arquivos pessoais fictícios. A atualização da 0.9.0 transferiu 12 arquivos (12.074.134 bytes). A migração da 0.5.6 transferiu 33 (13.280.340 bytes). Em ambos os testes, os arquivos pessoais permaneceram idênticos. O atualizador recusou índice alterado, conteúdo modificado e versão anterior. A instalação também permaneceu íntegra após o cancelamento.

O caminho opcional **0.5.6 → 0.5.7 → Testar beta** reaproveitou 215 arquivos e transferiu 33 mais o instalador da beta (13.286.049 bytes). Houve testes com e sem importação do progresso. Uma beta pré-existente não foi substituída pelo botão da principal.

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
