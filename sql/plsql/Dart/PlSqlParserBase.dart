import 'package:antlr4/antlr4.dart';
import 'dart:io';
import 'dart:convert';
import 'PlSqlLexer.dart';
import 'PlSqlParser.dart';

abstract class PlSqlParserBase extends Parser
{
    bool _isVersion12 = true;
    bool _isVersion11 = true;
    bool _isVersion10 = true;

    bool _lastUnitWasPlsql = false;

    PlSqlParserBase(TokenStream input) : super(input)
    {
    }

    @override
    void reset([bool resetInput = true]) {
        _lastUnitWasPlsql = false;
        super.reset(resetInput);
    }

    void setLastUnitPlsql() { _lastUnitWasPlsql = true; }
    void setLastUnitSql()   { _lastUnitWasPlsql = false; }
    bool isLastUnitSql()    { return !_lastUnitWasPlsql; }
    bool isLastUnitPlsql()  { return _lastUnitWasPlsql; }

    bool isSolidusSeparator() {
        var stream = tokenStream as CommonTokenStream;
        var solidus = stream.LT(1);
        if (solidus == null || solidus!.type != PlSqlLexer.TOKEN_SOLIDUS)
            return false;

        int solidusLine = solidus!.line ?? 0;

        var prev = stream.LT(-1);
        if (prev != null && prev!.type != Token.EOF && prev.line == solidusLine)
            return false;

        var next = stream.LT(2);
        if (next != null && next!.type != Token.EOF && next.line == solidusLine)
            return false;

        return true;
    }

    bool isLineStart() {
        var stream = tokenStream as CommonTokenStream;
        var token = stream.LT(1);
        if (token == null)
            return false;

        var prev = stream.LT(-1);
        if (prev == null || prev!.type == Token.EOF)
            return true;

        return prev!.line! < token!.line!;
    }

    bool isNewlineSeparator() {
        return isLineStart();
    }

    bool isMleStatementStart() {
        final token = _input.LT(1);
        if (token == null || token.type == Token.EOF) return true;
        if (token.column != 0) return false;
        return ["CREATE", "ALTER", "DROP", "SELECT", "INSERT", "UPDATE", "DELETE", "MERGE", "WITH", "BEGIN", "DECLARE", "CALL", "COMMENT", "GRANT", "REVOKE", "TRUNCATE", "EXPLAIN", "LOCK"].contains((token.text ?? "").toUpperCase());
    }

    bool isNotMleStatementStart() {
        return !isMleStatementStart();
    }

    bool isVersion12() {
        return _isVersion12;
    }

    void setVersion12(bool value) {
        _isVersion12 = value;
    }

    bool isVersion11() {
        return _isVersion11;
    }

    void setVersion11(bool value) {
        _isVersion11 = value;
    }

    bool isVersion10() {
        return _isVersion10;
    }

    void setVersion10(bool value) {
        _isVersion10 = value;
    }

    bool IsNotNumericFunction() {
        var stream = tokenStream as CommonTokenStream;
        var lt1 = stream.LT(1);
        var lt2 = stream.LT(2);
        if ((lt1!.type == PlSqlLexer.TOKEN_SUM ||
             lt1.type == PlSqlLexer.TOKEN_COUNT ||
             lt1.type == PlSqlLexer.TOKEN_AVG ||
             lt1.type == PlSqlLexer.TOKEN_MIN ||
             lt1.type == PlSqlLexer.TOKEN_MAX ||
             lt1.type == PlSqlLexer.TOKEN_ROUND ||
             lt1.type == PlSqlLexer.TOKEN_LEAST ||
             lt1.type == PlSqlLexer.TOKEN_GREATEST) && lt2!.type == PlSqlLexer.TOKEN_LEFT_PAREN)
            return false;
        return true;
    }

    bool isNotStartOfJoin() {
        var stream = tokenStream as CommonTokenStream;
        var lt1 = stream.LT(1);
        if (lt1!.type == PlSqlLexer.TOKEN_JOIN ||
            lt1.type == PlSqlLexer.TOKEN_INNER ||
            lt1.type == PlSqlLexer.TOKEN_CROSS ||
            lt1.type == PlSqlLexer.TOKEN_NATURAL ||
            lt1.type == PlSqlLexer.TOKEN_PARTITION ||
            lt1.type == PlSqlLexer.TOKEN_FULL ||
            lt1.type == PlSqlLexer.TOKEN_LEFT ||
            lt1.type == PlSqlLexer.TOKEN_RIGHT ||
            lt1.type == PlSqlLexer.TOKEN_OUTER)
            return false;
        return true;
    }

    bool isNotBulkCollect() {
        var stream = tokenStream as CommonTokenStream;
        var lt1 = stream.LT(1);
        var lt2 = stream.LT(2);
        return lt1!.type != PlSqlLexer.TOKEN_BULK || lt2!.type != PlSqlLexer.TOKEN_COLLECT;
    }

    /** Stateless check for a quoted EXCEPTION_INIT code in a SYS.STANDARD spec. */
    bool isProtectedStandardExceptionInit() {
        var ctx = context;
        if (ctx == null || ctx.ruleIndex != PlSqlParser.RULE_pragma_declaration)
            return false;
        ParserRuleContext child = ctx!;
        var parent = ctx!.parent;
        while (parent != null) {
            int rule = parent.ruleIndex;
            if (rule == PlSqlParser.RULE_package_obj_spec ||
                rule == PlSqlParser.RULE_package_spec_selection_directive_body ||
                rule == PlSqlParser.RULE_package_spec_selection_directive) {
                child = parent;
                parent = parent.parent;
                continue;
            }
            if (rule == PlSqlParser.RULE_create_package)
                return child.ruleIndex == PlSqlParser.RULE_package_obj_spec &&
                    isSysStandardCreatePackage(parent);
            return false;
        }
        return false;
    }

    bool isSysStandardCreatePackage(ParserRuleContext createPackage) {
        var start = createPackage.start;
        if (start == null)
            return false;
        final limit = tokenStream!.index;
        int packageIndex = -1;
        for (int i = nextDefaultTokenIndex(start.tokenIndex, limit);
             i >= 0;
             i = nextDefaultTokenIndex(i + 1, limit)) {
            if (tokenStream!.get(i).type == PlSqlParser.TOKEN_PACKAGE) {
                packageIndex = i;
                break;
            }
        }
        if (packageIndex < 0)
            return false;
        int nameIndex = nextDefaultTokenIndex(packageIndex + 1, limit);
        if (nameIndex < 0)
            return false;
        if (tokenStream!.get(nameIndex).type == PlSqlParser.TOKEN_IF) {
            nameIndex = nextDefaultTokenIndex(nameIndex + 1, limit);
            if (nameIndex >= 0 && tokenStream!.get(nameIndex).type == PlSqlParser.TOKEN_NOT)
                nameIndex = nextDefaultTokenIndex(nameIndex + 1, limit);
            if (nameIndex >= 0 && tokenStream!.get(nameIndex).type == PlSqlParser.TOKEN_EXISTS)
                nameIndex = nextDefaultTokenIndex(nameIndex + 1, limit);
        }
        if (nameIndex < 0)
            return false;
        int dotIndex = nextDefaultTokenIndex(nameIndex + 1, limit);
        if (dotIndex < 0 || tokenStream!.get(dotIndex).type != PlSqlParser.TOKEN_PERIOD)
            return false;
        int packageNameIndex = nextDefaultTokenIndex(dotIndex + 1, limit);
        if (packageNameIndex < 0)
            return false;
        return isOracleName(tokenStream!.get(nameIndex).text ?? "", "SYS") &&
            isOracleName(tokenStream!.get(packageNameIndex).text ?? "", "STANDARD");
    }

    /** Index of the next default-channel token before [limit], or -1. */
    int nextDefaultTokenIndex(int from, int limit) {
        for (int i = from; i < limit; i++) {
            var token = tokenStream!.get(i);
            if (token.type == Token.EOF)
                return -1;
            if (token.channel == Token.DEFAULT_CHANNEL)
                return i;
        }
        return -1;
    }

    /** Oracle identifier comparison: unquoted names fold to upper case, quoted names do not. */
    bool isOracleName(String text, String expected) {
        if (text.length >= 2 && text.startsWith('"') && text.endsWith('"'))
            return text.substring(1, text.length - 1) == expected;
        return text.toUpperCase() == expected;
    }

    /** Accepts only a quoted ASCII negative integer literal, e.g. '-6511'. */
    bool isQuotedNegativeInteger() {
        var token = tokenStream!.LT(1);
        if (token == null)
            return false;
        var text = token.text ?? "";
        if (text.length < 4)
            return false;
        if (!text.startsWith("'") || !text.endsWith("'") || text[1] != '-')
            return false;
        final firstDigit = 2;
        final end = text.length - 1;
        for (int i = firstDigit; i < end; i++) {
            int c = text.codeUnitAt(i);
            if (c < 48 || c > 57)
                return false;
        }
        return end > firstDigit;
    }
}
