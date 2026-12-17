# Source in Git Bash from the repository root.
export PATH="$PWD/../bin:$PATH"
export KUBECONFIG="$(cygpath -w "$PWD/../bin/ssed.kubeconfig")"
unset MSYS_NO_PATHCONV
jq() { jq.exe -b "$@"; }
export -f jq
