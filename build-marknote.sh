#!/usr/bin/env bash
set -euo pipefail

output_dir=$(cd -- "$(dirname -- "$0")" && pwd)
tools="$output_dir/../Anylinux-AppImages/useful-tools"
work=$(mktemp -d /tmp/marknote-appimage.XXXXXXXX)

cleanup() {
	rm -rf -- "$work"
}
trap cleanup EXIT

git clone https://invent.kde.org/office/marknote.git "$work/src"
src="$work/src"

cp -- "$tools/quick-sharun.sh" "$work/quick-sharun"
cp -- "$tools/get-debloated-pkgs.sh" "$work/get-debloated-pkgs.sh"
chmod +x "$work/quick-sharun"

cat > "$work/build-in-archbox.sh" <<'BUILD'
#!/usr/bin/env bash
set -euo pipefail
work=$1
src=$2
# ~/.pixi/bin/find is fd, which breaks quick-sharun
export PATH=/usr/sbin:/usr/bin:/sbin:/bin:$PATH

sudo -n pacman -S --needed --noconfirm \
	cmake ninja gcc pkgconf git gettext desktop-file-utils appstream \
	extra-cmake-modules \
	qt6-base qt6-declarative qt6-svg qt6-wayland \
	kirigami kirigami-addons kdeclarative \
	kconfig kcoreaddons ki18n kiconthemes kcolorscheme knotifications \
	kitemmodels kmime kguiaddons kwindowsystem kcrash syntax-highlighting \
	md4qt md4c breeze-icons qqc2-desktop-style sonnet \
	qt6ct kvantum lxqt-qtplugin

# debloated mesa must be installed after any pacman -S
sudo -n sh "$work/get-debloated-pkgs.sh" --add-mesa --prefer-nano

cmake -S "$src" -B "$work/build" -G Ninja \
	-DCMAKE_BUILD_TYPE=Release \
	-DCMAKE_INSTALL_PREFIX=/usr \
	-DBUILD_TESTING=OFF
cmake --build "$work/build" -j"$(nproc)"
sudo -n cmake --install "$work/build"

version=$(git -C "$src" describe --tags --always)
version=${version#v}
mkdir -p "$work/pkg"
cd "$work/pkg"
export APPDIR="$work/pkg/AppDir"
export OUTPATH="$work/pkg"
export VERSION="$version"
export OUTNAME="Marknote-${version}-x86_64.AppImage"
export DESKTOP=/usr/share/applications/org.kde.marknote.desktop
export ICON=/usr/share/icons/hicolor/scalable/apps/org.kde.marknote.svg
export DEPLOY_QT=1
export DEPLOY_QML=1
export DEPLOY_KF=1

extra_paths=()
for p in /usr/share/knotifications6/marknote.notifyrc /usr/share/icons/breeze /usr/share/icons/breeze-dark; do
	[ -e "$p" ] && extra_paths+=("$p")
done

"$work/quick-sharun" /usr/bin/marknote "${extra_paths[@]}"
"$work/quick-sharun" --make-appimage
"$work/quick-sharun" --test "$OUTPATH/$OUTNAME"
test -s "$OUTPATH/$OUTNAME"

# remove what cmake installed into archbox
if [ -f "$work/build/install_manifest.txt" ]; then
	while IFS= read -r f; do
		if [ -f "$f" ]; then sudo -n rm -f -- "$f"; fi
	done < "$work/build/install_manifest.txt"
fi
BUILD

distrobox enter archbox -- bash "$work/build-in-archbox.sh" "$work" "$src"

image=$(basename -- "$work"/pkg/*.AppImage)
mv -- "$work/pkg/$image" "$output_dir/$image"
chmod +x "$output_dir/$image"
sha256sum "$output_dir/$image"
printf '打包完成：%s\n' "$output_dir/$image"
