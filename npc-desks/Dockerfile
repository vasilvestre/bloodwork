FROM node:24-trixie-slim
RUN apt-get update && apt-get install -y --no-install-recommends git procps ca-certificates curl jq less fonts-liberation && rm -rf /var/lib/apt/lists/*
RUN npm i -g bun@1.4.2 @opencode/cli@2.6.7 opencode-drive@3.1.0 effect@4.0.1 @context-dot-dev/blood-browser@0.1.6
# The patch waits for its place in Sanguine: no empty windows, and one mission at a time on screen.
COPY sanguine.patch /opt/
RUN git clone -q https://github.com/vasilvestre/sanguine /opt/sanguine && cd /opt/sanguine && git checkout -q 223f91e32977b481a6857f95fbdf9ea2e5cbf5d1 && git apply /opt/sanguine.patch && npm ci --omit=dev
# The Rust client, a preview, pinned. It needs opencode 2.6.7 next to it: the one above, instead of its own copy.
RUN curl -fsSL -o /tmp/n.tgz https://github.com/anomalyco/opencode/releases/download/cli-rs-v0.1.0-preview.10/opencode-native-0.1.0-preview.10-x86_64-unknown-linux-gnu.tar.gz \
 && echo "cbc1b2869d1f98fb8db796448d771b05856d8abdedeecbc545ed343d7c0cf284  /tmp/n.tgz" | sha256sum -c - \
 && mkdir /opt/opencode-native && tar -xzf /tmp/n.tgz -C /opt/opencode-native --strip-components=1 --no-same-owner && rm /tmp/n.tgz \
 && /opt/opencode-native/opencode --version && ls -la /opt/opencode-native \
 && ln -sf /usr/local/bin/opencode /opt/opencode-native/opencode && ln -s /opt/opencode-native/opencode-native /usr/local/bin/
RUN useradd -m -u 10001 npc && install -d -o npc /desk \
 && install -d -o npc /home/npc/.config /home/npc/.config/opencode /home/npc/.config/opencode/skills /home/npc/.config/opencode/skills/opencode-drive \
 && curl -fsSL https://raw.githubusercontent.com/anomalyco/opencode-drive/723f67d23fa4d26269e2fcdc72423ce85e7344e2/skills/opencode-drive/SKILL.md -o /home/npc/.config/opencode/skills/opencode-drive/SKILL.md
RUN apt-get update && apt-get install -y --no-install-recommends btop && rm -rf /var/lib/apt/lists/*
# Throwaway packages: see try. /nix belongs to the employee, and is erased with the desk.
RUN apt-get update && apt-get install -y --no-install-recommends xz-utils && install -d -o npc /nix && mkdir -p /etc/nix \
 && printf '%s\n' 'experimental-features = nix-command flakes' 'max-jobs = 0' 'sandbox = false' 'substituters = https://cache.nixos.org' 'flake-registry =' 'warn-dirty = false' > /etc/nix/nix.conf \
 && curl -fsSL -o /tmp/nix.txz https://releases.nixos.org/nix/nix-2.36.1/nix-2.36.1-x86_64-linux.tar.xz && echo "f2e2db957cdd61d1553e1080e984044413cf46c714ce06ba2e2cc9b84297e678  /tmp/nix.txz" | sha256sum -c - \
 && su npc -c 'set -e; mkdir /tmp/n && tar -xJf /tmp/nix.txz -C /tmp/n --strip-components=1 && mkdir -p /nix/store /nix/var/nix/gcroots && cp -a /tmp/n/store/* /nix/store/ && N=$(ls -d /nix/store/*-nix-2.36.1) && $N/bin/nix-store --load-db < /tmp/n/.reginfo && ln -s $N /nix/var/nix/gcroots/nix' \
 && ln -s /nix/var/nix/gcroots/nix/bin/nix /usr/local/bin/nix && apt-get purge -y xz-utils && rm -rf /tmp/n /tmp/nix.txz /var/lib/apt/lists/* && su npc -c 'nix --version'
COPY opencode.jsonc /home/npc/.config/opencode/opencode.jsonc
COPY --chmod=755 try /usr/local/bin/
# The package list is unpacked once here: it takes a minute, too long for a first use.
RUN su npc -c 'try hello -- hello && try --forget >/dev/null 2>&1' && du -sh /nix /home/npc/.cache/nix
COPY rules.md gate.mjs events.mjs waker.mjs viewer.mjs /opt/npc/
COPY --chmod=755 client employee mission desk npc-helper /usr/local/bin/
USER npc
WORKDIR /desk
ENV LANG=C.UTF-8 SHELL=/bin/bash COLORTERM=truecolor NPC_MODEL=opencode/deepseek-v4.1-flash-free NPC_TUI=opencode-native NPC_LANGUAGE=English
CMD ["desk"]
