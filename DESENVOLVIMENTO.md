# Desenvolvimento do Dimas Vodka

O projeto deriva do [VODKA de skuza e colaboradores](https://github.com/skuza-oss/vodka/tree/da4549a766325faecbd58d7c0b830b1614d2b44b). A versão do Dimas Vodka identifica esta distribuição. A base do motor é a revisão `da4549a766325faecbd58d7c0b830b1614d2b44b`.

## Reproduzir a compilação

Use Windows x64, Git, Python 3.11 ou mais recente, Rust MSVC, Visual Studio Build Tools com C++, Windows SDK, Windows PowerShell 5.1 e .NET Framework 4.8. A compilação Rust usa o arquivo de dependências travado. Faça tudo em uma pasta de desenvolvimento separada da instalação que usa para jogar.

~~~powershell
git clone --branch beta https://github.com/skrtt777/VODKA-Remaster.git
Set-Location VODKA-Remaster
git clone https://github.com/skuza-oss/vodka.git upstream
git -C upstream checkout --detach da4549a766325faecbd58d7c0b830b1614d2b44b
git -C upstream apply --check ../remaster.patch
git -C upstream apply ../remaster.patch
git -C upstream apply ../motor-novo.patch
.\Recompilar.ps1
.\Compilar-Painel.ps1 -Teste
~~~

Para obter a cópia completa dos fontes da versão baixada, use `.\Dimas-Vodka.exe --fontes`. O ZIP inclui o subdiretório `Fontes/upstream` com as alterações já aplicadas. Para reconstruir o motor a partir dele, rode `Recompilar.ps1` na pasta `Fontes`. Para o painel use o checkout da versão com `logo.ico`, `Padrao` e `opcoes.json`.

O pacote leva dois motores. `motores/remaster.exe` é o **Motor padrão**: a base com `remaster.patch` e `motor-novo.patch` aplicados. `motores/novo.exe` é o **Motor novo**: o [Vodka Continued](https://git.gtahub.st/ClemEsBot1/vodka-continued) 1.1.4 Beta 2 (GPL-3.0) com as mudanças do Dimas Vodka. Os fontes completos dele estão em `Fontes/motor-novo.zip`. Para refazê-lo, extraia esse ZIP em `Fontes/motor-novo` e rode `Recompilar.ps1 -Novo`. Ele leva os próprios shaders substitutos em `motores/shaders-novo` e guarda o cache em `runtime/cache-novo`, separado do padrão.

O painel liga `LARP_HEAP_DIRECT_FREE` e `LARP_HEAP_DIRECT_NOWAIT` só em placas NVIDIA e fora do Modo seguro. No Motor novo, a primeira aciona a gravação direta dele e a segunda não tem efeito. Sem memória da placa mapeada para a CPU, a gravação direta não inicia e o motor usa a fila. `LARP_SPREAD` vai em `0` no padrão, `2` em Equilibrado e `1` em Mais FPS. `LARP_REPEAT_STATS=1` e `LARP_PLACE_LOG=1` só registram diagnósticos e o painel não os usa.

O identificador de cada compilação é único. A chave do conjunto de shaders é `f7ddeb45223fe888` no Motor padrão e `14772a471806fe9d` no Motor novo. O instalador não leva caches prontos. Os cálculos de desempenho precisam de preparação e repetição a quente no hardware real.

## Testar

Em uma máquina sem partida em curso, rode as verificações na pasta do projeto. As janelas de teste usam diretórios descartáveis. O teste de abertura usa uma cópia local do vídeo e simula a ausência de rede. A gravação de referências visuais com `-Capturas` é opcional. Os trechos `interface.ps1` e `janela.ps1` são chamados pelos testes que montam a instalação descartável.

~~~powershell
python -I -B -X utf8 auditar_opcoes.py --upstream upstream --conferir-matriz
python -B -X utf8 teste_metricas.py
.\tests\progresso.ps1
.\tests\recuperacao.ps1
.\tests\inicio.ps1
.\tests\graficos.ps1
.\tests\rtx.ps1
.\tests\desempenho.ps1
.\tests\memoria.ps1
.\tests\carga.ps1
.\tests\estabilidade.ps1
.\tests\transacao.ps1
.\tests\mods.ps1
.\tests\temas.ps1
.\tests\criacao.ps1
.\tests\iniciar-f4.ps1
.\tests\shaders.ps1
powershell.exe -NoProfile -STA -File .\tests\painel.ps1
foreach($caso in 'video','sem-video','corrompido','pausado','interrompida'){
    powershell.exe -NoProfile -STA -File .\tests\abertura.ps1 -Caso $caso
    if($LASTEXITCODE){throw "Falha no teste de abertura $caso"}
}
~~~

Os testes de lógica não substituem os [ensaios físicos](VALIDACAO.md). Asserções de suporte dependem da tecnologia efetiva e do log do dispositivo.

## Montar o instalador

Use `Arquivos/runtime` do ZIP obtido com `--fontes` como origem de `runtime`. Copie `Arquivos/AMD` para `runtime/fsr`. Mantenha as pastas `D3D12`, `licenses`, `dlss`, `sdl3`, `streamline` e `shader-replace`. A montagem espera a base Git do motor com o patch aplicado e verifica o conjunto de arquivos. O processo de compilação não usa saves ou arquivos do jogo. O teste completo do instalador requer uma instalação local compatível que possa ser encontrada automaticamente.

~~~powershell
python -X utf8 Empacotar.py
.\Criar-Facil.ps1 -Pacote .\Enviar\Dimas-Vodka-1.0.11.zip -Teste
.\Criar-Facil.ps1 -Pacote .\Enviar\Dimas-Vodka-1.0.11.zip
~~~

O instalador de teste usa um arquivo de marcação local no lugar do jogo. A abertura do F4 tem um ensaio com processos descartáveis e sem janela. Para a partida, o F4 confirma que o processo corresponde ao motor da sua própria instalação com [QueryFullProcessImageNameW](https://learn.microsoft.com/en-us/windows/win32/api/winbase/nf-winbase-queryfullprocessimagenamew). Isso evita depender de [MainModule](https://learn.microsoft.com/en-us/dotnet/api/system.diagnostics.process.mainmodule?view=netframework-4.8.1) durante o carregamento.

Se o motor, `runtime` e `motores` estiverem em outra raiz, defina `REMASTER_BUILD` para essa pasta. O ZIP sairá em `Enviar` nessa raiz.

## Diagnóstico local

O instalador chama `Aviso.ps1` antes da localização do jogo. A migração pelo canal principal abre a mesma janela após validar os arquivos e antes de instalar. A primeira abertura sem confirmação apresenta o texto antes de iniciar a detecção do hardware e a consulta de atualização.

O arquivo `.dimas-aviso` é local e fica fora do pacote e da lista de atualização. Contém apenas a revisão do aviso, sem data, nome ou dados da máquina. Se mudar a coleta, a finalidade ou o envio, revise o texto e aumente a revisão em `Test-DiagnosticNotice` e `Save-DiagnosticNotice`. Fechar o aviso ou sair deve preservar a instalação sem gravar a confirmação. Execute `.\tests\aviso.ps1` e `.\tests\transacao.ps1` para verificar os três modos do aviso, a abertura por outro canal e a conferência adiada da atualização.

## Componente opcional para RTX 20 e 30

A seleção `NVIDIA primeiro` usa `frame_generator = default` e `frame_generation = 2x`. O motor tenta o gerador DLSS aceito pelo Streamline e, se indisponível, o FSR. Os IDs dos perfis antigos continuam válidos. O ID 6 foi acrescentado para a seleção automática. O pedido explícito de DLSS usa o ID 0, FSR usa o ID 3 e desligado usa o ID 1. O modo automático não participa da calibração de FPS porque o gerador pode variar. Na linha `DIMAS_GPU_V1`, `nvfg` indica a resposta do runtime. Só `fg` e `generated` informam o gerador observado e os quadros extras apresentados na interface gráfica do motor.

O componente de terceiros fica desligado por padrão. `CompatRTX.ps1` usa o pacote do [autor](https://github.com/sdli1995/dlssg_for_sm86/releases/tag/0.4.3-bugfix2) e as referências do [motor de origem](https://github.com/skuza-oss/vodka/blob/da4549a766325faecbd58d7c0b830b1614d2b44b/launcher/src-tauri/src/runtimes.rs). A pasta `Componentes/RTX` fica fora do instalador e dos perfis. A configuração `fg-only` desliga a alteração da super-resolução, da reconstrução de raios e do registro próprio do componente. O painel só solicita a extensão com imagem DLSS, 2× automático ou DLSS explícito e RTX 20/30. Um arquivo diferente, um redirecionamento ou uma DLL extra impede a ativação. Cada nova revisão pede uma nova confirmação. Os avisos de licença do pacote ficam na mesma pasta dos arquivos conferidos.

Para repetir a verificação em diretório descartável, rode `.\tests\rtx.ps1 -Arquivo "caminho do ZIP"`. Para testar o download diretamente no GitHub do autor, há `.\tests\rtx.ps1 -Online`. O teste confere integridade, seleção e desativação sem iniciar o componente ou o jogo. Consulte as [restrições e os riscos](README.md#geração-de-quadros-nas-rtx-30).

### Universal MFG

`CompatMFG.ps1` baixa o [Universal MFG Unlocker 1.7.3](https://github.com/dashdogy/MFG-Unlocker/releases/tag/v1.7.3) com os mesmos hashes de `runtimes.rs` da base e guarda a DLL em `Componentes/MFG`. A partida recebe `LARP_MFG_UNLOCKER` só com imagem DLSS: 2× nas RTX 20 e 30 e pedido manual de 3× ou 4× nas RTX 30 e 40. Nunca junto com `LARP_DLSS_INT8`. A DLL não entra no pacote porque inclui programas derivados do Intel XeSS com licença própria. Verifique com `.\tests\mfg.ps1 -Online`.

`CompatNR.ps1` baixa o [DLSS Unlocked NR-v0.10.11](https://github.com/ShyVortex/dlss-unlocked/releases/tag/NR-v0.10.11), com os mesmos hashes de `runtimes.rs` da base, e guarda só um modelo. RTX 50: DLL assinada pela NVIDIA em `runtime/dlss`. RTX 20, 30 e 40: openNR sem assinatura em `runtime/dlss-nr-compat`, nunca nas pastas do NGX. O motor confere o hash de novo antes de carregar. As DLLs não entram no pacote. Verifique com `.\tests\nr.ps1 -Arquivo <zip>`.

## Atualização incremental

A versão publicada é numérica dentro do aplicativo. A beta usa a tag `v1.0.11-beta`, com o arquivo `Dimas-Vodka.exe`. O índice da ramificação `beta` contém os intervalos comprimidos e hashes dos arquivos de programa e de `Instalar.ps1`. Desde a 0.5.7, o painel principal valida o índice, reaproveita arquivos idênticos e baixa as diferenças. O instalador verificado recebe `-SomenteNova` e não altera uma beta já instalada. O canal `main` continua separado. Os perfis, mods locais, controles, saves e caches não entram no índice.

O mantenedor gera o índice com `Assinar-Versao.ps1 -Pacote` usando a chave não exportável instalada. Confira a identidade pública e o arquivo da versão antes de publicar o índice. Para a simulação de atualização, mantenha o EXE, o índice e o código da mesma compilação no diretório de trabalho. Use `.\tests\atualizacao.ps1 -Anterior CAMINHO` com o pacote anterior extraído e `-Online` após publicar. O teste usa arquivos pessoais fictícios.

Para reproduzir só a navegação e os textos da RX 7600, use `.\tests\painel.ps1 -SimularPlaca "AMD Radeon RX 7600" -Capturas`. A mesma opção aceita `NVIDIA GeForce RTX 3060`, `NVIDIA GeForce RTX 4090` e `NVIDIA GeForce RTX 5090`. As simulações verificam o formulário sem testar o hardware. A simulação da RTX 3060 também confirma o perfil misto, os valores enviados ao motor e a reabertura. A suíte do F4 testa separadamente o atalho da aba NVIDIA, as dependências e a persistência do gerador FSR com qualidade DLSS preservada.

Para testar o canal da 0.5.9 com esta versão, veja [as instruções de manutenção](https://github.com/skrtt777/VODKA-Remaster/tree/main#origem-e-compilação). Com o catálogo da versão publicado, `.\tests\catalogo-online.ps1` verifica a assinatura do índice hospedado no GitHub, baixa as duas amostras em uma pasta temporária e confere a instalação. Nenhum mod é ativado no perfil local.

## Ler um resumo de teste da RX 7600

O jogador só precisa do painel. Em **Perfis**, execute os testes 01, 02 e 03. Depois use **Meu PC → Exportar resumo**. O arquivo é local. Revise o conteúdo antes de compartilhar. Para abrir um ou mais arquivos sem instalar ferramentas, use **Meu PC → Ler resumos**. A página estática `Ler-resumos.html` lê os arquivos escolhidos em memória, sem rede nem armazenamento do navegador. Aceita até 40 arquivos de 512 KiB cada. Ela exibe campos selecionados, evita agrupar jogos diferentes e separa os TXT da versão principal dos relatórios de estabilidade e desempenho da beta. O teste `node tests/leitor.js` verifica os formatos e o tratamento de dados inválidos.

Para análises repetíveis dos perfis 01 a 03, use Python 3.10 ou posterior nesta ramificação.

~~~powershell
python -I -B -X utf8 comparar_resumos.py "primeira.json"
python -I -B -X utf8 comparar_resumos.py "primeira.json" "segunda.json"
python -I -B -X utf8 tests/teste_comparacao.py
~~~

O [comparador](comparar_resumos.py) é uma ferramenta de desenvolvimento disponível no repositório. Ele lê os resultados em `testes`, a GPU, o driver e a versão do painel. Não envia dados pela rede. A leitura aceita um JSON de até 512 KiB. Somente campos validados aparecem na saída.

- Com um arquivo, o comparador mostra as medianas de FPS base, saída, P99 e pausas por minuto. Compara 02 e 03 quando o ampliador é o mesmo. Nessa comparação, o modo de geração de quadros é a variável de interesse.
- Com dois arquivos, a segunda coleta é comparada com a primeira, inclusive entre versões diferentes do painel. O comparador exige a mesma GPU e o mesmo driver, confere os provedores de cada teste e sinaliza queda superior a 5% no FPS base ou aumento superior a 10% no P99. Repita os testes para investigar. O alerta isolado não prova uma regressão.
- O histórico pode repetir um teste de uma partida anterior. Refaça os três antes de exportar a segunda coleta. Confira manualmente se o PC, o horário no jogo, o percurso, os programas em segundo plano e o estado do cache eram equivalentes. O arquivo não identifica o computador, o percurso ou o horário da medição.
- O painel usa as janelas válidas da partida. Para isolar os três trechos cronometrados dos [ensaios](RESULTADOS.md), use `relatorio.py` com o registro e o CSV locais. As duas análises podem retornar números diferentes.

## Licenças e componentes

O [SDL 3.4.20](https://github.com/libsdl-org/SDL/releases/tag/release-3.4.20) é distribuído com a licença zlib em `runtime/sdl3/sdl3-license.txt`. Para obter essa pasta use `scripts/get-runtimes.ps1` do motor na revisão indicada, com `-Components SDL3` e destino `runtime/sdl3`. A leitura automática verifica o SHA-256 da DLL. A instalação com esta versão oferece XInput como alternativa.

O código do motor segue [GPL-3.0-or-later](LICENSE). O cabeçalho do [AMD Anti-Lag 2 SDK](https://github.com/GPUOpen-LibrariesAndSDKs/AntiLag2-SDK/tree/390aa4a8c8655d0ae6e90079db2c85e103a96da3) acompanha a licença do fornecedor. Confira a cópia em `runtime/licenses/AMD-AntiLag2-LICENSE.txt`. Os componentes AMD, NVIDIA, Direct3D e os demais recursos têm suas próprias licenças e avisos incluídos no pacote. A distribuição não inclui os componentes opcionais de renderização neural, Ray Reconstruction ou Frame Warp.

[Voltar ao painel](README.md) · [Formato de mods](MODS.md)

Se compilar o motor em um segundo checkout limpo, confirme que os arquivos coincidem com a base e o patch. Defina `REMASTER_COMPILATION_ROOT` com a pasta real que contém `.larp-root` antes de executar `Empacotar.py`. O empacotador normaliza o caminho de compilação do Cargo na cópia de distribuição e recusa caminhos locais residuais em UTF-8 ou UTF-16.

## Cadência da geração FSR

O seletor em **Perfis** grava `FsrPacing`. Perfis antigos e o modo seguro usam `0`. Com `1`, o lançador envia `REMASTER_FSR_EARLY_PAIR=1` e `REMASTER_FSR_SKIP_MISSED=1` ao motor. Só o apresentador FSR lê os dois controles. A imagem real e o HUD seguem para apresentação quando a interpolação perdeu o prazo. Na retomada de um par recente, a espera solicitada respeita o menor valor entre 2 ms e um oitavo do intervalo estimado de base. O apresentador testa novamente o foco e o prazo. A imagem real do par pode ficar programada para meio intervalo depois da interpolada. Isso pode aumentar a latência.

Em testes locais, `REMASTER_FSR_TRACE=1` inclui `DIMAS_FSR_V1` com contagens agregadas por lote. `retimed` conta somente pares recuperados cuja imagem real também retornou sucesso na apresentação. `avoided` conta interpolações que o motor deixou de solicitar porque já estavam atrasadas. Os dois campos medem ações diferentes. Não some esses contadores à saída. Para a taxa de saída, use `present_fps` e confira a cobertura com `generated`. O resumo normal omite o rastreamento detalhado.

## Conferir a busca de shaders

Mantenha console, driver e modo de preparação iguais. Faça uma passagem com **Reler todos os arquivos** ativado, repita com a caixa desmarcada e faça uma terceira conferência com a releitura ativada. Copie o arquivo `resultados/preparo.txt` para outro nome entre as passagens. Compare `prepared`, `canaries`, `pipelines`, `scan_cache` e `timing`. A versão de linha de comando usa `REMASTER_SCAN_RECHECK=1` para ignorar o índice de busca. Os milissegundos de `shader_worker_ms` e `pipeline_worker_ms` são somas de tempos em tarefas paralelas. Use `wall_ms` para a duração dessa etapa do motor e o relógio do painel para o tempo total.

O índice `runtime/cache/dimas-empty-files-v1.bin` só afeta a descoberta local. A seleção de arquivos respeita o limite do leitor. O mecanismo exige uma leitura completa e estável sem emitir nenhum candidato. O teste de arquivo substituído inclui uma regravação do mesmo tamanho com restauração da última data de escrita.

### Comparar a fila de início

O painel usa `REMASTER_QUAD_HISTORY=1` apenas no carregamento seletivo. O motor conserva os pipelines base, as variações já usadas, as previsões, os efeitos que exigem sincronização e os casos de descarte de geometria. A seleção adia variações especulativas cuja criação pode ocorrer em paralelo. A reprodução estrita, o modo sob demanda, a telemetria de evidências e a espera obrigatória pelas variações desativam o adiamento.

Para reproduzir, use diretórios isolados e o mesmo estado inicial do cache, do progresso e das opções em cada passagem. Alterne seletivo, padrão, padrão e seletivo. Registre `selective`, `deferred_quads`, `their_target_sets`, `shader_misses`, `made_without` e `manifest_skipped`. Compare o tempo até `startup queue drained`, a primeira janela válida em campanha e as primeiras janelas de carga alta, incluindo pausas e descartes. A primeira abertura de cada perfil após a troca de driver ou jogo pode exigir novas traduções.

O resumo `preparoInicial` usa os marcos do início, da consulta do cache e do fim da fila. Omite marcadores incompletos, duplicados ou fora de ordem. Exporta somente contagens e o tempo decorrido. Para conferir os testes de métricas usando um checkout em outro diretório, defina `REMASTER_COMPILATION_ROOT` também antes de executar `teste_metricas.py`.

### Comparar o ritmo do FSR

Em um processo de teste, use `REMASTER_FSR_TRACE=1` para registrar os totais `DIMAS_FSR_V1` por lote. Divida a soma de `delay_us` pela de `pairs` para o atraso médio em microssegundos. Divida a soma de `over2` pela de `pairs` para a fração que ultrapassou 2 ms. Descarte trechos sem pares e lotes fora da campanha ou em segundo plano. A primeira e a última borda do lote podem separar eventos do mesmo par.

A espera curta é padrão. Para comparar com o comportamento anterior use `REMASTER_FSR_TIMING=0` somente no processo do teste e inicie outra partida. Não altere as opções de geração, o driver nem a resolução entre as passagens. Os contadores especiais ficam desligados nas partidas comuns. Veja o [protocolo e os resultados](RESULTADOS.md#ritmo-do-fsr-na-100-rc).

### Perfis de cidade e multiplicador medido

A preferência de imagem FSR é opcional em perfis antigos. Os índices 0, 1 e 2 significam automático, 4 e 3.1. O motor consulta apenas as versões anunciadas para ampliação. A geração usa outro contexto. Em perfis de cidade, a memória precisa permanecer com folga por dois segundos antes de promover texturas próximas de um quarto para metade da resolução. Pressão, sinal inválido ou recusa de alocação suspendem a promoção. O orçamento da placa continua igual.

O relatório precisa de pelo menos cinco intervalos válidos com o mesmo gerador, versão e pedido. Usa contagem de quadros, inclusive intervalos sem extras. O relatório aceita limitação explícita do driver para um pedido múltiplo, mas essa medição continua fora das previsões de um modo sem limitação. Um teto do Streamline só entra com estado de sucesso e pelo menos dois quadros apresentados na leitura. A estimativa de 3× ou 4× nas RTX 30 e 40 fica pendente.

### Resolução nativa e cobertura de amostras

O perfil `nativefull` pede distância, trânsito e pedestres a 100% com texturas completas. O nome descreve o pedido de entrada. O resumo exige que o arquivo da sessão registre esses valores, escala de 1/1, filtro nativo, sem limitador nem geração. Com mods ou mudanças detectadas durante a partida, a sessão fica como personalizada. O perfil `native` da versão 1.0.1 RC continua disponível em **Perfis → Testar leve** com as opções anteriores de Series S.

Em **Guia → Testar nativo**, o painel pede DLAA ou FSR Native AA em 100%, sem geração. Na RTX 4090 e na RTX 5090 de mesa usa Series X em 2560 × 1440. A RTX 3060 usa Series S em 1920 × 1080. Compare a resolução solicitada, o tamanho observado na geometria da cena e o da apresentação. Uma escala 1/1 no INI, por si só, deixa a resolução sem comprovação. Na Radeon, o teste escolhe Series S em 1920 × 1080. A preferência `FsrNativeS` começa em zero e o painel só envia `REMASTER_FSR_NATIVE_S=1` para o perfil S com permissão ativa. O motor exige FSR explícito, escala 1, reserva confirmada e a mesma saída de 1920 × 1080 na criação da imagem. Auto, uma reserva ausente ou uma saída incompatível preservam o limite de Qualidade para FSR. Perfis importados sem a preferência ficam com a opção desligada. A imagem nativa em Series X independe da opção.

- O motor registra `size_source=geometry` quando só há o filtro do jogo. Para DLAA e FSR Native AA, `paired` informa que o desenho da cena e a chamada do filtro concordam sobre os tamanhos. `dispatch` sozinho informa apenas o que o filtro recebeu.
- Cada janela precisa de geometria em pelo menos 90% dos quadros. Com AA nativo, o filtro deve ter sucesso em pelo menos 90% dos ciclos de renderização. Cada ciclo conta no máximo uma vez. Aceitamos uma diferença de até dois entre `aa_periods` e `frames` porque a apresentação pode atravessar as extremidades da janela.
- Tamanhos mistos, escalonamento interno, troca de tecnologia, renderização neural, geração ativa ou dados insuficientes ficam fora do total de 60 nativos. O resumo compara os quadros reais com o tempo medido antes de arredondar. Confira `cargaAlta.meta3060.nativos60`, `escalaNativa` e `resolucaoNativa`. O nome histórico `meta3060` vem das metas de 30 reais e 60 de saída.
- No F4, abra **Vídeo** para comparar a imagem com a saída. Em **Meu PC → Detalhes**, confira quantas janelas pesadas confirmaram a meta. Para analisar intervalos individuais, habilite o registro local antes da partida. Evite capturar vídeo durante a medição.

### Perfil de teste com 12 GB

A opção `-SimularPlaca` nos testes de interface muda a placa exibida pela janela de teste. Já os botões em **Perfis → Simular RTX 3060 · 12 GB** mantêm o adaptador físico e pedem ao motor um orçamento de 12.288 MiB. O orçamento menor do sistema prevalece.

1. Escolha **DLAA · Sem geração**, abra a campanha e faça um percurso em 1080p. Confira o cenário `sim3060`, o modelo real e os campos de memória. `limiteVramMiB` vem do pedido do painel e `limiteConfirmadoMiB` da confirmação do motor no início da partida. `memoriaDeVideo` preserva a leitura do Windows. `memoriaDoMotor` compara o uso com o menor dos dois orçamentos a cada leitura. Sem confirmação, esse último campo fica nulo.
2. Repita a rota com **DLSS + FSR 2×**. Confira `sim3060fg` e os quadros extras. Um pedido de geração não garante que o apresentador entregou esses quadros.
3. Selecione **Recomendado** ao terminar para voltar à gestão automática de memória. Separe os resultados por placa, resolução, versão do driver e cenário. Para medir a RTX 3060, use a placa física.
