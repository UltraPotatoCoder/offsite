#!/usr/bin/env bash
# Shows the handoff notes to read before starting work and before each commit:
# first the ones on branches that are not in step-1-world yet, then the newest in it.
# At the end it says when the briefing and the plan last changed.
#
#   bash handoff/read.sh        the newest 10
#   bash handoff/read.sh 30     the newest 30, after some time away
set -eu
cd "$(git rev-parse --show-toplevel)"
newest="${1:-10}"
base=origin/step-1-world
mine="origin/$(git branch --show-current)"

branches() {
	git for-each-ref --format='%(if)%(symref)%(then)%(else)%(refname:short)%(end)' refs/remotes/origin
}

# Names every branch itself, because a copy can be set up to fetch only one of them. Without
# this, such a copy shows old notes and no warning.
if ! git fetch --quiet --prune origin '+refs/heads/*:refs/remotes/origin/*' ||
		! git rev-parse --quiet --verify "$base^{commit}" >/dev/null; then
	cat <<-'END'

		!!! WARNING: COULD NOT GET THE NEWEST NOTES FROM GITHUB. No notes are shown.
		!!! Somebody may have claimed the files you need. Do not start work and do not commit.
		!!! Look at the error above, and run this again. If it keeps failing, tell the person you work for.
	END
	exit 1
fi
echo "=== UP TO DATE: got all $(branches | grep -c .) branches from GitHub"

show() { # branch, file
	printf '\n--- %s (%s)\n' "$2" "$1"
	git show "$1:$2"
}

printf '\n=== IN PROGRESS: on other branches, not in step-1-world yet\n'
shown=" "
for branch in $(branches); do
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

printf '\n=== DOCUMENTS: read each one that changed since you last read it\n'
# When it reached step-1-world, which can be long after it was written on a branch.
for document in docs/briefing.md docs/plan.md; do
	printf '%s last changed %s\n' "$document" "$(git log -1 --first-parent --format='%cr (%h, %s)' "$base" -- "$document")"
done
echo "To read the newest version: git show $base:docs/plan.md"
if [ "$(git rev-parse --is-shallow-repository)" = true ]; then
	echo "This copy has only part of the history, so these times can be too recent."
fi
