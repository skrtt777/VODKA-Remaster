# Integração com o jogo

A integração é real, não um simulador: scripts Luau sobre o VISE (MIT) e o `dimas-rede.asi`, dentro do Dimas Vodka.

O aplicativo conhece só quatro coisas do jogo: **preparado**, **liberado para começar**, **aberto** e **fechado**. Quem começa a partida é o `Menu.ps1 -Cidade`, com as opções gráficas que a pessoa já escolheu, sem mostrar o painel.

Para trocar a integração, o que precisa continuar existindo:

- a porta local entre `dimas-sala.exe` e o jogo, com o formato de `rede.rs`;
- os avisos de texto dos scripts para o servidor (`gastei`, `comi`, `apareci` e os demais de `cidade.rs`);
- os arquivos de liberação que o `RP.ps1` lê e escreve.

O `amigo.exe`, usado nos testes, é um jogador sem o jogo: entra, anda e responde pelo mesmo protocolo.

## Mods de servidor

Uma pasta com `fxmanifest.lua` e arquivos `server` e `client`, no estilo do FiveM. O guia fica em `recursos/LEIA-ME.txt`, dentro da pasta do servidor. Scripts do servidor rodam presos: sem arquivos, sem rede, com limite de memória e de tempo.
