# Dimas Vodka 0.5.3

**Antes de jogar**, escolha a resolução, o console e a tecnologia gráfica em **Geral**. Em **Avançado**, pesquise entre 122 opções adicionais. Use o filtro **Exigem reinício** para configurar esses itens antes de abrir a campanha. A seção experimental inclui ajustes cujo efeito pode variar ou ser inexistente.

**Salvar** grava as opções sem abrir o jogo. **Jogar campanha** também salva. **Recarregar** descarta as mudanças pendentes. O atalho da RX 7600 começa em 1080p, FSR Qualidade e FG 2× e respeita a personalização salva nas próximas aberturas.

**Meu PC** lê localmente as especificações disponíveis no Windows. Nenhum inventário é enviado. FPS reais são a estimativa de quadros renderizados. FPS com FG são o total teórico se a geração funcionar. O painel usa até onze registros locais, considera janelas com pelo menos 3.000 desenhos por quadro e exclui descartes de pipeline. Exibe P20–P80 quando há opções compatíveis. Nas outras configurações simula a carga e aponta a baixa confiança. Sem registros utilizáveis, os fatores de modelo ou memória da GPU são hipóteses aproximadas. A estimativa não garante desempenho e não substitui o teste em partida.

Em Perfil de console, escolha Xbox Series S ou Xbox Series X antes de jogar. A primeira abertura usa Series S. O launcher guarda a escolha ao iniciar a campanha. Os dois perfis usam os mesmos saves. Para trocar, feche o jogo e abra o painel novamente.

O painel 0.5.3 usa o motor Dimas Vodka 0.5.0. A máscara e o fundo se movimentam enquanto o menu está aberto. A barra marca a animação de entrada do painel. Você pode jogar imediatamente ou usar **Pausar animação**. Para rever a abertura, clique em **Animar painel** depois de pausar.

## [Baixar o instalador da RX 7600](https://github.com/skrtt777/VODKA-Remaster/releases/download/v0.5.3/Dimas-Vodka-RX7600.exe)

Para Windows x64. Você precisa ter sua própria cópia compatível do jogo. O instalador já traz o motor, os controles, os shaders de substituição, o Direct3D 12 Agility e o AMD FidelityFX. Não precisa baixar o VODKA 0.8.1. O jogo e os saves ficam fora do pacote.

1. Feche o jogo e o painel. Abra **Downloads** e dê dois cliques em **Dimas-Vodka-RX7600.exe**.
2. Clique em **Sim**. Se ele pedir um arquivo, abra a pasta do jogo, entre em **Game → game**, selecione **game_scarlett_master.exe** e clique em **Abrir**.
3. Quando aparecer **Tudo pronto!**, clique em **Sim**. No menu, clique em **Jogar campanha**.
4. Da próxima vez, use **Dimas Vodka - RX 7600** na Área de Trabalho. Durante a partida, **F4** abre o painel.

A arte do menu é ilustrativa. A campanha é local e não acessa servidores da Rockstar pelo launcher. O desempenho na placa física ainda precisa ser medido. Se o Windows bloquear o arquivo, não desative a proteção. O instalador não tem assinatura digital.

## Outras placas e atualizações

O pacote [Dimas-Vodka-0.5.3.zip](https://github.com/skrtt777/VODKA-Remaster/releases/download/v0.5.3/Dimas-Vodka-0.5.3.zip) também tem o instalador manual e os fontes. Extraia a pasta e execute **Instalar ou atualizar.cmd**. Uma instalação limpa vem com FSR. DLSS depende dos componentes opcionais da NVIDIA, preservados na atualização se já estiverem presentes.

Uma instalação nova começa com uma campanha separada. O instalador mantém os saves, controles e preferências do Dimas Vodka na atualização. Os arquivos substituídos são guardados em Backups na pasta da instalação.

## Origem e compilação

Fork de [VODKA de skuza](https://github.com/skuza-oss/vodka) baseado no commit da4549a766325faecbd58d7c0b830b1614d2b44b. O ZIP de cada release contém os fontes do motor com as alterações aplicadas. O código do motor segue a GPL-3.0-or-later. Os componentes de terceiros mantêm suas licenças próprias.

Com Git, Rust MSVC, Windows SDK, Visual Studio Build Tools, Python 3 e o compilador C# do .NET Framework, rode na raiz deste projeto em PowerShell.

~~~powershell
git clone https://github.com/skuza-oss/vodka.git upstream
git -C upstream checkout da4549a766325faecbd58d7c0b830b1614d2b44b
git -C upstream apply ../remaster.patch
New-Item -ItemType Directory -Force motores
.\Recompilar.ps1
& "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /target:winexe /win32icon:logo.ico /out:Painel.exe Painel.cs
~~~

Para empacotar, use os diretórios D3D12, licenses e shader-replace de Arquivos/runtime do ZIP e copie Arquivos/AMD para runtime/fsr. Execute python Empacotar.py e depois .\Criar-Facil.ps1 -Pacote .\Enviar\Dimas-Vodka-0.5.3.zip. O teste com -Teste procura o jogo em GTAVI\Game\game e usa uma pasta temporária.
