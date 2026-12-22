# Dimas Vodka 0.5.10

Antes de abrir a campanha, o painel consulta o driver em PCs com uma única placa NVIDIA identificada. Se houver um pedido de recuperação, ele avisa e pausa a abertura. O motor e os ajustes gráficos permanecem iguais.

[Roteiro da 0.5.6 à 1.0](ROADMAP.md) · [Opções do painel principal](OPCOES.md) · [Guia da beta](https://github.com/skrtt777/VODKA-Remaster/blob/beta/README.md) · [Como testar na RX 7600](https://github.com/skrtt777/VODKA-Remaster/blob/beta/VALIDACAO.md)

## [Baixar Dimas-Vodka.exe para Windows](https://github.com/skrtt777/VODKA-Remaster/releases/latest/download/Dimas-Vodka.exe)

**Um único instalador para AMD e NVIDIA.** Baixe apenas o arquivo acima. A mesma versão inclui AMD FSR, NVIDIA DLSS e geração de quadros para placas compatíveis. Não precisa baixar ZIP, escolher outra edição ou instalar o VODKA 0.8.1.

### Já está instalado?

Feche a campanha e salve os ajustes. Abra **Dimas Vodka**, aguarde a verificação ou clique em **Verificar atualização**. Clique em **Atualizar · 0.5.10** e confirme. Quando aparecer **Coleta de dados de diagnóstico**, leia o aviso e clique em **Abrir painel**. A 0.5.10 mantém a correção do mouse, o motor e o F4 da 0.5.9.

### Direção do mouse

Em **Geral**, deixe **Inverter eixo vertical do mouse** desmarcado para olhar para cima ao mover o mouse para cima. O programa salva ao clicar. Durante a partida, use **F4 → Câmera → Inverter eixo vertical → Não** e aplique. O eixo do controle continua igual.

Na primeira abertura depois desta atualização, o programa corrige o arquivo de controles que ainda estava idêntico ao padrão antigo. Se você personalizou as teclas ou a sensibilidade, ele conserva suas opções. Confira a caixa uma vez em **Geral**.

### Diagnóstico e privacidade

O aviso aparece antes da instalação e na primeira abertura depois de atualizar uma versão anterior. Você pode fechar a janela ou continuar. Para ler o texto de novo, abra **Meu PC → Privacidade**.

- O painel consulta o hardware para sugerir opções e registra informações da partida, desempenho e falhas neste PC. Os arquivos brutos em `resultados`, `jogo.log`, `saida.log` e `painel.log` podem conter caminhos e seu nome de usuário do Windows.
- Em **Geral**, desmarque **Registrar tempos de quadro** para desativar o CSV opcional. Os registros básicos continuam ativos.
- A busca de atualizações ao abrir e a instalação opcional da beta usam o GitHub. O serviço recebe o IP da conexão. O painel não envia os diagnósticos automaticamente.
- Se quiser compartilhar um resumo, abra `Resumo.cmd` na pasta da instalação depois de jogar. Revise o arquivo antes de enviar. Mods de terceiros podem ter outras práticas.

<details>
<summary>Ver o aviso da instalação</summary>

![Coleta de dados de diagnóstico antes da instalação](docs/aviso-instalar.png)

</details>

### Quero testar os novos recursos e mods

1. Na 0.5.10 clique em **Testar beta**. Confirme a instalação. O painel reaproveita seus arquivos e baixa as diferenças. O tamanho varia conforme a versão disponível e o que você já tem no PC.
2. Para começar a partir do seu save, clique em **Sim** quando aparecer a pergunta sobre progresso. Cada versão terá saves independentes a partir dessa cópia. Para começar do zero, clique em **Não**.
3. Abra **Dimas Vodka Beta**. Em **Guia**, clique em **Usar recomendado** e depois em **Jogar campanha**. Quem tem RX 7600 pode começar com **Series S, 1080p, FSR Qualidade e limite de 40 FPS**. Compare a geração 2× só depois de conferir como o jogo roda sem ela.
4. **Dimas Vodka** abre a versão principal. **Dimas Vodka Beta** abre a versão de testes, com perfis, cópias de progresso, diagnóstico, 122 opções e [mods de exemplo](https://github.com/skrtt777/VODKA-Remaster/blob/beta/MODS.md). Cada canal recebe as próprias atualizações pelo painel.

Quem ainda não tem o painel e quer participar dos testes pode [baixar a 1.0.2 do canal beta](https://github.com/skrtt777/VODKA-Remaster/releases/download/v1.0.2-beta/Dimas-Vodka.exe). A validação física da RX 7600 segue pendente. Escolha um instalador. Ambos servem para AMD e NVIDIA.

**Para testar a versão 1.0.2 RC**, clique em **Testar beta**. Quem já usa o Dimas Vodka Beta deve fechar o jogo, salvar os ajustes e clicar em **Verificar atualização**. O tamanho do download depende dos arquivos já instalados. Na primeira abertura, leia o aviso de diagnóstico e clique em **Abrir painel**.

Abra **Guia → Testar nativo** para medir a imagem a 100% e sem geração. A meta é 60 FPS em 1440p na RTX 4090 e em 1080p na RX 7600. Veja as [medições e limitações](https://github.com/skrtt777/VODKA-Remaster/blob/beta/RESULTADOS.md). A simulação de 12 GB verifica configurações e memória. Para medir a velocidade da RTX 3060 é preciso usar a placa física. Em outra partida, selecione **Guia → Cidade com FG 2×** e confira em **F4** os quadros reais e extras.

Para conferir os testes do grupo, peça a cada pessoa que use **Meu PC → Ver prévia → Exportar resumo** na beta. A caixa de hardware só muda o conteúdo do arquivo. O envio do JSON é manual e opcional. Quem usa a 0.5.10 pode gerar um TXT com **Resumo.cmd** na pasta do programa. Para comparar os arquivos, abra **Meu PC → Ler resumos** na beta. A leitura funciona sem internet.

Veja os [testes de FPS na RTX 4090](https://github.com/skrtt777/VODKA-Remaster/blob/beta/RESULTADOS.md) da 0.9.0 Beta. Em 1080p sem geração ou ampliador externo, foram 49,32 FPS no Series S e 44,72 FPS no Series X na mesma cena. Os resultados da Radeon ainda estão em aberto. [Veja os mods ativos no F4](https://github.com/skrtt777/VODKA-Remaster/blob/beta/MODS.md#conferir-os-mods-na-partida).

### Primeira instalação do canal principal

A abertura Night Drive dura 12 segundos e pode ser pulada ou revista. A barra do vídeo é ilustrativa. Você já pode configurar e jogar durante a cena.

#### Como abrir o jogo

1. Feche o jogo e o painel. Abra **Downloads**, dê dois cliques em **Dimas-Vodka.exe**, leia o aviso e clique em **Instalar ou atualizar**.
2. Se ele pedir um arquivo, abra a pasta do jogo, entre em **Game → game** e escolha **game_scarlett_master.exe**.
3. Clique em **Sim** para abrir o painel. Em **Geral → Tecnologia gráfica**, confira a escolha automática. Você pode selecionar **AMD · FSR** ou **NVIDIA · DLSS** e ajustar a geração de quadros.
4. Escolha **Xbox Series S** ou **Xbox Series X** e clique em **Jogar campanha**. Nas próximas vezes abra **Dimas Vodka** na Área de Trabalho.

**Atualização pelo painel** — Quem usa a versão 0.5.4 ou anterior precisa executar o novo instalador uma última vez. A partir da 0.5.5, o painel procura atualizações ao abrir. Quando aparecer **Atualizar** ao lado da versão, salve os ajustes pendentes, feche o jogo e confirme a atualização. O Dimas Vodka baixa só os arquivos diferentes e reabre o painel. Seus saves, mods e preferências salvas são preservados.

Se estiver sem internet, continue usando a versão instalada. Para consultar novamente, clique no botão ao lado da versão.

Os atalhos antigos reconhecidos são arquivados em Backups. Cada tecnologia depende do suporte da placa e do driver. O painel mantém a última seleção salva.

### Personalização

Em **Avançado**, use a busca ou o filtro **Exigem reinício** para preparar a partida. **Salvar** guarda as opções sem abrir o jogo. **F4** abre o painel durante a campanha.

**Meu PC** consulta os componentes localmente. A previsão separa FPS renderizados e o total teórico com geração de quadros. Sem histórico compatível, a simulação tem baixa confiança.

Requer Windows x64 e uma cópia compatível do jogo. O jogo e os saves não estão incluídos. A campanha é local. As mensagens na arte de abertura são ilustrativas. O instalador não é assinado digitalmente. Se o Windows bloquear o arquivo, não desative a proteção.


## Origem e compilação

Fork de [VODKA de skuza](https://github.com/skuza-oss/vodka) baseado no commit da4549a766325faecbd58d7c0b830b1614d2b44b. Para extrair o pacote com os fontes do motor, abra o PowerShell na pasta do instalador e execute .\Dimas-Vodka.exe --fontes. Essa etapa é opcional e exclusiva para desenvolvimento. O código do motor segue a GPL-3.0-or-later. Os componentes de terceiros mantêm suas licenças próprias.

Para montar a atualização de manutenção com o mesmo motor, extraia o pacote com `--fontes` no instalador público da 0.5.6 e use o ZIP resultante como entrada. A ferramenta verifica o SHA-256 da versão de origem. Exemplo em PowerShell com o arquivo no diretório atual.

~~~powershell
.\Compilar-Painel.ps1 -Teste
python -X utf8 Manutencao.py .\Dimas-Vodka-fontes.zip
.\Criar-Facil.ps1 -Pacote .\Enviar\Dimas-Vodka-0.5.10.zip -Teste
.\Criar-Facil.ps1 -Pacote .\Enviar\Dimas-Vodka-0.5.10.zip
~~~

Para testar a atualização e a entrada na beta, extraia o conteúdo do ZIP da versão 0.5.5, 0.5.6 ou 0.5.7 em `anterior`. A pasta `..\beta` precisa do índice assinado e do instalador correspondente da beta. Faça a verificação em uma cópia de desenvolvimento com os índices e executáveis correspondentes. A opção `-Online` usa os arquivos publicados nas etapas de sucesso.

~~~powershell
.\tests\canal.ps1 -Anterior .\anterior -BetaDir ..\beta
~~~

Para recompilar o motor do zero, siga as instruções abaixo. Com Git, Rust MSVC, Windows SDK, Visual Studio Build Tools, Python 3 e o compilador C# do .NET Framework, rode na raiz deste projeto em PowerShell.

~~~powershell
git clone https://github.com/skuza-oss/vodka.git upstream
git -C upstream checkout da4549a766325faecbd58d7c0b830b1614d2b44b
git -C upstream apply ../remaster.patch
New-Item -ItemType Directory -Force motores
.\Recompilar.ps1
& "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /target:winexe /win32icon:logo.ico /out:Painel.exe Painel.cs
~~~

Para empacotar, use os diretórios D3D12, licenses, dlss, streamline e shader-replace de Arquivos/runtime do ZIP e copie Arquivos/AMD para runtime/fsr. Execute python Empacotar.py e depois .\Criar-Facil.ps1 -Pacote .\Enviar\Dimas-Vodka-0.5.10.zip. A opção `-Teste` valida a instalação numa pasta temporária com um marcador local. O teste não precisa de uma cópia do jogo. O comando `.\tests\iniciar-f4.ps1` exercita o início e a saída do F4 usando processos de teste sem janela.

## Publicar uma atualização

O painel consulta o índice assinado em atualizacao.json. Os arquivos são obtidos por intervalos de bytes do executável publicado. A assinatura do índice é independente da assinatura digital do instalador do Windows. O painel verifica o SHA-256 de cada alteração antes da instalação e guarda cópias dos arquivos substituídos em Backups. Para reparar manualmente, execute Dimas-Vodka.exe com a opção --reparar.

1. Atualize os números da versão, incluindo versao.txt, o painel e o instalador. Gere o ZIP e o executável. Teste a instalação.
2. Na conta Windows de publicação, execute .\Assinar-Versao.ps1 -Pacote CAMINHO-DO-ZIP com o ZIP que foi incorporado ao executável. A chave privada de publicação fica no armazenamento CNG dessa conta. Preserve esse perfil. O repositório contém somente a chave pública.
3. Publique o executável como Dimas-Vodka.exe na versão vX.Y.Z. Confirme que o download está disponível antes de enviar o novo atualizacao.json à branch main. Não substitua um executável já publicado. Crie uma nova versão.
