#!/usr/bin/env bash
# Godot dışa aktarma şablonlarını resmi GitHub sürüm sayfasından indirir, SHA512 ile
# doğrular ve Godot'nun aradığı klasöre kurar.
#
# Ortam değişkenleri:
#   GODOT_VERSION  Zorunlu. Örnek: 4.8-stable
set -euo pipefail

version="${GODOT_VERSION:?GODOT_VERSION tanımlı değil}"
# Godot şablon klasörünü "4.8.stable" biçiminde arar.
template_version="${version/-/.}"
target_dir="$HOME/.local/share/godot/export_templates/${template_version}"
archive="Godot_v${version}_export_templates.tpz"
base_url="https://github.com/godotengine/godot/releases/download/${version}"

if [[ -f "${target_dir}/version.txt" ]]; then
  echo "Dışa aktarma şablonları önbellekten kullanılıyor: ${target_dir}"
  exit 0
fi

work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT
cd "$work_dir"

echo "Dışa aktarma şablonları indiriliyor (${version})..."
curl -fsSL --retry 3 -o "$archive" "${base_url}/${archive}"
curl -fsSL --retry 3 -o SHA512-SUMS.txt "${base_url}/SHA512-SUMS.txt"
grep -E "  ${archive}\$" SHA512-SUMS.txt | sha512sum --check --strict -

unzip -q "$archive"
mkdir -p "$target_dir"
mv templates/* "$target_dir/"
echo "Kuruldu: ${target_dir}"
