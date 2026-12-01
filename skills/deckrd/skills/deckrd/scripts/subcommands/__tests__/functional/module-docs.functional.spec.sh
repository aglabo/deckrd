#!/usr/bin/env bash
# module-docs.functional.spec.sh - ShellSpec functional tests for module-docs.sh
#
# Functional test design:
#   - module-docs.sh はサブプロセスとして bash で実行する。
#   - SESSION_FILE と docs の基点はケースごとに明示して環境に載せる。
#   - 読み書きはすべて tmpdir に閉じ込める。
#
# Copyright (c) 2026- atsushifx <https://github.com/atsushifx>
#
# This software is released under the MIT License.
# https://opensource.org/licenses/MIT

# shellcheck disable=SC1090,SC1091,SC2287
# cspell:words MDOCF

# ============================================================================
# テスト基盤
# ============================================================================

_RUNTIME_BOOTSTRAP="${SHELLSPEC_PROJECT_ROOT}/skills/deckrd/skills/deckrd/scripts/libs/bootstrap.lib.sh"
. "$_RUNTIME_BOOTSTRAP" --no-finalize
unset _RUNTIME_BOOTSTRAP

Include "${SHELLSPEC_SPECFILE%/*}/../spec_helper.sh"

# ============================================================================
# テスト対象
# ============================================================================

# ${SUBCOMMANDS_DIR}/module-docs.sh はサブプロセスとして起動するため、source では取り込まない。

# ============================================================================
# 内部ヘルパー
# ============================================================================

# 定数

# _REPO_SUBDIR - T-SUB-MDOCF-16 で起動元にするサブディレクトリ
readonly _REPO_SUBDIR='sub/dir'

# 関数

# _write_session - session.json を tmpdir に書き出す
#
# @arg $1 string session.json の本文
# @return 0 on success
_write_session() {
  printf '%s\n' "$1" >"${DECKRD_LOCAL}/session.json"
}

# _exec_module_docs - tmpdir の session.json を指定して module-docs.sh を起動する
#
# docs の基点に関わる環境変数は呼び出し側が整える。
#
# @arg $@ string module-docs.sh へ渡す引数
# @return module-docs.sh の終了ステータス
# @stdout module-docs.sh の標準出力
# @stderr module-docs.sh の標準エラー出力
_exec_module_docs() {
  SESSION_FILE="${DECKRD_LOCAL}/session.json" \
    bash "${SUBCOMMANDS_DIR}/module-docs.sh" "$@" </dev/null
}

# _run_module_docs - DECKRD_DOCS を未設定にして module-docs.sh を起動する
#
# 前提: setup_deckrd_tmpdir と session.json の書き出しが済んでいること。
#
# @arg $@ string module-docs.sh へ渡す引数
# @return module-docs.sh の終了ステータス
# @stdout module-docs.sh の標準出力
# @stderr module-docs.sh の標準エラー出力
_run_module_docs() {
  (
    unset DECKRD_DOCS
    _exec_module_docs "$@"
  )
}

# _run_module_docs_overriding - DECKRD_DOCS を指定して module-docs.sh を起動する
#
# @arg $1 string DECKRD_DOCS に指定するディレクトリ
# @arg $@ string module-docs.sh へ渡す引数
# @return module-docs.sh の終了ステータス
# @stdout module-docs.sh の標準出力
# @stderr module-docs.sh の標準エラー出力
_run_module_docs_overriding() {
  (
    export DECKRD_DOCS="$1"
    shift
    _exec_module_docs "$@"
  )
}

# _run_module_docs_with_local_data - SESSION_FILE と DECKRD_DOCS を未設定にして module-docs.sh を起動する
#
# @arg $1 string DECKRD_LOCAL_DATA に指定するディレクトリ
# @arg $@ string module-docs.sh へ渡す引数
# @return module-docs.sh の終了ステータス
# @stdout module-docs.sh の標準出力
# @stderr module-docs.sh の標準エラー出力
_run_module_docs_with_local_data() {
  (
    unset SESSION_FILE DECKRD_DOCS
    export DECKRD_LOCAL_DATA="$1"
    shift
    bash "${SUBCOMMANDS_DIR}/module-docs.sh" "$@" </dev/null
  )
}

# _write_session_with_documents - deckrd/mod の documents を指定して session.json を書き出す
#
# @arg $1 string documents の JSON オブジェクト
# @return 0 on success
_write_session_with_documents() {
  _write_session "{ \"active\": \"deckrd/mod\", \"modules\": { \"deckrd/mod\": { \"documents\": $1 } } }"
}

# _write_doc - deckrd/mod の docs ディレクトリにファイルを書き出す (末尾改行は付けない)
#
# @arg $1 string モジュールディレクトリからの相対パス
# @arg $2 string 本文
# @arg $3 string docs の基点ディレクトリ (省略時は DECKRD_DOCS_DIR)
# @return 0 on success
_write_doc() {
  local _path="${3:-$DECKRD_DOCS_DIR}/deckrd/mod/$1"
  mkdir -p "${_path%/*}"
  printf '%s' "$2" >"$_path"
}

# _run_module_docs_in_repo_subdir - 一時 git リポジトリのサブディレクトリから module-docs.sh を起動する
#
# PROJECT_ROOT と docs の基点指定をすべて外し、スクリプト自身にリポジトリルートを解決させる。
#
# @arg $@ string module-docs.sh へ渡す引数
# @return module-docs.sh の終了ステータス
# @stdout module-docs.sh の標準出力
# @stderr module-docs.sh の標準エラー出力
_run_module_docs_in_repo_subdir() {
  local _repo="${DECKRD_TMPDIR}/repo"
  git init -q "$_repo"
  mkdir -p "${_repo}/${_REPO_SUBDIR}"

  (
    unset PROJECT_ROOT DECKRD_DOCS DECKRD_DOCS_DIR
    cd "${_repo}/${_REPO_SUBDIR}" && _exec_module_docs "$@"
  )
}

# _repo_root - 一時 git リポジトリのルートを git が報告する形で返す
#
# @return 0 on success
# @stdout リポジトリルートの絶対パス
_repo_root() {
  git -C "${DECKRD_TMPDIR}/repo" rev-parse --show-toplevel
}

# _setup_requirements_list - b.md, a.md の順に登録する。本文は末尾改行なしで、次のヘッダー行が独立することを見る
#
# @return 0 on success
_setup_requirements_list() {
  _write_session_with_documents '{ "requirements_files": ["b.md", "a.md"] }'
  _write_doc requirements/b.md 'BODY-B'
  _write_doc requirements/a.md 'BODY-A'
}

# _setup_specifications_single - _files を持たず単一キーだけを持つ specifications を用意する
#
# @return 0 on success
_setup_specifications_single() {
  _write_session_with_documents '{ "specifications": "spec-main.md" }'
  _write_doc specifications/spec-main.md 'BODY-SPEC'
}

# _setup_implementation_default - documents が空で、既定名の implementation.md だけがある状態を用意する
#
# @return 0 on success
_setup_implementation_default() {
  _write_session_with_documents '{}'
  _write_doc implementation/implementation.md 'BODY-IMPL'
}

# _setup_decision_records - モジュール直下の decision-records.md を用意する
#
# @return 0 on success
_setup_decision_records() {
  _write_session_with_documents '{}'
  _write_doc decision-records.md 'BODY-DR'
}

# _setup_universal_dictionary - モジュール直下の universal-dictionary.md を用意する
#
# @return 0 on success
_setup_universal_dictionary() {
  _write_session_with_documents '{}'
  _write_doc universal-dictionary.md 'BODY-UD'
}

# _setup_missing_listed_file - 一覧の 2 件目が存在しない requirements を用意する
#
# @return 0 on success
_setup_missing_listed_file() {
  _write_session_with_documents '{ "requirements_files": ["a.md", "missing.md"] }'
  _write_doc requirements/a.md 'BODY-A'
}

# _setup_unreadable_listed_file - 一覧の 2 件目 (_UNREADABLE_DOC) が読めない requirements を用意する
#
# @return 0 on success
_setup_unreadable_listed_file() {
  _UNREADABLE_DOC="${DECKRD_DOCS_DIR}/deckrd/mod/requirements/b.md"
  _write_session_with_documents '{ "requirements_files": ["a.md", "b.md"] }'
  _write_doc requirements/a.md 'BODY-A'
  _write_doc requirements/b.md 'BODY-B'
  chmod 000 "$_UNREADABLE_DOC"
}

# _still_readable - chmod 000 後も読めるか調べる (root や権限を持たないファイルシステム)
#
# @arg $1 string ファイルパス
# @return 0 if readable, 1 otherwise
_still_readable() {
  [[ -r $1 ]]
}

# _setup_unlisted_files -一覧のファイルのほかに rev・分割インデックス・一覧外ファイルを置く
#
# @return 0 on success
_setup_unlisted_files() {
  _write_session_with_documents '{ "implementation_files": ["implementation-1.md"] }'
  _write_doc implementation/implementation-1.md 'BODY-1'
  _write_doc implementation/implementation-1.rev.md 'BODY-REV'
  _write_doc implementation/implementation.md 'BODY-INDEX'
  _write_doc implementation/extra.md 'BODY-EXTRA'
}

# _setup_empty_files_list - requirements_files が空配列で単一キーを持つ状態を用意する
#
# @return 0 on success
_setup_empty_files_list() {
  _write_session_with_documents '{ "requirements_files": [], "requirements": "req-main.md" }'
  _write_doc requirements/req-main.md 'BODY-REQ'
}

# _setup_split_index_without_files - _files を持たず分割インデックスだけを指す specifications を用意する
#
# @return 0 on success
_setup_split_index_without_files() {
  _write_session_with_documents '{ "specifications": "specifications-index.md" }'
  _write_doc specifications/specifications-index.md 'BODY-INDEX'
}

# _setup_split_index_with_empty_files - 空の _files と分割インデックスを指す specifications を用意する
#
# @return 0 on success
_setup_split_index_with_empty_files() {
  _write_session_with_documents '{ "specifications_files": [], "specifications": "specifications-index.md" }'
  _write_doc specifications/specifications-index.md 'BODY-INDEX'
}

# _setup_split_index_with_files - 分割インデックスと非空の _files を併せ持つ specifications を用意する
#
# @return 0 on success
_setup_split_index_with_files() {
  local _documents='{ "specifications": "specifications-index.md", "specifications_files": ["specifications-1.md"] }'
  _write_session_with_documents "$_documents"
  _write_doc specifications/specifications-index.md 'BODY-INDEX'
  _write_doc specifications/specifications-1.md 'BODY-1'
}

# _setup_paths_with_space - 空白入りの docs 基点 (_SPACE_DOCS) とファイル名を用意する
#
# @return 0 on success
_setup_paths_with_space() {
  _SPACE_DOCS="${DECKRD_TMPDIR}/docs with space"
  _write_session_with_documents '{ "requirements_files": ["my req.md"] }'
  _write_doc 'requirements/my req.md' 'BODY-SP' "$_SPACE_DOCS"
}

# _setup_session_in_local_data - session.json を <tmp>/local (_LOCAL_DATA) にだけ置く
#
# @return 0 on success
_setup_session_in_local_data() {
  _LOCAL_DATA="${DECKRD_TMPDIR}/local"
  mkdir -p "$_LOCAL_DATA"
  DECKRD_LOCAL="$_LOCAL_DATA" _write_session_with_documents '{}'
}

# ============================================================================
# テスト本体
# ============================================================================

# module-docs.sh: アクティブモジュールの docs の場所と内容を出力する
Describe "T-SUB-MDOCF: module-docs.sh"
  BeforeEach 'setup_deckrd_tmpdir'
  AfterEach 'teardown_deckrd_tmpdir'

  # --dir: 基点ディレクトリを解決して出力する
  Describe "Given: アクティブモジュール deckrd/mod を持つ session.json"
    BeforeEach '_write_session_with_documents "{}"'

    Describe "When: --dir を指定して実行する"
      Describe "Then: モジュールの docs ディレクトリを出力する"
        It "[Normal] T-SUB-MDOCF-01: DECKRD_DOCS_DIR 配下のモジュールディレクトリを出力する"
          When call _run_module_docs --dir
          The status should be success
          The output should eq "${DECKRD_DOCS_DIR}/deckrd/mod"
        End
      End
    End

    Describe "When: DECKRD_DOCS を指定して --dir を実行する"
      Describe "Then: DECKRD_DOCS 配下のモジュールディレクトリを出力する"
        It "[Normal] T-SUB-MDOCF-02: DECKRD_DOCS が基点ディレクトリを上書きする"
          When call _run_module_docs_overriding "${DECKRD_TMPDIR}/override" --dir
          The status should be success
          The output should eq "${DECKRD_TMPDIR}/override/deckrd/mod"
        End
      End
    End
  End

  # <doc>: 対象ドキュメントを選択して出力する
  Describe "Given: ドキュメントを持つモジュール"
    Describe "When: requirements_files を持つ requirements を指定する"
      BeforeEach '_setup_requirements_list'

      Describe "Then: 記載順にヘッダー行と本文を出力する"
        It "[Normal] T-SUB-MDOCF-03: requirements_files の順に各ファイルを出力する"
          When call _run_module_docs requirements
          The status should be success
          The line 1 of output should eq "FILE: requirements/b.md"
          The line 2 of output should eq "BODY-B"
          The line 3 of output should eq "FILE: requirements/a.md"
          The line 4 of output should eq "BODY-A"
          The lines of output should eq 4
        End
      End
    End

    Describe "When: _files が無い specifications を指定する"
      BeforeEach '_setup_specifications_single'

      Describe "Then: 単一キーのファイルを出力する"
        It "[Normal] T-SUB-MDOCF-04: documents.specifications のファイルを出力する"
          When call _run_module_docs specifications
          The status should be success
          The output should eq "FILE: specifications/spec-main.md
BODY-SPEC"
        End
      End
    End

    Describe "When: 両キーが無い implementation を指定する"
      BeforeEach '_setup_implementation_default'

      Describe "Then: 既定名のファイルを出力する"
        It "[Normal] T-SUB-MDOCF-05: implementation.md を出力する"
          When call _run_module_docs implementation
          The status should be success
          The output should eq "FILE: implementation/implementation.md
BODY-IMPL"
        End
      End
    End

    Describe "When: decision-records を指定する"
      BeforeEach '_setup_decision_records'

      Describe "Then: モジュール直下の固定ファイルを出力する"
        It "[Normal] T-SUB-MDOCF-06: decision-records.md を出力する"
          When call _run_module_docs decision-records
          The status should be success
          The output should eq "FILE: decision-records.md
BODY-DR"
        End
      End
    End

    Describe "When: universal-dictionary を指定する"
      BeforeEach '_setup_universal_dictionary'

      Describe "Then: モジュール直下の固定ファイルを出力する"
        It "[Normal] T-SUB-MDOCF-07: universal-dictionary.md を出力する"
          When call _run_module_docs universal-dictionary
          The status should be success
          The output should eq "FILE: universal-dictionary.md
BODY-UD"
        End
      End
    End
  End

  # エラー: 不正な入力や状態では何も出力せず失敗する
  Describe "Given: 出力できない入力または状態"
    Describe "When: 一覧の後続ファイルが欠けている"
      BeforeEach '_setup_missing_listed_file'

      Describe "Then: 何も出力せずエラーになる"
        It "[Error] T-SUB-MDOCF-08: 欠けたファイル名を報告し、先行ファイルも出力しない"
          When call _run_module_docs requirements
          The status should eq 1
          The output should eq ""
          The error should include "Error:"
          The error should include "missing.md"
        End
      End
    End

    Describe "When: 一覧の後続ファイルが読めない"
      BeforeEach '_setup_unreadable_listed_file'

      Describe "Then: 何も出力せずエラーになる"
        It "[Error] T-SUB-MDOCF-18: 読めないファイル名を報告し、先行ファイルも出力しない"
          Skip if "chmod 000 でも読める" _still_readable "$_UNREADABLE_DOC"
          When call _run_module_docs requirements
          The status should eq 1
          The output should eq ""
          The error should include "Error:"
          The error should include "b.md"
        End
      End
    End

    Describe "When: 分割インデックスだけを持ち _files が無い specifications を指定する"
      BeforeEach '_setup_split_index_without_files'

      Describe "Then: 何も出力せずエラーになる"
        It "[Error] T-SUB-MDOCF-22: インデックス名と specifications_files の指定を報告する"
          When call _run_module_docs specifications
          The status should eq 1
          The output should eq ""
          The error should start with "Error:"
          The error should include "specifications-index.md"
          The error should include "documents.specifications_files"
        End
      End
    End

    Describe "When: 分割インデックスと空の _files を持つ specifications を指定する"
      BeforeEach '_setup_split_index_with_empty_files'

      Describe "Then: 何も出力せずエラーになる"
        It "[Error] T-SUB-MDOCF-23: 空配列でもインデックスを出力せず報告する"
          When call _run_module_docs specifications
          The status should eq 1
          The output should eq ""
          The error should start with "Error:"
          The error should include "specifications-index.md"
          The error should include "documents.specifications_files"
        End
      End
    End

    Describe "When: アクティブモジュールが無い状態で requirements を指定する"
      BeforeEach '_write_session "{ \"active\": null, \"modules\": {} }"'

      Describe "Then: 何も出力せずエラーになる"
        It "[Error] T-SUB-MDOCF-09: アクティブモジュールが無いことを報告する"
          When call _run_module_docs requirements
          The status should eq 1
          The output should eq ""
          The error should include "Error: no active module"
        End
      End
    End

    Describe "When: 未知の引数を指定する"
      BeforeEach '_write_session_with_documents "{}"'

      Describe "Then: 何も出力せずエラーになる"
        It "[Error] T-SUB-MDOCF-10: tasks はエラーになる"
          When call _run_module_docs tasks
          The status should eq 1
          The output should eq ""
          The error should include "Error:"
        End
      End
    End

    Describe "When: 引数を指定せずに実行する"
      BeforeEach '_write_session_with_documents "{}"'

      Describe "Then: 何も出力せずエラーになる"
        It "[Error] T-SUB-MDOCF-11: 引数なしはエラーになる"
          When call _run_module_docs
          The status should eq 1
          The output should eq ""
          The error should include "Error:"
        End
      End
    End

    Describe "When: --dir の後に余分な引数を指定する"
      BeforeEach '_write_session_with_documents "{}"'

      Describe "Then: 何も出力せずエラーになる"
        It "[Error] T-SUB-MDOCF-19: 余分な引数はエラーになる"
          When call _run_module_docs --dir extra
          The status should eq 1
          The output should eq ""
          The error should include "Error:"
        End
      End
    End

    Describe "When: 壊れた session.json で --dir を実行する"
      BeforeEach '_write_session "{ \"active\": \"deckrd/mod\""'

      Describe "Then: セッション読込で中断する"
        It "[Error] T-SUB-MDOCF-12: session.json が読めないことを報告する"
          When call _run_module_docs --dir
          The status should eq 1
          The output should eq ""
          The error should include "cannot read"
        End
      End
    End
  End

  # エッジケース: 除外対象、フォールバック、パス境界
  Describe "Given: 境界条件を持つモジュール"
    Describe "When: 一覧外のファイルもある implementation を指定する"
      BeforeEach '_setup_unlisted_files'

      Describe "Then: 一覧のファイルだけを出力する"
        It "[Edge] T-SUB-MDOCF-13: rev ファイル・分割インデックス・一覧外ファイルを出力しない"
          When call _run_module_docs implementation
          The status should be success
          The output should eq "FILE: implementation/implementation-1.md
BODY-1"
        End
      End
    End

    Describe "When: 分割インデックスと非空の _files を持つ specifications を指定する"
      BeforeEach '_setup_split_index_with_files'

      Describe "Then: 一覧のファイルだけを出力する"
        It "[Edge] T-SUB-MDOCF-24: 単一キーが分割インデックスでも一覧を優先する"
          When call _run_module_docs specifications
          The status should be success
          The output should eq "FILE: specifications/specifications-1.md
BODY-1"
          The error should eq ""
        End
      End
    End

    Describe "When: _files が空配列の requirements を指定する"
      BeforeEach '_setup_empty_files_list'

      Describe "Then: 単一キーのファイルを出力する"
        It "[Edge] T-SUB-MDOCF-14: 空配列は documents.requirements にフォールバックする"
          When call _run_module_docs requirements
          The status should be success
          The output should eq "FILE: requirements/req-main.md
BODY-REQ"
        End
      End
    End

    Describe "When: 存在しない decision-records を指定する"
      BeforeEach '_write_session_with_documents "{}"'

      Describe "Then: 何も出力せず成功する"
        It "[Edge] T-SUB-MDOCF-15: 任意ドキュメントの不在はエラーにしない"
          When call _run_module_docs decision-records
          The status should be success
          The output should eq ""
          The error should eq ""
        End
      End
    End

    Describe "When: 存在しない universal-dictionary を指定する"
      BeforeEach '_write_session_with_documents "{}"'

      Describe "Then: 何も出力せず成功する"
        It "[Edge] T-SUB-MDOCF-20: 用語辞書の不在はエラーにしない"
          When call _run_module_docs universal-dictionary
          The status should be success
          The output should eq ""
          The error should eq ""
        End
      End
    End

    Describe "When: git リポジトリのサブディレクトリから --dir を実行する"
      BeforeEach '_write_session_with_documents "{}"'

      Describe "Then: リポジトリルート基準の docs ディレクトリを出力する"
        It "[Edge] T-SUB-MDOCF-16: <repo>/docs/.deckrd 配下を出力する"
          When call _run_module_docs_in_repo_subdir --dir
          The status should be success
          The output should eq "$(_repo_root)/docs/.deckrd/deckrd/mod"
        End
      End
    End

    Describe "When: SESSION_FILE を未設定にして --dir を実行する"
      BeforeEach '_setup_session_in_local_data'

      Describe "Then: DECKRD_LOCAL_DATA の session.json を読む"
        It "[Edge] T-SUB-MDOCF-21: 既定の session.json からアクティブモジュールを解決する"
          When call _run_module_docs_with_local_data "$_LOCAL_DATA" --dir
          The status should be success
          The output should eq "${DECKRD_DOCS_DIR}/deckrd/mod"
        End
      End
    End

    Describe "When: 空白を含むパスとファイル名で requirements を指定する"
      BeforeEach '_setup_paths_with_space'

      Describe "Then: ファイルを出力する"
        It "[Edge] T-SUB-MDOCF-17: 空白入りのパスを分割せずに出力する"
          When call _run_module_docs_overriding "$_SPACE_DOCS" requirements
          The status should be success
          The output should eq "FILE: requirements/my req.md
BODY-SP"
        End
      End
    End
  End
End
