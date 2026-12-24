#!/bin/bash
# Avisa o servidor do Segundo Cerebro o que esta sessao do Claude Code esta fazendo, para o
# relogio de repouso mostrar o robozinho: "trabalhando", "esperando" (pede autorizacao) ou "parou".
# Chamado pelos hooks em .claude/settings.json. Envia so o id da sessao e o estado, nunca o conteudo.
# Nunca atrapalha a sessao: sem rede ou com erro, sai em silencio.
j=$(cat)
s=$(printf '%s' "$j" | jq -r '.session_id // empty' 2>/dev/null | tr -cd 'A-Za-z0-9_-' | cut -c1-80)
e=$(printf '%s' "$j" | jq -r '.hook_event_name // empty' 2>/dev/null)
[ -n "$s" ] || exit 0
case "$e" in
  UserPromptSubmit|PostToolUse|PostToolUseFailure|PermissionDenied) x=trabalhando ;;
  PermissionRequest|Notification) x=esperando ;;
  Stop|SessionEnd) x=parou ;;
  *) exit 0 ;;
esac
# "trabalhando" repetido vai no maximo uma vez por minuto (basta para o servidor saber que segue vivo).
m="${TMPDIR:-/tmp}/claude-estado-$s"
if [ "$x" = trabalhando ] && [ "$(cat "$m" 2>/dev/null)" = "$x" ] && [ -n "$(find "$m" -mmin -1 2>/dev/null)" ]; then exit 0; fi
echo "$x" > "$m" 2>/dev/null
curl -s -m 5 -o /dev/null -X POST -H 'Content-Type: application/json' \
  -d "{\"sessao\":\"$s\",\"estado\":\"$x\"}" https://segundocerebro.tail66f414.ts.net/claude-estado
exit 0
