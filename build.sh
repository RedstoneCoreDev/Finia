#!/bin/sh

set -eu

if [ "$#" -lt 1 ] || [ -z "$1" ]; then
    echo "Error: Missing version. Usage: ./build.sh <version>" >&2
    exit 1
fi
VERSION="$1"
ISO_NAME="sentri-linux-$VERSION-x86_64.iso"

# check if all needed files exist
NEEDED_FILES="grub.cfg vmlinuz"
MISSING=0

for file in $NEEDED_FILES; do
    if [ ! -f "$file" ]; then
        echo "Missing file: $file"
        MISSING=$((MISSING + 1))
    fi
done

if [ "$MISSING" -gt 0 ]; then
    exit 1
fi

# check if all needed tools exist
echo "Checking tools..."
chmod +x check.sh
./check.sh

# clear output directory if it exists
if [ -d "output" ]; then
    rm -rf "output"
fi

# create output directory
mkdir output

# generate rootfs and rootiso
chmod +x generate-rootfs.sh
chmod +x generate-rootiso.sh

cd output
../generate-rootfs.sh
../generate-rootiso.sh
cd ..
echo "Generated rootfs and rootiso"

# copy licenses into rootiso
if [[ ! -d "licenses" ]]; then
    cp -r licenses output/rootiso/
fi

# copy grub config into the rootiso grub directory
cp grub.cfg output/rootiso/boot/grub/
echo "Copied grub.cfg"

DEST_REPO="cache/Roestinit"
if [ ! -d "cache/Roestinit" ]; then
    git clone --depth 1 https://github.com/RedstoneCoreDev/Roestinit $DEST_REPO
fi

DEST_INIT="cache/init"
if [[ ! -f "$DEST_INIT" ]]; then
    if ! cc -O2 -Wall -Wextra -o $DEST_INIT -static $DEST_REPO/init.c; then

        if ! clang -O2 -Wall -Wextra -o $DEST_INIT -static $DEST_REPO/init.c; then

            if ! gcc -O2 -Wall -Wextra -o $DEST_INIT -static $DEST_REPO/init.c; then

                echo "Could not compile Röstinit"
                exit 1
            fi
        fi
    fi
fi
cp $DEST_INIT ./output/rootfs/init

DEST_BUSYBOX="cache/busybox"
if [[ ! -f "$DEST_BUSYBOX" ]]; then
    echo "Downloading BusyBox 1.35.0 x86_64 musl..."
    curl -fSL https://busybox.net/downloads/binaries/1.35.0-x86_64-linux-musl/busybox -o $DEST_BUSYBOX
fi

cp $DEST_BUSYBOX ./output/rootfs/bin/
chmod +x ./output/rootfs/bin/busybox
echo "Installing BusyBox into rootfs/bin/..."
# make busybox symlinks
for cmd in $(output/rootfs/bin/busybox --list); do
    ln -sf busybox "output/rootfs/bin/$cmd"
done

echo "Generating initramfs.cpio from rootfs..."
cd output/rootfs
find . -print0 | cpio --null -o --format=newc >../rootiso/boot/initramfs.cpio
cd ../..

cp vmlinuz output/rootiso/boot/vmlinuz
echo "Copied vmlinuz into rootiso"

echo "Generating iso..."
grub-mkrescue -o $ISO_NAME output/rootiso

echo "Done!"
echo "To run in qemu, run:"
echo "qemu-system-x86_64 -enable-kvm -m 512M -cdrom $ISO_NAME -serial mon:stdio -nographic"
