# Guia da cidade

[Voltar ao início](../README.md)

## Para quem joga

| O que fazer | Como |
|---|---|
| Criar o personagem | Abre sozinho na primeira entrada |
| Conversar com todos | **T**, escreva e aperte Enter |
| Abrir o painel | **F3** |
| Fazer gestos, sentar ou dançar | **B** |
| Trocar de roupa | Vá a uma loja de roupa marcada no mapa e siga o aviso na tela |
| Criar carro, objeto, pessoa ou arma | **F5** |
| Pegar carona | **G** perto do carro de um amigo |
| Pagar, cobrar ou convidar para o grupo | F3 → **Cidade** → escolha a pessoa |
| Responder convite ou cobrança | **Y** aceita, **N** recusa |
| Render-se | F3 → **Cidade**. Aparece “(rendido)” no seu nome |
| Comprar, tirar ou guardar um carro | F3 → **Garagem** |
| Escolher emprego e começar o turno | F3 → **Trabalho** |

- **Entregador:** pegue o pacote e entregue no lugar marcado. Em grupo, quem estiver junto também recebe.
- **Policial:** chegue perto de quem está procurado ou se rendeu para algemar. Depois de algemado, dá para prender.
- **Paramédico:** chegue perto de quem está ferido para atender.
- **Mecânico:** conserta o carro de outro jogador que estiver perto.
- **Taxista:** combine a corrida pela conversa e use **Cobrar** no fim.
- **Roupas:** experimentar é grátis. Cada peça custa de $20 a $360, sai da carteira e fica sua: usar de novo não custa nada. **Só as minhas** mostra o que você já comprou.
- Só o turno aberto paga salário.
- Guarde dinheiro no **banco**: se a polícia do próprio jogo prender você, ela leva o que está na carteira.
- Se o carro da garagem sumir ou for destruído, use **Guardar**. O seguro o devolve e a conta vai para **Contas**.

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
| `soltar NOME` | Tira da cadeia |
| `ir NOME`, `trazer NOME`, `cadeia` | Só no jogo. `cadeia` faz do seu lugar a nova cadeia |
| `copia` | Guarda uma cópia agora |
| `restaurar` | Lista as cópias; `restaurar 1` volta para a mais nova e fecha a cidade |
| `codigo`, `sair` | Mostra o código; fecha a cidade |

### Arquivos

Ficam na pasta do servidor, que você escolhe em **Mudar pasta**:

- `servidor.cfg`: nome, vagas (de 1 a 12), duração do dia, clima e `pvp = sim` ou `nao`. Feche e abra o servidor depois de mudar.
  - A rua é do servidor e igual para todos: `carros_andando`, `carros_parados` e `pedestres` valem para cada grupo de jogadores próximos, e `populacao_total` é o teto da cidade inteira (até 128). Cidade nova vem com tudo em 0, ou seja, rua vazia. Para ter movimento, use 12, 8, 12 e 96.
  - `rua = jogadores` volta ao jeito antigo, em que a rua vem do jogo de um dos jogadores.
- `cidade.db`: o banco, com jogadores, dinheiro, carros e punições. Não abra enquanto a cidade estiver no ar.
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
- Eles rodam só no servidor. Scripts prontos de FiveM precisam de adaptação.

Para levar a cidade para outro PC, feche o servidor e copie a pasta inteira.
