#!/usr/bin/env bash
# Runs every ```bash block in a chapter README, in order, exactly as a
# reader would type it. Used by CI so the chapters can't drift from what
# actually works. You can use it too: make chapter N=02
#
# Markers, placed on the line just above a code block:
#   <!-- ci: skip -->         not run in CI (installs, cd, pure examples)
#   <!-- ci: expect-fail -->  the block must fail, for example a refused request
#
# Inside the script, "terraform apply/destroy" get -auto-approve, because
# CI can't type "yes".
set -euo pipefail

chapter_dir="${1:?usage: run-chapter.sh chapters/NN-name}"
readme="$chapter_dir/README.md"
[[ -f "$readme" ]] || { echo "no README in $chapter_dir" >&2; exit 1; }

script="$(mktemp)"
trap 'rm -f "$script"' EXIT

cat > "$script" <<'PRELUDE'
set -euo pipefail
terraform() {
  case "$1" in
    apply|destroy)
      # A block that pipes into apply (chapter 04's lock demo) answers the
      # prompt itself, so leave the prompt in place for it.
      if [[ -p /dev/stdin ]]; then
        TF_INPUT=1 command terraform "$@"
      else
        command terraform "$@" -auto-approve -input=false
      fi ;;
    init)
      if [[ " $* " == *" -migrate-state "* ]]; then
        command terraform "$@" -force-copy -input=false
      else
        command terraform "$@" -input=false
      fi ;;
    *) command terraform "$@" ;;
  esac
}
step() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
PRELUDE

python3 - "$readme" >> "$script" <<'PY'
import re, sys, shlex
text = open(sys.argv[1]).read().splitlines()
marker, in_block, block, n = None, False, [], 0
out = []
for line in text:
    if not in_block:
        m = re.match(r"\s*<!--\s*ci:\s*([a-z-]+)\s*-->", line)
        if m:
            marker = m.group(1)
            continue
        if line.strip() == "```bash":
            in_block, block = True, []
            continue
        if line.strip():
            marker = None
    else:
        if line.strip() == "```":
            in_block = False
            n += 1
            body = "\n".join(block)
            first = block[0] if block else ""
            if marker == "skip":
                out.append(f"step {shlex.quote(f'block {n}: skipped in CI')}")
            elif marker == "expect-fail":
                out.append(f"step {shlex.quote(f'block {n} (must fail): {first}')}")
                out.append(f"if ( set -e\n{body}\n); then echo 'expected this block to fail, it passed' >&2; exit 1; fi")
                out.append("echo 'failed as expected'")
            else:
                out.append(f"step {shlex.quote(f'block {n}: {first}')}")
                out.append(body)
            marker = None
            continue
        block.append(line)
print("\n".join(out))
PY

cd "$chapter_dir"
bash "$script" < /dev/null
