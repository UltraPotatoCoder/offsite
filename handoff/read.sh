#!/usr/bin/env bash
# Shows the handoff notes to read before starting work and before each commit:
# first the ones on branches that are not in step-1-world yet, then the newest in it.
# At the end it says when the briefing last changed.
#
#   bash handoff/read.sh        the newest 10
#   bash handoff/read.sh 30     the newest 30, after some time away
set -eu
cd "$(git rev-parse --show-toplevel)"
newest="${1:-10}"
base=origin/step-1-world
mine="origin/$(git branch --show-current)"

git fetch --quiet --prune origin || { echo "Could not fetch, so these notes may be old."; exit 1; }

show() { # branch, file
	printf '\n--- %s (%s)\n' "$2" "$1"
	git show "$1:$2"
}

echo "=== IN PROGRESS: on other branches, not in step-1-world yet"
shown=" "
for branch in $(git for-each-ref --format='%(if)%(symref)%(then)%(else)%(refname:short)%(end)' refs/remotes/origin); do
	if [ "$branch" = "$mine" ]; then continue; fi
	for note in $(git diff --no-renames --name-only --diff-filter=A "$base" "$branch" -- 'handoff/2*.md'); do
		case "$shown" in *" $note "*) continue ;; esac
		shown="$shown$note "
		show "$branch" "$note"
	done
done
if [ "$shown" = " " ]; then echo "None."; fi

printf '\n=== FINISHED: the newest %s in step-1-world\n' "$newest"
for note in $(git ls-tree --name-only "$base" handoff/ | grep '^handoff/2.*\.md$' | sort | tail -n "$newest"); do
	show "$base" "$note"
done

printf '\n=== BRIEFING: docs/briefing.md last changed %s\n' "$(git log -1 --format='%cr (%h, %s)' "$base" -- docs/briefing.md)"
echo "Read it if you have not since then: git show $base:docs/briefing.md"
