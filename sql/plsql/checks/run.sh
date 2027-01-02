#!/usr/bin/env bash
# Generate the parser with ANTLR 4.13.1 and run the Java base-class checks.
# Usage: run.sh <antlr4-complete.jar>   (or set ANTLR_JAR)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
GRAMMAR="$ROOT/sql/plsql"
CHECKS="$GRAMMAR/checks"
JAR="${1:-${ANTLR_JAR:-}}"
if [ -z "$JAR" ]; then
  echo "usage: $0 <antlr4-complete.jar> (or set ANTLR_JAR)" >&2
  exit 2
fi

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/gen" "$WORK/classes"

java -Xmx1024m -jar "$JAR" -o "$WORK/gen" -encoding UTF-8 -listener -visitor \
  "$GRAMMAR/PlSqlLexer.g4" "$GRAMMAR/PlSqlParser.g4"
javac -J-Xmx1024m -nowarn -encoding UTF-8 -cp "$JAR" -d "$WORK/classes" \
  "$GRAMMAR/Java/PlSqlLexerBase.java" \
  "$GRAMMAR/Java/PlSqlParserBase.java" \
  "$WORK"/gen/*.java \
  "$CHECKS"/ContextStateCheck.java \
  "$CHECKS"/RemarkVisibilityCheck.java \
  "$CHECKS"/TrustedStandardApiCheck.java \
  "$CHECKS"/TrustedSysTypeApiCheck.java

CP="$WORK/classes:$JAR"
java -Xmx1024m -Xss64m -cp "$CP" ContextStateCheck \
  "$GRAMMAR/more-examples/internal_standard_combined_boundaries.sql" \
  "$GRAMMAR"/more-examples/internal_standard_exception_init_*_invalid.sql \
  "$GRAMMAR/more-examples/exception_init_quoted_number_invalid.sql"
java -Xmx1024m -Xss64m -cp "$CP" RemarkVisibilityCheck \
  "$GRAMMAR/examples/remark_plsql_identifiers.sql"
java -Xmx1024m -Xss64m -cp "$CP" TrustedStandardApiCheck
java -Xmx1024m -Xss64m -cp "$CP" TrustedSysTypeApiCheck "$ROOT"
