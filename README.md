# Dimas Vodka 0.5.6

[Roteiro da 0.5.6 à 1.0](ROADMAP.md) · [Validação das opções](OPCOES.md)

## [Baixar Dimas-Vodka.exe para Windows](https://github.com/skrtt777/VODKA-Remaster/releases/latest/download/Dimas-Vodka.exe)

**Um único instalador para AMD e NVIDIA.** Baixe apenas o arquivo acima. A mesma versão inclui AMD FSR, NVIDIA DLSS e geração de quadros para placas compatíveis. Não precisa baixar ZIP, escolher outra edição ou instalar o VODKA 0.8.1.

A abertura Night Drive dura 12 segundos e pode ser pulada ou revista. A barra do vídeo é ilustrativa. Você já pode configurar e jogar durante a cena.

### Como abrir o jogo

1. Feche o jogo e o painel. Abra **Downloads**, dê dois cliques em **Dimas-Vodka.exe** e confirme a instalação.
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

Com Git, Rust MSVC, Windows SDK, Visual Studio Build Tools, Python 3 e o compilador C# do .NET Framework, rode na raiz deste projeto em PowerShell.

~~~powershell
git clone https://github.com/skuza-oss/vodka.git upstream
git -C upstream checkout da4549a766325faecbd58d7c0b830b1614d2b44b
git -C upstream apply ../remaster.patch
New-Item -ItemType Directory -Force motores
.\Recompilar.ps1
& "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /target:winexe /win32icon:logo.ico /out:Painel.exe Painel.cs
~~~

Para empacotar, use os diretórios D3D12, licenses, dlss, streamline e shader-replace de Arquivos/runtime do ZIP e copie Arquivos/AMD para runtime/fsr. Execute python Empacotar.py e depois .\Criar-Facil.ps1 -Pacote .\Enviar\Dimas-Vodka-0.5.6.zip. O teste com -Teste procura o jogo em GTAVI\Game\game e usa uma pasta temporária.

## Publicar uma atualização

O painel consulta o índice assinado em atualizacao.json. Os arquivos são obtidos por intervalos de bytes do executável publicado. A assinatura do índice é independente da assinatura digital do instalador do Windows. O painel verifica o SHA-256 de cada alteração antes da instalação e guarda cópias dos arquivos substituídos em Backups. Para reparar manualmente, execute Dimas-Vodka.exe com a opção --reparar.

1. Atualize os números da versão, incluindo versao.txt, o painel e o instalador. Gere o ZIP e o executável. Teste a instalação.
2. Na conta Windows de publicação, execute .\Assinar-Versao.ps1 -Pacote CAMINHO-DO-ZIP com o ZIP que foi incorporado ao executável. A chave privada de publicação fica no armazenamento CNG dessa conta. Preserve esse perfil. O repositório contém somente a chave pública.
3. Publique o executável como Dimas-Vodka.exe na versão vX.Y.Z. Confirme que o download está disponível antes de enviar o novo atualizacao.json à branch main. Não substitua um executável já publicado. Crie uma nova versão.
