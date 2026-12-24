FROM debian:trixie-slim
RUN apt-get update -qq && apt-get install -y -qq make gawk perl python3 python3-setuptools file wget unzip bzip2 xz-utils zstd rsync git ca-certificates libncurses-dev gcc g++ gettext patch device-tree-compiler squashfs-tools qemu-user >/dev/null
