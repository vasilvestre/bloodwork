#!/bin/bash
# Makes the five Blood programs of the trial desk in blood/bin. Every version is pinned.
# sanguine-core/ is a copy of the sources, taken on 27 December 2026 with the change for Blood 0.0.23 and the windows of agents (sanguine-core pull request 3).
set -euo pipefail
cd "$(dirname "$0")"; mkdir -p bin
docker build -q -t npc-forge - >/dev/null <<'D'
FROM node:24-trixie-slim
RUN apt-get update && apt-get install -y --no-install-recommends clang lld libclang-rt-19-dev curl git ca-certificates && rm -rf /var/lib/apt/lists/*
RUN curl -fsSL -o /tmp/b.tgz https://github.com/anomalyco/blood/releases/download/v0.0.23/blood-0.0.23-linux-x86_64.tar.gz \
 && echo "22bc7b4896607dfc0d69dab91db54416b94367b81646e77d12054f682866ec9a  /tmp/b.tgz" | sha256sum -c - && mkdir /tc && tar -xzf /tmp/b.tgz -C /tc --no-same-owner && rm /tmp/b.tgz \
 && ln -s "$(find /tc -name blood -type f -perm -u+x | head -1)" /usr/local/bin/blood
D
get() { curl -fsSL -o "$T/$1" "$2"; echo "$3  $T/$1" | sha256sum -c - >/dev/null; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
docker run --rm -v "$PWD/sanguine-core:/src:ro" npc-forge sh -c 'cp -r /src /tmp/w && cd /tmp/w && blood pkg fetch >&2 && blood build core.main -o out >&2 && cat out' > "$T/sanguine-core" & core=$!
docker run --rm -v "$PWD/npc-helper:/src:ro" npc-forge sh -c 'cp -r /src /tmp/w && cd /tmp/w && rm -rf .blood && blood lint --dead >&2 && blood test --asan >&2 && blood build helper.main --release -o out >&2 && cat out' > "$T/npc-helper" & helper=$!
docker run --rm npc-forge sh -c 'curl -fsSL https://codeload.github.com/anomalyco/blood/tar.gz/refs/tags/v0.0.23 | tar -xz -C /tmp && cd /tmp/blood-0.0.23/apps/bjq && blood build bjq.main -o /tmp/out >&2 && cat /tmp/out' > "$T/bjq" & bjq=$!
get bless.tgz https://github.com/hyein-cbio/bless/releases/download/v0.2.1/bless-0.2.1-linux-x86_64.tar.gz 60f551681cffe04ab2d732a19c4e945e794b35c9563b7bfb6dc8fca9f0bb6381
get top.tgz https://github.com/sauryagur/bloodtop/releases/download/v0.5.1/bloodtop-v0.5.1-linux-x86_64.tar.gz 8bd5598ec2a20beaa5e6de90fa8bb7c9e0f13f28ef113ddce672331df86ca938
tar -xzf "$T/bless.tgz" -C "$T" --strip-components=1 --no-same-owner; tar -xzf "$T/top.tgz" -C "$T" --no-same-owner
wait $core; wait $helper; wait $bjq
install -m 755 "$T"/{sanguine-core,npc-helper,bjq,bls,bloodtop} bin/
