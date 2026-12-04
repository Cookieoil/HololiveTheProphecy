class_name LanguageSettings
extends RefCounted
## The player's interface language and the sample copy the General page previews.
##
## Pure on purpose, like AccessibilitySettings: the record is text in and plain
## Dictionaries out, so the locale list, the validation and the fallback are unit
## testable headlessly. Scenes/BattleScene/GeneralOptionBinding.gd applies it and
## Scenes/HUD/GeneralTabView.gd draws it.
##
## The sample copy is not a translation. It is one fixed set of strings per locale -
## the language's own name, a title, a row of short labels and a sentence with a bold
## run plus the symbols the game's own copy uses - so the options window can prove a
## face draws a script before any translation ships. Core/Localization/FontFallbackPlan.gd
## carries the faces; this record carries the words that would be missing-glyph boxes
## if one of them were dropped.

#region Constants
const SCHEMA_VERSION: int = 1
const DEFAULT_PATH: String = "user://language_settings.json"
const DEFAULT_LOCALE: String = "en"
## Every locale the selector offers, in the order its list shows them.
const ALL_LOCALES: Array[String] = [
	"en", "zh_CN", "ru", "es", "pt", "de", "fr", "ja", "ko", "vi",
]
## The English name of each locale - what the selector reads out, because a player
## scanning the list reads the interface in the language they are looking at.
const LANGUAGE_TITLES: Dictionary = {
	"en": "English",
	"zh_CN": "Simplified Chinese",
	"ru": "Russian",
	"es": "Spanish",
	"pt": "Portuguese",
	"de": "German",
	"fr": "French",
	"ja": "Japanese",
	"ko": "Korean",
	"vi": "Vietnamese",
}
## The preview copy per locale. `name` is the language's own name, so the preview
## switches scripts inside one label the way a translated sentence will; `body` carries
## a `[b]` run, a star and an arrow because those resolve through theme items the
## options window has to fill.
const SAMPLES: Dictionary = {
	"en": {
		"name": "English",
		"heading": "Hololive: The Prophecy",
		"tags": "Play · End Turn · Settings · Victory",
		"body": "The [b]Idol[/b] deals ★ damage → 3 actions left.",
	},
	"zh_CN": {
		"name": "简体中文",
		"heading": "Hololive：预言",
		"tags": "开始 · 结束回合 · 设置 · 胜利",
		"body": "[b]偶像[/b]造成 ★ 点伤害 → 剩余 3 次行动。",
	},
	"ru": {
		"name": "Русский",
		"heading": "Hololive: Пророчество",
		"tags": "Играть · Конец хода · Настройки · Победа",
		"body": "[b]Идол[/b] наносит ★ урона → осталось 3 действия.",
	},
	"es": {
		"name": "Español",
		"heading": "Hololive: La Profecía",
		"tags": "Jugar · Fin del turno · Ajustes · Victoria",
		"body": "La [b]Idol[/b] inflige ★ de daño → quedan 3 acciones.",
	},
	"pt": {
		"name": "Português",
		"heading": "Hololive: A Profecia",
		"tags": "Jogar · Encerrar turno · Configurações · Vitória",
		"body": "A [b]Idol[/b] causa ★ de dano → restam 3 ações.",
	},
	"de": {
		"name": "Deutsch",
		"heading": "Hololive: Die Prophezeiung",
		"tags": "Spielen · Zug beenden · Einstellungen · Sieg",
		"body": "Das [b]Idol[/b] verursacht ★ Schaden → 3 Aktionen übrig.",
	},
	"fr": {
		"name": "Français",
		"heading": "Hololive : La Prophétie",
		"tags": "Jouer · Fin du tour · Réglages · Victoire",
		"body": "L'[b]Idol[/b] inflige ★ dégâts → 3 actions restantes.",
	},
	"ja": {
		"name": "日本語",
		"heading": "ホロライブ：予言",
		"tags": "開始 · ターン終了 · 設定 · 勝利",
		"body": "[b]アイドル[/b]は ★ ダメージを与える → 残り 3 アクション。",
	},
	"ko": {
		"name": "한국어",
		"heading": "홀로라이브: 예언",
		"tags": "시작 · 턴 종료 · 설정 · 승리",
		"body": "[b]아이돌[/b]이 ★ 피해를 입힙니다 → 남은 행동 3회.",
	},
	"vi": {
		"name": "Tiếng Việt",
		"heading": "Hololive: Lời Tiên Tri",
		"tags": "Bắt đầu · Kết thúc lượt · Cài đặt · Chiến thắng",
		"body": "[b]Thần tượng[/b] gây ★ sát thương → còn 3 hành động.",
	},
}
#endregion

#region Public Variables
## Where the record is saved. Injectable so tooling never overwrites a real answer.
var storage_path: String = DEFAULT_PATH
## The chosen language: a locale id from `ALL_LOCALES`.
var locale: String = DEFAULT_LOCALE
#endregion

#region Lifecycle Methods
func _init(path: String = DEFAULT_PATH) -> void:
	storage_path = path
	restore_defaults()
#endregion


#region Public Methods
## The language the selector draws at `row_index`, or the shipped one for an index that is
## not in the list. The dropdown reports a position and the record stores a locale, so
## this is the one translation between the two.
static func locale_at(row_index: int) -> String:
	if row_index < 0 or row_index >= ALL_LOCALES.size():
		return DEFAULT_LOCALE
	return ALL_LOCALES[row_index]


## The English name of a locale, so a hand-edited file cannot make the selector read out
## an empty row.
static func title_for(value: String) -> String:
	var raw: Variant = LANGUAGE_TITLES.get(value)
	if raw is String:
		var title: String = raw
		return title
	var shipped: String = LANGUAGE_TITLES[DEFAULT_LOCALE]
	return shipped


## The preview copy of a locale: its own name, a title, a row of labels and a sentence.
## An unknown locale reads the shipped copy rather than an empty block.
static func samples_for(value: String) -> Dictionary:
	var raw: Variant = SAMPLES.get(value)
	if raw is Dictionary:
		var sample: Dictionary = raw
		return sample
	var fallback: Dictionary = SAMPLES[DEFAULT_LOCALE]
	return fallback


## Puts the language back where it shipped.
func restore_defaults() -> void:
	locale = DEFAULT_LOCALE


## A plain snapshot for the Cancel rollback and for the JSON file.
func to_dict() -> Dictionary:
	return {"locale": locale}


## Restores a snapshot. A missing or unknown locale falls back to the shipped one
## instead of leaving the selector on a row that does not exist.
func apply_dict(snapshot: Dictionary) -> void:
	locale = _read_locale(snapshot.get("locale"))


## Selects a locale, falling back to the shipped one for anything not in the list.
func set_locale(value: String) -> void:
	locale = _read_locale(value)


## The position of the current locale in the selector's list.
func index() -> int:
	var found: int = ALL_LOCALES.find(locale)
	if found < 0:
		return 0
	return found


## Loads the record from disk. A missing or corrupt file leaves the defaults in place.
func load_from_path(path: String = "") -> void:
	var target: String = path if not path.is_empty() else storage_path
	if not FileAccess.file_exists(target):
		return
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(target))
	if raw is Dictionary:
		var snapshot: Dictionary = raw
		apply_dict(snapshot)


## Saves the record. Returns false when the file cannot be written.
func save_to_path(path: String = "") -> bool:
	var target: String = path if not path.is_empty() else storage_path
	var file: FileAccess = FileAccess.open(target, FileAccess.WRITE)
	if file == null:
		return false
	var payload: Dictionary = to_dict()
	payload["schema_version"] = SCHEMA_VERSION
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true
#endregion


#region Private Methods
func _read_locale(raw: Variant) -> String:
	if raw is String:
		var value: String = raw
		if ALL_LOCALES.has(value):
			return value
	return DEFAULT_LOCALE
#endregion
