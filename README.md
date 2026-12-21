# VODKA Remaster 0.4.1

[Baixar a versão mais recente](https://github.com/skrtt777/VODKA-Remaster/releases/latest)

Baixe o arquivo Remaster da seção Assets. Extraia o ZIP, feche o jogo e o painel e execute **Instalar ou atualizar.cmd**. O instalador reutiliza a pasta padrão e faz backup dos componentes substituídos. Requer o jogo e o VODKA 0.8.1 no computador. Consulte [as instruções](INSTRUCOES.txt).

## Teste na Radeon RX 7600

Comece com **RX 7600 - AMD FG 2x**. O perfil usa 1080p, FSR Qualidade e limite de 40 FPS base. Compare com **RX 7600 - Sem FG** no mesmo percurso. Após cada sessão abra **Resumo RX**. O desempenho em uma RX 7600 física ainda precisa ser medido.

A versão 0.4.1 atualiza o launcher e a distribuição. O motor continua na versão 0.4.0. Os componentes AMD acompanham o instalador com a licença em AMD/LICENSE.md.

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
