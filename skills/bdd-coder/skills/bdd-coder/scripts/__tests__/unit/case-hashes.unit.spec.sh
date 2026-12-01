#!/usr/bin/env bash
# skills/bdd-coder/skills/bdd-coder/scripts/__tests__/unit/case-hashes.unit.spec.sh
# @(#) : BDD unit tests for case-hashes.sh
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck shell=bash
# shellcheck disable=SC2016

# --- 内部ヘルパー ---

# 定数
# テスト対象。サブプロセスとして実行する
_SCRIPT="${SHELLSPEC_PROJECT_ROOT}/skills/bdd-coder/skills/bdd-coder/scripts/case-hashes.sh"
# 基準の Case の ID
_ID1='T-01-01-01'
# 基準の Case の見出し行以外の行
_GIVEN='  - Given: a user " Alice "'
_EXPECTED='  - Expected: greets the user'
# 基準の Case ブロック (正規化済み)
_BLOCK1=("- [ ] **${_ID1}**: greets" "$_GIVEN" "$_EXPECTED")
# 基準のブロックの Expected 行を変更した行。ハッシュが変わることを確かめるケースで使う
_CHANGED_EXPECTED='  - Expected: ignores the user'
# 基準のブロックに行末の空白と空行を加えた行。正規化を確かめるケースで使う
_BLOCK1_UNTRIMMED=("${_BLOCK1[0]}  " '' "${_GIVEN}"$'\t' '   ' "$_EXPECTED " '' $' \t' '')
# ブロックの後のセクションにあるインデント行。ブロックの終端を確かめるケースで使う
_SECTION_LINE='  - an indented line of the section'
# 2 番目の Case の ID とブロック。複数の ID を渡すケースで使う
_ID2='T-01-01-02'
_BLOCK2=("- [ ] **${_ID2}**: parts" '  - Expected: says goodbye')
# usage の出力
_USAGE='Usage: case-hashes.sh [-h|--help] <tasks_md> <CaseID>...'
# 引数が 2 個に満たないときのエラー出力
_TOO_FEW='Error: a tasks file and at least one Case ID are required'
# 全角空白 (U+3000)。ASCII の空白でない文字を内容として扱うことを確かめるケースで使う
_WIDE_SPACE=$'\xe3\x80\x80'

# 関数
# 空のフィクスチャディレクトリを作る。呼び出し元が指すリポジトリを読まないように git の環境変数を解除する
_setup_fixture() {
  _FIXTURE="$(mktemp -d)"
  unset GIT_DIR GIT_WORK_TREE
}

# フィクスチャディレクトリを削除する
_teardown_fixture() {
  rm -rf "$_FIXTURE"
}

# フィクスチャの tasks.md を作る。$@: ファイルの各行
_write_tasks() {
  printf '%s\n' "$@" > "${_FIXTURE}/tasks.md"
}

# フィクスチャのルートを cwd にしてスクリプトを実行する。$@: スクリプトの引数
# 引数を渡すのは When run の行だけで、shellcheck は呼び出しと認識しない
# shellcheck disable=SC2120
_run_script() {
  cd "$_FIXTURE" && bash "$_SCRIPT" "$@"
}

# 呼び出し元のロケールを指定してスクリプトを実行する。$1: LC_ALL の値、$2 以降: スクリプトの引数
_run_script_in_locale() {
  export LC_ALL="$1"
  shift
  _run_script "$@"
}

# スクリプトを source して case_block を呼び、呼び出し後の呼び出し元の LC_ALL を表示する。
# $1: 呼び出し元の LC_ALL の値
_locale_after_case_block() {
  LC_ALL="$1" bash -c 'source "$1"; case_block "$2" "${@:3}" >/dev/null; printf "%s\n" "$LC_ALL"' \
    _ "$_SCRIPT" "$_ID1" "${_BLOCK1[@]}"
}

# 期待する出力の 1 行を表示する。$1: Case ID、$2 以降: 正規化済みブロックの各行
_hash_line() {
  local id="$1"
  shift
  printf '%s %s\n' "$id" "$(cd "$_FIXTURE" && printf '%s\n' "$@" | git hash-object --stdin)"
}

# --- テスト本体 ---

# Case ブロックの抽出、正規化、ハッシュ
# 責務: 指定した Case ID ごとに、tasks ファイルから抽出して正規化したブロックのハッシュを出力する。
# 検証: ID の指定順の出力とファイルに無い ID、チェックボックス、改行コード、空白の正規化、
# 行の変更や全角空白の扱い、ブロックの終端
Describe 'Given: T-HSH-CSHS: case_hashes()'
  BeforeEach '_setup_fixture'
  AfterEach '_teardown_fixture'

  Describe 'When: the ID of a Case in the file is given'
    Describe 'Then: the hash of its block is printed'
      It '[Normal] T-HSH-CSHS-01: prints the ID and the hash of its block'
        _write_tasks "${_BLOCK1[@]}"
        When run _run_script tasks.md "$_ID1"
        The status should be success
        The output should equal "$(_hash_line "$_ID1" "${_BLOCK1[@]}")"
      End
    End
  End

  Describe 'When: several Case IDs are given'
    Describe 'Then: one line per ID is printed in argument order'
      It '[Normal] T-HSH-CSHS-02: prints one line per ID in argument order'
        _write_tasks "${_BLOCK1[@]}" "${_BLOCK2[@]}"
        When run _run_script tasks.md "$_ID2" "$_ID1"
        The status should be success
        The line 1 of output should equal "$(_hash_line "$_ID2" "${_BLOCK2[@]}")"
        The line 2 of output should equal "$(_hash_line "$_ID1" "${_BLOCK1[@]}")"
        The lines of output should equal 2
      End
    End
  End

  Describe 'When: an ID of a Case that is not in the file is given'
    Describe 'Then: the line of that ID says missing'
      It '[Error] T-HSH-CSHS-09: prints missing for a Case that is not in the file'
        _write_tasks "${_BLOCK1[@]}"
        When run _run_script tasks.md "$_ID2" "$_ID1"
        The status should be success
        The line 1 of output should equal "${_ID2} missing"
        The line 2 of output should equal "$(_hash_line "$_ID1" "${_BLOCK1[@]}")"
        The lines of output should equal 2
      End
    End
  End

  Describe 'When: the checkbox of the Case line holds a marker'
    Describe 'Then: the hash is that of the unchecked block'
      # 枝番、チェックボックスの中の文字
      Parameters
        '01' ' '
        '02' x
        '03' X
      End

      It "[Normal] T-HSH-CSHS-03-$1: hashes a Case marked [$2] as an unchecked one"
        _write_tasks "- [$2] **${_ID1}**: greets" "$_GIVEN" "$_EXPECTED"
        When run _run_script tasks.md "$_ID1"
        The status should be success
        The output should equal "$(_hash_line "$_ID1" "${_BLOCK1[@]}")"
      End
    End
  End

  Describe 'When: the file has CRLF endings, trailing whitespace, or blank lines'
    Describe 'Then: the hash is that of the normalized block'
      It '[Edge] T-HSH-CSHS-04: hashes a CRLF file as an LF file'
        _write_tasks "${_BLOCK1[@]/%/$'\r'}"
        When run _run_script tasks.md "$_ID1"
        The status should be success
        The output should equal "$(_hash_line "$_ID1" "${_BLOCK1[@]}")"
      End

      It '[Edge] T-HSH-CSHS-05: ignores trailing whitespace and blank lines'
        _write_tasks "${_BLOCK1_UNTRIMMED[@]}"
        When run _run_script tasks.md "$_ID1"
        The status should be success
        The output should equal "$(_hash_line "$_ID1" "${_BLOCK1[@]}")"
      End
    End
  End

  Describe 'When: the Expected line of the Case is changed'
    Describe 'Then: the hash changes'
      It '[Normal] T-HSH-CSHS-08: changes the hash for a changed Expected line'
        _write_tasks "${_BLOCK1[0]}" "$_GIVEN" "$_CHANGED_EXPECTED"
        When run _run_script tasks.md "$_ID1"
        The status should be success
        The output should equal "$(_hash_line "$_ID1" "${_BLOCK1[0]}" "$_GIVEN" "$_CHANGED_EXPECTED")"
        The output should not equal "$(_hash_line "$_ID1" "${_BLOCK1[@]}")"
      End
    End
  End

  Describe 'When: whitespace inside a line of the block differs'
    Describe 'Then: the hash changes'
      # 枝番、説明、Given の行
      Parameters
        '01' 'inside a value' '  - Given: a user "Alice"'
        '02' 'in the indentation' '    - Given: a user " Alice "'
      End

      It "[Edge] T-HSH-CSHS-06-$1: changes the hash for a difference $2"
        _write_tasks "${_BLOCK1[0]}" "$3" "$_EXPECTED"
        When run _run_script tasks.md "$_ID1"
        The status should be success
        The output should equal "$(_hash_line "$_ID1" "${_BLOCK1[0]}" "$3" "$_EXPECTED")"
        The output should not equal "$(_hash_line "$_ID1" "${_BLOCK1[@]}")"
      End
    End
  End

  Describe 'When: a line of the block ends with a full-width space'
    Describe 'Then: the space is hashed as content'
      # 枝番、呼び出し元のロケール
      Parameters
        '01' C
        '02' C.UTF-8
      End

      It "[Edge] T-HSH-CSHS-10-$1: keeps it as content under LC_ALL=$2"
        _write_tasks "${_BLOCK1[0]}" "${_GIVEN}${_WIDE_SPACE}" "$_EXPECTED"
        When run _run_script_in_locale "$2" tasks.md "$_ID1"
        The status should be success
        The output should equal "$(_hash_line "$_ID1" "${_BLOCK1[0]}" "${_GIVEN}${_WIDE_SPACE}" "$_EXPECTED")"
        The output should not equal "$(_hash_line "$_ID1" "${_BLOCK1[@]}")"
      End
    End
  End

  Describe 'When: a line of the block starts with a full-width space'
    Describe 'Then: the block ends before that line'
      # 枝番、呼び出し元のロケール
      Parameters
        '01' C
        '02' C.UTF-8
      End

      It "[Edge] T-HSH-CSHS-11-$1: does not count it as indentation under LC_ALL=$2"
        _write_tasks "${_BLOCK1[0]}" "${_WIDE_SPACE}${_GIVEN}" "$_EXPECTED"
        When run _run_script_in_locale "$2" tasks.md "$_ID1"
        The status should be success
        The output should equal "$(_hash_line "$_ID1" "${_BLOCK1[0]}")"
        The output should not equal "$(_hash_line "$_ID1" "${_BLOCK1[@]}")"
      End
    End
  End

  Describe 'When: a section or another Case follows the block'
    Describe 'Then: the block ends before it'
      # 枝番、説明、ブロックの後に挿入する行
      Parameters
        '01' 'a horizontal rule' '---'
        '02' 'a heading' '### T-01-02: next'
        '03' 'a comment' '<!-- note -->'
        '04' 'the next Case' "- [ ] **${_ID2}**: parts"
      End

      It "[Edge] T-HSH-CSHS-07-$1: ends the block before $2"
        _write_tasks "${_BLOCK1[@]}" '' "$3" "$_SECTION_LINE"
        When run _run_script tasks.md "$_ID1"
        The status should be success
        The output should equal "$(_hash_line "$_ID1" "${_BLOCK1[@]}")"
      End
    End
  End
End

# Case ブロックの抽出と正規化
# 責務: tasks ファイルの行から、指定した Case の正規化済みブロックを C ロケールで出力する。
# 検証: スクリプトを source した呼び出し元のロケールが、呼び出し後も変わらないこと
Describe 'Given: T-HSH-CSBK: case_block()'
  Describe 'When: a script that sourced it calls it'
    Describe 'Then: the locale of the caller is unchanged'
      It '[Edge] T-HSH-CSBK-01: leaves the locale of a sourcing caller unchanged'
        When run _locale_after_case_block C.UTF-8
        The status should be success
        The output should equal C.UTF-8
      End
    End
  End
End

# コマンドライン引数の検査
# 責務: 引数を検査し、usage の表示、エラーの報告、case_hashes の実行のいずれかを行う。
# 検証: -h と --help の usage、引数の不足、読めない tasks ファイル、Case ID でない引数
Describe 'Given: T-HSH-CSMN: main()'
  BeforeEach '_setup_fixture'
  AfterEach '_teardown_fixture'

  Describe 'When: a help option is given'
    Describe 'Then: the usage is printed'
      # 枝番、オプション
      Parameters
        '01' -h
        '02' --help
      End

      It "[Normal] T-HSH-CSMN-01-$1: $2 prints the usage"
        When run _run_script "$2"
        The status should be success
        The output should equal "$_USAGE"
        The stderr should equal ''
      End
    End
  End

  Describe 'When: fewer than 2 arguments are given'
    Describe 'Then: the arguments are rejected'
      # 枝番、説明、引数 (空白区切り)
      Parameters
        '01' 'no argument' ''
        '02' 'a tasks file only' 'tasks.md'
        '03' 'a Case ID only' "$_ID1"
      End

      It "[Error] T-HSH-CSMN-02-$1: rejects $2"
        _write_tasks "${_BLOCK1[@]}"
        # 空白区切りの引数を分けて渡す。空文字列は引数なしになる
        # shellcheck disable=SC2086
        When run _run_script $3
        The status should equal 1
        The output should equal ''
        The stderr should equal "$_TOO_FEW"
      End
    End
  End

  Describe 'When: the tasks file cannot be read'
    Describe 'Then: the tasks file is rejected'
      # 枝番、説明、tasks ファイルの引数
      Parameters
        '01' 'a missing file' gone.md
        '02' 'a directory' .
      End

      It "[Error] T-HSH-CSMN-03-$1: rejects $2"
        When run _run_script "$3" "$_ID1"
        The status should equal 1
        The output should equal ''
        The stderr should equal "Error: cannot read the tasks file: $3"
      End
    End
  End

  Describe 'When: an argument after the tasks file is not a Case ID'
    Describe 'Then: that argument is rejected'
      # 枝番、説明、引数。先に正しい ID を渡し、出力が 1 行も無いことを確かめる
      Parameters
        '01' 'a Scenario ID' T-01-01
        '02' 'a one-digit part' T-01-01-1
        '03' 'a three-digit part' T-001-01-01
        '04' 'another prefix' N-01-01-01
        '05' 'text before the ID' xT-01-01-01
        '06' 'text after the ID' T-01-01-01x
        '07' 'a pattern' 'T-..-..-..'
        '08' 'an empty argument' ''
      End

      It "[Error] T-HSH-CSMN-04-$1: rejects $2"
        _write_tasks "${_BLOCK1[@]}"
        When run _run_script tasks.md "$_ID1" "$3"
        The status should equal 1
        The output should equal ''
        The stderr should equal "Error: not a Case ID: $3"
      End
    End
  End
End
