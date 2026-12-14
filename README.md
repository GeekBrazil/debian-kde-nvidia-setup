# Debian Trixie Workstation (KDE Plasma + NVIDIA Hybrid)

Guia completo e scripts modulares para transformar uma instalação limpa do **Debian 13 (`trixie`)** com **KDE Plasma (Wayland)** e **GPU híbrida (AMD/Intel + NVIDIA)** em uma estação de trabalho leve, estável e pronta para desenvolvimento, containers, 3D e vídeo.

---

## Sumário

1. [Pacotes base, Docker e ZRAM (`zstd`)](#1-pacotes-base-docker-e-zram-zstd)
2. [Driver Proprietário NVIDIA em Notebooks Híbridos](#2-driver-proprietário-nvidia-em-notebooks-híbridos)
3. [Node.js 22 LTS e Tailscale](#3-nodejs-22-lts-e-tailscale)
4. [Aplicativos Essenciais (Dev, Mídia e Navegadores)](#4-aplicativos-essenciais-dev-mídia-e-navegadores)
5. [Toques Finais no KDE Plasma](#5-toques-finais-no-kde-plasma)
6. [Uso dos scripts modulares](#6-uso-dos-scripts-modulares)
7. [Checklist rápido de validação](#7-checklist-rápido-de-validação)

---

## 1. Pacotes base, Docker e ZRAM com `zstd`

Logo após instalar o sistema, configure a base de linha de comando, o **Docker** e ative **ZRAM** (swap comprimido em memória RAM usando `zstd`, muito mais rápido que swap em disco e com menos desgaste de SSD).

> **Atenção no Debian 13 (`trixie`):** nos repositórios oficiais, o pacote do Compose se chama **`docker-compose`** (e não `docker-compose-v2`).

```bash
sudo apt update && sudo apt install -y \
  git curl zstd jq ffmpeg python3 python3-pip \
  docker.io docker-compose systemd-zram-generator

# Permite usar Docker sem sudo (passa a valer após novo login ou 'newgrp docker')
sudo usermod -aG docker "$USER"

# Configura ZRAM com 50% da RAM, compressão zstd e prioridade acima do swap em disco
printf "[zram0]\nzram-size = ram / 2\ncompression-algorithm = zstd\nswap-priority = 100\n" | sudo tee /etc/systemd/zram-generator.conf

sudo systemctl daemon-reload && sudo systemctl start systemd-zram-setup@zram0.service
sudo swapon --show
```

---

## 2. Driver Proprietário NVIDIA em Notebooks Híbridos

Em notebooks com GPU integrada (AMD Radeon ou Intel) + GPU dedicada (como NVIDIA RTX), o Debian vem por padrão usando apenas `main` e `non-free-firmware`, deixando a placa dedicada no driver genérico `nouveau`. Em sessões **KDE Wayland**, o `nouveau` frequentemente causa telas pretas ou travamentos.

### Habilitar `contrib` e `non-free` + instalar driver e kernel headers

> **Regra crítica:** sempre instale **`linux-headers-amd64`** junto com `nvidia-driver`. Sem os headers do kernel, o DKMS não compila o módulo `nvidia.ko`, o `nouveau` é desativado e a placa dedicada não sobe após o reboot.

```bash
sudo sed -i 's/main non-free-firmware/main contrib non-free non-free-firmware/g' /etc/apt/sources.list
sudo apt update && sudo apt install -y \
  linux-headers-amd64 nvidia-driver firmware-misc-nonfree
```

Reinicie o notebook após a instalação e confirme que o driver subiu:

```bash
lsmod | grep -i nvidia
nvidia-smi
```

### Por que manter o modo híbrido (PRIME Render Offload)?
No modo híbrido, a interface do KDE Plasma, navegadores e editores leves rodam na GPU integrada (usando RAM do sistema):
1. **Economia de bateria e menos aquecimento** no uso cotidiano.
2. **VRAM da GPU dedicada livre** para cargas pesadas como Blender, OBS (NVENC), edição de vídeo ou IA local.
3. **Uso sob demanda:** se algum programa não usar a GPU NVIDIA automaticamente, inicie-o com:
   ```bash
   __NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia nome-do-programa
   ```

---

## 3. Node.js 22 LTS e Tailscale

```bash
# Node.js 22.x LTS (repositório oficial NodeSource)
curl -fsSL https://deb.nodesource.com/setup_22.x | sudo -E bash -
sudo apt install -y nodejs

# Tailscale (rede privada / acesso remoto)
curl -fsSL https://tailscale.com/install.sh | sh
sudo tailscale up
```

*(Para trocar de conta no Tailscale depois: `sudo tailscale logout && sudo tailscale up`.)*

---

## 4. Aplicativos Essenciais (Dev, Mídia e Navegadores)

### Ferramentas via `apt` oficial
```bash
sudo apt install -y rclone gh adb obs-studio blender vlc kdenlive
```

### Google Chrome e Obsidian (últimas versões `.deb` oficiais)
```bash
curl -fsSL -o /tmp/google-chrome.deb https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb

OBSIDIAN_URL=$(curl -s https://api.github.com/repos/obsidianmd/obsidian-releases/releases/latest | jq -r '.assets[] | select(.name | endswith("_amd64.deb")) | .browser_download_url')
curl -fsSL -o /tmp/obsidian.deb "$OBSIDIAN_URL"

sudo apt install -y /tmp/google-chrome.deb /tmp/obsidian.deb
rm -f /tmp/google-chrome.deb /tmp/obsidian.deb
```

### Brave Browser
```bash
curl -fsS https://dl.brave.com/install.sh | sh
```

### Remover navegadores padrão não utilizados (sem afetar o KDE)
```bash
sudo apt-get purge -y firefox-esr firefox-esr-l10n-pt-br konqueror konqueror-data konqueror-doc lynx lynx-common
sudo apt-get autoremove -y
```

---

## 5. Toques Finais no KDE Plasma

- **Ver uso de memória na barra de tarefas:**
  1. Clique com o botão direito na barra de tarefas → **Adicionar Widgets...**
  2. Pesquise por **`Uso de Memória`** (*Memory Usage*) e arraste para perto da bandeja do sistema.
  3. Clique com o botão direito no widget → **Configurar Uso de Memória...** e selecione **Texto apenas** (ou barra/pizza).
- **Padronizar pasta `~/Desktop` em sistemas em português:**
  Em instalações `pt-BR`, o KDE cria `~/Área de trabalho`. Se você usa scripts que esperam `~/Desktop`, altere `XDG_DESKTOP_DIR="$HOME/Desktop"` em `~/.config/user-dirs.dirs`, mova os arquivos e crie um link simbólico:
  ```bash
  mv ~/"Área de trabalho"/* ~/Desktop/ 2>/dev/null || true
  rm -rf ~/"Área de trabalho" && ln -s ~/Desktop ~/"Área de trabalho"
  ```

---

## 6. Uso dos scripts modulares

Você também pode executar cada etapa separadamente usando a pasta `scripts/`:

```bash
bash scripts/01-base-docker-zram.sh
bash scripts/02-nvidia-hybrid.sh    # reinicie ao final
bash scripts/03-node-tailscale.sh
bash scripts/04-apps.sh
```

---

## 7. Checklist rápido de validação

```bash
sudo swapon --show       # confirma /dev/zram0 ativo
nvidia-smi               # confirma GPU NVIDIA e driver carregado
docker --version         # confirma Docker
node -v && npm -v        # confirma Node.js LTS
tailscale status         # confirma conexão na rede privada
```

## Por que manter este projeto no GitHub?

Manter um guia de pós-instalação e scripts de setup versionados no GitHub traz benefícios práticos diretos para quem formata máquinas ou trabalha com infraestrutura:

1. **Reprodutibilidade em qualquer máquina:** após instalar o sistema operacional, basta clonar o repositório (ou rodar `curl` direto da URL *raw*) em vez de procurar comandos soltos em anotações antigas.
2. **Histórico de versões e rollback:** quando uma nova versão do Debian, do kernel ou do driver NVIDIA muda o nome de um pacote (como `docker-compose` no Debian 13), o histórico do Git registra exatamente o que funcionou em cada versão.
3. **Evolução incremental e modular:** você pode começar com um `README.md` simples e ir adicionando scripts por perfil (`dev`, `3d/video`, `lvm-snapshots`) sem quebrar o guia principal.
4. **Documentação viva para comunidade, alunos e portfólio:** serve ao mesmo tempo como referência pública para outros usuários de Debian + KDE + NVIDIA, material de apoio para cursos/artigos e vitrine técnica organizada.
5. **Independência de máquina local:** mesmo que o SSD falhe ou você troque de notebook, seus procedimentos validados continuam acessíveis na nuvem com `git clone`.

---

## Licença

MIT — consulte [LICENSE](LICENSE).
