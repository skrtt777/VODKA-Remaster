# Dimas Vodka 0.9.2 RC

## [Baixar Dimas-Vodka.exe para Windows x64](https://github.com/skrtt777/VODKA-Remaster/releases/download/v0.9.2-beta/Dimas-Vodka.exe)

**Já usa a beta?** Feche o jogo e clique em **Verificar atualização** no painel. Salve as opções antes de confirmar. O programa busca apenas o que mudou.

**AMD e NVIDIA usam o mesmo instalador.** Basta baixar o EXE. A beta tem pasta, atalho e atualizações próprios. Quem já usa a versão principal pode entrar na beta sem baixar outro instalador.

Você precisa de uma cópia local compatível do jogo. Este pacote contém o painel, o motor e seus componentes. A campanha é local. A arte da abertura é ilustrativa.

### Já tenho Dimas Vodka

Se estiver na versão 0.5.5 ou 0.5.6, salve suas opções, feche a campanha e clique em **Atualizar**. Na 0.5.7, clique em **Testar beta**. Escolha **Sim** para instalar e decida se deseja copiar o progresso. Use o atalho **Dimas Vodka Beta** para os próximos testes. O atalho **Dimas Vodka** continua abrindo o canal principal. A cópia é única. O que você fizer depois em uma das versões fica só nela.

### Primeira vez

1. Feche o jogo. Clique em **Baixar** acima. Abra **Downloads** e dê dois cliques em **Dimas-Vodka.exe**. Confirme a instalação.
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
| Começar na RTX 4090 | Experimente DLSS Qualidade primeiro. Depois compare DLSS 2×, DLAA e Series X, mudando uma opção por vez. |
| Comparar S e X | No [teste em 1080p na RTX 4090](RESULTADOS.md#series-s-ou-series-x), o S atingiu 49,32 FPS e o X, 44,72 FPS. A diferença depende da placa e da cena. |
| Recuperar após uma falha | Escolha **Perfis → Modo seguro**. A janela abre em 1080p, com limite de 30 FPS, sem FG e sem mods. |
| Testar os mods | Abra **Mods**. Marque **Ciano noturno** e **Diagnóstico de quadros**, desmarque **Sem mods** e clique em **Salvar**. Entre no jogo e aperte **F4**. [Veja os dois mods no painel](MODS.md#conferir-os-mods-na-partida). |

Em **Guia → Recursos da placa**, veja as opções para AMD e NVIDIA. O painel confere a GPU e os componentes locais. Confira em **Meu PC → Última partida → Detalhes** o que o motor conseguiu aplicar. Se usar uma RTX 30, experimente **Personalizado**, escolha **DLSS Qualidade** e teste **AMD FSR 2×**. Essa combinação funcionou na RTX 4090 do teste, com [48,18 FPS de base e 91,88 FPS de saída do motor](RESULTADOS.md#comparação-em-1080p). Na RTX 30 o resultado ainda precisa de confirmação.

**Quadros gerados dependem da GPU, do driver e da ativação durante a partida.** O painel mostra a estimativa separada dos FPS renderizados. O histórico só usa amostras compatíveis. A saída do motor pode diferir do que apareceu no monitor. O modo de renderização neural DLSS 5 é experimental e depende de RTX 50 e biblioteca verificada, ausente no pacote. Confira a [matriz de validação](VALIDACAO.md).

### Se o jogo demorar ou der travadas

1. Em **Perfis**, role até **Preparar shaders**. Para antecipar parte do trabalho, escolha **Equilibrada** e clique em **Salvar e preparar**. O painel mostra o tempo de busca e o que já estava em cache. Deixe **Reler todos os arquivos** desmarcado nas próximas vezes, salvo se quiser conferir a busca.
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
- Em **Perfis**, mantenha o carregamento **Antecipado** para começar. Os modos **Sob demanda** podem causar pausas na primeira visita a uma área. A opção com histórico reaproveita o que já apareceu nas sessões anteriores.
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
