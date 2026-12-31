# Dimas Vodka 1.0.29 RC

## [Baixar Dimas-Vodka.exe para Windows x64](https://github.com/skrtt777/VODKA-Remaster/releases/download/v1.0.29-beta/Dimas-Vodka.exe)

**Já usa a beta?** Feche o jogo e o painel, baixe o EXE acima e execute. Ele atualiza a mesma pasta e preserva seus saves e ajustes.

**O painel não abre?** Até a 1.0.5, isso acontecia depois de uma partida interrompida. Baixe o EXE acima e execute. Ele atualiza a mesma pasta e preserva seus saves e ajustes.

**AMD e NVIDIA usam o mesmo instalador.** Basta baixar o EXE. A beta tem pasta, atalho e atualizações próprios. Quem já usa a versão principal pode entrar na beta sem baixar outro instalador.

Você precisa de uma cópia local compatível do jogo. Este pacote contém o painel, o motor e seus componentes. A campanha é local. A arte da abertura é ilustrativa.

### Primeira vez

Abra o programa e escolha **GTA6 RP** ou **Campanha**. Ele acha o jogo, reconhece a placa e prepara ajustes seguros. Se a abertura do jogo parar em uma tela escura, aperte **Enter**.

![Assistente da primeira vez](docs/assistente.png)

Ao fechar o jogo, responda se funcionou bem. O programa cria um arquivo na Área de Trabalho para você enviar. Ele não leva nome, pastas nem saves.

Para atualizar, use **Verificar atualização** dentro do programa ou execute o EXE novo.

### Motor padrão ou motor novo

A tela **Início** tem três passos: escolha o motor, escolha como quer jogar e clique em **Jogar campanha**.

![Tela Início com a escolha do motor e quatro perfis prontos](docs/inicio.png)

- **Motor padrão** é o que se chamava "motor novo" até a 1.0.23. É o mais testado, vem escolhido em todas as placas e é usado pelo **GTA6 RP** e pelo **Modo seguro**.
- **Motor novo** está em teste. Ele parte do [Vodka Continued](https://git.gtahub.st/ClemEsBot1/vodka-continued) 1.1.4 Beta 2 (GPL-3.0), com os recursos do Dimas Vodka por cima. A primeira abertura demora mais, porque ele prepara os próprios shaders.

O motor antigo, da 1.0.2, saiu. Quem o usava passa para o padrão.

Para trocar, feche o jogo, escolha o outro cartão e clique em **Jogar campanha**. Os saves são os mesmos. Se o motor novo falhar, volte ao padrão.

O motor padrão ainda não foi testado em AMD e Intel. Nessas placas e no Modo seguro, a gravação direta na memória da placa fica desligada.

Na RTX 4090, em 1440p com DLAA e sem geração de quadros, o motor padrão faz cerca de 49,5 FPS em média e o motor novo, 48,8. O novo varia menos entre um quadro e o seguinte. Medimos uma única rota, a pé e de dia. **Ele não chega a 60 FPS constantes.** Veja [Resultados](RESULTADOS.md).

Em placas de 10 GB ou mais, os dois motores guardam mais texturas enquanto houver memória livre, até cerca de 75% do que o Windows libera. O uso começa menor e cresce conforme você anda pelo mapa.

### GTA6 RP (experimental)

![Página do GTA6 RP](docs/gta6-rp.png)

O terceiro cartão de **Início** abre o jogo como uma vida em Leonida, para um jogador: documento, banco, fome, sede, gasolina, setas e pisca-alerta. Ele usa o motor padrão e liga sozinho todos os mods do HUD.

1. Em **Início**, escolha **GTA6 RP** e clique em **Jogar GTA6 RP**.
2. Na cidade, aperte **F3** e faça seu documento.
3. Daí em diante, **F3** faz o personagem pegar o celular. Os aplicativos do RP ficam nele: **Corre**, **WhatUp**, **Banco**, **Garagem**, **Documento**, **Agenda** e **Configurações**.
4. Coma e beba. Os medidores de fome e sede ficam no canto da tela.

Corre, WhatUp, Agenda e Garagem só funcionam em um servidor.

**Como jogar e testar teclas** abre uma janela com o guia, o teste do teclado e do controle Xbox e as cópias do progresso.

O RP tem save próprio. Na primeira vez ele copia a sua campanha; depois, um modo não mexe no outro. Os mods entram no runtime ao abrir e saem ao fechar o jogo. Só foi testado em uma RTX 4090.

O RP usa o [VISE 0.9.10](Pacotes/rp/licencas/VISE.txt), sob licença MIT.

#### Servidores (experimental)

Um PC guarda a cidade, como em um servidor de RP, e os outros entram nela.

1. Um abre o atalho **Dimas Vodka Online**, clica em **Meu servidor → Criar servidor** e manda o código. O código é sempre o mesmo.
2. Os outros acham o servidor na lista, ou clicam em **Entrar com código**, e colam o código. Cabem até 12 pessoas. Quem entra recebe sozinho os mods e a versão que o servidor usa.
3. O jogo começa quando a ligação fica pronta. Na primeira vez, cria usuário e senha e depois o personagem dentro do jogo: nome, idade, sexo e visual.

O painel tem as mesmas opções em **GTA6 RP → Servidores**. Como o aplicativo funciona: [plataforma](plataforma/README.md).

A cidade é um servidor dedicado: abre em uma janela própria, minimizada, e continua no ar com o jogo e o painel fechados. Nela dá para escrever `jogadores`, `hora 21:30`, `clima chuva`, `expulsar NOME`, `copia`, `ajuda` e `sair`. Nome, vagas, duração do dia e clima ficam em `servidor.cfg`, na mesma pasta do banco de dados. Ao criar, dá para escolher outro disco.

O servidor guarda nome, dinheiro, banco, mensagens, carros, roupas, fome, sede e lugar de cada um, com cópias automáticas. O RP de jogar sozinho não muda.

Personagens, hora, clima, trânsito, pedestres e os carros que vocês dirigem são os mesmos para quem está perto. Perto do carro de um amigo, aperte **G** para ir de carona. Tiros, dano e morte também valem na tela de todos. As missões da história ficam de fora, e a cor do carro pode ser diferente em cada tela.

Dentro da cidade, **B** abre os gestos, **T** abre a conversa e **F3** pega o celular, com documento, banco e transferências, mensagens entre jogadores e garagem. Empregos ainda não existem no RP novo. Para trocar de roupa, vá a uma das 9 lojas de roupa. Quem decide o dinheiro é o servidor. O [guia da cidade](docs/CIDADE.md) explica tudo, inclusive como administrar, banir e voltar uma cópia.

Mande o código só para quem você confia. Os PCs falam direto entre si, com cifra, e quem entra pode ver o seu endereço de internet. Para se acharem, usam ntfy.sh, Cloudflare e Google, que veem esse endereço, mas não o código nem a conversa. Se a internet de um dos lados bloquear a ligação direta, o painel avisa.

O **Fiat Uno 1994** aparece na rua no lugar do Akane, só no GTA6 RP. Modelo de LucasPresoto, usado com autorização do autor.

### Mods no HUD do jogo (experimental)

![Ligar tudo no painel do carro](docs/painel-carro.png)

![Painel no HUD do jogo, a 167 km/h, com 0 a 100 em 8,7 s](docs/painel-hud.png)

*Captura do jogo. O painel fica embaixo, à direita.*

![Prévia do painel em seis situações](docs/velocimetro-hud.png)

*Prévia desenhada fora do jogo.*

O **velocímetro** mostra a velocidade em números grandes quando você está em um veículo. Os dois arcos em volta do mostrador são a gasolina e a saúde do motor. Os **avisos** aparecem só quando precisa, com ou sem o velocímetro:

| Aviso | Quando aparece |
|---|---|
| Combustível baixo | 15% ou menos, por 8 segundos |
| Abasteça agora | 5% ou menos, até abastecer |
| Sem combustível | Tanque em 0% |
| Motor danificado | 65% ou menos, por 8 segundos |
| Motor crítico | 15% ou menos, até consertar |

O **hodômetro** mostra a distância da viagem e a **autonomia**, ou seja, quantos quilômetros ainda dá para rodar com o tanque. A autonomia usa o consumo real do veículo, então fica em "--" até você rodar uns 300 metros. Trocar de veículo começa uma viagem nova; sair e voltar ao mesmo continua a anterior.

Com **marcha e conta-giros**, o mostrador passa a marcar a rotação do motor, com a marcha no centro ("R" na ré). A escala se ajusta a cada motor, e as luzes ficam vermelhas perto do limite. Sem essa opção, o mostrador marca a velocidade.

O **cronômetro** mede o tempo de **0 a 100 km/h** em uma largada: com o carro parado, segure o freio de mão, acelere e solte o freio. O tempo começa nesse instante. Sair só acelerando não conta. A luz verde indica que ele está contando. Frear forte ou parar cancela a tentativa, e o último tempo completo continua na tela. O cartão também guarda a **velocidade máxima**. Trocar de veículo zera os dois.

Quando o personagem morre, o conjunto some junto com o resto do HUD.

Todos são adicionados ao HUD do próprio jogo, em vez de desenhados por cima da imagem. Funcionam nos dois motores. Por enquanto só foram testados em uma RTX 4090, por isso vêm desligados.

1. Abra **Mods → HUD do jogo** e ligue o que quiser.
2. Jogue a campanha, entre em um carro e dirija por um ou dois minutos.
3. Se nada aparecer, feche o jogo e mude **Tela do HUD** para **Alternativa**.
4. Depois de sair, exporte o resumo em **Desempenho** e envie com uma captura da tela. O resumo informa se o HUD executou os mods.

Se a tela ficar preta ou o HUD sumir, feche o jogo e desligue todos. Os arquivos do jogo e os saves não são alterados. A opção funciona mesmo com **Sem mods** marcado. O velocímetro sobreposto de **F4 → Mods** fica oculto enquanto o do HUD estiver ligado.

### Núcleos do processador (experimental)

Em **Ajustes → Sistema → Núcleos do processador**, você escolhe onde o jogo e a tradução dos comandos rodam. A opção vem em **Padrão**. Ela só age em processadores com 8 ou mais núcleos econômicos. Nos demais, incluindo AMD, nada muda.

Medido em um i9-14900K com RTX 4090, 1440p com DLAA, sem geração, em uma rota a pé e de dia:

| Opção | FPS, contra o padrão da mesma série | P99 | Oscilações acima de 12 ms |
|---|---|---|---|
| Equilibrado | 48,6 → 49,0 | 24,8 → 25,2 ms | 0,1% → 0,2% |
| Mais FPS | 48,2 → 49,7 | 24,9 → 26,9 ms | 0,1% → 1,2% |

O ganho é pequeno e as oscilações aumentam. **Se notar travadas, volte ao Padrão.**

### Testar 60 FPS nativos

1. Em **Ajuda**, clique em **Testar nativo**. Confira a resolução e o nome do perfil. O teste usa antisserrilhamento a 100%, sem limite de FPS, sem geração de quadros e sem mods.

| Placa | Saída desejada | Perfil de teste |
|---|---|---|
| GeForce RTX 4090 de mesa | 2560 × 1440 | Series X com DLAA na cidade a 100%. Series S no perfil leve. |
| Radeon RX 7600 | 1920 × 1080 | Series S com FSR Native AA, experimental |
| GeForce RTX 3060 de 12 GB | 1920 × 1080 | Series S com DLAA |

**Qual perfil aparece no painel?** O painel oferece dois testes. Os dois motores aceitam ambos.

- **Cidade a 100%** usa distância, pedestres e trânsito a 100% com texturas completas. No painel novo, escolha **Ajuda → Testar nativo**.
- **Cidade leve** mantém a imagem a 100% e reduz a distância para 60%, os pedestres para 50% e o trânsito para 45%. Usa Series S e prioriza as texturas próximas. No painel novo, escolha **Ajustes → Perfis → Testar leve**.

2. Clique em **Jogar campanha**. Quando puder andar, vá a uma rua movimentada. Mantenha a janela do jogo em primeiro plano e mova a câmera. Dirija por alguns minutos.
3. Use **F4 → Vídeo → Resolução** para conferir a imagem. Quando a medição estiver completa, o cartão informa o filtro e o tamanho da cena. Volte à partida com **Esc**.
4. Ao sair, abra **Desempenho**. **60 FPS reais** conta trechos em que o motor renderizou ao menos 60 quadros por segundo. **60 FPS nativos** exige também escala de 100% verificada e zero geração. Em **Detalhes**, confira o tamanho observado e os ajustes do mundo. Compare partidas com a mesma placa, console e perfil de cidade. Um traço indica que faltam dados.

**60 FPS é a meta de teste.** A média pode esconder quedas. Veja a pior janela e a contagem de intervalos acima de 16,67 ms em [Resultados](RESULTADOS.md). O modo padrão do jogo pode reduzir a imagem mesmo com o ajuste interno em 1/1. Na RX 7600, **Testar nativo** habilita **Ajustes → Perfis → FSR Native AA no Series S**. A opção começa desligada para quem usa uma configuração antiga. O motor usa Qualidade se não puder confirmar a resolução e a memória reservada para a imagem. Se faltar memória, volte ao **Recomendado** e guarde os dois resultados separadamente.

### Simular a RTX 3060 de 12 GB

Em um PC com GeForce RTX, abra **Ajustes → Perfis → Simular RTX 3060 · 12 GB**. Escolha **DLAA · Sem geração** e clique em **Jogar campanha**. Depois de sair, confira **Desempenho → Detalhes**. Repita o trajeto com **DLSS + FSR 2×** para comparar a imagem em Qualidade e a geração AMD. É uma comparação entre perfis completos.

Os dois perfis usam Series S em 1080p. O motor recebe um orçamento de 12.288 MiB e usa o menor valor entre ele e o orçamento do Windows. Em **Desempenho**, a barra considera o menor orçamento em cada leitura. **Detalhes** separa o valor do Windows do teto confirmado pelo motor. Se aparecer «Teto sem confirmação», repita o teste antes de comparar o uso de VRAM. O consumo total da placa pode variar com o driver e outros aplicativos. O teste conserva a capacidade de processamento, a largura de banda e o driver do PC. **A previsão e os FPS medidos são da placa instalada.** Para saber quanto entrega a RTX 3060, repita a rota em uma placa física. Escolha **Recomendado** para voltar à gestão automática de memória.

### Jogar na cidade com geração de quadros

1. Abra **Ajuda** e clique em **Cidade com FG 2×**. Confira a placa e o perfil. Em **Ajustes → Perfis** o mesmo botão mostra a resolução, o console e o tipo de geração. Se a opção estiver indisponível, use **Usar recomendado** e confira **Desempenho → Placa e PC**.
2. Clique em **Jogar campanha**. Espere a preparação dos shaders terminar. O perfil abre a partida sem mods. Você pode ajustar o que quiser antes de jogar.
3. Quando estiver controlando o personagem, aperte **F4** ou **F10**. Na aba **AMD** ou **NVIDIA**, selecione a linha **Geração de quadros**. Espere alguns segundos com o jogo em primeiro plano. O cartão mostra os quadros reais, os gerados e o horário da medição.
4. Para alterar a geração, escolha o valor e clique em **Aplicar**. Aguarde uma nova medição completa. Trocas de tecnologia ou resolução podem pedir reinício. Use **Esc** para voltar ao jogo.

**FPS base** mede a velocidade da partida. **FPS de saída** inclui os extras informados pelo motor. Por exemplo, 150 quadros reais e 150 gerados em 5 segundos equivalem a 30 FPS base e 60 de saída. Os comandos ainda dependem da taxa base. A meta de 30/60 varia com a cena, o computador e o driver.

O painel indica **ANTERIOR** e o horário quando só há uma amostra recente do mesmo ajuste. Uma leitura com **≈** é uma estimativa. Se aparecer um traço, aguarde a próxima leitura. O painel descarta amostras que atravessam uma troca de configuração.

O velocímetro fica acima da faixa do mapa e das mensagens. Para ocultá-lo, abra **F4 → Mods → Velocímetro e medidores**. Selecione **Desativado** e clique em **Aplicar**.

**Atalhos** — **Insert** e **Menu + View** também abrem o painel. No controle, use **LB/RB** para trocar de aba, **X** para aplicar e **B** para voltar. **Ctrl + F10** abre o menu avançado do motor. Se o painel ficar indisponível, o motor mantém o menu de reserva.

<details>
<summary>Onde verificar os quadros gerados no F4 ou F10</summary>

Na aba da sua placa, selecione **Geração de quadros**. A primeira tela mostra uma medição completa. A segunda mostra uma leitura anterior. Os números são de um teste de interface.

| Medição atual | Última medição completa |
|---|---|
| ![DLSS 2× medido, com 127 quadros reais e 127 gerados](docs/f4-geracao.png) | ![O painel mostra ANTERIOR e a hora da amostra](docs/f4-anterior.png) |

</details>

### Direção do mouse

Em **Ajustes**, deixe **Inverter eixo vertical do mouse** desmarcado para olhar para cima ao mover o mouse para cima. O programa salva ao clicar. Durante a partida, use **F4 → Câmera → Inverter eixo vertical → Não** e aplique. O eixo do controle continua igual.

Na primeira abertura depois desta atualização, o programa corrige o arquivo de controles que ainda estava idêntico ao padrão antigo. Se você personalizou as teclas ou a sensibilidade, ele conserva suas opções. Confira a caixa uma vez em **Ajustes**.

### Diagnóstico e privacidade

Antes de instalar, leia **Coleta de dados de diagnóstico**. Para quem atualiza de uma beta anterior, o aviso aparece na primeira abertura antes de detectar o hardware e consultar o GitHub. É possível sair nessa tela ou reler o aviso em **Desempenho → Privacidade**.

- O painel consulta o hardware para sugerir ajustes. Ele salva neste PC registros com placa, driver, opções da partida, FPS, uso de CPU e memória e informações de falhas. Os arquivos brutos em `resultados`, `jogo.log`, `saida.log` e `painel.log` podem conter caminhos e seu nome de usuário do Windows.
- Na NVIDIA, ao preparar shaders ou entrar no jogo, o motor verifica se o perfil do programa no driver reserva memória adicional para shaders. Pode gravar o ajuste se o Windows permitir. Para bloquear novas alterações, desmarque **Desempenho → Placa e PC → Permitir ajuste de memória de shaders no perfil NVIDIA**. Essa escolha fica neste PC. Ela preserva ajustes já feitos.
- Os perfis de teste ativam o registro dos intervalos entre quadros. Para desligar o CSV, desmarque **Ajustes → Registrar tempos de quadro** antes de jogar. Os registros básicos continuam ativos.
- A consulta de atualização ao abrir e os downloads de mods ou dos componentes RTX opcionais usam o GitHub. O serviço recebe o IP da conexão. O painel não anexa os diagnósticos a essas consultas. Mods e componentes de terceiros podem ter outras práticas.
- Em **Desempenho → Ver prévia**, confira os dados do resumo. A caixa **Incluir CPU, RAM, VRAM, Windows e Hz** começa desmarcada. Marcar ou desmarcar atualiza a prévia na hora.
- **Exportar resumo** salva o arquivo no lugar que você escolher. Compartilhe apenas se quiser. A confirmação do aviso guarda só a revisão do texto em `.dimas-aviso`.

### Como receber e ler os testes dos amigos

1. Peça para cada pessoa abrir **Desempenho → Ver prévia → Exportar resumo** depois de sair do jogo. Se a última partida aparece no painel, dá para exportar o resultado sem repetir o percurso.
2. O jogador escolhe onde guardar **Dimas-Vodka-desempenho.json** e envia o arquivo em particular. A caixa de hardware só controla o conteúdo do arquivo. O painel não envia os dados ao GitHub.
3. Abra **Desempenho → Ler resumos**. Arraste os arquivos para a página ou clique em **Escolher arquivos**. Também é possível abrir **Ler-resumos.html** na pasta do programa. A leitura funciona sem internet e sem jogo instalado nessa máquina se você já tiver o arquivo do leitor.
4. Compare **Reais** com **Saída**. Abra **Ver detalhes do teste** para conferir a resolução, o uso de memória e as metas nos trechos pesados. O leitor separa a última partida dos testes 01 a 03 e da estabilidade. Uma mesma partida pode aparecer também no histórico. Um traço indica dado ausente.

Na versão principal 0.5.10, o arquivo **Resumo.cmd** na pasta do programa cria **Resumo-…txt**. O leitor aceita esse TXT. Ele usa um critério mais simples, sem identificar a GPU ou medir os quadros extras. Não envie saves, logs completos nem a pasta do jogo.

<details>
<summary>Ver o aviso da instalação</summary>

![Aviso de coleta de dados com as opções Cancelar e Instalar ou atualizar](docs/aviso-instalar.png)

</details>

<details>
<summary>Ver como conferir o arquivo antes de salvar</summary>

![Prévia do resumo em Desempenho, com a caixa de dados extras desmarcada](docs/previa.png)

A tela usa dados de exemplo.

</details>

### Já tenho Dimas Vodka

Se estiver na versão 0.5.5, 0.5.6, 0.5.7 ou 0.5.8, salve suas opções, feche a campanha e clique em **Atualizar**. Na 0.5.9 ou 0.5.10, clique em **Testar beta**. Confirme que quer testar, decida se deseja copiar o progresso e leia o aviso da instalação da beta. Para continuar, clique em **Instalar ou atualizar**. Use o atalho **Dimas Vodka Beta** para os próximos testes. O atalho **Dimas Vodka** continua abrindo o canal principal. A cópia é única. O que você fizer depois em uma das versões fica só nela.

### Primeira vez

1. Feche o jogo. Clique em **Baixar** acima. Abra **Downloads** e dê dois cliques em **Dimas-Vodka.exe**. Leia o aviso e clique em **Instalar ou atualizar** para continuar.
2. Se o programa pedir um arquivo, procure **Game → game → game_scarlett_master.exe** na sua cópia e clique em **Abrir**.
3. Se aparecer a opção de copiar o progresso, escolha **Sim** para usar uma cópia dos saves da instalação anterior. Depois disso cada instalação guarda seu próprio progresso.
4. Clique em **Sim** para abrir o painel. Abra **Ajuda**. Confira a placa e clique em **Cidade com FG 2×** ou em **Usar recomendado**. Depois clique em **Jogar campanha**. A primeira abertura pode demorar. A barra dos shaders pode iniciar outra etapa ao entrar na campanha. Aguarde enquanto a contagem avança. Na tela do jogador local, use **Enter**, **Shift** ou **A** no controle com os comandos padrão. Aguarde o carregamento da campanha. Clique na janela do jogo se ela ficar atrás de outro programa.
5. Se mudar o jogo de pasta, use **Desempenho → Placa e PC → Localizar jogo**. Nas próximas vezes use **Dimas Vodka Beta** na Área de Trabalho. **F4** e **F10** abrem o painel durante a partida.

O instalador não tem certificado Authenticode. Baixe pela página desta versão. Se o Windows impedir a abertura, mantenha as proteções ativas. O índice de atualização e o catálogo de mods têm assinaturas próprias.

### Telas do painel

*Exemplo com RX 7600 simulada para demonstrar o menu. A faixa de FPS da imagem é uma estimativa da tela de teste. As medições físicas estão nos [resultados da RTX 4090](RESULTADOS.md).*

### Qual perfil usar

| Objetivo | Escolha |
|---|---|
| Começar na RX 7600 | **Ajuda → Cidade com FG 2×**. Series S até 1080p, FSR Qualidade, geração FSR 2× e prioridade para texturas próximas. |
| Testar quadros gerados na RX 7600 | Em **Ajustes**, escolha **AMD · FSR**, qualidade **FSR Qualidade** e geração **AMD FSR · 2×**. Confira o resultado em **Desempenho** após sair. |
| Gerar quadros em uma RTX 30 | **Ajuda → Testar RTX 2×** prepara DLSS Qualidade e tenta a geração NVIDIA primeiro. Clique em **Jogar campanha**. [Veja as telas](#geração-de-quadros-nas-rtx-30). |
| Começar na RTX 4090 | **Ajuda → Cidade com FG 2×**. Series X até 1440p, DLSS Qualidade, geração DLSS 2×, texturas completas e Reflex. |
| Comparar S e X | No [teste em 1080p na RTX 4090](RESULTADOS.md#series-s-ou-series-x), o S atingiu 49,32 FPS e o X, 44,72 FPS. A diferença depende da placa e da cena. |
| Recuperar após uma falha | Escolha **Ajustes → Perfis → Modo seguro**. A janela abre em 1080p, com limite de 30 FPS, sem FG e sem mods. |
| Testar os mods | Abra **Mods**. Marque **Ciano noturno** e **Diagnóstico de quadros**, desmarque **Sem mods** e clique em **Salvar**. Entre no jogo e aperte **F4**. [Veja os dois mods no painel](MODS.md#conferir-os-mods-na-partida). |

Em **Desempenho → Placa e PC**, veja as opções para AMD e NVIDIA. O painel confere a GPU e os componentes locais. Confira em **Desempenho → Última partida → Detalhes** o que o motor conseguiu aplicar. Para ver as diferenças entre os perfis, faça duas passagens pelo mesmo percurso, primeiro sem geração.

### Cidade e Radeon de 8 GB

**Cadência do FSR.** Em **Ajustes → Sistema → Cadência da geração FSR 2×**, compare **Padrão** com **Recuperar quadros**. O ajuste experimental tenta aproveitar uma interpolação que ficou pronta pouco antes da hora e poupa trabalho quando o prazo passou. Só funciona se o FSR estiver gerando os quadros, inclusive em GeForce. É independente da versão de imagem FSR. Se sentir atraso no controle ou vir artefatos, volte a **Padrão** e inicie outra partida. As comparações na RTX 4090 estão em [Resultados](RESULTADOS.md).

Para comparar com a geração desligada, abra **Ajustes → Perfis → Cidade leve**. Clique em **Jogar campanha** e passe por uma rua movimentada. Depois, volte e faça o mesmo percurso com **Cidade detalhada**. Os dois perfis usam Series S, 1080p, texturas próximas com prioridade, VRAM automática, sem limite, sem mods, sem geração e com registro local de tempos de quadro. O painel tenta FSR Qualidade em Radeon ou DLSS Qualidade em GeForce RTX quando os componentes estão disponíveis.

| Perfil | Distância | Pedestres | Trânsito |
|---|---:|---:|---:|
| Cidade leve | 60% | 50% | 45% |
| Cidade detalhada | 75% | 75% | 75% |

1. Em **Ajustes → Versão da imagem FSR**, comece por **Automática**. Para comparar, escolha **Preferir FSR 4** ou **Preferir FSR 3.1**. A opção aparece ao escolher uma qualidade de imagem FSR. A versão precisa ser oferecida pela biblioteca para a sua placa. Se necessário, o motor tenta a seleção automática.
2. Para comparar a geração, selecione o mesmo perfil e altere somente **Geração de quadros → AMD FSR · 2×**. A escolha da versão de imagem não altera o gerador.
3. Em **Desempenho → Última partida → Detalhes**, confira o que o motor usou, os FPS de base e a saída. Observe também as quedas em regiões densas. A RX 7600 ainda precisa de teste físico.

<details>
<summary>Ver um exemplo com a RX 7600 simulada</summary>

![Cadência experimental em Perfis, acima da preparação de shaders](docs/cadencia.png)

A faixa de FPS mostrada nesta tela de demonstração é uma estimativa.

</details>

### Testar geração múltipla nas RTX 30 e 40

Em **Ajustes → NVIDIA · DLSS**, comece com **2×**. Para comparar, mantenha a imagem DLSS e escolha **Testar DLSS · 3×** ou **Testar DLSS · 4×** manualmente. Os pedidos são experimentais. A seleção automática e os atalhos rápidos continuam em 2×. O motor respeita a resposta do Streamline e do driver. Pode haver limitação a 2× ou nenhuma geração. Sem componente opcional, a RTX 4090 ficou em 2× mesmo com pedido de 3×. Para passar disso, veja o [Universal MFG](#universal-mfg-nas-rtx-20-30-e-40).

Em **Desempenho → Última partida → Detalhes**, compare o pedido e o fator medido. São necessários pelo menos cinco intervalos válidos em primeiro plano, sem mudança de perfil. O fator usa a soma dos quadros de base e dos extras dividida pelos quadros de base. No [ensaio com a RTX 4090](RESULTADOS.md#escolha-do-gerador-nas-rtx) o Streamline informou 2×. A [tabela da NVIDIA](https://www.nvidia.com/en-us/geforce/graphics-cards/compare/) distingue a geração convencional da geração múltipla. Com o Universal MFG, a RTX 4090 confirmou 3× e 4×. Ainda não há confirmação física nas RTX 30.

![Pedido de 4× aguardando confirmação](docs/multi.png)

### DLSS 5 nas RTX 20, 30, 40 e 50

O DLSS 5 usa IA para refazer a luz e os detalhes da imagem. **Ele não aumenta os FPS.** Fica desligado até você escolher. A NVIDIA só oferece suporte às RTX 50. Nas RTX 20, 30 e 40, ele usa o [openNR](https://github.com/clshortfuse/openNR), uma versão modificada pela comunidade e sem assinatura digital.

1. Abra **Desempenho → Placa e PC**. Em **DLSS 5**, clique em **Baixar**, leia o aviso e confirme. São 710 MB, e só o modelo de cerca de 270 MB fica no PC.
2. Jogue com DLSS, DLAA, FSR ou XeSS na imagem. O DLSS 5 precisa de um deles.
3. Se o jogo ficar pesado, diminua a qualidade no mesmo cartão: 75%, 50% ou 25%.
4. Escolha o estilo: **Original**, **Natural**, **Cinema** ou **Fotorrealista**, a mistura feita para este jogo. A força vai de 50% a 150%; acima de 100% a imagem pode ficar artificial. No jogo, aperte **F10** e abra **Graphics**: as mesmas opções ficam no fim da lista, em **Experimental**.

O driver da NVIDIA precisa ser o 610.88 ou mais novo. Com o Universal MFG em 3× ou 4×, o jogo pausa o DLSS 5, porque os dois juntos podem travar a placa.

### Universal MFG nas RTX 20, 30 e 40

O [Universal MFG Unlocker 1.7.3](https://github.com/dashdogy/MFG-Unlocker) é um componente de terceiros, opcional e experimental. Ele cria mais quadros entre os quadros reais. **Os FPS reais não aumentam** e a resposta aos comandos continua ligada a eles.

| Placa | Sem o componente | Com o componente | Teste físico |
|---|---|---|---|
| RTX 20 | FSR 2× | DLSS 2× | falta testar |
| RTX 30 | FSR 2× | DLSS 2×, 3× e 4× | falta testar |
| RTX 40 | DLSS 2× | DLSS 3× e 4× | RTX 4090 |

**Tem uma RTX 3060? Ajude a testar:**

1. Atualize para a 1.0.11 e abra **Desempenho → Placa e PC**. Em **Universal MFG**, clique em **Ver opção**, leia o aviso e confirme. São 5 MB.
2. Clique em **Ajuda → Testar RTX 2×** e em **Jogar campanha**. Jogue uns 3 minutos com a janela do jogo na frente e feche.
3. Em **Desempenho → Última partida**, clique em **Exportar resumo** e guarde o arquivo.
4. Em **Ajustes → NVIDIA · DLSS**, escolha **Testar DLSS · 3×**. Repita o mesmo percurso e exporte outro resumo.
5. Envie os dois resumos e conte se viu tremidas, borrões, travadas ou atraso nos comandos.

O resumo mostra se a geração foi confirmada. Há [relatos em RTX 30](https://github.com/dashdogy/MFG-Unlocker/issues/225) de quadros gerados que não chegam à tela. Se isso acontecer ou o jogo falhar, clique em **Desativar** e use FSR 2×.

O painel baixa a DLL do GitHub do autor e confere o SHA-256. Ela não tem assinatura digital e roda dentro do jogo. Se o antivírus bloquear, não desligue a proteção. O autor [não dá suporte a este jogo](https://github.com/dashdogy/MFG-Unlocker/issues/233). Durante a partida, **Backspace** abre o menu do componente. Ele não funciona junto com o DLSSG for SM86, por isso ativar um desativa o outro.

### Geração de quadros nas RTX 30

1. Entre em **Ajuda** e confira o modelo da GeForce. Compare primeiro com **Ajustes → Perfis → Teste de qualidade**, sem geração.
2. Clique em **Ajuda → Testar RTX 2×** e em **Jogar campanha**. O perfil usa Series S, 1080p, DLSS Qualidade, registro dos tempos ligado, sem limite de FPS e sem mods. O motor pergunta ao NVIDIA Streamline se o DLSS-G está disponível. Se a resposta for negativa, tenta gerar quadros com FSR 2×. A imagem continua em DLSS.
3. Confira o gerador no F4. Feche o painel para comparar percursos e mantenha a janela do jogo em primeiro plano. Ao sair, abra **Desempenho → Última partida**. Confira o gerador e os quadros extras por 100 quadros de base. **Detalhes** mostra o pedido e o resultado. O número 2× no menu não garante que o jogo entregou o dobro de quadros.
4. Para usar seus próprios ajustes, abra **Ajustes → NVIDIA · DLSS → Geração de quadros**. A opção **NVIDIA primeiro** permite o retorno a FSR. **Só DLSS 2×** faz a tentativa sem FSR. **FSR · 2× na GeForce RTX** escolhe o FSR diretamente. **Desligada** mantém o ampliador de imagem. No **F4 → NVIDIA** o atalho usa a seleção automática. Aplique e reinicie o jogo se mudar por lá.

**Componente opcional para as RTX 20 e 30.** A [NVIDIA limita o suporte oficial do DLSS Frame Generation às séries 40 e 50](https://www.nvidia.com/en-us/geforce/technologies/dlss/). Nas RTX 20 e 30 com o driver padrão, espere FSR no modo automático. Para testar a geração NVIDIA com uma camada de compatibilidade, use **Desempenho → Placa e PC → Ver opção**. A ativação depende da sua confirmação e só vale neste PC. Depois, volte ao Guia e clique em **Testar RTX 2×**. Para desfazer, use **Desempenho → Placa e PC → Desativar**.

O [DLSSG for SM86 0.4.3-bugfix2](https://github.com/sdli1995/dlssg_for_sm86/releases/tag/0.4.3-bugfix2) é experimental. Ele usa código de terceiros dentro do jogo e [exige driver NVIDIA R580 ou mais recente](https://github.com/sdli1995/dlssg_for_sm86/blob/main/README.en.md). O download de 146 MB vem do GitHub do autor e fica separado do instalador. O painel verifica o SHA-256 do pacote e dos arquivos selecionados. A DLL da NVIDIA apresentou assinatura válida. As três DLLs do projeto usam certificados próprios que o Windows de teste não reconheceu como confiáveis. Os hashes permitem conferir a versão, sem garantir a segurança do código. Use apenas na campanha local. Se preferir, mantenha o componente desligado.

A [AMD recomenda a série RTX 30 para FSR 3.1 e cerca de 60 FPS de base](https://gpuopen.com/learn/amd_fsr_3_1_release/). Na Radeon o perfil usa FSR. Em qualquer placa, compare também a resposta aos comandos e a imagem em movimento. A medição usa ao menos cinco janelas válidas em primeiro plano com o mesmo gerador. A RTX 30 ainda precisa de ensaio físico. Veja [como o painel escolheu o gerador na RTX 4090](RESULTADOS.md#escolha-do-gerador-nas-rtx).

<details>
<summary>Ver os botões em Ajuda, na aba Ajustes e no F4</summary>

Exemplos com uma RTX 3060 simulada. Os números das telas são ilustrativos. O teste do F4 usa uma configuração local sem a campanha conectada.

</details>

**Quadros gerados dependem da GPU, do driver e da ativação durante a partida.** O painel mostra a estimativa separada dos FPS renderizados. O histórico só usa amostras compatíveis. A saída do motor pode diferir do que apareceu no monitor. O DLSS 5 é experimental, fica desligado por padrão e não vem no pacote. Confira a [matriz de validação](VALIDACAO.md).

### Se o jogo demorar ou der travadas

1. Em **Ajustes → Sistema**, vá a **Preparar shaders**. Para antecipar parte do trabalho, escolha **Equilibrada** e clique em **Salvar e preparar**. O painel mostra o tempo de busca e o que já estava em cache. Deixe **Reler todos os arquivos** desmarcado nas próximas vezes, salvo se quiser conferir a busca. **Repetir verificações no driver** é uma opção de diagnóstico nos modos Equilibrada e Completa. Ela refaz as verificações, inclusive as repetidas, e conserva os shaders já traduzidos.
2. Entre na campanha, mantenha o jogo em primeiro plano e passe por uma área movimentada. Se quiser ver o **1% low**, mantenha a gravação dos intervalos ligada.
3. Depois de sair, abra **Desempenho → Última partida**. Confira as barras **30 FPS reais** e **30 reais e 60 de saída**. Se aparecer **23/32**, a meta foi confirmada em 23 dos 32 trechos pesados. Cada trecho dura cerca de cinco segundos. Compare também **Pior trecho** e **1% low** para ver as quedas que a média esconde. Use **Detalhes** para conferir pausas, memória de vídeo e compilação durante o trajeto. [Entenda os números](VALIDACAO.md#cpu-e-carga-alta).

<details>
<summary>Ver onde ficam a busca de shaders e os resultados da partida</summary>

**Ajustes → Sistema → Preparar shaders**

![Opção Reler todos os arquivos e resumo do cache](docs/preparo.png)

**Desempenho → Última partida**

![CPU, memória de vídeo e trechos que atingiram as metas de 30 FPS reais e 60 de saída](docs/carga.png)

*Exemplos da interface com dados simulados. Consulte os [ensaios na RTX 4090](RESULTADOS.md) para ver as medições reais.*

</details>

### Como ajudar nos testes

Em **Ajustes → Perfis** use **Teste comum**, **Teste de qualidade** e **Teste com FG**. Clique em **Jogar campanha** depois de escolher cada um. Faça o mesmo trajeto por pelo menos dois minutos e saia normalmente entre os testes. Preserve as opções preparadas pelo painel.

Para comparar percursos com a mesma carga, mantenha o jogo em primeiro plano e deixe o F4 fechado. Em **Desempenho**, consulte os FPS de base, a saída do motor e o P99. **Detalhes** mostra a resolução interna informada, os quadros extras confirmados e os avisos da sessão. Veja o que ainda está pendente e clique em **Exportar resumo**. O JSON reúne a última sessão e os testes válidos recentes da placa. Se quiser, marque a caixa para incluir também processador, memória, VRAM, build do Windows e frequência do monitor. Você escolhe onde salvar e com quem compartilhar. O programa não envia relatórios automaticamente. [Entenda as medições e o teste longo](VALIDACAO.md).

### Personalização e recuperação

Se o painel avisar que o **driver pediu recuperação**, salve seu trabalho e reinicie o Windows antes de tentar novamente. Se o aviso persistir, procure o suporte da placa. Nas placas NVIDIA compatíveis, ao clicar em **Jogar campanha** ou **Salvar e preparar**, o painel consulta o [estado de recuperação do driver](https://docs.nvidia.com/deploy/nvidia-smi/index.html#gpu-recovery-action) apenas no PC. Um pedido explícito da placa selecionada pausa a ação antes de salvar o perfil. Você pode editar e salvar os ajustes normalmente. O painel não altera o driver nem envia essa leitura com o resumo.

- **Ajustes → Tudo** oferece busca, favoritos e filtros de reinício e de ajustes experimentais. **Restaurar filtro** afeta a seleção exibida. Use **Revisar mudanças** em **Ajustes → Perfis** antes de aplicar.
- Em **Ajustes → Perfis**, digite um nome e clique em **Guardar**. Use **Exportar** para compartilhar as opções. A seleção local de pacotes fica no PC. **Salvar** grava a configuração de abertura.
- Em **Ajustes → Sistema**, vá a **Preparar shaders**. O processo é opcional e pode consumir CPU, disco e tempo. **Salvar e preparar** grava primeiro o perfil. A escolha rápida traduz os shaders. A equilibrada testa também parte das etapas gráficas. A completa verifica todas as etapas que o motor consegue preparar. Aguarde o resumo final ou clique em **Interromper**. O cache compatível é reaproveitado.
- Em **Ajustes → Sistema → Carregamento ao iniciar a partida**, comece com **Padrão · Antecipado**. Se a espera for longa, experimente **Seletivo**. Ele mantém a preparação principal e deixa algumas variações de geometria para o primeiro uso. Os modos **Sob demanda** adiam mais trabalho. A opção com histórico antecipa combinações usadas em outras sessões. Se houver pausas ou falhas de imagem ao entrar em uma área, volte ao padrão.
- Depois de fechar o jogo, abra **Desempenho → Última partida → Detalhes**. Em **Abertura**, compare o tempo da fila gráfica e as traduções novas. Na primeira visita a outra área, veja também **Carga alta**. Uma fila inicial mais rápida pode transferir trabalho para a partida.
- Em **Ajustes → Controles**, a leitura de controle em **Automático** usa SDL3 quando disponível. Se houver comandos duplicados, experimente **XInput**. Também dá para escolher o comportamento do touchpad e desativar gatilhos adaptáveis. Reinicie o jogo para testar.
- Deixe os dois controles em **Memória** no modo automático. Os limites manuais são experimentais e podem reduzir detalhes ou causar pausas.
- Em **Progresso**, a cópia automática vem ligada. Antes de jogar, o painel confere se algo mudou e só então guarda outra cópia. Com DLL ou ASI, a proteção continua ativa mesmo em modo manual. Para guardar uma cópia agora, clique em **Criar cópia**. Para voltar a uma data, feche o jogo, selecione a cópia e clique em **Restaurar**. O painel também guarda o progresso substituído para permitir desfazer a troca. Antes de abrir uma DLL ou ASI selecionada, a beta faz uma cópia local quando encontra progresso diferente. Mantenha uma cópia independente para se proteger de perda do disco.
- **Mods → Criar tema** gera um ZIP com uma cor para o F4. É possível fixar uma versão de mod, voltar à anterior e jogar uma vez sem mods. Veja o [guia de mods](MODS.md).
- **Ctrl+1 a Ctrl+7** alternam as abas. **Ctrl+F** busca opções e **Ctrl+S** salva. Com controle XInput, use LB e RB para as abas, direcional para navegar, A para confirmar e B para voltar.
- A abertura Night Drive pode ser pulada ou revista. A barra de 0 a 100 acompanha a abertura. Use **Pausar** para reduzir o movimento.

### Atualizar

A beta recebe as suas próprias atualizações. O [canal principal](https://github.com/skrtt777/VODKA-Remaster/tree/main) segue separado. Novas versões da beta aparecem ao lado do número da versão. Salve as alterações, feche o jogo e clique em **Atualizar**. O painel baixa os arquivos diferentes, confere a integridade e reinicia. Se a primeira abertura falhar, abra novamente pelo atalho para tentar a restauração.

Os dois mods incluídos acompanham o painel. Para conferir novas versões do catálogo, abra **Mods → Ver novidades** e escolha quais instalar. Para jogar sem internet use os recursos já instalados.

[Histórico](CHANGELOG.md) · [Roadmap até a 1.0](ROADMAP.md) · [124 opções](OPCOES.md) · [Testes e limitações](VALIDACAO.md) · [FPS medidos](RESULTADOS.md) · [Desenvolvimento e licenças](DESENVOLVIMENTO.md)

## Conferir partidas longas

Em **Desempenho → Testes**, vá a **Estabilidade** e clique em **Conferir agora**. As barras mostram os inícios seguidos e o melhor tempo individual com e sem os dois mods de referência. Quando quiser enviar os dados de teste, use **Exportar validação** e compartilhe somente o JSON após revisá-lo. A [explicação dos contadores](VALIDACAO.md#estabilidade-no-painel) mostra o que fica fora do cálculo.
