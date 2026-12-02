# Image der Self-Test-Suiten des Factory-Repos (Factory-Issue #55, Spec docs/specs/spec-55-suite-im-linux-container.md)
#
# Gebaut von scripts/project/lib/selftest-container.sh mit einem Build-Kontext aus genau dieser Datei und
# scripts/install-yq.sh; der Tag ist ein Inhalts-Hash beider Dateien, ein Neubau folgt also nur einer Änderung.
# Projekteigen, nicht ausgeliefert. Basis per Digest gepinnt (AK-B1), yq nur über den verifizierten Seam (AK-B2).

FROM ubuntu:24.04@sha256:fe81560990fae86dc4743202b2cb4d3df98d0bcf949173cecef15ce1127ef852

# git, jq und die Locale aus den Distributionspaketen; wget + ca-certificates braucht install-yq.sh, curl factory-sync.sh;
# perl und python3 nutzen einzelne Tests der Suiten.
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends git jq wget curl ca-certificates perl python3 locales \
 && locale-gen de_DE.UTF-8 \
 && rm -rf /var/lib/apt/lists/*

COPY install-yq.sh /tmp/install-yq.sh
RUN bash /tmp/install-yq.sh && rm /tmp/install-yq.sh

# Unprivilegiert (AK-B5). Die Git-Identität braucht der Snapshot-Commit im Container, ist aber eine Attrappe. Bewusst als
# globale Config und nicht als GIT_AUTHOR_*/GIT_COMMITTER_*: Umgebungsvariablen übersteuern `git -c user.name=…`, und die
# Tests prüfen genau diese explizite Identität (factory-update, #24 E11 / #37 AK-37b/c).
RUN useradd --create-home --shell /bin/bash tester
ENV FACTORY_IN_SELFTEST_CONTAINER=1 \
    LANG=C.UTF-8
USER tester
RUN git config --global user.name "Factory Self-Test" && git config --global user.email "selftest@factory.invalid"
WORKDIR /home/tester
