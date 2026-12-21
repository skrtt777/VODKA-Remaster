# Mods do Dimas Vodka

[Voltar ao painel](README.md) · [Exemplo de tema](Pacotes/dimas-ciano/1.0.0) · [Exemplo de diagnóstico](Pacotes/dimas-telemetria/1.0.0)

## Usar

1. Feche o jogo. Abra **Mods** e marque o pacote. Desmarque **Sem mods** se necessário.
2. Clique em **Salvar**. Entre na campanha e pressione **F4**. **Ciano noturno** muda as cores. **Diagnóstico de quadros** mostra tecnologias e medições na aba de desempenho.
3. Para ignorar tudo por uma sessão, use **Jogar uma vez sem mods**. A seleção anterior fica guardada.
4. Para trocar de versão use a lista ao lado do nome. Marque **Fixar** para manter a edição atual. Desmarque o mod e salve antes de remover. Uma cópia fica em `Backups\Mods`.

O catálogo em **Ver novidades** consulta o GitHub quando solicitado. A assinatura do índice é verificada antes de aceitar as descrições de download. O tamanho e o SHA-256 do ZIP são conferidos antes da extração. **Instalar ZIP** aceita dados de terceiros sem depender desse catálogo. A verificação do conteúdo local não identifica o autor.

## Conferir os mods na partida

1. Aperte **F4** e escolha **Mods**. No fim da lista, procure **Ativo na sessão** ao lado do tema e do diagnóstico. Use as setas para navegar.
2. Abra **Otimizar**. No rodapé, confira o ampliador, o gerador de quadros, P50, P95, P99 e as resoluções. A barra superior mostra **FPS base** e **FPS saída · motor**. O painel só confirma quadros extras quando o motor os registra.
3. Para fechar, pressione **Esc**. Se o painel indicar reinício, salve o progresso e abra a campanha novamente para conferir.

| Mods ativos | Diagnóstico em Otimizar |
|---|---|
| ![F4 com Tema Ciano e Diagnóstico de quadros ativos](docs/f4-mods.png) | ![F4 com a tecnologia FSR, tempo dos quadros, resolução e Reflex](docs/f4-diagnostico.png) |

Imagens do teste de integração do F4, desenhadas fora da tela com uma campanha local em execução. A máquina tinha RTX 4090 e usava FSR 3.1.6, Series S, 1080p e limite de 40 FPS. Os valores são leituras de um instante. Confira [a metodologia e as limitações dos testes](RESULTADOS.md).

## Criar e compartilhar um tema sem programar

Abra **Mods → Criar tema**, escolha uma cor e salve o ZIP. O painel oferece instalá-lo. Para mudar de tema, primeiro desmarque o tema atual e clique em **Salvar**. No outro computador, use **Instalar ZIP** e escolha o arquivo. O F4 combina a cor escolhida com tons claros e escuros para preservar a leitura do texto.

## Formato de dados v1

O ZIP tem no máximo 128 KiB. Coloque apenas `mod.json` e `dados.json` na raiz, em UTF-8, com no máximo 32 KiB por arquivo. Os exemplos contêm um manifesto completo. Para produzir uma versão própria, copie uma pasta de exemplo, troque o ID e o nome, ajuste a descrição e coloque os dados desejados.

| Campo de `mod.json` | Regra |
|---|---|
| `id` | 3 a 47 caracteres. Começa com letra minúscula. Letras minúsculas, algarismos e hífen interno. Nomes de dispositivos do Windows são reservados. |
| `kind` e `apiVersion` | `data` e o número `1`. |
| `name` e `description` | 2 a 55 caracteres para o nome. Até 300 para a descrição. |
| `version` | Três números separados por pontos. Crie uma nova versão ao alterar o conteúdo. |
| `panel` e `engine` | Cada um define `min` e `max` inclusivos. O painel e o motor usam a mesma versão de distribuição. |
| `dependencies` e `conflicts` | Listas de IDs, até 32 em cada. Sem repetições, referência própria ou ciclos. |
| `order` | Inteiro entre 0 e 999. As dependências vêm primeiro. Depois valem a ordem e o ID. |
| `files` | Uma entrada com `path` igual a `dados.json` e `sha256` calculado sobre os bytes finais. |

Escolha **uma** ação em `dados.json`.

~~~json
{"hudTheme":"#FF3190"}
~~~

Aceita seis dígitos hexadecimais em maiúsculas ou o nome `cyan`. O outro tipo disponível usa `{"diagnostics":true}`. Só um pacote pode controlar cada ação. Novos efeitos exigem implementação no painel e no F4.

Na pasta do projeto, gere o ZIP a partir da sua cópia. O exemplo abaixo supõe que você criou `MeuTema` ao lado da pasta do projeto.

~~~powershell
.\Criar-Catalogo.ps1 -Pasta ..\MeuTema -Destino ..\Prontos
~~~

O comando calcula o SHA-256 de `dados.json` em uma cópia do manifesto, inclui apenas os dois JSON, reabre o ZIP e usa o mesmo validador da instalação. O original fica intacto. Se o pacote com aquele ID e versão já existe com conteúdo diferente, incremente a versão no manifesto. O comando local dispensa a chave de publicação e não altera o catálogo. Importe o ZIP em **Mods → Instalar ZIP**. Teste primeiro com o jogo fechado e confirme o efeito no F4 depois de abrir a partida.

Para incluir o mod aprovado no catálogo, extraia os dois JSON do ZIP validado em `Pacotes\<id>\<versão>` no checkout de desenvolvimento. O manifesto dentro do ZIP contém o hash atualizado.

## Publicação do catálogo

Registre a licença e as alterações no repositório. Execute `.\Criar-Catalogo.ps1`. O gerador recusa a troca de bytes de uma versão publicada. Teste o ZIP localmente, com e sem os outros pacotes, e rode os testes de mods e de temas. Somente o mantenedor assina com `.\Criar-Catalogo.ps1 -Assinar`. A chave privada fica no provedor do Windows. Publique os ZIPs em `Catalogo/` na ramificação `beta` e confira os arquivos hospedados antes de ativar o novo `indice.json`. Preserve as versões anteriores. Os exemplos deste projeto seguem a [licença do repositório](LICENSE).

## Módulos nativos locais

Use **Abrir pasta** apenas para arquivos DLL ou ASI compatíveis que você conhece e confia. Eles executam código dentro do processo e podem causar falhas. Confira o arquivo e confirme a ativação. Qualquer alteração de hash exige nova confirmação. O catálogo de dados recusa esses arquivos. Use cópias separadas do progresso ao testar um mod que possa mudar o jogo salvo.

## Progresso com mods nativos

Na campanha principal, antes de carregar uma DLL ou um ASI, o painel verifica se há uma cópia recente do progresso e guarda uma nova se o conteúdo mudou. Em **Perfis → Progresso da campanha**, crie cópias manuais, selecione uma data e restaure com o jogo fechado. Ao restaurar, o estado substituído é guardado. Os backups locais também podem ser afetados por falha de disco ou por um mod nativo malicioso. Mantenha uma cópia independente e só use código de origem confiável.
