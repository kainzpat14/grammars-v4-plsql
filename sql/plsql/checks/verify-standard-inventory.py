#!/usr/bin/env python3
"""Verify the nine parser bases carry the same explicit PROTECTED STANDARD inventory.

The inventory is a fact-only synthetic control derived from a public older
STANDARD name collection; it is not Oracle source text. Exact string equality is
required: comma-joined or otherwise near-matching literals are not members.
"""
import re
import sys
from pathlib import Path

OPERATOR_NAMES = [
    "(+)", "!=", "!=ALL", "!=ANY",
    "!=SOME", "*", "**", "+",
    "-", "/", "<", "<=",
    "<=ALL", "<=ANY", "<=SOME", "<ALL",
    "<ANY", "<SOME", "=", "=ALL",
    "=ANY", "=SOME", ">", ">=",
    ">=ALL", ">=ANY", ">=SOME", ">ALL",
    ">ANY", ">SOME", "IS A SET", "IS DANGLING",
    "IS EMPTY", "IS INFINITE", "IS NAN", "IS NOT A SET",
    "IS NOT DANGLING", "IS NOT EMPTY", "IS NOT INFINITE", "IS NOT NAN",
    "IS NOT NULL", "IS NULL", "LIKE", "LIKE2",
    "LIKE4", "LIKEC", "MOD", "MULTISET_EXCEPT_ALL",
    "MULTISET_EXCEPT_DISTINCT", "MULTISET_INTERSECT_ALL", "MULTISET_INTERSECT_DISTINCT", "MULTISET_UNION_ALL",
    "MULTISET_UNION_DISTINCT", "NOT", "NOT_LIKE", "NOT_LIKE2",
    "NOT_LIKE4", "NOT_LIKEC", "PRIOR", "REM",
    "REMAINDER", "SUBMULTISET", "||",
]
INTERFACE_NAMES = ["CURRENT_DATE", "CURRENT_TIME", "CURRENT_TIMESTAMP"]

TARGETS = [
    "Antlr4ng/PlSqlParserBase.ts",
    "CSharp/PlSqlParserBase.cs",
    "Cpp/PlSqlParserBase.cpp",
    "Dart/PlSqlParserBase.dart",
    "Go/plsql_parser_base.go",
    "Java/PlSqlParserBase.java",
    "JavaScript/PlSqlParserBase.js",
    "Python3/PlSqlParserBase.py",
    "TypeScript/PlSqlParserBase.ts",
]


def block(text, kind):
    pattern = (r"(?:#|//)\s*BEGIN STANDARD " + kind +
               r" INVENTORY(.*?)(?:#|//)\s*END STANDARD " + kind + r" INVENTORY")
    match = re.search(pattern, text, re.S)
    if not match:
        raise AssertionError("missing %s inventory markers" % kind)
    return re.findall(r'"([^"\\]*)"', match.group(1))


def main():
    if len(sys.argv) != 2:
        raise SystemExit("usage: verify-standard-inventory.py <plsql grammar dir>")
    grammar = Path(sys.argv[1])
    failures = []
    for target in TARGETS:
        text = (grammar / target).read_text()
        operators = block(text, "OPERATOR")
        interface = block(text, "INTERFACE")
        if operators != OPERATOR_NAMES:
            failures.append("%s operator inventory mismatch (%d entries, expected %d)"
                            % (target, len(operators), len(OPERATOR_NAMES)))
        if interface != INTERFACE_NAMES:
            failures.append("%s interface inventory mismatch (%d entries, expected %d)"
                            % (target, len(interface), len(INTERFACE_NAMES)))
    if failures:
        for failure in failures:
            print("INVENTORY FAILURE: " + failure, file=sys.stderr)
        raise SystemExit(1)
    print("STANDARD INVENTORY OK: %d targets, %d operators + %d CURRENT_* names"
          % (len(TARGETS), len(OPERATOR_NAMES), len(INTERFACE_NAMES)))


if __name__ == "__main__":
    main()
