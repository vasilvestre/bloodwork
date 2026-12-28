# The Blood programs of the desk, compiled here from pinned sources.
FROM node:24-trixie-slim AS forge
RUN apt-get update && apt-get install -y --no-install-recommends clang lld libclang-rt-19-dev curl git ca-certificates && rm -rf /var/lib/apt/lists/*
RUN curl -fsSL -o /tmp/b.tgz https://github.com/anomalyco/blood/releases/download/v0.0.25/blood-0.0.25-linux-x86_64.tar.gz \
 && echo "0c5e90877eda2a174500dbe02f37b35b0c5e771a7e60919b3eb42cb517fd7e84  /tmp/b.tgz" | sha256sum -c - && mkdir /tc && tar -xzf /tmp/b.tgz -C /tc --no-same-owner && rm /tmp/b.tgz \
 && ln -s "$(find /tc -name blood -type f -perm -u+x | head -1)" /usr/local/bin/blood && mkdir /out
# With --asan, clang lists its own ignore list among the sources, and Blood refuses a file from outside the package.
RUN printf '#!/bin/sh\ncase " $* " in *" -fsanitize=address"*) set -- -fno-sanitize-ignorelist "$@" ;; esac\nexec clang "$@"\n' > /usr/local/bin/blood-cc && chmod 755 /usr/local/bin/blood-cc
ENV BLOOD_CC=/usr/local/bin/blood-cc

FROM forge AS server
RUN git clone -q https://github.com/vasilvestre/sanguine-core /src && cd /src && git checkout -q 43e0c9d52bd0528731967759f8bd25177136095c && blood pkg fetch && blood build core.main -o /out/sanguine-core

FROM forge AS jq
RUN curl -fsSL https://codeload.github.com/anomalyco/blood/tar.gz/refs/tags/v0.0.25 | tar -xz -C /tmp --no-same-owner && cd /tmp/blood-0.0.25/apps/bjq && blood build bjq.main -o /out/jq

FROM forge AS helper
COPY npc-helper /src
RUN cd /src && blood pkg fetch && blood lint --dead && blood test --asan && blood build helper.main --release -o /out/npc-helper

FROM forge AS tools
RUN curl -fsSL -o /tmp/less.tgz https://github.com/hyein-cbio/bless/releases/download/v0.2.1/bless-0.2.1-linux-x86_64.tar.gz && echo "60f551681cffe04ab2d732a19c4e945e794b35c9563b7bfb6dc8fca9f0bb6381  /tmp/less.tgz" | sha256sum -c - \
 && curl -fsSL -o /tmp/top.tgz https://github.com/sauryagur/bloodtop/releases/download/v0.5.1/bloodtop-v0.5.1-linux-x86_64.tar.gz && echo "8bd5598ec2a20beaa5e6de90fa8bb7c9e0f13f28ef113ddce672331df86ca938  /tmp/top.tgz" | sha256sum -c - \
 && mkdir /t && tar -xzf /tmp/less.tgz -C /t --strip-components=1 --no-same-owner && tar -xzf /tmp/top.tgz -C /t --no-same-owner && install -m 755 /t/bls /out/less && install -m 755 /t/bloodtop /out/btop

FROM node:24-trixie-slim
RUN apt-get update && apt-get install -y --no-install-recommends git procps ca-certificates curl fonts-liberation && rm -rf /var/lib/apt/lists/*
RUN npm i -g bun@1.4.2 @opencode/cli@2.6.7 opencode-drive@3.1.0 effect@4.0.1 @context-dot-dev/blood-browser@0.1.6
RUN git clone -q https://github.com/vasilvestre/sanguine /opt/sanguine && cd /opt/sanguine && git checkout -q 88de04aea49e94fe69ef7e874a741cc335bc79c4 && npm ci --omit=dev
# The Rust client, a preview, pinned. It needs opencode 2.6.7 next to it: the one above, instead of its own copy.
RUN curl -fsSL -o /tmp/n.tgz https://github.com/anomalyco/opencode/releases/download/cli-rs-v0.1.0-preview.10/opencode-native-0.1.0-preview.10-x86_64-unknown-linux-gnu.tar.gz \
 && echo "cbc1b2869d1f98fb8db796448d771b05856d8abdedeecbc545ed343d7c0cf284  /tmp/n.tgz" | sha256sum -c - \
 && mkdir /opt/opencode-native && tar -xzf /tmp/n.tgz -C /opt/opencode-native --strip-components=1 --no-same-owner && rm /tmp/n.tgz \
 && /opt/opencode-native/opencode --version && ls -la /opt/opencode-native \
 && ln -sf /usr/local/bin/opencode /opt/opencode-native/opencode && ln -s /opt/opencode-native/opencode-native /usr/local/bin/
RUN useradd -m -u 10001 npc && install -d -o npc /desk \
 && install -d -o npc /home/npc/.config /home/npc/.config/opencode /home/npc/.config/opencode/skills /home/npc/.config/opencode/skills/opencode-drive \
 && curl -fsSL https://raw.githubusercontent.com/anomalyco/opencode-drive/723f67d23fa4d26269e2fcdc72423ce85e7344e2/skills/opencode-drive/SKILL.md -o /home/npc/.config/opencode/skills/opencode-drive/SKILL.md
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
COPY rules.md gate.mjs /opt/npc/
COPY --chmod=755 client employee desk /usr/local/bin/
COPY --from=server /out/ /usr/local/bin/
COPY --from=jq /out/ /usr/local/bin/
COPY --from=tools /out/ /usr/local/bin/
COPY --from=helper /out/ /usr/local/bin/
USER npc
WORKDIR /desk
ENV LANG=C.UTF-8 SHELL=/bin/bash COLORTERM=truecolor NPC_MODEL=opencode/deepseek-v4.1-flash-free NPC_TUI=opencode-native NPC_LANGUAGE=English
CMD ["desk"]
