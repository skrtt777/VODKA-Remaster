# Protocolo

## Aplicativo e ponte

Uma linha JSON vai, uma volta. Pedido: `{"do":"join","code":"..."}`. Resposta: `{"ok":true,...}` ou `{"ok":false,"error":"frase para a pessoa"}`.

| Pedido | O que faz |
| --- | --- |
| `hello` | Versão, nome e situação da instalação |
| `state` | Ligação atual, etapas e jogadores |
| `search` | Procura servidores na lista |
| `name`, `look` | Nome e visual do personagem |
| `join`, `leave`, `ready` | Entrar, sair e liberar a partida |
| `create`, `configure`, `close`, `forget` | Servidores do próprio PC |
| `update` | Abre o painel, que baixa e confere a versão |
| `diagnose` | Situação para copiar, sem código nem endereço |

As etapas da conexão vêm do que a sala informou. Não há progresso inventado.

## Lista de servidores

| Escolha do dono | Lista | Como se entra |
| --- | --- | --- |
| Aberto a todos | Aparece | Direto |
| Com código | Aparece com cadeado | Com o código que o dono mandou |
| Fora da lista | Não aparece | Com o código |

No modo **com código**, o anúncio leva nome, vagas, versão e um identificador feito a partir do código por HMAC. Não dá para voltar dele ao código, e o endereço do servidor não vai junto.

O anúncio sai ao abrir, em mudanças e a cada 10 minutos, com teto diário. Ao fechar, o servidor avisa e some da lista na hora. Se o PC cair, ele some sozinho depois de alguns minutos.

## Sala e servidor

Ligação direta por UDP, cifrada, com chave de cada jogador guardada só no PC dele. Senhas da cidade nunca são gravadas nem aparecem em registro: o servidor guarda sal e prova.
