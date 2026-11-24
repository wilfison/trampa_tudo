#!/usr/bin/env bash
#
# Hook PostToolUse (Edit/Write) do Claude Code: corrige automaticamente o arquivo recém gravado,
# para a rodada "escreve, roda lint, corrige, relê" não se repetir a cada arquivo:
#
#   .rb, .rake, Gemfile    rubocop -A
#   .haml                  haml-lint -a
#   .js, .mjs              eslint --fix (o Prettier roda como regra do ESLint)
#   .scss, .css            prettier --write
#
# Nunca bloqueia a ferramenta. O que o auto-correct não resolveu volta ao agente como
# additionalContext (stdout comum de PostToolUse não chega ao modelo).

set -uo pipefail

cd "$(dirname "$0")/../.." || exit 0
raiz="$PWD"

arquivo="$(jq -r '.tool_input.file_path // empty' 2>/dev/null)"
[ -n "$arquivo" ] && [ -f "$arquivo" ] || exit 0

# Só arquivos do projeto, fora de dependências e saídas de build.
case "$arquivo" in
  "$raiz"/*) ;;
  /*) exit 0 ;;
esac
case "$arquivo" in
  */node_modules/*|*/vendor/*|*/app/assets/builds/*|*/tmp/*|*/db/*schema.rb) exit 0 ;;
esac

case "$arquivo" in
  *.rb|*.rake|*/Gemfile|*.gemspec|*.ru)
    restante="$(bin/rubocop -A --format simple --force-exclusion "$arquivo" 2>/dev/null \
      | grep -E '^[A-Z]: ' | grep -v '\[Corrected\]')"
    ;;
  *.haml)
    restante="$(bin/haml-lint -a "$arquivo" 2>/dev/null | grep -E '\[(W|E)\]' | grep -v '\[Corrected\]')"
    ;;
  *.js|*.mjs)
    restante="$(node_modules/.bin/eslint --fix --no-warn-ignored --format compact "$arquivo" 2>&1 \
      | grep -E ': line [0-9]+, col [0-9]+, (Error|Warning)|^Error|Oops')"
    ;;
  *.scss|*.css)
    restante="$(node_modules/.bin/prettier --write --log-level warn "$arquivo" 2>&1)"
    ;;
  *) exit 0 ;;
esac

[ -n "$restante" ] || exit 0

mensagem="lint-on-save ($arquivo): ofensas que o auto-correct não resolveu:
$restante"

jq -n --arg msg "$mensagem" \
  '{hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext: $msg}}'

exit 0
