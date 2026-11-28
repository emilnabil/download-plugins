#!/bin/sh

TMPPATH="/tmp/EmilStore"
STAGE="$TMPPATH/stage"
PLUGIN_ARCHIVE="EmilPanelPro.tar.gz"
PLUGIN_NAME="EmilStore"
PLUGIN_DIR="/usr/lib/enigma2/python/Plugins/Extensions/$PLUGIN_NAME"
PLUGIN_DIR64="/usr/lib64/enigma2/python/Plugins/Extensions/$PLUGIN_NAME"

STATUS=""
IMAGE_TYPE=""
INSTALLER=""
PYTHON_CMD=""
PYTHON=""
PYTHON_VERSION=""
PYTHON_MAJOR=""
ENIGMA_PID=""

echo "========================================"
echo "   EmilPanelPro Full Installer"
echo "========================================"

if [ -f /etc/opkg/opkg.conf ] && [ -d /usr/lib/enigma2 ] && ! command -v dpkg >/dev/null 2>&1; then
    STATUS="/var/lib/opkg/status"
    IMAGE_TYPE="OpenSource"
    INSTALLER="opkg"
elif command -v dpkg >/dev/null 2>&1 && [ -d /usr/lib/enigma2 ]; then
    STATUS="/var/lib/dpkg/status"
    IMAGE_TYPE="DreamOS"
    INSTALLER="apt-get"
elif [ -f /etc/opkg/opkg.conf ]; then
    STATUS="/var/lib/opkg/status"
    IMAGE_TYPE="OpenSource"
    INSTALLER="opkg"
elif command -v apt-get >/dev/null 2>&1; then
    STATUS="/var/lib/dpkg/status"
    IMAGE_TYPE="DreamOS"
    INSTALLER="apt-get"
else
    echo "ERROR: Unsupported package system!"
    exit 1
fi

echo "Detected: $IMAGE_TYPE ($INSTALLER)"

get_python_info() {
    candidate="$1"

    command -v "$candidate" >/dev/null 2>&1 || return 1

    version=$("$candidate" -c 'import sys; print("%d.%d" % sys.version_info[:2])' 2>/dev/null)

    [ -n "$version" ] || return 1

    major=$("$candidate" -c 'import sys; print(sys.version_info[0])' 2>/dev/null)

    [ -n "$major" ] || return 1

    PYTHON_CMD="$candidate"
    PYTHON_VERSION="$version"
    PYTHON_MAJOR="$major"

    if [ "$major" = "2" ]; then
        PYTHON="py2"
    elif [ "$major" = "3" ]; then
        PYTHON="py3"
    else
        return 1
    fi

    return 0
}

find_python_major() {
    required_major="$1"

    for candidate in python2 python python3; do
        if get_python_info "$candidate"; then
            if [ "$PYTHON_MAJOR" = "$required_major" ]; then
                return 0
            fi
        fi
    done

    return 1
}

detect_enigma_python() {
    ENIGMA_PID=$(pidof enigma2 2>/dev/null | awk '{print $1}')

    detected_major=""

    if [ -n "$ENIGMA_PID" ] && [ -r "/proc/$ENIGMA_PID/maps" ]; then
        if grep -q 'libpython2\.' "/proc/$ENIGMA_PID/maps"; then
            detected_major="2"
            echo "Detected Python 2 from Enigma2 process libraries"
        elif grep -q 'libpython3\.' "/proc/$ENIGMA_PID/maps"; then
            detected_major="3"
            echo "Detected Python 3 from Enigma2 process libraries"
        fi
    fi

    if [ -z "$detected_major" ] && command -v ldd >/dev/null 2>&1; then
        for binary in /usr/bin/enigma2 /usr/bin/enigma2.bin; do
            [ -x "$binary" ] || continue

            libraries=$(ldd "$binary" 2>/dev/null)

            if echo "$libraries" | grep -q 'libpython2\.'; then
                detected_major="2"
                echo "Detected Python 2 from Enigma2 binary"
                break
            elif echo "$libraries" | grep -q 'libpython3\.'; then
                detected_major="3"
                echo "Detected Python 3 from Enigma2 binary"
                break
            fi
        done
    fi

    if [ -n "$detected_major" ]; then
        if find_python_major "$detected_major"; then
            return 0
        fi
    fi

    echo "Checking Enigma2 Python module compatibility..."

    for candidate in python2 python python3; do
        if command -v "$candidate" >/dev/null 2>&1; then
            if PYTHONPATH="/usr/lib/enigma2/python:/usr/lib/python" \
                "$candidate" -c 'import enigma' >/dev/null 2>&1; then

                if get_python_info "$candidate"; then
                    echo "Enigma2 module verified using $PYTHON_CMD"
                    return 0
                fi
            fi
        fi
    done

    echo "ERROR: Cannot reliably detect Enigma2 Python version!"
    echo "Installation aborted to prevent incompatible plugin installation."
    return 1
}

echo "Checking Enigma2 Python environment..."

if ! detect_enigma_python; then
    exit 1
fi

echo "----------------------------------------"
echo "Enigma2 Python: $PYTHON"
echo "Interpreter:    $PYTHON_CMD"
echo "Version:        $PYTHON_VERSION"
echo "----------------------------------------"

install_package() {
    pkg="$1"

    [ -n "$pkg" ] || return 0

    echo "Checking: $pkg"

    installed=0

    if [ "$IMAGE_TYPE" = "DreamOS" ]; then
        if dpkg-query -W -f='${Status}' "$pkg" 2>/dev/null | grep -q "install ok installed"; then
            installed=1
        fi
    else
        if opkg status "$pkg" 2>/dev/null | grep -q "^Status:.*installed"; then
            installed=1
        fi
    fi

    if [ "$installed" -eq 1 ]; then
        echo "Already installed: $pkg"
        return 0
    fi

    echo "Installing: $pkg"

    if [ "$INSTALLER" = "apt-get" ]; then
        apt-get install -y "$pkg" >/dev/null 2>&1
    else
        opkg install "$pkg" >/dev/null 2>&1
    fi

    result=$?

    if [ "$result" -eq 0 ]; then
        echo "Installed: $pkg"
    else
        echo "Warning: Could not install $pkg"
    fi

    return 0
}

echo "Updating package lists..."

if [ "$INSTALLER" = "apt-get" ]; then
    apt-get update >/dev/null 2>&1 || true
else
    opkg update >/dev/null 2>&1 || true
fi

echo "Package lists updated"

echo "Installing system dependencies..."

install_package "enigma2-plugin-systemplugins-grab"
install_package "curl"
install_package "wget"

echo "Installing Python dependencies..."

if [ "$PYTHON" = "py2" ]; then
    install_package "python-requests"
    install_package "python-urllib3"
    install_package "python-chardet"
    install_package "python-six"
else
    install_package "python3-requests"
    install_package "python3-urllib3"
    install_package "python3-chardet"
    install_package "python3-six"
fi

echo "Installing IPTV and streaming dependencies..."

install_package "enigma2-plugin-systemplugins-serviceapp"

if [ "$PYTHON" = "py3" ]; then
    install_package "python3-youtube-dl"
    install_package "python3-yt-dlp"
fi

install_package "enigma2-plugin-extensions-ytdlpwrapper"
install_package "enigma2-plugin-extensions-ytdlwrapper"
install_package "enigma2-plugin-extensions-streamlinkwrapper"
install_package "streamlinksrv"

echo "Verifying Python requests module..."

if "$PYTHON_CMD" -c 'import requests' >/dev/null 2>&1; then
    echo "Requests module available"
else
    echo "Warning: Requests module is not available"
fi

echo "Preparing installation directory..."

rm -rf "$TMPPATH"

mkdir -p "$STAGE" || {
    echo "ERROR: Cannot create temporary directory"
    exit 1
}

cd "$TMPPATH" || {
    echo "ERROR: Cannot enter temporary directory"
    exit 1
}

BASE_URL="https://github.com/emilnabil/download-plugins/raw/refs/heads/main/EmilStore"

if [ "$IMAGE_TYPE" = "DreamOS" ]; then
    URL="$BASE_URL/Dreambox/EmilPanelPro.tar.gz"
    echo "Using DreamOS version"
elif [ "$PYTHON" = "py2" ]; then
    URL="$BASE_URL/OpenSurce/Py2/EmilPanelPro.tar.gz"
    echo "Using OpenSource Python 2 version"
else
    URL="$BASE_URL/OpenSurce/Py3/EmilPanelPro.tar.gz"
    echo "Using OpenSource Python 3 version"
fi

echo "Downloading plugin..."
echo "$URL"

DOWNLOAD_OK=0

if command -v curl >/dev/null 2>&1; then
    curl -fL -sS --retry 2 "$URL" -o "$PLUGIN_ARCHIVE"
    [ $? -eq 0 ] && DOWNLOAD_OK=1
fi

if [ "$DOWNLOAD_OK" -ne 1 ] && command -v wget >/dev/null 2>&1; then
    wget --no-check-certificate -q -O "$PLUGIN_ARCHIVE" "$URL"
    [ $? -eq 0 ] && DOWNLOAD_OK=1
fi

if [ "$DOWNLOAD_OK" -ne 1 ] || [ ! -s "$PLUGIN_ARCHIVE" ]; then
    echo "ERROR: Plugin download failed!"
    cd /
    rm -rf "$TMPPATH"
    exit 1
fi

echo "Verifying downloaded archive..."

if ! tar -tzf "$PLUGIN_ARCHIVE" >/dev/null 2>&1; then
    echo "ERROR: Invalid or corrupted archive!"
    cd /
    rm -rf "$TMPPATH"
    exit 1
fi

echo "Extracting archive to temporary directory..."

if ! tar -xzf "$PLUGIN_ARCHIVE" -C "$STAGE"; then
    echo "ERROR: Archive extraction failed!"
    cd /
    rm -rf "$TMPPATH"
    exit 1
fi

if [ ! -d "$STAGE$PLUGIN_DIR" ]; then
    echo "ERROR: Expected plugin directory not found in archive!"
    echo "Expected: $PLUGIN_DIR"
    echo "Archive contents:"
    find "$STAGE" -maxdepth 7 -type d 2>/dev/null | head -30
    cd /
    rm -rf "$TMPPATH"
    exit 1
fi

echo "Archive verified successfully"

echo "Removing previous plugin installation..."

rm -rf "$PLUGIN_DIR"
rm -rf "$PLUGIN_DIR64"

echo "Installing plugin files..."

if ! cp -a "$STAGE/." /; then
    echo "ERROR: Failed to copy plugin files!"
    cd /
    rm -rf "$TMPPATH"
    exit 1
fi

if [ ! -d "$PLUGIN_DIR" ]; then
    echo "ERROR: Plugin installation verification failed!"
    cd /
    rm -rf "$TMPPATH"
    exit 1
fi

if [ "$IMAGE_TYPE" = "DreamOS" ] && [ -d "/usr/lib64/enigma2/python/Plugins" ]; then
    echo "Installing 64-bit plugin copy..."

    mkdir -p "/usr/lib64/enigma2/python/Plugins/Extensions"

    rm -rf "$PLUGIN_DIR64"

    if cp -a "$PLUGIN_DIR" "$PLUGIN_DIR64"; then
        echo "64-bit copy installed"
    else
        echo "Warning: 64-bit copy failed"
    fi
fi

cd /

rm -rf "$TMPPATH"

sync

echo "========================================"
echo "EmilPanelPro INSTALLED SUCCESSFULLY!"
echo "========================================"
echo "Plugin:     $PLUGIN_NAME"
echo "System:     $IMAGE_TYPE"
echo "Python:     $PYTHON"
echo "Version:    $PYTHON_VERSION"
echo "Interpreter: $PYTHON_CMD"
echo "Path:       $PLUGIN_DIR"

if [ -d "$PLUGIN_DIR64" ]; then
    echo "64-bit Path: $PLUGIN_DIR64"
fi

echo "========================================"

echo "Restarting Enigma2 in 3 seconds..."
sleep 3

if [ "$IMAGE_TYPE" = "DreamOS" ] && command -v systemctl >/dev/null 2>&1; then
    systemctl restart enigma2
elif command -v init >/dev/null 2>&1; then
    echo "Restarting using init..."
    init 4
    sleep 2
    init 3
else
    echo "Restarting using killall..."
    killall -9 enigma2 2>/dev/null || true
fi

exit 0

