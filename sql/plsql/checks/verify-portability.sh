#!/usr/bin/env bash
# Portability gate: no target-specific grammar code, and every parser base
# carries the predicates used by the grammar. Also generates the transformed
# Python parser and byte-compiles it.
# Usage: verify-portability.sh <antlr4-complete.jar>   (or set ANTLR_JAR)
set -euo pipefail

CHECKS="$(cd "$(dirname "$0")" && pwd)"
G="$(cd "$CHECKS/.." && pwd)"
JAR="${1:-${ANTLR_JAR:-}}"
if [ -z "$JAR" ]; then
  echo "usage: $0 <antlr4-complete.jar> (or set ANTLR_JAR)" >&2
  exit 2
fi
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# Grammar-level portability: no Java locals / boolean predicates / negation.
if grep -nE '\blocals[[:space:]]*\[|\$[A-Za-z_][A-Za-z0-9_]*[[:space:]]*=|!this\.' "$G/PlSqlParser.g4"; then
  echo "PORTABILITY FAILURE: target-specific grammar code remains" >&2
  exit 1
fi

# Base methods used by the grammar must exist in every target base.
for target in Antlr4ng Cpp CSharp Dart Go Java JavaScript Python3 TypeScript; do
  for method in isNewlineSeparator isNotMleStatementStart isProtectedStandardExceptionInit isQuotedNegativeInteger isProtectedStandardSpecPragma isProtectedStandardSpecRoutine isProtectedStandardOperatorName isProtectedStandardInterfaceName isProtectedStandardCollectionParameter isProtectedSysOpaqueType; do
    if ! grep -Rqs "$method" "$G/$target"; then
      echo "PORTABILITY FAILURE: $target has no $method" >&2
      exit 1
    fi
  done
done

python3 "$CHECKS/verify-standard-inventory.py" "$G"

cp "$G/PlSqlLexer.g4" "$G/PlSqlParser.g4" \
   "$G/Python3/PlSqlLexerBase.py" "$G/Python3/PlSqlParserBase.py" \
   "$G/Python3/transformGrammar.py" "$TMP/"
(
  cd "$TMP"
  python3 transformGrammar.py >/dev/null
  java -Xmx1024m -jar "$JAR" -Dlanguage=Python3 \
    -o gen PlSqlLexer.g4 PlSqlParser.g4 >/dev/null
)
python3 -m py_compile "$TMP"/gen/*.py "$TMP/PlSqlLexerBase.py" "$TMP/PlSqlParserBase.py"
echo "PORTABILITY OK (Python transform + py_compile)"
