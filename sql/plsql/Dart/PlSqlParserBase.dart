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
    String? _trustedStandardSpecOwner;
    String? _trustedSysTypeOwner;
    String? _trustedSysTypeName;

    // BEGIN STANDARD OPERATOR INVENTORY
    static const Set<String> _standardOperatorNames = <String>{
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
        "REMAINDER", "SUBMULTISET", "||"
    };
    // END STANDARD OPERATOR INVENTORY

    // BEGIN STANDARD INTERFACE INVENTORY
    static const Set<String> _standardInterfaceKeywords = <String>{
        "CURRENT_DATE", "CURRENT_TIME", "CURRENT_TIMESTAMP"
    };
    // END STANDARD INTERFACE INVENTORY

    PlSqlParserBase(TokenStream input) : super(input)
    {
    }

    @override
    void reset([bool resetInput = true]) {
        _lastUnitWasPlsql = false;
        _trustedStandardSpecOwner = null;
        _trustedSysTypeOwner = null;
        _trustedSysTypeName = null;
        super.reset(resetInput);
    }

    /**
     * Trusts an unqualified STANDARD package spec for the current token stream.
     * Only the exact, case-sensitive canonical owner "SYS" enables the protected
     * forms. Cleared by reset() (and therefore by setTokenStream).
     */
    void setTrustedStandardSpecOwner(String? canonicalOwner) {
        _trustedStandardSpecOwner = canonicalOwner;
    }

    String? getTrustedStandardSpecOwner() => _trustedStandardSpecOwner;

    void clearTrustedStandardSpecOwner() {
        _trustedStandardSpecOwner = null;
    }

    /**
     * Trusts one catalog type identity for this stream. Only the exact owner
     * "SYS" and a nonempty canonical catalog name enable the opaque form.
     * Cleared by reset() and token-stream replacement; independent of the
     * trusted STANDARD package API.
     */
    void setTrustedSysTypeIdentity(String? canonicalOwner, String? canonicalName) {
        if (canonicalOwner == "SYS" && canonicalName != null && canonicalName.length > 0) {
            _trustedSysTypeOwner = canonicalOwner;
            _trustedSysTypeName = canonicalName;
        } else {
            _trustedSysTypeOwner = null;
            _trustedSysTypeName = null;
        }
    }

    String? getTrustedSysTypeOwner() => _trustedSysTypeOwner;

    String? getTrustedSysTypeName() => _trustedSysTypeName;

    void clearTrustedSysTypeIdentity() {
        _trustedSysTypeOwner = null;
        _trustedSysTypeName = null;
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
        final token = tokenStream!.LT(1);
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
        return isProtectedStandardSpecPragma();
    }

    bool isProtectedStandardSpecPragma() {
        return isProtectedStandardSpec(PlSqlParser.RULE_pragma_declaration);
    }

    bool isProtectedStandardSpecRoutine() {
        return isProtectedStandardSpec(PlSqlParser.RULE_function_spec) ||
            isProtectedStandardSpec(PlSqlParser.RULE_procedure_spec);
    }

    bool isProtectedStandardOperatorName() {
        if (!isProtectedStandardSpecRoutine() && !isProtectedStandardSpecPragma())
            return false;
        var token = tokenStream!.LT(1);
        return token != null && isStandardOperatorName(token.text ?? "");
    }

    bool isProtectedStandardInterfaceName() {
        if (!isProtectedStandardSpecPragma())
            return false;
        var token = tokenStream!.LT(1);
        if (token == null)
            return false;
        var text = token.text ?? "";
        return isStandardOperatorName(text) || isStandardInterfaceKeyword(text);
    }

    bool isProtectedSysOpaqueType() {
        var ctx = context;
        if (ctx == null || ctx.ruleIndex != PlSqlParser.RULE_opaque_type_def)
            return false;
        var definition = ctx.parent;
        if (definition == null || definition.ruleIndex != PlSqlParser.RULE_type_definition)
            return false;
        var spec = definition.parent;
        if (spec == null || spec.ruleIndex != PlSqlParser.RULE_create_type_spec)
            return false;
        if (_trustedSysTypeOwner != "SYS" ||
            _trustedSysTypeName == null || _trustedSysTypeName!.isEmpty)
            return false;
        var start = definition.start;
        if (start == null)
            return false;
        final stream = tokenStream!;
        final limit = stream.index;
        final first = nextDefaultTokenIndex(start.tokenIndex, limit);
        if (first < 0)
            return false;
        final afterFirst = nextDefaultTokenIndex(first + 1, limit);
        String? sourceOwner;
        var nameIndex = first;
        if (afterFirst >= 0 && stream.get(afterFirst).type == PlSqlParser.TOKEN_PERIOD) {
            final second = nextDefaultTokenIndex(afterFirst + 1, limit);
            if (second < 0)
                return false;
            sourceOwner = stream.get(first).text;
            nameIndex = second;
            final afterSecond = nextDefaultTokenIndex(second + 1, limit);
            if (afterSecond >= 0 && stream.get(afterSecond).type == PlSqlParser.TOKEN_PERIOD)
                return false;
        }
        if (sourceOwner != null && !isOracleName(sourceOwner, "SYS"))
            return false;
        return isOracleCatalogName(stream.get(nameIndex).text ?? "", _trustedSysTypeName!);
    }

    bool isProtectedStandardCollectionParameter() {
        var ctx = context;
        if (ctx == null || ctx.ruleIndex != PlSqlParser.RULE_parameter_name)
            return false;
        var parent = ctx.parent;
        bool formal = false;
        while (parent != null) {
            int rule = parent.ruleIndex;
            if (rule == PlSqlParser.RULE_parameter) {
                formal = true;
                parent = parent.parent;
                continue;
            }
            if (rule == PlSqlParser.RULE_conditional_parameter_spec ||
                rule == PlSqlParser.RULE_conditional_parameter_parameter_list_tail ||
                rule == PlSqlParser.RULE_conditional_parameter_function_spec_tail ||
                rule == PlSqlParser.RULE_conditional_parameter_procedure_spec_tail ||
                rule == PlSqlParser.RULE_conditional_parameter_function_spec_tail_directive ||
                rule == PlSqlParser.RULE_conditional_parameter_procedure_spec_tail_directive) {
                if (rule == PlSqlParser.RULE_conditional_parameter_spec)
                    formal = true;
                parent = parent.parent;
                continue;
            }
            if (rule == PlSqlParser.RULE_function_spec ||
                rule == PlSqlParser.RULE_procedure_spec)
                return formal && isInsideProtectedStandardSpec(parent);
            return false;
        }
        return false;
    }

    bool isProtectedStandardSpec(int expectedRule) {
        var ctx = context;
        if (ctx == null || ctx.ruleIndex != expectedRule)
            return false;
        return isInsideProtectedStandardSpec(ctx);
    }

    bool isInsideProtectedStandardSpec(ParserRuleContext ctx) {
        ParserRuleContext child = ctx;
        var parent = ctx.parent;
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
        int nextIndex = nextDefaultTokenIndex(nameIndex + 1, limit);
        if (nextIndex < 0)
            return false;
        var name = tokenStream!.get(nameIndex);
        if (tokenStream!.get(nextIndex).type == PlSqlParser.TOKEN_PERIOD) {
            int packageNameIndex = nextDefaultTokenIndex(nextIndex + 1, limit);
            if (packageNameIndex < 0)
                return false;
            return isOracleName(name.text ?? "", "SYS") &&
                isOracleName(tokenStream!.get(packageNameIndex).text ?? "", "STANDARD");
        }
        return _trustedStandardSpecOwner == "SYS" &&
            isOracleName(name.text ?? "", "STANDARD");
    }

    bool isStandardOperatorName(String text) {
        if (text.length < 3)
            return false;
        if (!text.startsWith("'") || !text.endsWith("'"))
            return false;
        var inner = text.substring(1, text.length - 1);
        return _standardOperatorNames.contains(inner);
    }

    bool isStandardInterfaceKeyword(String text) {
        if (text.length < 3)
            return false;
        if (!text.startsWith("'") || !text.endsWith("'"))
            return false;
        var inner = text.substring(1, text.length - 1);
        return _standardInterfaceKeywords.contains(inner);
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

    /** Catalog names: fold unquoted; decode doubled quotes in a delimited name. */
    bool isOracleCatalogName(String text, String canonicalName) {
        if (canonicalName.isEmpty)
            return false;
        if (text.length >= 2 && text.startsWith('"') && text.endsWith('"'))
            return text.substring(1, text.length - 1).replaceAll('""', '"') == canonicalName;
        return text.toUpperCase() == canonicalName;
    }

    /** Oracle identifier comparison: unquoted names fold to upper case, quoted names do not. */
    bool isOracleName(String text, String expected) {
        if (text.length >= 2 && text.startsWith('"') && text.endsWith('"'))
            return text.substring(1, text.length - 1) == expected;
        return text.toUpperCase() == expected;
    }

    /**
     * True for a symbolic character length bound in a scalar PL/SQL
     * declaration: precision_part -> datatype -> type_spec -> declaration rule.
     * SQL type definitions, CAST/table expressions, non-character datatypes and
     * other contexts stay restricted to the legacy literal precision_part form.
     */
    bool isPlsqlCharacterLength() {
        var ctx = context;
        if (ctx == null)
            return false;
        int rule = ctx.ruleIndex;
        ParserRuleContext? datatype;
        if (rule == PlSqlParser.RULE_precision_part)
            datatype = ctx.parent;
        else if (rule == PlSqlParser.RULE_datatype)
            datatype = ctx;
        else
            return false;
        if (datatype == null || datatype.ruleIndex != PlSqlParser.RULE_datatype)
            return false;
        var typeSpec = datatype.parent;
        if (typeSpec == null || typeSpec.ruleIndex != PlSqlParser.RULE_type_spec)
            return false;
        var start = datatype.start;
        var previous = tokenStream!.LT(-1);
        if (start == null || previous == null || previous.type == Token.EOF
            || !isPlsqlCharacterType(start.text)
            || !isPlsqlCharacterTypeTail(previous.text))
            return false;
        var owner = typeSpec.parent;
        if (owner == null)
            return false;
        switch (owner.ruleIndex) {
            case PlSqlParser.RULE_variable_declaration:
            case PlSqlParser.RULE_subtype_declaration:
            case PlSqlParser.RULE_parameter:
            case PlSqlParser.RULE_conditional_parameter_spec:
            case PlSqlParser.RULE_cursor_declaration:
            case PlSqlParser.RULE_parameter_spec:
            case PlSqlParser.RULE_create_function_body:
            case PlSqlParser.RULE_function_spec:
            case PlSqlParser.RULE_function_body:
            case PlSqlParser.RULE_conditional_parameter_function_tail:
            case PlSqlParser.RULE_conditional_parameter_function_spec_tail:
                return true;
            case PlSqlParser.RULE_field_spec:
                return hasParentRule(owner, [
                    PlSqlParser.RULE_record_type_def,
                    PlSqlParser.RULE_type_declaration
                ]);
            case PlSqlParser.RULE_ref_cursor_type_def:
            case PlSqlParser.RULE_table_type_def:
            case PlSqlParser.RULE_varray_type_def:
                return hasParentRule(owner, [PlSqlParser.RULE_type_declaration]);
            case PlSqlParser.RULE_table_indexed_by_part:
                return hasParentRule(owner, [
                    PlSqlParser.RULE_table_type_def,
                    PlSqlParser.RULE_type_declaration
                ]);
            default:
                return false;
        }
    }

    bool hasParentRule(ParserRuleContext ctx, List<int> rules) {
        var parent = ctx.parent;
        for (var rule in rules) {
            if (parent == null || parent.ruleIndex != rule)
                return false;
            parent = parent.parent;
        }
        return true;
    }

    bool isPlsqlCharacterType(String? text) {
        if (text == null)
            return false;
        switch (text.toUpperCase()) {
            case "VARCHAR2": case "VARCHAR": case "CHAR": case "CHARACTER":
            case "NCHAR": case "NVARCHAR2": case "STRING": case "NATIONAL":
                return true;
            default:
                return false;
        }
    }

    bool isPlsqlCharacterTypeTail(String? text) {
        if (text == null)
            return false;
        switch (text.toUpperCase()) {
            case "VARCHAR2": case "VARCHAR": case "CHAR": case "CHARACTER":
            case "NCHAR": case "NVARCHAR2": case "STRING": case "NATIONAL":
            case "VARYING":
                return true;
            default:
                return false;
        }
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

    /** True when the input starts with a simple identifier named argument. */
    bool isNamedIdentifierArgument() {
        final stream = tokenStream as CommonTokenStream;
        final first = stream.LT(1);
        if (first == null)
            return false;
        if (first.type == PlSqlLexer.TOKEN_INTRODUCER ||
            first.type == PlSqlLexer.TOKEN_NULL_ ||
            first.type == PlSqlLexer.TOKEN_DEFAULT)
            return false;
        final second = stream.LT(2);
        final third = stream.LT(3);
        if (second == null || third == null ||
            second.type != PlSqlLexer.TOKEN_EQUALS_OP ||
            third.type != PlSqlLexer.TOKEN_GREATER_THAN_OP)
            return false;
        final text = first.text ?? "";
        if (text.isEmpty)
            return false;
        if (text.startsWith('"'))
            return text.length >= 2 && text.endsWith('"');
        final c0 = text.codeUnitAt(0);
        if (!((c0 >= 65 && c0 <= 90) || (c0 >= 97 && c0 <= 122)))
            return false;
        for (int i = 1; i < text.length; i++) {
            final c = text.codeUnitAt(i);
            if (!((c >= 65 && c <= 90) || (c >= 97 && c <= 122) ||
                  (c >= 48 && c <= 57) || c == 95 || c == 36 || c == 35))
                return false;
        }
        return true;
    }

    bool isNotNamedIdentifierArgument() {
        return !isNamedIdentifierArgument();
    }
}
