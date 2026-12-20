#!/usr/bin/env bash
#
# install.sh - installs the LCARS terminal on Raspberry Pi OS (Debian 13 "trixie")
#
# Run it as the user the terminal shall run as (not as root), from the
# directory of the repository:
#     ./install.sh [options]
# See ./install.sh --help and INSTALL.md.
#
# The script can be run again at any time: existing configuration files are
# never overwritten, settings are only added if missing.

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="${REPO_DIR}/build"
SERVICE_NAME="lcarsterm"
SERVICE_FILE="/etc/systemd/system/${SERVICE_NAME}.service"
BOOT_DIR="/boot/firmware"

# --- options ---------------------------------------------------------------
OPT_UPDATE=0
OPT_WITH_MPD=0
OPT_WITH_BLUETOOTH=0
OPT_NO_SERVICE=0
OPT_RESOLUTION=""
OPT_JOBS=2
OPT_FORCE=0

usage() {
    cat <<USAGE
Usage: ./install.sh [options]

  (no options)          install packages, build, install the configuration
                        templates and the autostart service
  --update              only update: git pull, build, restart the service
  --with-mpd            also install the Music Player Daemon (MPD) on this computer
  --with-bluetooth      make this computer a Bluetooth speaker (BlueZ, BlueALSA)
  --resolution WxH      fix the HDMI output resolution, e.g. 1280x720
                        (for large monitors: less work for the GPU)
  --no-service          do not install the autostart service
  --jobs N              number of parallel build jobs (default: 2; more needs
                        more memory)
  --force               continue on other systems than Debian 13 "trixie"
  -h, --help            show this help
USAGE
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --update)      OPT_UPDATE=1 ;;
        --with-mpd)    OPT_WITH_MPD=1 ;;
        --with-bluetooth) OPT_WITH_BLUETOOTH=1 ;;
        --no-service)  OPT_NO_SERVICE=1 ;;
        --resolution)  shift; OPT_RESOLUTION="${1:-}" ;;
        --jobs)        shift; OPT_JOBS="${1:-2}" ;;
        --force)       OPT_FORCE=1 ;;
        -h|--help)     usage; exit 0 ;;
        *)             echo "Unknown option: $1" >&2; usage; exit 1 ;;
    esac
    shift
done

if [[ -n "${OPT_RESOLUTION}" && ! "${OPT_RESOLUTION}" =~ ^[0-9]+x[0-9]+$ ]]; then
    echo "Invalid resolution '${OPT_RESOLUTION}', expected e.g. 1280x720" >&2
    exit 1
fi

# --- output ----------------------------------------------------------------
step()  { echo; echo "=== $*"; }
info()  { echo "    $*"; }
warn()  { echo "!!! $*"; }
die()   { echo "ERROR: $*" >&2; exit 1; }

TODO=()          # things the user has to do by hand
REBOOT_NEEDED=0

# --- checks ----------------------------------------------------------------
check_system() {
    step "Checking the system"
    [[ "$(id -u)" -ne 0 ]] || die "Do not run this script as root, run it as the user the terminal shall run as (sudo is used where needed)."
    command -v sudo >/dev/null || die "sudo is missing."

    local codename=""
    if [[ -r /etc/os-release ]]; then
        # shellcheck disable=SC1091
        codename="$(. /etc/os-release && echo "${VERSION_CODENAME:-}")"
    fi
    if [[ "${codename}" != "trixie" ]]; then
        warn "This script is made for Debian 13 \"trixie\" (Raspberry Pi OS), found: '${codename:-unknown}'."
        [[ "${OPT_FORCE}" -eq 1 ]] || die "Use --force to continue anyway."
    fi
    info "System: $(. /etc/os-release && echo "${PRETTY_NAME}"), $(uname -m)"
    if [[ -r /proc/device-tree/model ]]; then
        info "Model:  $(tr -d '\0' < /proc/device-tree/model)"
    fi
    info "User:   ${USER}, repository: ${REPO_DIR}"
}

# --- packages --------------------------------------------------------------
PACKAGES_BUILD=(
    build-essential cmake git pkg-config
    qt6-base-dev qt6-base-dev-tools
    qt6-declarative-dev qt6-declarative-dev-tools
    qt6-multimedia-dev qt6-scxml-dev
    libmpv-dev
)
PACKAGES_RUNTIME=(
    qt6-qpa-plugins
    qml6-module-qtqml qml6-module-qtqml-workerscript
    qml6-module-qtquick qml6-module-qtquick-window
    qml6-module-qtquick-controls qml6-module-qtquick-templates
    sox
    cifs-utils
)

install_packages() {
    step "Installing packages"
    local packages=("${PACKAGES_BUILD[@]}" "${PACKAGES_RUNTIME[@]}")
    [[ "${OPT_WITH_MPD}" -eq 1 ]] && packages+=(mpd)
    [[ "${OPT_WITH_BLUETOOTH}" -eq 1 ]] && packages+=(bluez bluez-alsa-utils)

    sudo apt-get update
    # only the packages this distribution knows (names differ slightly between versions)
    local available=() missing=()
    for p in "${packages[@]}"; do
        if apt-cache show "$p" >/dev/null 2>&1; then available+=("$p"); else missing+=("$p"); fi
    done
    if [[ ${#missing[@]} -gt 0 ]]; then
        warn "Packages not found (skipped): ${missing[*]}"
        TODO+=("Check the skipped packages: ${missing[*]} (the build may fail without them)")
    fi
    sudo apt-get install -y --no-install-recommends "${available[@]}"

    if [[ "${OPT_WITH_MPD}" -eq 1 ]]; then
        # the Debian package does not start the system-wide MPD by itself
        sudo systemctl enable mpd
        TODO+=("Set the music directory and the audio output in /etc/mpd.conf, then: sudo systemctl restart mpd (see INSTALL.md, section 7)")
    fi

    if [[ "${OPT_WITH_BLUETOOTH}" -eq 1 ]]; then
        # Raspberry Pi OS Lite: Bluetooth is blocked until unblocked once (kept over a reboot)
        if command -v rfkill >/dev/null; then
            sudo rfkill unblock bluetooth
        fi
        # bluealsa receives the audio (a2dp-sink), bluealsa-aplay plays it via ALSA
        sudo systemctl enable bluetooth bluealsa bluealsa-aplay
    fi
}

add_groups() {
    step "Adding ${USER} to the groups for display, touch and sound"
    local groups=(video render input audio)
    # control of the Bluetooth adapter (BlueZ over D-Bus)
    [[ "${OPT_WITH_BLUETOOTH}" -eq 1 ]] && groups+=(bluetooth)
    for g in "${groups[@]}"; do
        if getent group "$g" >/dev/null; then
            if [[ " $(id -nG "${USER}") " == *" $g "* ]]; then
                info "already in group $g"
            else
                sudo usermod -aG "$g" "${USER}"
                info "added to group $g"
                REBOOT_NEEDED=1
            fi
        fi
    done
}

# The terminal shuts the system down with "sudo shutdown -h now" (see
# LCARS_terminal.ini). Newer images set up the user with cloud-init, without
# the rule "sudo without password" of older images: allow only the shutdown.
allow_shutdown() {
    step "Allowing ${USER} to shut down the system"
    local file="/etc/sudoers.d/020_lcarsterm-shutdown"
    local rule="${USER} ALL=(root) NOPASSWD: /usr/sbin/shutdown"
    if sudo test -e "${file}" && sudo grep -qxF "${rule}" "${file}"; then
        info "already allowed (${file})"
        return
    fi
    local tmp
    tmp="$(mktemp)"
    echo "${rule}" > "${tmp}"
    # a faulty file in /etc/sudoers.d/ would lock sudo: check it first
    if sudo visudo -cqf "${tmp}"; then
        sudo install -m 0440 -o root -g root "${tmp}" "${file}"
        info "created ${file}"
    else
        warn "sudoers rule could not be checked, not installed"
        TODO+=("Allow '${USER}' to run /usr/sbin/shutdown without password (see INSTALL.md)")
    fi
    rm -f "${tmp}"
}

# --- build -----------------------------------------------------------------
check_memory() {
    local mem_kb swap_kb
    mem_kb=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
    swap_kb=$(awk '/^SwapTotal:/ {print $2}' /proc/meminfo)
    # about 600 MB per build job (C++ with Qt)
    if (( (mem_kb + swap_kb) < OPT_JOBS * 600 * 1024 )); then
        warn "Memory + swap: $(( (mem_kb + swap_kb) / 1024 )) MB, the build with ${OPT_JOBS} jobs may run out of memory."
        warn "Use --jobs 1 or enlarge the swap space if the build fails."
    fi
}

build() {
    step "Building (this takes a while on a Raspberry Pi)"
    check_memory
    cmake -S "${REPO_DIR}" -B "${BUILD_DIR}" -DCMAKE_BUILD_TYPE=Release
    cmake --build "${BUILD_DIR}" -j"${OPT_JOBS}"
    [[ -x "${BUILD_DIR}/LCARS_terminal" ]] || die "Build failed: ${BUILD_DIR}/LCARS_terminal is missing."
    info "Built: ${BUILD_DIR}/LCARS_terminal"
}

update_sources() {
    step "Updating the sources"
    git -C "${REPO_DIR}" pull --ff-only
}

# --- configuration ---------------------------------------------------------
install_config() {
    step "Installing the configuration templates"
    local example name target
    for example in "${REPO_DIR}"/config/*.ini.example; do
        name="$(basename "${example}" .example)"
        target="${BUILD_DIR}/${name}"
        if [[ -e "${target}" ]]; then
            info "${name}: exists, not changed"
        else
            cp "${example}" "${target}"
            info "${name}: created from the template"
            TODO+=("Edit ${target}")
        fi
    done
    chmod 600 "${BUILD_DIR}/calendar.ini" 2>/dev/null || true
}

# --- autostart -------------------------------------------------------------
install_service() {
    step "Installing the autostart service ${SERVICE_NAME}"
    sudo tee "${SERVICE_FILE}" >/dev/null <<SERVICE
[Unit]
Description=LCARS terminal
After=network-online.target sound.target
Wants=network-online.target

[Service]
User=${USER}
WorkingDirectory=${BUILD_DIR}
Environment=QT_QPA_PLATFORM=eglfs
Environment=QT_QPA_EGLFS_HIDECURSOR=1
# fewer malloc heaps (glibc): less memory fragmentation by the threads of mpv
Environment=MALLOC_ARENA_MAX=2
ExecStart=${BUILD_DIR}/LCARS_terminal
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
SERVICE
    sudo systemctl daemon-reload
    sudo systemctl enable "${SERVICE_NAME}"
    info "Service installed and enabled (logs: journalctl -u ${SERVICE_NAME} -f)"
}

restart_service() {
    if systemctl list-unit-files "${SERVICE_NAME}.service" >/dev/null 2>&1 \
       && [[ -e "${SERVICE_FILE}" ]]; then
        sudo systemctl restart "${SERVICE_NAME}"
        info "Service ${SERVICE_NAME} restarted"
    fi
}

# --- display ---------------------------------------------------------------
# adds a parameter to the kernel command line (one line) if it is missing
add_cmdline_parameter() {
    local parameter="$1" file="${BOOT_DIR}/cmdline.txt" key="${1%%=*}"
    [[ -e "${file}" ]] || { warn "${file} not found, skipped: ${parameter}"; return; }
    if grep -qE "(^| )${key}(=| |$)" "${file}"; then
        if ! grep -qE "(^| )${parameter//./\\.}( |$)" "${file}"; then
            # replace the existing value
            sudo sed -i -E "s#(^| )${key}=[^ ]*#\\1${parameter}#" "${file}"
            info "cmdline.txt: ${key} changed to ${parameter}"
            REBOOT_NEEDED=1
        fi
    else
        sudo sed -i "1 s#\$# ${parameter}#" "${file}"
        info "cmdline.txt: ${parameter} added"
        REBOOT_NEEDED=1
    fi
}

configure_display() {
    step "Configuring the display"
    local config="${BOOT_DIR}/config.txt"
    if [[ -e "${config}" ]] && ! grep -qE '^dtoverlay=vc4-kms-v3d' "${config}"; then
        warn "${config} has no 'dtoverlay=vc4-kms-v3d': eglfs needs the KMS graphics driver."
        TODO+=("Add 'dtoverlay=vc4-kms-v3d' to ${config} (and remove vc4-fkms-v3d / hdmi_* lines of old installations)")
    fi
    # no blanking of the text console behind the application
    add_cmdline_parameter "consoleblank=0"
    if [[ -n "${OPT_RESOLUTION}" ]]; then
        add_cmdline_parameter "video=HDMI-A-1:${OPT_RESOLUTION}@60"
    fi
}

# --- main ------------------------------------------------------------------
check_system

if [[ "${OPT_UPDATE}" -eq 1 ]]; then
    update_sources
    build
    install_config
    restart_service
else
    install_packages
    add_groups
    allow_shutdown
    build
    install_config
    configure_display
    if [[ "${OPT_NO_SERVICE}" -eq 0 ]]; then
        install_service
    else
        info "No autostart service (--no-service)"
    fi
fi

step "Done"
if [[ ${#TODO[@]} -gt 0 ]]; then
    echo "To do by hand:"
    for t in "${TODO[@]}"; do echo "  - ${t}"; done
fi
echo "Configuration files: ${BUILD_DIR}/*.ini (see INSTALL.md)"
if [[ "${OPT_UPDATE}" -eq 0 ]]; then
    if [[ "${REBOOT_NEEDED}" -eq 1 ]]; then
        echo "Please reboot (sudo reboot): new groups and boot settings take effect then."
    elif [[ "${OPT_NO_SERVICE}" -eq 0 ]]; then
        echo "Start now: sudo systemctl start ${SERVICE_NAME}"
    fi
fi
