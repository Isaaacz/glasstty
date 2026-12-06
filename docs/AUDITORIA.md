# Auditoria do shell QML (ciclo 3)

Feita em 5/12/2026 sobre `home/.config/quickshell` no commit `d0d7aac`, com
evidência do código e do log do shell rodando (`qs log`). Nada foi alterado
nesta etapa: cada achado diz onde está, o que acontece, o impacto, a correção
proposta, o risco da mudança e como validar.

## Panorama

- **93 arquivos QML, ~25 mil linhas.** Ponto de entrada: `shell.qml`, que
  instancia `TopShell` (barra + notch), Settings, tela de bloqueio, gotas,
  captura, sobreposição de jogo etc. O estado mora em **30 singletons**
  (`ShellState`, `Config`, `Colors`, `Media`, `NotificationCenter`,
  `GameMode`, `Energy`…), o que já é uma boa separação depois da divisão do
  `ShellState`.
- **Desempenho em repouso está bom:** o `qs` usa ~0,7% de CPU e 124 MB, com
  três processos filhos permanentes (`niri msg event-stream`, `sysstats.sh`,
  `udevadm monitor`). Os timers rápidos (relógio a 1 s, mídia a 500 ms)
  só rodam quando há algo a mostrar.
- **O CI já protege bastante:** lint e carregamento de todo o QML,
  instalação, atualização e rollback, atalhos do README.

## Achados, por prioridade

### Alto

**A1. Notificações removidas viram `null` dentro das linhas da lista** ✅ corrigido
- Onde: `ControlPanel.qml:748, 802, 830` (`nrow.n.appName`, `.summary`,
  `.body`) e `NotificationCenter.qml:154` (`notifKey(n)`).
- O que acontece: quando uma notificação é fechada ou expira, por um instante
  a linha ainda existe com `n === null`. O log tem `TypeError: Cannot read
  property 'summary' of null` (e `appName`, `body`) a cada vez.
- Impacto: ruído no log, que esconde erros reais, e a chance de uma linha
  mostrar texto vazio ou errado nessa transição. Já corrigi a mesma classe de
  erro uma vez na linha 743 (`urgency`).
- Proposta: tratar `n` nulo nas propriedades da linha (`n ? n.summary : ""`)
  e pular nulos em `notifHeads` e `notifKey`.
- Risco: baixo (só proteções). Teste: mandar e fechar várias notificações
  seguidas com a Central aberta e conferir que o log não tem `TypeError`.

**A2. A mesma falha nas linhas de app do lançador** ✅ corrigido
- Onde: `LauncherPanel.qml:870, 881, 891` (`appRow.modelData.icon`, `.name`,
  `.comment`).
- O que acontece: `modelData` fica `null` quando a lista de apps muda com o
  lançador aberto (4 ocorrências no log atual).
- Proposta e risco: iguais ao A1. Teste: abrir o lançador, digitar e apagar
  rápido, instalar ou remover um app com ele aberto; log sem `TypeError`.

**A3. Cada face do notch precisa ser registrada em 5 lugares** ✅ corrigido: `ShellState.faces`
- Onde: `ShellState.qml` (o modo, a largura, a altura, a duração do aviso e
  a lista `carasDePanel`), `TopShell.qml` (`panelesConTeclado`) e
  `NotchContent.qml` (a camada).
- O que acontece: cada face nova (nesta sessão: `device`, `gamesum`,
  `profile`, `display`) exigiu editar cinco listas de ternários em três
  arquivos. Esquecer uma dá faces sem altura, sem teclado ou sem o espaço do
  modo ilha, que não quebram nada de forma visível na hora.
- Proposta: uma tabela única, `NotchFaces`, com nome, largura, altura,
  duração, teclado e "é painel", lida por todos esses pontos.
- Risco: médio (mexe no coração do notch). Teste: o `qml-check` no CI e uma
  captura de cada face e painel antes e depois.

### Médio

**M1. Textos visíveis fora da tradução** ✅ corrigido
- Onde: `tools/i18n-check.py` falha hoje: **38 textos visíveis sem
  `I18n.tr`**, como a página de rices (`RicesPage.qml:118, 162, 198`) e as
  dicas dos botões rápidos (`ControlPanel.qml:196-202`), **5 chaves sem
  tradução** e **169 traduções que ninguém usa mais**.
- Impacto: quem usa o glasstty em inglês vê partes em português, e as listas
  de tradução crescem com lixo.
- Proposta: envolver os textos, apagar as entradas mortas e colocar o
  `i18n-check.py` no CI para que não volte.
- Feito: os 38 textos envolvidos (com chaves em espanhol, como o resto),
  as 5 traduções completadas, as 166 entradas mortas apagadas e o
  verificador no CI, para português e inglês. O verificador também passou a
  ler todos os textos dentro de `I18n.tr(...)`: antes ele achava que a
  saudação da Central ("Buenos días"…, num `?:`) não era usada.
- Risco: baixo. Teste: o próprio `i18n-check.py` saindo com 0 e uma olhada
  nos Ajustes em inglês.

**M2. Arquivos grandes demais, com várias responsabilidades**
- Onde: `ControlPanel.qml` (1738 linhas: cinco páginas, perfil, gaveta de
  energia, lista de notificações), `TopShell.qml` (1264),
  `LauncherPanel.qml` (1152) e `NotchContent.qml` (1119, com todas as faces).
- Impacto: mudanças pequenas exigem ler muito contexto, e o risco de um
  conflito ou de uma quebra sem querer cresce.
- Proposta: extrair aos poucos, um componente por vez, começando pelo que
  já é autocontido: `NotifList.qml` e `ProfileCard.qml` saindo da Central, e
  uma face por arquivo saindo do `NotchContent`.
- Risco: médio, por isso uma extração por commit. Teste: o `qml-check` e uma
  captura do pedaço extraído.
- Andamento: `NotifList` e `ProfileCard` saíram da Central (1738 → 1353), e
  seis faces saíram do `NotchContent` (1119 → 429): repouso, hover, OSD,
  pareamento, faixa e notificação. Do `TopShell` saiu o indicador de áreas
  de trabalho (`BarWorkspaces`, 1264 → 853), e do `LauncherPanel` as linhas
  dos quatro modos sobre uma base `LauncherRow` (1152 → 826).

**M3. Um erro de sintaxe em qualquer singleton derruba o shell inteiro** ✅ hook opcional (`tests/pre-commit`)
- Onde: visto no log ao editar o `Energy.qml`. Um erro de sintaxe derrubou
  em cascata os singletons e o `TopShell` ("Type X unavailable"), e a barra
  e o notch sumiram até a correção.
- Impacto: durante edições ao vivo, o desktop fica sem barra. O vigia do IPC
  não ajuda, porque a configuração nem carrega.
- Proposta: o CI já barra isso antes do push. Localmente, um hook opcional
  de `pre-commit` com o `qml-check` (via podman, como o `TESTING.md`
  descreve) pegaria antes do commit.
- Risco: nenhum para quem usa o glasstty (é ferramenta de quem desenvolve).

**M4. A mesma cor translúcida escrita 53 vezes** ✅ corrigido (54, uma estava em três linhas)
- Onde: `Qt.rgba(Colors.accent.r, Colors.accent.g, Colors.accent.b, x)`
  aparece **53 vezes em 22 arquivos**.
- Proposta: `Colors.accentA(x)`, uma função só, e trocar as ocorrências aos
  poucos.
- Risco: baixo. Teste: capturas da Central e dos Ajustes antes e depois.

### Baixo

**B1. Restos do Hyprland e do Arch** ✅ corrigido o que aparecia na tela; os comentários históricos ficam
- Onde: **109 menções a Hyprland em 23 arquivos** (comentários e nomes como
  a nota sobre `HyprlandFocusGrab`) e as propriedades `pacman`,
  `pacmanTip` e `pacmanClass` no `Updates.qml`, que hoje contam
  atualizações do **dnf** e do Flatpak.
- Impacto: confunde quem lê o código pela primeira vez. Ao corrigir, apareceram
  três restos visíveis: **Ajustes › Sobre contava os pacotes com `pacman`**
  (0 no Fedora; agora usa o `rpm`), a descrição "hyprlock" de "Bloquear tela"
  no lançador e a dica da luz noturna citando `hyprsunset` (é o `wlsunset`).
- Proposta: renomear para `updates*` e limpar os comentários que descrevem
  um ambiente que o projeto não suporta mais. Risco: baixo.

**B2. Imports que sobraram da divisão do `ShellState`** ✅ corrigido (114 imports em 17 arquivos)
- Onde: `NotificationCenter.qml` e `Media.qml` importam `Networking`,
  `Bluetooth`, `Pipewire` e `UPower` sem usar nenhum deles.
- Proposta: tirar os imports sem uso de todos os singletons divididos.
  Risco: baixo. Teste: `qml-check`.

**B3. `sysstats.sh` roda sempre, a cada 1,5 s** ✅ amostra completa a cada 6 s quando nada mostra os números
- Onde: `scripts/sysstats.sh`, com uns 12 processos por volta (`sensors`,
  `wpctl`, `awk`…), mesmo com a Central fechada.
- Impacto medido: pequeno (0,1% de CPU). Fica anotado para notebooks mais
  fracos.
- Proposta: um intervalo maior quando nada estiver mostrando esses números.

**B4. `QFSFileEngine::open: No file name specified`** ✅ era a capa remota (ver B5)
- Onde: aparece 2 vezes no log; algum `FileView` recebe um caminho vazio por
  um instante.
- Proposta: localizar a origem (provavelmente um `path` que depende de um
  valor ainda não carregado) e só definir o caminho quando ele existir.

**B5. Capas remotas do Spotify** ✅ a capa é baixada para o cache antes
- Onde: o `colorquantizer` não carrega capas `https://i.scdn.co/...` (log),
  então a cor da mídia não é extraída dessas capas.
- Proposta: baixar a capa para o cache antes de extrair a cor.

## Ordem segura de correção

1. **A1 e A2** (proteções contra nulo): pequenas, sem risco, e limpam o log.
2. **B2 e B1** (imports e nomes): só limpeza.
3. **M1** (traduções) e o `i18n-check.py` no CI.
4. **M4** (`Colors.accentA`), aos poucos.
5. **A3** (tabela única das faces do notch), com capturas antes e depois.
6. **M2** (dividir os arquivos grandes), uma extração por commit.

B3, B4, B5 e M3 podem entrar quando houver tempo, sem depender dos outros.
