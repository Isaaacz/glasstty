# Modo jogo

Liga sozinho quando um jogo da Steam abre (ou "Modo jogo" no launcher, ou `qs ipc call gamemode toggle`).
Com o modo ligado e um jogo rodando, a barra mostra FPS, CPU, GPU e temperatura ao lado da bateria.
Com o modo desligado, nada é lido.

## De onde vêm os números

Só o processo do jogo sabe o próprio FPS, então quem mede é o **MangoHud**.
O overlay dele é desenhado **totalmente transparente** (`alpha=0.0`, `background_alpha=0.0`), e ele grava
um CSV a cada 500 ms em `~/.var/app/com.valvesoftware.Steam/cache/mangohud/`.
`quickshell/scripts/gamestats.sh` lê o arquivo mais recente. Se o arquivo ficar 3 s sem receber dados, o jogo acabou.

Não use `no_display` para esconder o overlay: ele também para o log, e aí a barra nunca recebe números.
Para ver o overlay por cima do jogo, ponha `alpha=1.0` e `background_alpha=0.45` no template.

## Configuração (uma vez, Steam Flatpak)

Vale para todos os jogos **Vulkan**, sem opção de inicialização por jogo:

```bash
flatpak install --user flathub org.freedesktop.Platform.VulkanLayer.MangoHud//26.08
flatpak override --user com.valvesoftware.Steam \
  --filesystem=xdg-cache/wal:ro \
  --env=MANGOHUD=1 \
  --env=MANGOHUD_CONFIGFILE=$HOME/.cache/wal/colors-mangohud.conf
```

- `MANGOHUD=1` cobre os jogos Vulkan: a maioria dos jogos de Windows no Proton (DXVK/VKD3D) e os jogos Vulkan nativos.
- Jogos **OpenGL** precisam do MangoHud como wrapper na opção de inicialização
  (`/usr/lib/extensions/vulkan/MangoHud/bin/mangohud %command%`). Isso é automático:
  `glasstty/scripts/steam-mangohud.py` coloca essa opção em todo jogo instalado que **ainda
  não tem nenhuma** (as ferramentas da Steam, como Proton e os runtimes, ficam de fora; o
  wrapper não atrapalha jogos Vulkan). Ele só mexe com a Steam **fechada**, porque ela
  regrava o `localconfig.vdf` ao sair, e guarda os três últimos backups ao lado dele
  (`localconfig.vdf.bak-glasstty-*`). Roda no login (niri) e uns 20 s depois que a última
  janela da Steam fecha. Para tirar um jogo, dê a ele qualquer opção sua (`%command%` basta);
  para desligar tudo, Ajustes › Sistema › "FPS em todos os jogos". Para ver o que ele faria:
  `~/.config/glasstty/scripts/steam-mangohud.py --dry-run`.
- Se algum jogo quebrar com o MangoHud, ponha o appid dele na lista `SKIP` do próprio script
  (ou dê a ele `%command%`): o script nunca põe a opção nesses jogos e tira a que ele mesmo
  tinha posto. Hoje a lista está vazia.
- **Não** coloque o `LD_PRELOAD` do shim como variável global no override: ele trava o
  `steam-runtime-launch-client` a 100% de CPU e nenhum jogo abre (testado em 22/11/2026).
- A Steam e o `steamwebhelper` estão na lista de exceções embutida do MangoHud e não são afetados.
- A config vem do template do pywal `wal/templates/colors-mangohud.conf`, que acompanha as cores do wallpaper.

Troque `26.08` pelo branch do runtime da Steam: `flatpak info --user com.valvesoftware.Steam | grep Runtime`.
Reinicie a Steam depois de mudar o override.

Para desfazer: `flatpak override --user --reset com.valvesoftware.Steam`.
