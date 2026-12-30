# Arquitetura

```
dimas-online.exe (janela)
   │ um comando só: pedir({do, ...}), lista fechada
Ponte.ps1 (uma linha JSON por pedido)
   │ funções do RP.ps1, as mesmas do painel
dimas-sala.exe ── ligação cifrada ── dimas-servidor.exe (mundo, regras, SQLite)
   │ porta local                          │ anúncio cifrado
dimas-rede.asi dentro do jogo          quadro de avisos (lista de servidores)
```

- **O servidor manda.** Dinheiro, itens, carros, contatos, fome e sede são decididos e gravados por ele. O jogo só mostra e pede.
- **Uma lógica só.** O aplicativo e o painel chamam as mesmas funções. Nada de regra repetida na tela.
- **A janela não executa nada por conta própria.** Ela não tem acesso a arquivos nem a comandos: só aos 14 pedidos da ponte.
- **Mods vêm do servidor.** Só ele precisa ser atualizado; quem entra baixa e confere cada arquivo.

## Por que não há uma API central

A lista usa um quadro de avisos público (ntfy.sh), com mensagens curtas. Uma API própria, com contas da plataforma e convites emitidos por ela, precisa de um endereço fixo na internet e de alguém que pague e cuide dele. Enquanto isso não existir, cada servidor guarda as próprias contas.
