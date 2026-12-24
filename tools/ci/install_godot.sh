#!/usr/bin/env bash
# Godot'nun Linux sürümünü resmi GitHub sürüm sayfasından indirir, SHA512 ile
# doğrular ve `godot` komutunu GitHub Actions PATH'ine ekler.
#
# Ortam değişkenleri:
#   GODOT_VERSION      Zorunlu. Örnek: 4.8-stable
#   GODOT_INSTALL_DIR  İsteğe bağlı. Varsayılan: ~/godot (CI önbelleği bu klasörü tutar)
set -euo pipefail

version="${GODOT_VERSION:?GODOT_VERSION tanımlı değil}"
install_dir="${GODOT_INSTALL_DIR:-$HOME/godot}"
archive="Godot_v${version}_linux.x86_64.zip"
binary="Godot_v${version}_linux.x86_64"
base_url="https://github.com/godotengine/godot/releases/download/${version}"

mkdir -p "$install_dir"
cd "$install_dir"

if [[ -x "$binary" ]]; then
  echo "Godot ${version} önbellekten kullanılıyor."
else
  echo "Godot ${version} indiriliyor..."
  curl -fsSL --retry 3 -o "$archive" "${base_url}/${archive}"
  curl -fsSL --retry 3 -o SHA512-SUMS.txt "${base_url}/SHA512-SUMS.txt"
  grep -E "  ${archive}\$" SHA512-SUMS.txt | sha512sum --check --strict -
  unzip -q -o "$archive"
  rm -f "$archive" SHA512-SUMS.txt
  chmod +x "$binary"
fi

ln -sf "${install_dir}/${binary}" "${install_dir}/godot"
if [[ -n "${GITHUB_PATH:-}" ]]; then
  echo "$install_dir" >> "$GITHUB_PATH"
fi
"${install_dir}/godot" --headless --version
