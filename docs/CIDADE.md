# Guia da cidade

[Voltar ao início](../README.md)

## Para quem joga

| O que fazer | Como |
|---|---|
| Criar usuário ou entrar | Abre sozinho quando a cidade carrega. A conta vale só naquela cidade |
| Criar o personagem | Abre sozinho na primeira entrada |
| Conversar com todos | **T**, escreva e aperte Enter |
| Pegar ou guardar o celular | **F3** |
| Fazer gestos, sentar ou dançar | **B** |
| Trocar de roupa | Vá a uma loja de roupa e siga o aviso na tela |
| Criar carro, objeto, pessoa ou arma | **F5** |
| Pegar carona | **G** perto do carro de um amigo |
| Mostrar RG ou passaporte | F3 → **Documento** → **Mostrar a alguém**, a até 5 metros |
| Depositar ou sacar | Vá a um caixa eletrônico marcado no mapa e siga o aviso na tela |
| Fazer Pix, ou escolher entre cartão e dinheiro | F3 → **Banco** |
| Ver o seu número ou adicionar um contato | F3 → **Agenda** |
| Malote, favores, fama e Diário de Leonida | F3 → **Corre** |
| Escrever para um contato | F3 → **WhatUp** |
| Guardar, chamar ou consertar um carro | F3 → **Garagem** |
| Trocar papel de parede e toques, ou salvar o jogo | F3 → **Configurações** |
| Ver o mapa ou sair | **Esc**. O jogo continua rodando atrás do menu |
| Matar a sede de graça | Chegue a um bebedouro e siga o aviso na tela |

- **Sair:** no menu do Esc, fecha o jogo na hora. Dinheiro, contatos, carros e roupas já estão no servidor.
- **Malote da vez:** de tempos em tempos um malote com dinheiro aparece na cidade e fica marcado no mapa de todos. Chegue a pé, pegue e leve até a entrega. Quem carrega fica com a mochila nas costas e aparece no mapa dos outros. Depois de 20 segundos, quem chegar perto a pé pode tomá-lo, e cada troca de mãos aumenta o valor. Ele cai se a pessoa for derrubada, sair da cidade ou se teletransportar. O dinheiro da entrega cai na conta do banco.
- **Favores:** peça o que precisar e diga quanto paga. O dinheiro sai da sua conta e fica guardado na cidade até você confirmar. Sem ninguém para aceitar, volta em 3 dias. Recusar um favor feito devolve o dinheiro, mas fica na sua ficha para todos verem.
- **Contatos:** cada pessoa tem um número. Para conversar, os dois precisam estar na mesma cidade e você precisa ter o número da pessoa na Agenda.
- **Fome e sede:** a sede acaba em 60 minutos de jogo e a fome em 90. Só comer ou beber enche as barras, comprado ou achado, e cada gole ou mordida conta. Comprar e não consumir não enche nada. Com a reserva em zero, a saúde cai até certo ponto; comer e beber a devolvem.
- **Roubos:** caixas registradoras, salas das lojas e pedestres funcionam como no jogo, sem nível de procurado. Para assaltar alguém, mire na pessoa e escolha **Roubar**; ela pode entregar, fugir ou reagir. O dinheiro vai para a sua carteira. Dinheiro marcado não entra.
- **Garagem:** crie um carro no F5, sente ao volante, pare e escolha **Guardar este carro**. **Chamar** o traz para a rua mais próxima, com uma marca no mapa. Cabem 10 carros por pessoa.
- Carro destruído volta para a garagem como danificado, e o conserto custa $ 500. Se você sair da cidade, o carro vazio é recolhido depois de 5 minutos.
- A cor e a placa do carro podem mudar quando ele volta. O estado do motor é o mesmo.
- **Roupas:** experimentar é grátis. Cada peça custa de $20 a $360, sai da carteira e fica sua: usar de novo não custa nada. **Só as minhas** mostra o que você já comprou.
- **Banco:** depósito e saque só nos caixas eletrônicos. Em F3 → **Banco**, **Caixas** marca o mais perto no mapa. Com **Cartão**, as compras saem da conta; com **Dinheiro**, da carteira. O Pix sai da conta e chega na hora.
- Ainda não há empregos. Cada pessoa começa com $ 500; quem administra pode usar `dar NOME 500`, e os scripts da cidade também podem pagar.

## Lista de servidores

No aplicativo **Dimas Vodka Online**, ou em **GTA6 RP → Servidores** no painel, aparecem os seus servidores, as cidades em que você já entrou e as que estão na lista. Clique em **Entrar**, ou use um código.

Para entrar, o PC precisa ter um save da campanha: o mundo da cidade carrega a partir dele. Basta jogar até o primeiro salvamento, uma vez.

**Criar servidor** pede nome, vagas, rua e quem pode ver:

- **Com código:** aparece na lista com um cadeado, e só entra quem tiver o código. É o padrão.
- **Aberto a todos:** qualquer pessoa entra direto. Quem entra pode ver o seu endereço de internet.
- **Fora da lista:** ninguém vê; os amigos entram pelo código.

O PC de quem cria fica com o servidor, e ele precisa estar aberto para os outros entrarem. Só um fica aberto por vez em cada PC. **Tirar da lista** não apaga a pasta; **Já tenho uma pasta** traz de volta ou recebe um servidor de outro PC.

## Para quem abre a cidade

Escreva na janela do servidor, ou na conversa do jogo com uma barra na frente (`/hora 21:30`). Na conversa, só administradores podem. Quem joga no mesmo PC do servidor já é administrador.

| Comando | O que faz |
|---|---|
| `jogadores` | Quem está na cidade |
| `hora 21:30`, `clima chuva` | Muda o mundo para todos |
| `avisar TEXTO` | Mostra um aviso a todos |
| `expulsar NOME` | Tira da cidade; a pessoa pode voltar |
| `banir NOME por MOTIVO` | Tira e não deixa voltar |
| `banidos`, `desbanir NOME` | Lista e perdoa |
| `admin NOME` | Dá ou tira a administração |
| `dar NOME 500`, `tirar NOME 500` | Muda o dinheiro, e fica anotado |
| `extrato NOME` | Últimos ganhos e gastos |
| `senha USUARIO NOVA` | Troca a senha de quem esqueceu |
| `ir NOME`, `trazer NOME` | Só no jogo |
| `copia` | Guarda uma cópia agora |
| `restaurar` | Lista as cópias; `restaurar 1` volta para a mais nova e fecha a cidade |
| `codigo`, `sair` | Mostra o código; fecha a cidade |

### Arquivos

Ficam na pasta do servidor, que você escolhe ao criar:

- `servidor.cfg`: nome, vagas (de 1 a 12), duração do dia, clima e `pvp = sim` ou `nao`. Feche e abra o servidor depois de mudar.
  - A rua é do servidor e igual para todos: `carros_andando`, `carros_parados` e `pedestres` valem para cada grupo de jogadores próximos, e `populacao_total` é o teto da cidade inteira (até 400). Cidade nova vem com tudo em 0, ou seja, rua vazia. Para ter movimento, use 28, 14, 26 e 240.
  - `rua = jogadores` volta ao jeito antigo, em que a rua vem do jogo de um dos jogadores.
- `publica` em `servidor.cfg`: `convite` mostra na lista e pede o código, `sim` abre a todos e `nao` deixa fora da lista.
- `cidade.db`: o banco, com jogadores, dinheiro, mensagens, carros e punições. Não abra enquanto a cidade estiver no ar.
- `copias`: cópias automáticas a cada 2 horas e ao abrir.
- `registro.txt`: quem entrou, saiu e o que a administração fez.

- `resources`: os scripts da cidade (veja abaixo).

### Scripts, como no FiveM

Cada pasta dentro de `resources` é um script em Lua: um emprego, uma loja, um evento. O arquivo `LEIA-ME.txt` que aparece nela ensina a criar o seu.

- Na janela do servidor, `scripts` mostra a lista; `ligar NOME`, `desligar NOME` e `recarregar NOME` cuidam de cada um. Quem administra pode usar no chat, com `/` na frente.
- Pasta nova liga sozinha, e salvar um arquivo recarrega o script sem derrubar a cidade.
- O exemplo `tesouro` (caça ao tesouro) vem desligado: escreva `ligar tesouro`.
- Um script travado para sozinho; na terceira vez em um minuto, fica desligado até ser corrigido.
- Os scripts não abrem arquivos nem a internet, mas podem dar e tirar dinheiro da cidade. Use só os de quem você confia.
- Scripts prontos de FiveM precisam de adaptação.

### Mods que chegam sozinhos a quem entra

Só o servidor precisa ser atualizado. Quem entra recebe os mods da cidade antes de o jogo abrir, e da segunda vez baixa apenas o que mudou.

No `fxmanifest.lua` do recurso, diga o que vai para o jogo de cada pessoa:

```lua
client_scripts { 'client.lua' }
files { 'imagens/*.png', 'util.lua' }
```

- `client_scripts` roda no jogo, em Luau, com as funções do VISE. `shared_scripts` roda no servidor e no jogo.
- Um `.lua` em `files` vira módulo: no recurso `loja`, `util.lua` é usado com `require("cid_loja__util")`.
- Imagens, sons e dados ficam em `cid_loja/`, com o mesmo caminho: `cid_loja/imagens/logo.png`.
- Aceita `.lua`, `.luau`, `.png`, `.jpg`, `.json`, `.txt`, `.csv`, `.wav`, `.ogg` e `.mp3`. Use nomes sem acento nem espaço. Até 64 MB por arquivo e 256 MB por cidade.
- Programas nunca vêm de um servidor. Se a cidade estiver numa versão mais nova do Dimas Vodka, o painel de quem entra busca a versão oficial, confere a assinatura, se atualiza e volta para a cidade.
- Uma mudança nos mods chega a quem já está jogando na próxima vez que entrar.
- `entrega_kb_por_segundo` em `servidor.cfg` limita quanto da sua internet os downloads usam (2000 é o normal).
- Os mods rodam no jogo de quem entra. Entre só em cidades de quem você confia.

Para levar a cidade para outro PC, feche o servidor, copie a pasta inteira e use **Criar servidor → Já tenho uma pasta**.
