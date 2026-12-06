# tests/Containerfile.qml — the image the optional pre-commit hook lints in
# (Quickshell and qmllint are not packaged for Fedora). Build it once, and
# again now and then to pick up a newer Quickshell:
#
#   podman build -t glasstty-qml -f tests/Containerfile.qml tests
FROM docker.io/library/archlinux:latest
RUN pacman -Syu --noconfirm --needed quickshell qt6-declarative qt6-multimedia sway python \
 && pacman -Scc --noconfirm
