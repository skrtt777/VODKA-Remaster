# VODKA Remaster 0.4.1

## [Baixar o instalador para RX 7600](https://github.com/skrtt777/VODKA-Remaster/releases/download/v0.4.1/Instalar-RX7600.exe)

**Antes de começar**, abra a campanha uma vez pelo VODKA 0.8.1 e depois feche o jogo e o painel. Você precisa ter o jogo e o VODKA no seu PC com Windows 64 bits. O Remaster começa com uma campanha separada.

1. Clique em **Baixar o instalador para RX 7600** acima. É só um arquivo. Não precisa de conta no GitHub.
2. Abra **Downloads** e dê dois cliques em **Instalar-RX7600.exe**. Clique em **Sim** na pergunta sobre instalar ou atualizar.
3. Se aparecer **Tudo pronto!**, clique em **Sim** e depois em **Jogar campanha**. Deixe as opções como estão. O perfil já usa 1080p, FSR Qualidade e geração de quadros AMD 2×.
4. Nas próximas vezes, dê dois cliques em **Jogar RX 7600** na Área de Trabalho.

**Se abrir uma janela pedindo um arquivo**, escolha o nome que ela mostra e clique em **Abrir**.

| Arquivo pedido | Onde procurar |
| --- | --- |
| vodka.exe | Downloads → VODKA-0.8.1 ou a pasta do VODKA que você já usa |
| game_scarlett_master.exe | Pasta do jogo → GTAVI → Game → game |

Se o Windows bloquear o instalador ou se você não encontrar um arquivo, pare e mande uma foto da mensagem para quem te passou o link. Não desative a proteção do Windows. O instalador não é assinado digitalmente.

Para atualizar, feche o jogo e o painel e execute o instalador da [versão mais recente](https://github.com/skrtt777/VODKA-Remaster/releases/latest). Para outras placas, use o ZIP Remaster-0.4.1 e siga as [instruções](INSTRUCOES.txt).

O instalador simplificado usa o mesmo pacote 0.4.1 com motor 0.4.0. O desempenho em uma RX 7600 física ainda precisa ser medido.

## Desenvolvimento no Windows

Use Git, Rust MSVC com o alvo x86_64-pc-windows-msvc, Visual Studio Build Tools, Python 3 e o compilador C# do .NET Framework. Para preparar o motor a partir da base original, execute na raiz deste repositório em PowerShell.

~~~powershell
git clone https://github.com/skuza-oss/vodka.git upstream
git -C upstream checkout da4549a766325faecbd58d7c0b830b1614d2b44b
git -C upstream apply ../remaster.patch
New-Item -ItemType Directory -Force motores
.\Recompilar.ps1
& "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /target:winexe /out:Painel.exe Painel.cs
python teste_metricas.py
~~~

Copie a pasta fsr do VODKA 0.8.1 para runtime\fsr incluindo LICENSE.md e as DLLs AMD de loader, upscaler e framegeneration. Execute python Empacotar.py para gerar o ZIP em Enviar. Ao alterar o motor, atualize também o patch gerado. Atualize versao.txt antes da próxima release. Publique apenas o ZIP validado. O código fonte completo do motor modificado acompanha cada ZIP em Fontes/upstream.

Para gerar o instalador simplificado, execute .\Criar-Facil.ps1 -Pacote caminho-do-zip com o ZIP publicado da versão 0.4.1. O script verifica o SHA-256 antes de compilar.
