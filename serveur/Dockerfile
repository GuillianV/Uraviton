# The image of the team and of the small web site: Claude Code, Godot with its web export, a phone browser to check the result, Blender for the 3D models.
FROM node:22-slim AS claude
RUN npm install -g @anthropic-ai/claude-code@2.1.358 && cp -L "$(command -v claude)" /claude && /claude --version

FROM debian:trixie-slim AS godot
ARG GODOT=4.8-stable
RUN apt-get update && apt-get install -y --no-install-recommends curl ca-certificates unzip
ADD https://github.com/godotengine/godot/releases/download/${GODOT}/SHA512-SUMS.txt /t/
WORKDIR /t
RUN curl -fsSLO https://github.com/godotengine/godot/releases/download/${GODOT}/Godot_v${GODOT}_linux.x86_64.zip \
 && curl -fsSLO https://github.com/godotengine/godot/releases/download/${GODOT}/Godot_v${GODOT}_export_templates.tpz \
 && grep -E "Godot_v${GODOT}_(linux.x86_64.zip|export_templates.tpz)$" SHA512-SUMS.txt | sha512sum -c - \
 && unzip -q Godot_v${GODOT}_linux.x86_64.zip && mv Godot_v${GODOT}_linux.x86_64 /godot \
 && unzip -q Godot_v${GODOT}_export_templates.tpz 'templates/web_nothreads_*' templates/version.txt \
 && mkdir -p "/modeles/$(cat templates/version.txt)" && mv templates/* "/modeles/$(cat templates/version.txt)/"

# Same family as the Blender of the user (4.2), so that their files and scripts give the same thing here.
FROM debian:trixie-slim AS blender
ARG BLENDER=4.2.23
RUN apt-get update && apt-get install -y --no-install-recommends curl ca-certificates xz-utils
WORKDIR /t
RUN curl -fsSLO https://download.blender.org/release/Blender4.2/blender-${BLENDER}-linux-x64.tar.xz \
 && curl -fsSL https://download.blender.org/release/Blender4.2/blender-${BLENDER}.sha256 | grep linux-x64 | sha256sum -c - \
 && mkdir /blender && tar xf blender-${BLENDER}-linux-x64.tar.xz -C /blender --strip-components=1

FROM python:3.13-slim-trixie
RUN apt-get update && apt-get install -y --no-install-recommends \
      git tmux procps ripgrep ca-certificates curl tzdata \
      xvfb xauth libgl1 libgl1-mesa-dri libegl1 libxcursor1 libxinerama1 libxrandr2 libxi6 libxkbcommon0 libfontconfig1 libasound2t64 \
      libxxf86vm1 libxfixes3 libsm6 libice6 libxrender1 \
      chromium fonts-dejavu-core ffmpeg \
 && rm -rf /var/lib/apt/lists/* \
 && pip install --no-cache-dir playwright==1.* pillow numpy \
 && useradd -u 1001 -m ia
COPY --from=claude /claude /usr/local/bin/claude
COPY --from=godot /godot /usr/local/bin/godot
COPY --from=blender /blender /opt/blender
RUN ln -s /opt/blender/blender /usr/local/bin/blender
COPY --from=godot --chown=1001:1001 /modeles /home/ia/.local/share/godot/export_templates
RUN chown -R 1001:1001 /home/ia/.local
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 LANG=C.UTF-8 DISABLE_AUTOUPDATER=1 HOME=/home/ia
USER 1001
