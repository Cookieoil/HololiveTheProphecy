<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/xlsx_reader.gd` — `class_name XlsxReader` extends `RefCounted`

`173` lines · [back to the map](../../CODEBASE_MAP.md)

> Reads an .xlsx workbook (a zip of XML parts) into { sheet_name: Array[Array[String]] }. Every cell is returned as a String; DataBuilder performs the typed conve…

Sections: Constants · Public Methods · Private Methods

Constants:
- L11 `WORKBOOK_PATH: String = "xl/workbook.xml"`
- L12 `WORKBOOK_RELS_PATH: String = "xl/_rels/workbook.xml.rels"`
- L13 `SHARED_STRINGS_PATH: String = "xl/sharedStrings.xml"`
- L15 `LETTER_OFFSET: int = 64` — ASCII code of 'A' minus one, so "A" resolves to column 1.
- L16 `ALPHABET_SIZE: int = 26`

Public API:
- L24-46 `static read_sheets(path: String) -> Dictionary` — Reads every worksheet in the workbook. Array of Strings ordered from column A onwards

Private:
- L50-64 `_read_workbook_sheets`
- L67-81 `_read_workbook_rels`
- L82-103 `_read_shared_strings`
- L106-149 `_parse_sheet`
- L152-160 `_column_from_reference`
- L163-171 `_commit_row`

Uses: —
Used by: Tools/dataBuilder.gd, Tools/validate_gameData.gd
Loads: —

