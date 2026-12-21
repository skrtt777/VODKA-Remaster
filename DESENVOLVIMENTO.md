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
.\Recompilar.ps1
.\Compilar-Painel.ps1 -Teste
~~~

Para obter a cópia completa dos fontes da versão baixada, use `.\Dimas-Vodka.exe --fontes`. O ZIP inclui o subdiretório `Fontes/upstream` com as alterações já aplicadas. Para reconstruir o motor a partir dele, rode `Recompilar.ps1` na pasta `Fontes`. Para o painel use o checkout da versão com `logo.ico`, `Padrao` e `opcoes.json`.

O identificador de cada compilação é único. A chave do conjunto de shaders desta versão é `f7ddeb45223fe888`. O instalador não leva caches prontos. Os cálculos de desempenho precisam de preparação e repetição a quente no hardware real.

## Testar

Em uma máquina sem partida em curso, rode as verificações na pasta do projeto. As janelas de teste usam diretórios descartáveis. O teste de abertura usa uma cópia local do vídeo e simula a ausência de rede. A gravação de referências visuais com `-Capturas` é opcional. Os trechos `interface.ps1` e `janela.ps1` são chamados pelos testes que montam a instalação descartável.

~~~powershell
python -I -B -X utf8 auditar_opcoes.py --upstream upstream --conferir-matriz
python -B -X utf8 teste_metricas.py
.\tests\progresso.ps1
.\tests\recuperacao.ps1
.\tests\inicio.ps1
.\tests\graficos.ps1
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
foreach($caso in 'video','sem-video','corrompido','pausado'){
    powershell.exe -NoProfile -STA -File .\tests\abertura.ps1 -Caso $caso
    if($LASTEXITCODE){throw "Falha no teste de abertura $caso"}
}
~~~

Os testes de lógica não substituem os [ensaios físicos](VALIDACAO.md). Asserções de suporte dependem da tecnologia efetiva e do log do dispositivo.

## Montar o instalador

Use `Arquivos/runtime` do ZIP obtido com `--fontes` como origem de `runtime`. Copie `Arquivos/AMD` para `runtime/fsr`. Mantenha as pastas `D3D12`, `licenses`, `dlss`, `sdl3`, `streamline` e `shader-replace`. A montagem espera a base Git do motor com o patch aplicado e verifica o conjunto de arquivos. O processo de compilação não usa saves ou arquivos do jogo. O teste completo do instalador requer uma instalação local compatível que possa ser encontrada automaticamente.

~~~powershell
python -X utf8 Empacotar.py
.\Criar-Facil.ps1 -Pacote .\Enviar\Dimas-Vodka-0.9.2.zip -Teste
.\Criar-Facil.ps1 -Pacote .\Enviar\Dimas-Vodka-0.9.2.zip
~~~

O instalador de teste usa um arquivo de marcação local no lugar do jogo. A abertura do F4 tem um ensaio com processos descartáveis e sem janela. Para a partida, o F4 confirma que o processo corresponde ao motor da sua própria instalação com [QueryFullProcessImageNameW](https://learn.microsoft.com/en-us/windows/win32/api/winbase/nf-winbase-queryfullprocessimagenamew). Isso evita depender de [MainModule](https://learn.microsoft.com/en-us/dotnet/api/system.diagnostics.process.mainmodule?view=netframework-4.8.1) durante o carregamento.

Se o motor, `runtime` e `motores` estiverem em outra raiz, defina `REMASTER_BUILD` para essa pasta. O ZIP sairá em `Enviar` nessa raiz.

## Atualização incremental

A versão publicada é numérica dentro do aplicativo. A beta usa a tag `v0.9.2-beta`, com o arquivo `Dimas-Vodka.exe`. O índice da ramificação `beta` contém os intervalos comprimidos e hashes dos arquivos de programa e de `Instalar.ps1`. A 0.5.7 valida o índice, reaproveita arquivos idênticos e baixa as diferenças. O instalador verificado recebe `-SomenteNova` e não altera uma beta já instalada. O canal `main` continua separado. Os perfis, mods locais, controles, saves e caches não entram no índice.

O mantenedor gera o índice com `Assinar-Versao.ps1 -Pacote` usando a chave não exportável instalada. Confira a identidade pública e o arquivo da versão antes de publicar o índice. Para a simulação de atualização, mantenha o EXE, o índice e o código da mesma compilação no diretório de trabalho. Use `.\tests\atualizacao.ps1 -Anterior CAMINHO` com o pacote anterior extraído e `-Online` após publicar. O teste usa arquivos pessoais fictícios.

Para reproduzir só a navegação e os textos da RX 7600, use `.\tests\painel.ps1 -SimularPlaca "AMD Radeon RX 7600" -Capturas`. A mesma opção aceita `NVIDIA GeForce RTX 3060`, `NVIDIA GeForce RTX 4090` e `NVIDIA GeForce RTX 5090`. As simulações verificam o formulário sem testar o hardware.

Para testar o canal da 0.5.7 com esta versão, veja [as instruções de manutenção](https://github.com/skrtt777/VODKA-Remaster/tree/main#origem-e-compilação). Com o catálogo da versão publicado, `.\tests\catalogo-online.ps1` verifica a assinatura do índice hospedado no GitHub, baixa as duas amostras em uma pasta temporária e confere a instalação. Nenhum mod é ativado no perfil local.

## Ler um resumo de teste da RX 7600

O jogador só precisa do painel. Em **Perfis**, execute os testes 01, 02 e 03. Depois use **Meu PC → Exportar resumo**. O arquivo é local. Revise o conteúdo antes de compartilhar. Para analisar um resumo recebido, use Python 3.10 ou posterior nesta ramificação.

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

## Conferir a busca de shaders

Mantenha console, driver e modo de preparação iguais. Faça uma passagem com **Reler todos os arquivos** ativado, repita com a caixa desmarcada e faça uma terceira conferência com a releitura ativada. Copie o arquivo `resultados/preparo.txt` para outro nome entre as passagens. Compare `prepared`, `canaries`, `pipelines`, `scan_cache` e `timing`. A versão de linha de comando usa `REMASTER_SCAN_RECHECK=1` para ignorar o índice de busca. Os milissegundos de `shader_worker_ms` e `pipeline_worker_ms` são somas de tempos em tarefas paralelas. Use `wall_ms` para a duração dessa etapa do motor e o relógio do painel para o tempo total.

O índice `runtime/cache/dimas-empty-files-v1.bin` só afeta a descoberta local. A seleção de arquivos respeita o limite do leitor. O mecanismo exige uma leitura completa e estável sem emitir nenhum candidato. O teste de arquivo substituído inclui uma regravação do mesmo tamanho com restauração da última data de escrita.
