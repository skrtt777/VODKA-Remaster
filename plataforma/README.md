# Dimas Vodka Online

O aplicativo dos servidores: uma janela só para achar, criar e entrar em cidades. Não é um produto da Rockstar Games nem do Cfx.re, e cada jogador precisa ter o próprio jogo.

| Pasta | O que é |
| --- | --- |
| `apps/launcher` | O aplicativo (Tauri 2, React, TypeScript) |
| `docs` | Arquitetura, protocolo, integração com o jogo e limitações |
| `../Ponte.ps1` | O que liga o aplicativo ao Dimas Vodka instalado |
| `Fontes/multiplayer`, dentro do instalador | Servidor dedicado, sala e integração com o jogo |

## Rodar

Precisa de Node 24, Rust e uma instalação do Dimas Vodka.

```
cd apps/launcher
npm ci
npm test
npm run app
```

O executável sai em `src-tauri/target/release/dimas-online.exe`. Coloque ao lado do `Ponte.ps1` da instalação ou deixe que ele procure em `%LOCALAPPDATA%\VODKA-Remaster-Beta`.

Para mexer na tela pelo navegador: `DIMAS_BASE=<pasta da instalação> npm run dev`.

Leia também: [arquitetura](docs/arquitetura.md), [protocolo](docs/protocolo.md), [integração com o jogo](docs/integracao.md) e [estado e limitações](docs/estado.md).
