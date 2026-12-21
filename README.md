# Dimas Vodka 1.0.0 RC

## [Baixar Dimas-Vodka.exe para Windows x64](https://github.com/skrtt777/VODKA-Remaster/releases/download/v1.0.0-beta/Dimas-Vodka.exe)

**Já usa a beta?** Feche o jogo e clique em **Verificar atualização** no painel. Salve as opções antes de confirmar. O programa busca apenas o que mudou.

**AMD e NVIDIA usam o mesmo instalador.** Basta baixar o EXE. A beta tem pasta, atalho e atualizações próprios. Quem já usa a versão principal pode entrar na beta sem baixar outro instalador.

Você precisa de uma cópia local compatível do jogo. Este pacote contém o painel, o motor e seus componentes. A campanha é local. A arte da abertura é ilustrativa.

### Direção do mouse

Em **Geral**, deixe **Inverter eixo vertical do mouse** desmarcado para olhar para cima ao mover o mouse para cima. O programa salva ao clicar. Durante a partida, use **F4 → Câmera → Inverter eixo vertical → Não** e aplique. O eixo do controle continua igual.

Na primeira abertura depois desta atualização, o programa corrige o arquivo de controles que ainda estava idêntico ao padrão antigo. Se você personalizou as teclas ou a sensibilidade, ele conserva suas opções. Confira a caixa uma vez em **Geral**.

### Diagnóstico e privacidade

Antes de instalar, leia **Coleta de dados de diagnóstico**. Para quem atualiza de uma beta anterior, o aviso aparece na primeira abertura antes de detectar o hardware e consultar o GitHub. É possível sair nessa tela ou reler o aviso em **Meu PC → Privacidade**.

- O painel consulta o hardware para sugerir ajustes. Ele salva neste PC registros com placa, driver, opções da partida, FPS, uso de CPU e memória e informações de falhas. Os arquivos brutos em `resultados`, `jogo.log`, `saida.log` e `painel.log` podem conter caminhos e seu nome de usuário do Windows.
- Na NVIDIA, ao preparar shaders ou entrar no jogo, o motor verifica se o perfil do programa no driver reserva memória adicional para shaders. Pode gravar o ajuste se o Windows permitir. Para bloquear novas alterações, desmarque **Meu PC → Recursos da placa → Permitir ajuste de memória de shaders no perfil NVIDIA**. Essa escolha fica neste PC. Ela preserva ajustes já feitos.
- Os perfis de teste ativam o registro dos intervalos entre quadros. Para desligar o CSV, desmarque **Geral → Registrar tempos de quadro** antes de jogar. Os registros básicos continuam ativos.
- A consulta de atualização ao abrir e os downloads de mods ou do componente RTX opcional usam o GitHub. O serviço recebe o IP da conexão. O painel não anexa os diagnósticos a essas consultas. Mods e componentes de terceiros podem ter outras práticas.
- Em **Meu PC → Ver prévia**, confira os dados do resumo. A caixa **Incluir CPU, RAM, VRAM, Windows e Hz** começa desmarcada. Marcar ou desmarcar atualiza a prévia na hora.
- **Exportar resumo** salva o arquivo no lugar que você escolher. Compartilhe apenas se quiser. A confirmação do aviso guarda só a revisão do texto em `.dimas-aviso`.

<details>
<summary>Ver o aviso da instalação</summary>

![Aviso de coleta de dados com as opções Cancelar e Instalar ou atualizar](docs/aviso-instalar.png)

</details>

<details>
<summary>Ver como conferir o arquivo antes de salvar</summary>

![Prévia do resumo em Meu PC, com a caixa de dados extras desmarcada](docs/previa.png)

A tela usa dados de exemplo.

</details>

### Já tenho Dimas Vodka

Se estiver na versão 0.5.5, 0.5.6, 0.5.7 ou 0.5.8, salve suas opções, feche a campanha e clique em **Atualizar**. Na 0.5.9, clique em **Testar beta**. Confirme que quer testar, decida se deseja copiar o progresso e leia o aviso da instalação da beta. Para continuar, clique em **Instalar ou atualizar**. Use o atalho **Dimas Vodka Beta** para os próximos testes. O atalho **Dimas Vodka** continua abrindo o canal principal. A cópia é única. O que você fizer depois em uma das versões fica só nela.

### Primeira vez

1. Feche o jogo. Clique em **Baixar** acima. Abra **Downloads** e dê dois cliques em **Dimas-Vodka.exe**. Leia o aviso e clique em **Instalar ou atualizar** para continuar.
2. Se o programa pedir um arquivo, procure **Game → game → game_scarlett_master.exe** na sua cópia e clique em **Abrir**.
3. Se aparecer a opção de copiar o progresso, escolha **Sim** para usar uma cópia dos saves da instalação anterior. Depois disso cada instalação guarda seu próprio progresso.
4. Clique em **Sim** para abrir o painel. Abra **Guia**. Confira a placa, clique em **Usar recomendado** e depois em **Jogar campanha**. A primeira abertura pode demorar. A barra dos shaders pode iniciar outra etapa ao entrar na campanha. Aguarde enquanto a contagem avança. Na tela do jogador local, use **Enter**, **Shift** ou **A** no controle com os comandos padrão. Aguarde o carregamento da campanha. Clique na janela do jogo se ela ficar atrás de outro programa.
5. Se mudar o jogo de pasta, use **Meu PC → Localizar jogo**. Nas próximas vezes use **Dimas Vodka Beta** na Área de Trabalho. **F4** abre o painel durante a partida.

O instalador não tem certificado Authenticode. Baixe pela página desta versão. Se o Windows impedir a abertura, mantenha as proteções ativas. O índice de atualização e o catálogo de mods têm assinaturas próprias.

### Guia do painel

![Aba Guia com o botão Usar recomendado e o botão Jogar campanha](docs/guia-rx7600.png)

*Exemplo com RX 7600 simulada para demonstrar o menu. A faixa de FPS da imagem é uma estimativa da tela de teste. As medições físicas estão nos [resultados da RTX 4090](RESULTADOS.md).*

### Qual perfil usar

| Objetivo | Escolha |
|---|---|
| Começar na RX 7600 | Series S em 1080p, AMD FSR Qualidade e 40 FPS de limite. Primeiro teste sem geração. |
| Testar quadros gerados na RX 7600 | Em **Geral**, escolha **AMD · FSR**, qualidade **FSR Qualidade** e geração **AMD FSR · 2×**. Confira o resultado em **Meu PC** após sair. |
| Gerar quadros em uma RTX 30 | **Guia → Testar RTX 2×** prepara DLSS Qualidade e tenta a geração NVIDIA primeiro. Clique em **Jogar campanha**. [Veja as telas](#geração-de-quadros-nas-rtx-30). |
| Começar na RTX 4090 | Experimente DLSS Qualidade primeiro. Depois compare DLSS 2×, DLAA e Series X, mudando uma opção por vez. |
| Comparar S e X | No [teste em 1080p na RTX 4090](RESULTADOS.md#series-s-ou-series-x), o S atingiu 49,32 FPS e o X, 44,72 FPS. A diferença depende da placa e da cena. |
| Recuperar após uma falha | Escolha **Perfis → Modo seguro**. A janela abre em 1080p, com limite de 30 FPS, sem FG e sem mods. |
| Testar os mods | Abra **Mods**. Marque **Ciano noturno** e **Diagnóstico de quadros**, desmarque **Sem mods** e clique em **Salvar**. Entre no jogo e aperte **F4**. [Veja os dois mods no painel](MODS.md#conferir-os-mods-na-partida). |

Em **Guia → Recursos da placa**, veja as opções para AMD e NVIDIA. O painel confere a GPU e os componentes locais. Confira em **Meu PC → Última partida → Detalhes** o que o motor conseguiu aplicar. Para ver as diferenças entre os perfis, faça duas passagens pelo mesmo percurso, primeiro sem geração.

### Cidade e Radeon de 8 GB

Abra **Perfis → Cidade leve**. Clique em **Jogar campanha** e passe por uma rua movimentada. Depois, volte e faça o mesmo percurso com **Cidade detalhada**. Os dois perfis usam Series S, 1080p, texturas próximas com prioridade, VRAM automática, sem limite, sem mods, sem geração e com registro local de tempos de quadro. O painel tenta FSR Qualidade em Radeon ou DLSS Qualidade em GeForce RTX quando os componentes estão disponíveis.

| Perfil | Distância | Pedestres | Trânsito |
|---|---:|---:|---:|
| Cidade leve | 60% | 50% | 45% |
| Cidade detalhada | 75% | 75% | 75% |

1. Em **Geral → Versão da imagem FSR**, comece por **Automática**. Para comparar, escolha **Preferir FSR 4** ou **Preferir FSR 3.1**. A opção aparece ao escolher uma qualidade de imagem FSR. A versão precisa ser oferecida pela biblioteca para a sua placa. Se necessário, o motor tenta a seleção automática.
2. Para comparar a geração, selecione o mesmo perfil e altere somente **Geração de quadros → AMD FSR · 2×**. A escolha da versão de imagem não altera o gerador.
3. Em **Meu PC → Última partida → Detalhes**, confira o que o motor usou, os FPS de base e a saída. Observe também as quedas em regiões densas. A RX 7600 ainda precisa de teste físico.

<details>
<summary>Ver um exemplo com a RX 7600 simulada</summary>

![Escolha de FSR na tela Geral](docs/cidade.png)

A faixa de FPS mostrada nesta tela de demonstração é uma estimativa.

</details>

### Testar geração múltipla nas RTX 30 e 40

Em **Geral → NVIDIA · DLSS**, comece com **2×**. Para comparar, mantenha a imagem DLSS e escolha **Testar DLSS · 3×** ou **Testar DLSS · 4×** manualmente. Os pedidos são experimentais. A seleção automática e os atalhos rápidos continuam em 2×. O motor respeita a resposta do Streamline e do driver. Pode haver limitação a 2× ou nenhuma geração. As RTX 40 usam o Streamline normal. A opção de terceiros abaixo é específica para as séries 20 e 30 e exige confirmação separada.

Em **Meu PC → Última partida → Detalhes**, compare o pedido e o fator medido. São necessários pelo menos cinco intervalos válidos em primeiro plano, sem mudança de perfil. O fator usa a soma dos quadros de base e dos extras dividida pelos quadros de base. No [ensaio com a RTX 4090](RESULTADOS.md#escolha-do-gerador-nas-rtx) o Streamline informou 2×. A [tabela da NVIDIA](https://www.nvidia.com/en-us/geforce/graphics-cards/compare/) distingue a geração convencional da geração múltipla. Não há confirmação física de 3× ou 4× nas RTX 30 ou 40 neste projeto.

![Pedido de 4× aguardando confirmação](docs/multi.png)

### Geração de quadros nas RTX 30

1. Entre em **Guia** e confira o modelo da GeForce. Compare primeiro com **Perfis → 02 Teste de qualidade**, sem geração.
2. Clique em **Guia → Testar RTX 2×** e em **Jogar campanha**. O perfil usa Series S, 1080p, DLSS Qualidade, registro dos tempos ligado, sem limite de FPS e sem mods. O motor pergunta ao NVIDIA Streamline se o DLSS-G está disponível. Se a resposta for negativa, tenta gerar quadros com FSR 2×. A imagem continua em DLSS.
3. Feche o F4 e mantenha a janela do jogo em primeiro plano. Ao sair, abra **Meu PC → Última partida**. Confira o gerador e os quadros extras por 100 quadros de base. **Detalhes** mostra o pedido e o resultado. O número 2× no menu não garante que o jogo entregou o dobro de quadros.
4. Para usar seus próprios ajustes, abra **Geral → NVIDIA · DLSS → Geração de quadros**. A opção **NVIDIA primeiro** permite o retorno a FSR. **Só DLSS 2×** faz a tentativa sem FSR. **FSR · 2× na GeForce RTX** escolhe o FSR diretamente. **Desligada** mantém o ampliador de imagem. No **F4 → NVIDIA** o atalho usa a seleção automática. Aplique e reinicie o jogo se mudar por lá.

**Componente opcional para as RTX 20 e 30.** A [NVIDIA limita o suporte oficial do DLSS Frame Generation às séries 40 e 50](https://www.nvidia.com/en-us/geforce/technologies/dlss/). Nas RTX 20 e 30 com o driver padrão, espere FSR no modo automático. Para testar a geração NVIDIA com uma camada de compatibilidade, use **Guia → Recursos da placa → Ver opção**. A ativação depende da sua confirmação e só vale neste PC. Depois, volte ao Guia e clique em **Testar RTX 2×**. Para desfazer, use **Meu PC → Recursos da placa → Desativar**.

O [DLSSG for SM86 0.4.3-bugfix2](https://github.com/sdli1995/dlssg_for_sm86/releases/tag/0.4.3-bugfix2) é experimental. Ele usa código de terceiros dentro do jogo e [exige driver NVIDIA R580 ou mais recente](https://github.com/sdli1995/dlssg_for_sm86/blob/main/README.en.md). O download de 146 MB vem do GitHub do autor e fica separado do instalador. O painel verifica o SHA-256 do pacote e dos arquivos selecionados. A DLL da NVIDIA apresentou assinatura válida. As três DLLs do projeto usam certificados próprios que o Windows de teste não reconheceu como confiáveis. Os hashes permitem conferir a versão, sem garantir a segurança do código. Use apenas na campanha local. Se preferir, mantenha o componente desligado.

A [AMD recomenda a série RTX 30 para FSR 3.1 e cerca de 60 FPS de base](https://gpuopen.com/learn/amd_fsr_3_1_release/). Na Radeon o perfil usa FSR. Em qualquer placa, compare também a resposta aos comandos e a imagem em movimento. A medição usa ao menos cinco janelas válidas em primeiro plano com o mesmo gerador. A RTX 30 ainda precisa de ensaio físico. Veja [como o painel escolheu o gerador na RTX 4090](RESULTADOS.md#escolha-do-gerador-nas-rtx).

<details>
<summary>Ver os botões no Guia, na aba Geral e no F4</summary>

Exemplos com uma RTX 3060 simulada. Os números das telas são ilustrativos. O teste do F4 usa uma configuração local sem a campanha conectada.

![Atalho Testar RTX 2× no Guia](docs/guia-rtx30.png)

![Componente opcional em Recursos da placa](docs/componente-rtx.png)

![NVIDIA primeiro em 2× no perfil com imagem DLSS](docs/rtx30.png)

![Atalho NVIDIA primeiro no F4](docs/f4-rtx30.png)

</details>

**Quadros gerados dependem da GPU, do driver e da ativação durante a partida.** O painel mostra a estimativa separada dos FPS renderizados. O histórico só usa amostras compatíveis. A saída do motor pode diferir do que apareceu no monitor. O modo de renderização neural DLSS 5 é experimental e depende de RTX 50 e biblioteca verificada, ausente no pacote. Confira a [matriz de validação](VALIDACAO.md).

### Se o jogo demorar ou der travadas

1. Em **Perfis**, role até **Preparar shaders**. Para antecipar parte do trabalho, escolha **Equilibrada** e clique em **Salvar e preparar**. O painel mostra o tempo de busca e o que já estava em cache. Deixe **Reler todos os arquivos** desmarcado nas próximas vezes, salvo se quiser conferir a busca. **Repetir verificações no driver** é uma opção de diagnóstico nos modos Equilibrada e Completa. Ela refaz as verificações, inclusive as repetidas, e conserva os shaders já traduzidos.
2. Entre na campanha, mantenha o jogo em primeiro plano e passe por uma área movimentada. Se quiser ver o **1% low**, mantenha a gravação dos intervalos ligada.
3. Depois de sair, abra **Meu PC → Última partida**. Compare **Carga alta**, **Pior trecho** e **1% low**. Use **Detalhes** para conferir pausas, memória de vídeo e compilação durante o trajeto. [Entenda os números](VALIDACAO.md#cpu-e-carga-alta).

<details>
<summary>Ver onde ficam a busca de shaders e os resultados da partida</summary>

**Perfis → Preparar shaders**

![Opção Reler todos os arquivos e resumo do cache](docs/preparo.png)

**Meu PC → Última partida**

![Barras de CPU e de memória de vídeo com os FPS dos momentos mais pesados](docs/carga.png)

*Exemplos da interface com dados simulados. Consulte os [ensaios na RTX 4090](RESULTADOS.md) para ver as medições reais.*

</details>

### Como ajudar nos testes

Em **Perfis** use **01 Teste comum**, **02 Teste de qualidade** e **03 Teste com FG**. Clique em **Jogar campanha** depois de escolher cada um. Faça o mesmo trajeto por pelo menos dois minutos e saia normalmente entre os testes. Preserve as opções preparadas pelo painel.

Para medir, mantenha o jogo em primeiro plano e feche o F4. Em **Meu PC**, consulte os FPS de base, a saída do motor e o P99. **Detalhes** mostra a resolução interna informada, os quadros extras confirmados e os avisos da sessão. Veja o que ainda está pendente e clique em **Exportar resumo**. O JSON reúne a última sessão e os testes válidos recentes da placa. Se quiser, marque a caixa para incluir também processador, memória, VRAM, build do Windows e frequência do monitor. Você escolhe onde salvar e com quem compartilhar. O programa não envia relatórios automaticamente. [Entenda as medições e o teste longo](VALIDACAO.md).

### Personalização e recuperação

- **Avançado** oferece busca, favoritos e filtros de reinício e de ajustes experimentais. **Restaurar filtro** afeta a seleção exibida. Use **Revisar mudanças** na aba **Perfis** antes de aplicar.
- Em **Perfis**, digite um nome e clique em **Guardar**. Use **Exportar** para compartilhar as opções. A seleção local de pacotes fica no PC. **Salvar** grava a configuração de abertura.
- Em **Perfis**, role para baixo para **Preparar shaders**. O processo é opcional e pode consumir CPU, disco e tempo. **Salvar e preparar** grava primeiro o perfil. A escolha rápida traduz os shaders. A equilibrada testa também parte das etapas gráficas. A completa verifica todas as etapas que o motor consegue preparar. Aguarde o resumo final ou clique em **Interromper**. O cache compatível é reaproveitado.
- Em **Perfis → Carregamento ao iniciar a partida**, comece com **Padrão · Antecipado**. Se a espera for longa, experimente **Seletivo**. Ele mantém a preparação principal e deixa algumas variações de geometria para o primeiro uso. Os modos **Sob demanda** adiam mais trabalho. A opção com histórico antecipa combinações usadas em outras sessões. Se houver pausas ou falhas de imagem ao entrar em uma área, volte ao padrão.
- Depois de fechar o jogo, abra **Meu PC → Última partida → Detalhes**. Em **Abertura**, compare o tempo da fila gráfica e as traduções novas. Na primeira visita a outra área, veja também **Carga alta**. Uma fila inicial mais rápida pode transferir trabalho para a partida.
- Em **Perfis**, a leitura de controle em **Automático** usa SDL3 quando disponível. Se houver comandos duplicados, experimente **XInput**. Também dá para escolher o comportamento do touchpad e desativar gatilhos adaptáveis. Reinicie o jogo para testar.
- Deixe os dois controles em **Memória** no modo automático. Os limites manuais são experimentais e podem reduzir detalhes ou causar pausas.
- Em **Perfis → Progresso da campanha**, a cópia automática vem ligada. Antes de jogar, o painel confere se algo mudou e só então guarda outra cópia. Com DLL ou ASI, a proteção continua ativa mesmo em modo manual. Para guardar uma cópia agora, clique em **Criar cópia**. Para voltar a uma data, feche o jogo, selecione a cópia e clique em **Restaurar**. O painel também guarda o progresso substituído para permitir desfazer a troca. Antes de abrir uma DLL ou ASI selecionada, a beta faz uma cópia local quando encontra progresso diferente. Mantenha uma cópia independente para se proteger de perda do disco.
- **Mods → Criar tema** gera um ZIP com uma cor para o F4. É possível fixar uma versão de mod, voltar à anterior e jogar uma vez sem mods. Veja o [guia de mods](MODS.md).
- **Ctrl+1 a Ctrl+6** alternam as abas. **Ctrl+F** busca opções e **Ctrl+S** salva. Com controle XInput, use LB e RB para as abas, direcional para navegar, A para confirmar e B para voltar.
- A abertura Night Drive pode ser pulada ou revista. A barra de 0 a 100 acompanha a abertura. Use **Pausar** para reduzir o movimento.

### Atualizar

A beta recebe as suas próprias atualizações. O [canal principal](https://github.com/skrtt777/VODKA-Remaster/tree/main) segue separado. Novas versões da beta aparecem ao lado do número da versão. Salve as alterações, feche o jogo e clique em **Atualizar**. O painel baixa os arquivos diferentes, confere a integridade e reinicia. Se a primeira abertura falhar, abra novamente pelo atalho para tentar a restauração.

Os dois mods incluídos acompanham o painel. Para conferir novas versões do catálogo, abra **Mods → Ver novidades** e escolha quais instalar. Para jogar sem internet use os recursos já instalados.

[Histórico](CHANGELOG.md) · [Roadmap até a 1.0](ROADMAP.md) · [122 opções](OPCOES.md) · [Testes e limitações](VALIDACAO.md) · [FPS medidos](RESULTADOS.md) · [Desenvolvimento e licenças](DESENVOLVIMENTO.md)

## Conferir partidas longas

Na aba **Meu PC**, role até **Estabilidade** e clique em **Conferir agora**. As barras mostram os inícios seguidos e o melhor tempo individual com e sem os dois mods de referência. Quando quiser enviar os dados de teste, use **Exportar validação** e compartilhe somente o JSON após revisá-lo. A [explicação dos contadores](VALIDACAO.md#estabilidade-no-painel) mostra o que fica fora do cálculo.
