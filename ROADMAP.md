# Dimas Vodka • roteiro da 0.5.6 à 1.0

**Marco atual — 1.0.1 RC no canal beta.** A 0.5.9 pública corrige a direção do mouse, preserva o motor da 0.5.6, oferece entrada opcional na beta e informa a coleta de diagnóstico antes de instalar. Os itens de diagnóstico e motor entre 0.5.7 e 0.8.2 são marcos internos da ramificação beta. O [histórico](https://github.com/skrtt777/VODKA-Remaster/blob/beta/CHANGELOG.md) distingue as funcionalidades que já chegaram ao programa e a [validação](https://github.com/skrtt777/VODKA-Remaster/blob/beta/VALIDACAO.md) registra o que ainda depende de testes. A 1.0 estável depende dos critérios publicados abaixo.

A 1.0.1 RC reúne F4 e F10 e oferece dois testes no Guia. A meta principal é sustentar **60 FPS nativos em 2560 × 1440 na RTX 4090 e 1920 × 1080 na RX 7600**, na cidade, com a escala em 100% e a geração de quadros desligada. O perfil Cidade com FG 2× continua disponível para avaliar 30 FPS de base e 60 de saída. Cada teste tem sua própria contagem. Avaliamos a pior janela de cinco segundos, os intervalos acima de 16,67 e 33,33 ms, o 1% mais lento e a cobertura das leituras. A promoção ao canal principal depende de medições físicas nas duas placas.

O objetivo da 1.0 é instalar, configurar, jogar, usar mods e voltar a uma configuração funcional sem editar arquivos. Escopo inicial em Windows x64, campanha local, RX 7600 e RTX 4090. Uma GPU só entra na lista de testadas com evidência própria.

[Inventário das opções](https://github.com/skrtt777/VODKA-Remaster/blob/beta/OPCOES.md) · [Protocolo de teste](#protocolo-de-teste) · [Publicação de mods](#publicação-de-mods) · [Critérios da 1.0](#critérios-da-10)

## Diagnóstico da 0.5.6

| Área examinada | Evidência | Decisão |
|---|---|---|
| Inicialização | `Menu.ps1` escolhe pelo nome da placa. O teste de estabilidade fixa 1440p, 40 FPS, DLSS Qualidade e FG desligado. `Hardware.ps1` considera VRAM e histórico. | Unificar a escolha da GPU. Separar teste comum e teste de cada fabricante. |
| Configurações | As 122 chaves de `opcoes.json` existem em `Padrao/settings.ini`. 81 são experimentais e 24 indicam reinício, com sobreposição. `Painel.cs` também interpreta comentários do INI. | Criar uma fonte única para o launcher, o F4 e o motor. Exigir prova de efeito antes de recomendar. |
| Desempenho | `Previsao.ps1` usa fatores hipotéticos sem histórico e multiplica o FPS base pelo fator de FG. `Hardware.ps1` filtra a partir de 3.000 desenhos por quadro e `relatorio.py` a partir de 1.000, com outros filtros. | Explicar a amostra e distinguir previsão, medição e total teórico. Não usar as duas séries como se fossem equivalentes. |
| Jogo | `remaster.patch` contém comunicação com o menu, ajustes pendentes, captura de intervalos e medidores. O motor possui caminhos FSR, DLSS e Reflex. | Confirmar cada ajuste pelo estado retornado pelo motor. Testar custo do painel e integridade do HUD. |
| Mods | O F4 lista DLL/ASI. `Campanha.ps1` verifica a seleção e o hash antes de copiar os arquivos para a sessão. Há inicialização sem mods. | Preservar o modo local e acrescentar catálogo, dependências, perfis e recuperação. |
| Atualização | `Atualizar.ps1` verifica índice assinado, transfere diferenças e tenta reverter falhas. Exclui Mods e dados pessoais. O índice público já apresentou atraso de cache. | Separar o canal de mods, confirmar a integridade da instalação após reinício e tratar índice antigo. |

O teste sintético de métricas passou. Quatro CSVs locais anteriores registraram P99 entre 19,2 e 46,4 ms com carregamentos incluídos. Um deles não tinha log correspondente. A variação justifica separar cenas e carregamento. Esses arquivos não comprovam desempenho da 0.5.6 nem permitem comparar fabricantes.

## Entregas e ordem de execução

Cada etapa termina com uma versão de teste, evidências e uma decisão de promover ou corrigir. Correções urgentes podem sair como versões intermediárias. O catálogo depende da recuperação e da validação de pacotes. Recursos experimentais de GPU seguem em paralelo.

| Versão | Entrega para quem joga | Critério para avançar |
|---|---|---|
| **0.5.6** • referência | Instalador único, perfis S/X, Night Drive, F4, seleção local de mods e atualização incremental. | Guardar instalador, manifesto, configurações padrão e resultados de referência de cada PC. Marcar ausências. |
| **0.5.7** • canal principal | Atualizar a interface existente por diferença. Oferecer **Testar beta** em pasta própria e uma cópia opcional de progresso. | Preservar saves, mods e preferências da 0.5.6. Recusar índices de outro canal, arquivos alterados e sobreposição de uma beta já instalada. |
| **0.5.8** • canal principal | Avisar sobre o diagnóstico antes de instalar e na primeira abertura após atualizar. Reabrir o aviso em Meu PC. | Testar cancelamento, telas pequenas, migração desde a 0.5.5 e preservação do motor, dos mods e dos saves. |
| **0.5.7** • diagnóstico da beta | Corrigir o teste fixo em DLSS. Criar teste comum em 1080p, S, sem FG, mods ou limitador. Exibir adaptador ativo, driver, tecnologia solicitada e efetiva. Oferecer exportação local sem caminhos pessoais. | Simular AMD, NVIDIA, GPU dupla e GPU desconhecida. Abrir nos dois PCs sem forçar tecnologia incompatível. Informar quando faltar confirmação do motor. |
| **0.5.9** • canal principal | Ajustar o movimento vertical do mouse em Geral e preservar as teclas personalizadas. | Confirmar migração, inversão opcional, reabertura e direção a pé e em veículo. |
| **0.5.8** • recuperação | Restaurar último perfil que iniciou corretamente. Oferecer modo seguro após falha, sem mods nem FG. Proteger gravações com cópia anterior e troca atômica. Reconsultar índice em cache sem aceitar downgrade silencioso. | Interromper download, simular falta de espaço, preferências inválidas, arquivo travado e queda durante instalação em pasta de teste. Reabrir a versão íntegra e conferir hashes de saves e ajustes. |
| **0.6.0** • painel | Botão Jogar com perfil recomendado. Abas Simples, Avançado, Meu PC e Mods. Perfis por GPU e S/X, favoritos, busca, comparação antes de salvar, restaurar por seção e importar/exportar apenas opções. | Primeiro uso sem edição manual. Reabrir preservando escolhas. Testar teclado, controle, 720p, 1080p, 4K, escala 100–200% e abertura sem codec ou com animação desligada. |
| **0.6.1** • opções e F4 | Catálogo comum com valores, dependências, custo estimado, necessidade de reinício e explicação. Mostrar aplicado, pendente, incompatível ou experimental. Destacar mudanças do F4 no launcher. | Auditar as 122 chaves. Salvar, aplicar, reiniciar e reverter. Nenhuma opção sem efeito confirmado aparece como validada. Mudanças concorrentes pedem resolução. |
| **0.6.2** • medição | Relatório por trecho, tempos P50/P95/P99, travadas acima de 50 e 100 ms por minuto, amostras perdidas, VRAM quando disponível, FPS base e apresentado. Calibração por placa, driver, versão, cena e perfil. | Reproduzir um CSV conhecido em testes. Invalidar trechos incompletos. Sem medição independente da saída, rotular FG como teórico. |
| **0.7.0** • AMD | RX 7600 primeiro. Comparar FSR Qualidade, Equilibrado, Nativo e desligado. Testar FG 2× separado, nitidez RCAS e consumo de memória. Investigar Anti-Lag 2. | Registrar provedor real, captura do HUD e tempos com e sem FG. Testar retorno a FSR compatível ou nativo se falhar. |
| **0.7.1** • NVIDIA | Validar DLSS, DLAA, FG 2× e Reflex na RTX 4090. Tratar GPU sem FG e testar restauração após troca de driver. | Mesma rota da AMD. Verificar ativação efetiva, estabilidade ao alternar janelas, ausência de duplicação no HUD e desligamento de FG sem perder perfil. |
| **0.7.2** • motor e F4 | Investigar travadas de compilação, pressão de VRAM e espaçamento entre quadros. Medir custo do velocímetro, diagnóstico e menu. Ajustar foco, escala e bordas do HUD. | Comparar cache frio e quente, F4 aberto e fechado. Aceitar otimização só com melhoria repetível e sem regressão visual ou de estabilidade. |
| **0.8.0** • mods locais | Mesma lista no launcher e no F4. Ativar por perfil, indicar reinício, verificar arquivos, explicar riscos e oferecer Jogar sem mods em um clique. | Testar dois mods próprios isolados e juntos, alteração de hash, remoção, duplicidade e falha na partida. Preservar a seleção ao ignorar mods por uma sessão. |
| **0.8.1** • formato de mod | Definir manifesto v1, exemplos, validador, versões de API, dependências, conflitos e ordem determinística. Separar dados de módulos nativos. | Aceitar exemplo válido. Rejeitar versão incompatível, dependência ausente, ciclo, caminho externo ou arquivo duplicado antes de instalar. |
| **0.8.2** • GitHub | Catálogo opcional assinado. Mostrar novidades, tamanho, compatibilidade e alterações por mod. Atualizar selecionados junto com o painel e permitir fixar versão. | Publicar dois exemplos de teste. Atualizar apenas um, reverter e jogar offline. Uma falha no catálogo não impede abrir a campanha. |
| **0.9.0** • beta integrada | Assistente para o amigo, atualização conjunta, diagnóstico de conflito, histórico de versões e restauração por perfil. | Usuário novo instala, joga, ativa um mod, atualiza e desfaz sem terminal. Repetir em AMD e NVIDIA. |
| **0.9.1** • regressões | Congelar funcionalidades. Corrigir falhas de sessão longa, vazamento, suspensão, monitor, troca de resolução, controle e retomada de save. | Completar matriz abaixo. Repetir cada falha corrigida e guardar relatório por GPU. |
| **0.9.2 RC** • candidata | Compilar a partir de checkout limpo, conferir licenças e arquivos distribuídos, publicar pré-lançamento com notas, limitações e instruções de recuperação. | Testar instalação limpa e migração desde 0.5.6 e beta. Repetir testes críticos com o mesmo binário que será promovido. |
| **1.0** • estável | Publicar instalador único, atualização pelo painel, guia rápido, catálogo de mods compatíveis e tabela de GPUs testadas. | Todos os critérios da 1.0 atendidos. Manter a versão anterior disponível e corrigir regressões em 1.0.x. |

## Recursos gráficos e limites

DirectX 12 é a base comum. A API [DirectSR da Microsoft](https://devblogs.microsoft.com/directx/directsr-preview-fsr-3-1-upscaler/) pode simplificar a seleção de reconstrução de imagem. Avaliar em protótipo apenas se reduzir manutenção e preservar qualidade. A geração de quadros exige validação própria.

| Função | AMD | NVIDIA | Decisão |
|---|---|---|---|
| Reconstrução | [FSR Upscaling 4.1.2](https://gpuopen.com/learn/amd-fsr-sdk-2-4-rx-6000-ryzen-apus/) em RDNA 3 discreta, com alternativa 3.1 | [DLSS Super Resolution e DLAA](https://developer.nvidia.com/rtx/streamline/) | Comparar letreiros, fios, cabelo, chuva, vegetação e movimento rápido. |
| Geração | [FSR 3.1 FG](https://gpuopen.com/learn/amd_fsr_3_1_release/) é o alvo da RX 7600 | DLSS FG 2× na RTX 4090. [DLSS-G experimental com retorno a FSR 2× nas RTX 30](https://github.com/skrtt777/VODKA-Remaster/blob/beta/VALIDACAO.md#primeiro-teste-nas-rtx-30) | Verificar geração real, latência e cadência. Impedir sobreposição de dois geradores do painel. Documentar interferências de geração externa. |
| Latência | [Anti-Lag 2](https://gpuopen.com/learn/integrating-amd-radeon-anti-lag-2-sdk-in-your-game/) requer integração no momento de leitura dos controles | [Reflex](https://developer.nvidia.com/rtx/streamline/) já tem caminho no motor | Medir antes de recomendar. Se a integração falhar, manter a partida disponível. |
| Iluminação e reconstrução de raios | [FSR Ray Regeneration](https://gpuopen.com/amd-fsr-rayregeneration/) para RX 9000 | Ray Reconstruction quando houver suporte aos dados exigidos | Pesquisa separada. Exigir dados de raios, teste visual e hardware compatível. |
| Renderização neural | Não há equivalência direta demonstrada neste projeto | [DLSS 5](https://developer.nvidia.com/blog/whats-new-for-game-developers-dlss-5-with-3d-guided-neural-rendering-nvidia-ace-updates-and-new-rtx-kit-capabilities/) em RTX 50 | Experimento opcional fora dos requisitos da 1.0. Verificar acesso ao SDK, redistribuição, integração de cena, máscaras de HUD e teste em RTX 50. |

Na instalação examinada há DLLs AMD de upscaling 4.1.2 e geração 4.0.2 e DLLs NVIDIA DLSS/DLSSG 310.9.16.0. O arquivo presente indica uma biblioteca disponível. Para confirmar uso, registrar a criação bem-sucedida do contexto e o provedor selecionado. O caminho `fsrfg.rs` gerencia a apresentação pelo próprio motor. Verificar o espaçamento dos quadros nessa implementação. A opção `neural_rendering` do INI, por si só, não comprova DLSS 5.

A aba **Meu PC → Recursos da placa** usa a mesma verificação de componentes de **Jogar campanha**. Distinguir a oferta da placa, os arquivos presentes e a opção que o motor efetivou. DLSS 5 trata da renderização neural. O teste de DLSS com FG 2× é independente dele.

### Perfis a testar

- **Primeiro uso na RX 7600** — S, 1080p, FSR Qualidade, FG desligado para medir a base. Comparar Equilibrado e depois FG 2×, alterando uma variável por vez.
- **Primeiro uso na RTX 30** — comparar DLSS Qualidade sem geração, com NVIDIA primeiro, só DLSS-G e FSR 2×. Avaliar a camada opcional separadamente. A análise requer quadros extras registrados, qualidade da imagem, resposta aos comandos e uma medição própria na placa.
- **Primeiro uso na RTX 4090** — usar o mesmo teste comum, depois X em 1440p e 4K, DLSS Qualidade ou DLAA. Medir Reflex e FG separadamente.
- **Recuperação** — janela, 1080p, sem mods, FG, HDR ou ajustes experimentais. Se faltar suporte a um recurso, mostrar o motivo e oferecer um perfil compatível.
- **Personalizado** — resolução, modo de janela, sincronização, limite, HDR, nitidez, texturas, sombras, reflexos, água, densidade, tráfego, câmera, comandos, escala e opacidade. Respeitar os limites reais do motor. Salvar a escolha solicitada separada da substituição temporária.

## Publicação de mods

1. O autor cria uma pasta por mod, instruções, licença, histórico, exemplo de configuração e manifesto. Campos mínimos incluem `id`, `version`, `apiVersion`, intervalo de versões do painel e motor, tipo, arquivos, hashes SHA-256, dependências, conflitos e ordem.
2. O validador local confere o pacote em diretório temporário, recusa caminhos absolutos, travessia, links, colisões e tamanhos excessivos. Executa testes sem acesso à chave de publicação. Revisar código nativo e permissões de distribuição.
3. Publicar os ZIPs versionados em `Catalogo/` no GitHub, junto da ramificação beta. Preservar o endereço do instalador principal. Publicar o índice assinado por último, após verificar os arquivos hospedados. Manter `Mods` local fora do atualizador do núcleo.
4. No painel, mostrar alterações, compatibilidade, tamanho e origem. Exigir confirmação para ativar código nativo novo ou alterado. DLL/ASI executa dentro do processo e pode causar travamento. A assinatura confirma a origem e a integridade do pacote.
5. Calcular a combinação compatível antes da troca. Fechar o jogo, preparar cópias, instalar e verificar. Em caso de erro, restaurar o conjunto anterior. Se uma atualização do painel exigir desativação, avisar antes e preservar a escolha do usuário.
6. Iniciar sem mods após falha mediante escolha, oferecer teste individual e reativar o último conjunto funcional. Nunca apagar configurações de um mod ao desativá-lo. Para mods que alteram progresso, exigir cópia separada do save de teste.

**Exemplos da beta** — Ciano noturno e Diagnóstico de quadros. O criador de temas permite exportar novos pacotes RGB. Consulte o [formato de dados v1](https://github.com/skrtt777/VODKA-Remaster/blob/beta/MODS.md) antes de implementar outras ações.

## Protocolo de teste

| Dimensão | Cobertura mínima proposta |
|---|---|
| Máquinas | RX 7600 física e RTX 4090 física. Registrar CPU, RAM, VRAM, driver, Windows, versão do motor e monitor. Testar também o orçamento de 12 GiB com o perfil de RTX 3060, mantendo a identificação da placa instalada. Registrar os resultados de uma 3060 física à parte. |
| Base comum | S e X em 1080p, mesma rota, mesmo save de teste, sem mods, FG ou limite. Comparar cada placa com a própria referência. Registrar resolução interna e de saída. |
| Recursos | Repetir nos perfis recomendados com e sem FG, depois com mods de referência. Incluir HDR e taxa variável quando o monitor permitir. Marcar o que não foi testado. |
| Rota | Medir abertura e carregamento à parte. Fazer 2 min de aquecimento, 3 passagens de 5 min em rua movimentada, direção rápida e noite com chuva. Registrar horário, clima e desvios. |
| Interação | Abrir e fechar F4 dez vezes, alterar item imediato e item com reinício, alternar janela, reconectar controle, salvar, sair e recarregar. Conferir HUD e medidores. |
| Evidência | Anotar versão, placa ativa, tecnologia efetiva, perfil, mods e resultado. Guardar CSV e log localmente. Publicar somente resumos revisados e sem dados pessoais. |

Usar a mediana das três passagens por cena. P99 é o tempo abaixo do qual ficam 99% dos intervalos. Menor é melhor. Contar pausas por minuto e registrar quedas de dispositivo, erros e memória. Medir a saída com captura que diferencie quadros gerados e renderizados antes de chamar o resultado de FPS apresentado. Separar o tempo de carregamento e explicitar qualquer trecho descartado.

## Critérios da 1.0

- [ ] Zero falhas abertas que impeçam iniciar, salvar, recuperar, atualizar ou jogar nos perfis suportados. Nenhuma perda de saves, preferências ou mods nos testes.
- [ ] Em **cada placa**, 10 inicializações consecutivas e duas sessões de 2 horas, uma limpa e outra com mods de referência, sem travamento, fechamento inesperado ou perda do dispositivo.
- [ ] Nas rotas repetíveis, investigar queda acima de 5% no FPS base mediano ou aumento acima de 10% no P99 contra a referência equivalente. Bloquear promoção se a regressão se repetir sem correção ou justificativa publicada.
- [ ] Sustentar **60 FPS renderizados em resolução nativa** na rota urbana em cada placa de referência. A RTX 4090 usa 2560 × 1440 e a RX 7600 usa 1920 × 1080. O jogo deve desenhar a cena e entregar a imagem no mesmo tamanho, sem geração, sem redução dinâmica e sem limite de quadros. Anotar o antisserrilhamento usado. Exigir 60 FPS reais em cada janela completa de cinco segundos da rota em foco, com a dimensão confirmada. Refazer medições com lacunas. Informar o P99, o 1% low e a fração acima de 16,67 ms, mesmo que todas as janelas passem. Uma média de janela não garante cada quadro no prazo.
- [ ] Em ensaio separado, verificar o perfil **Cidade com FG 2×**. A meta auxiliar de 30 FPS reais e 60 de saída exige as duas medidas no mesmo trecho e a contagem dos quadros gerados. Registrar a tecnologia em uso e a cobertura das amostras.
- [ ] Todas as opções classificadas. Cada ajuste recomendado tem evidência de aplicação e reversão. Uma opção experimental pode permanecer isolada e desligada por padrão.
- [ ] Atualização limpa, incremental, interrompida e offline testadas. Índice inválido rejeitado. Restauração do último conjunto funcional demonstrada.
- [ ] Pelo menos dois mods de exemplo validados juntos, com conflito simulado, atualização seletiva e desinstalação. Jogar sem mods funciona mesmo com um pacote defeituoso.
- [ ] Publicar matriz de suporte, limitações, instruções para iniciantes e histórico. Separar o que foi medido do que continua em pesquisa.

## Situação da validação da 0.9.0 Beta

| Verificação | Evidência e pendências |
|---|---|
| Migração e catálogo | Passaram as [atualizações públicas desde 0.5.5 e 0.5.6](https://github.com/skrtt777/VODKA-Remaster/blob/beta/VALIDACAO.md#verificação-da-publicação), a instalação opcional da beta e o download dos dois pacotes do catálogo. |
| Motor na RTX 4090 | [Nove partidas](https://github.com/skrtt777/VODKA-Remaster/blob/beta/RESULTADOS.md) com três trechos válidos, incluindo S e X em 1080p, DLSS, FSR e a combinação DLSS com geração FSR. Repetição em 1440p aprovada com 880,24 segundos aceitos nos três trechos. |
| Durante a partida | [Mods de dados ativos e modo seguro](https://github.com/skrtt777/VODKA-Remaster/blob/beta/VALIDACAO.md#conferência-dos-dois-mods-no-f4) com dez ciclos de leitura e desenho em cada modo. Ainda faltam testes físicos do atalho e de reconexão do controle. |
| Progresso | Os arquivos conferidos na atualização foram preservados. O fechamento da janela atingiu o prazo de suspensão e a fila de gravações aceitas esvaziou. A [verificação com um novo save manual](https://github.com/skrtt777/VODKA-Remaster/blob/beta/VALIDACAO.md#retorno-ao-save-manual) foi feita na 0.9.1. |
| Estabilidade | Faltam as sessões contínuas de duas horas, as rotas variadas e a matriz física da RX 7600. Resultados na RTX 4090 não validam outra placa. |

## Verificação da 0.9.1

1. A proteção da campanha agora cobre também partidas sem mods. Além da fila de gravações, o motor informa quantas leituras e gravações da campanha foram concluídas. O F4 registra o resultado final do processo.
2. O painel, o F4 e a análise dos registros usam o sinal de campanha ativa. Ele corrige um caso observado na tela de salvar, em que o cenário em 3D continuava gerando mais de 3.000 desenhos por quadro em pausa.
3. Em **Meu PC → Estabilidade**, a conferência separa o tempo com e sem os mods de referência e permite exportar os números. A verificação física de cada placa continua necessária.
4. Na RTX 4090, duas partidas alternaram os menus de salvar e carregar com a campanha. Os testes confirmaram o [filtro de pausa](https://github.com/skrtt777/VODKA-Remaster/blob/beta/VALIDACAO.md#tempo-real-de-campanha-na-091) e a volta a um save manual criado em um compartimento vazio. Atingir o prazo de suspensão ainda é possível.

## Verificação da 0.9.2 RC

1. O motor foi compilado em checkout limpo. O instalador e as faixas de atualização foram verificados. Os testes recusaram alterações de arquivos e do índice de atualização.
2. A [preparação repetida](https://github.com/skrtt777/VODKA-Remaster/blob/beta/RESULTADOS.md#preparação-repetida-na-092-rc) reaproveitou a busca sem mudar a contagem de shaders aceitos e ignorados. A análise de travadas preserva trechos com descartes e compilação em um relatório separado.
3. Ainda é preciso atribuir a variação observada no tempo de quadro à carga do PC, ao motor ou à própria cena por meio de mais comparações equivalentes. A RX 7600 permanece sem dados físicos.

## Para a candidata da 1.0

1. Repetir o protocolo na RTX 4090 e colher os resultados da RX 7600 quando a placa estiver disponível. Registrar a versão efetiva de ampliação e geração, uso de memória, desligamento e qualquer substituição feita pelo driver.
2. Repetir o teste de retorno ao save e validar a comutação de tela, as opções de baixa latência e o custo dos mods. Não usar o tempo em pausa para completar os testes de duas horas.
3. Testar a atualização para a candidata a partir da versão principal e da beta. Manter o progresso de cada pasta independente e conferir a volta à instalação anterior.
4. Promover a candidata somente com a matriz preenchida. Manter o canal principal e a beta disponíveis separadamente durante essa etapa.
