FROM debian:trixie-slim
RUN apt-get update -qq && apt-get install -y -qq qemu-system-mips gdb-multiarch python3 mosquitto mosquitto-clients openssh-client sshpass expect squashfs-tools mtd-utils >/dev/null
