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
- `cidade.db`: o banco, com jogadores, dinheiro, carros e punições. Não abra enquanto a cidade estiver no ar.
- `copias`: cópias automáticas a cada 2 horas e ao abrir.
- `registro.txt`: quem entrou, saiu e o que a administração fez.

Para levar a cidade para outro PC, feche o servidor e copie a pasta inteira.
