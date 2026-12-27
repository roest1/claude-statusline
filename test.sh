#!/usr/bin/env bash
# Does the line draw, at every width, and never wrap? Made-up input, no login and no network:
# the optional scripts are left out of the copy it runs, so nothing is fetched.
set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
tmp="$(mktemp -d)" || exit 1
trap 'rm -rf -- "$tmp"' EXIT
mkdir "$tmp/run" "$tmp/app"
cp "$here/statusline.sh" "$tmp/statusline.sh"
git -C "$tmp/app" init -q -b main

fail=0
check() { # check <status> <what>
  if (($1 == 0)); then printf 'PASS  %s\n' "$2"; else printf 'FAIL  %s\n' "$2"; fail=1; fi
}

# draw <columns> <json>: the line as plain text, colors and links taken out.
draw() {
  env -u CLAUDE_CODE_AUTO_COMPACT_WINDOW HOME="$tmp" XDG_CONFIG_HOME="$tmp/.config" \
    XDG_RUNTIME_DIR="$tmp/run" LC_ALL=C.UTF-8 COLUMNS="$1" STATUSLINE_HOST=laptop STATUSLINE_GIT_ROW=0 \
    "$tmp/statusline.sh" <<<"$2" | sed -E 's/\x1b\[[0-9;?]*[A-Za-z]//g; s/\x1b\]8;[^\x1b\x07]*(\x1b\\|\x07)//g'
}

claude="$(jq -n --arg dir "$tmp/app" --argjson reset "$((EPOCHSECONDS + 180000))" '{
  session_id: "test", cwd: $dir, workspace: {current_dir: $dir, project_dir: $dir},
  model: {id: "claude-opus-5-6", display_name: "Opus 5.6"}, effort: {level: "medium"},
  context_window: {context_window_size: 1000000, used_percentage: 18,
    current_usage: {input_tokens: 177000, output_tokens: 0,
      cache_creation_input_tokens: 0, cache_read_input_tokens: 0}},
  rate_limits: {seven_day: {used_percentage: 42, resets_at: $reset}}}')"

wide="$(draw 160 "$claude")"
for want in laptop 'Opus 5.6' app main 400k/1M 42%; do
  grep -qF -- "$want" <<<"$wide"
  check $? "at 160 columns it shows $want"
done

bad=''
for ((c = 40; c <= 200; c += 4)); do
  out="$(draw "$c" "$claude")"
  [[ -n "$out" && "$out" != *$'\n'* ]] && ((${#out} <= c)) || bad+=" $c"
done
if [[ -z "$bad" ]]; then ok=0; else ok=1; fi
check "$ok" "one line, inside the width, from 40 to 200 columns"
((ok == 0)) || printf '      not at:%s\n' "$bad"

# The mark follows the window used_percentage is measured against, wherever it was set.
mark() { # mark <tokens> <used_percentage> <label> <what>
  local out
  out="$(draw 160 "$(jq --argjson t "$1" --argjson p "$2" \
    '.context_window += {total_input_tokens: $t, used_percentage: $p}' <<<"$claude")")"
  grep -qF -- "$3" <<<"$out"
  check $? "$4"
}
mark 186500 47 '187k/400k/1M' "the mark stays at 400k when the percentage fits it"
mark 186500 37 '187k/500k/1M' "it moves to a 500k window"
mark 186500 62 '187k/300k/1M' "it moves to a 300k window"
mark 186500 19 '187k/1M/1M' "it moves to the window's end with auto-compact off"
mark 186500 46 '187k/405k/1M' "it follows a window Claude Code raised to 404.3k"
mark 186500 0 '187k/400k/1M' "it keeps 400k before there is a percentage"

agy="$(jq '. + {product: "antigravity", terminal_width: 120} | del(.rate_limits)' <<<"$claude")"
out="$(draw 120 "$agy")"
grep -qF 'Opus 5.6' <<<"$out"
check $? "it draws for agy"

# --setup changes one key of ~/.claude.json and keeps the rest.
printf '{"keep":1}\n' >"$tmp/.claude.json"
env -u CLAUDE_CONFIG_DIR HOME="$tmp" "$tmp/statusline.sh" --setup >/dev/null
test "$(jq -c . "$tmp/.claude.json")" = '{"keep":1,"prStatusFooterEnabled":false}'
check $? "--setup turns the PR badge off and keeps the rest"

((fail == 0)) || printf '\nat 160 columns:\n%s\n' "$wide"
exit "$fail"
