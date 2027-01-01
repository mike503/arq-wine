# Wine on a browser-accessible desktop. The image holds open-source parts only:
# Microsoft .NET 4.8 and Arq are downloaded by the container on its first start.
FROM docker.io/jlesage/baseimage-gui:debian-13-v4.15.4

ARG VERSION=dev
ARG WINETRICKS_COMMIT=08304e81f9ac9a83c552a6bd78689040d174bf95
ENV WINEDEBUG=-all

# /var/log links into /config, which is missing at build time; systemd (pulled in
# by Wine's recommends) fails to configure without it.
RUN mkdir -p "$(readlink -m /var/log)" && \
    export DEBIAN_FRONTEND=noninteractive && \
    dpkg --add-architecture i386 && apt-get update && \
    apt-get install -y --no-install-recommends ca-certificates curl && \
    install -dm755 /etc/apt/keyrings && \
    curl -fsSL https://dl.winehq.org/wine-builds/winehq.key -o /etc/apt/keyrings/winehq-archive.key && \
    curl -fsSL https://dl.winehq.org/wine-builds/debian/dists/trixie/winehq-trixie.sources -o /etc/apt/sources.list.d/winehq.sources && \
    apt-get update && apt-get install -y --install-recommends winehq-stable && \
    apt-get install -y --no-install-recommends cabextract unzip 7zip && \
    curl -fsSL "https://raw.githubusercontent.com/Winetricks/winetricks/${WINETRICKS_COMMIT}/src/winetricks" -o /usr/local/bin/winetricks && \
    chmod +x /usr/local/bin/winetricks && apt-get clean && rm -rf /var/lib/apt/lists/*

# Gecko renders HTML in Windows programs; without it Wine prompts to download it.
# The first start installs it into the prefix from here.
RUN install -dm755 /opt/wine-stable/share/wine/gecko && cd /opt/wine-stable/share/wine/gecko && \
    for a in x86:26cecc47706b091908f7f814bddb074c61beb8063318e9efc5a7f789857793d6 \
             x86_64:e590b7d988a32d6aa4cf1d8aa3aa3d33766fdd4cf4c89c2dcc2095ecb28d066f; do \
        f=wine-gecko-2.47.4-${a%%:*}.msi && \
        curl -fsSLO "https://dl.winehq.org/wine/wine-gecko/2.47.4/$f" && \
        echo "${a#*:}  $f" | sha256sum -c - || exit 1; \
    done

COPY hostfix.cs /defaults/hostfix.cs
COPY rootfs/ /
RUN chmod 755 /startapp.sh && \
    set-cont-env APP_NAME "Arq" && \
    set-cont-env APP_VERSION "$VERSION"
