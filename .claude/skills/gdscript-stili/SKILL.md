---
name: gdscript-stili
description: FabricGame'de herhangi bir GDScript (.gd) dosyası yazarken veya düzenlerken kullan. Godot 4 resmi stil rehberine dayanan adlandırma, tip belirtme, script içi sıralama ve sinyal kurallarını tanımlar.
---

# GDScript stili

Temel: Godot resmi GDScript stil rehberi (Godot 4). CI'da `gdlint` ve `gdformat` ile kontrol edilir (görev 0.4).

## Biçim

- Girinti **tab** ile yapılır, boşluk kullanılmaz. Satır uzunluğu en fazla 100 karakterdir.
- Fonksiyonlar arasında 2 boş satır bırakılır.
- Metinlerde çift tırnak kullanılır: `"metin"`.
- Boolean işleçler kelimeyle yazılır: `and`, `or`, `not` (`&&`, `||`, `!` değil).

## Tip belirtme (zorunlu)

Her değişken, parametre ve dönüş tipi belirtilir:

```gdscript
var daily_wage: int = 500
var speed := 1.0                      # tip sağdan belliyse := yeterli
func assign_worker(worker: WorkerData, station_id: StringName) -> bool:
```

`Variant` sadece gerçekten gerektiğinde kullanılır ve nedeni yorumla açıklanır.

## Adlandırma

| Ne | Biçim |
| --- | --- |
| Dosya | `snake_case.gd` |
| `class_name` | `PascalCase` |
| Fonksiyon, değişken | `snake_case` |
| Özel (dışarıdan çağrılmayan) üye | `_snake_case` |
| Sinyal | `snake_case`, geçmiş zaman: `day_ended`, `worker_assigned` |
| Sabit | `CONSTANT_CASE` |
| Enum adı / değerleri | `PascalCase` / `CONSTANT_CASE` |
| Sinyal işleyici | `_on_<düğüm_adı>_<sinyal>` (Godot editörünün varsayılanı): `_on_start_button_pressed` |

Kod içindeki adlar İngilizce yazılır. Oyuncuya görünen metinler Türkçedir ve koda gömülmez (çeviri veya veri dosyası).

## Script içi sıralama

```gdscript
@tool                     # gerekiyorsa
class_name ProductionSystem
extends RefCounted
## Belge yorumu: bu sınıf ne yapar, bir iki cümle.

signal item_finished(item_id: StringName)

enum State { IDLE, WORKING, BROKEN }

const MAX_QUEUE := 10

@export var station_count: int = 4

var queue: Array[StringName] = []
var _elapsed: float = 0.0

@onready var _label: Label = $Label

func _init() -> void: ...
func _ready() -> void: ...
func _process(delta: float) -> void: ...

func public_method() -> void: ...

func _private_method() -> void: ...
```

## Kurallar

- Sihirli sayı kullanılmaz. Değer ya `const` ya da `data/` içinden okunur.
- `get_node("../../X")` gibi yukarı doğru yol kullanılmaz. Üst düğüme sinyal veya bağımlılık enjeksiyonu ile ulaşılır.
- `$Düğüm` erişimi `@onready var` ile bir kez yapılır.
- Sinyaller yeni sözdizimiyle bağlanır: `start_button.pressed.connect(_on_start_button_pressed)`.
- `src/systems/` içindeki kod `Node`'dan türemez, `RefCounted` veya `Resource` kullanır.
- Belge yorumları `##` ile yazılır, açıklama yorumları `#` ile. Yorumlar "ne"yi değil "neden"i anlatır.
- `print()` geçici hata ayıklama içindir ve commit'e girmez. Kalıcı uyarılar için `push_warning()` ve `push_error()` kullanılır.
