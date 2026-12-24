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
    bool _predictionPredicatesDisabled = false;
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
        _predictionPredicatesDisabled = false;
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

    void setPredictionPredicatesEnabled(bool enabled) {
        _predictionPredicatesDisabled = !enabled;
    }

    bool isPredictionPredicatesEnabled() {
        return !_predictionPredicatesDisabled;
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
        if (_predictionPredicatesDisabled)
            return true;
        return !isNamedIdentifierArgument();
    }

    /// True unless the next token starts another function-argument group.
    bool isCallDotContinuation() {
        if (_predictionPredicatesDisabled)
            return true;
        final stream = tokenStream as CommonTokenStream;
        if (stream.LA(1) != PlSqlLexer.TOKEN_PERIOD)
            return true;
        if (stream.LA(2) == PlSqlLexer.TOKEN_INTRODUCER)
            return true;
        final prev = stream.LT(-1);
        if (prev != null && prev.type == PlSqlLexer.TOKEN_RIGHT_PAREN)
            return true;
        for (int pos = -2; pos >= -64; pos--) {
            final token = stream.LT(pos);
            if (token == null || token.type == Token.EOF)
                return false;
            final type = token.type;
            if (type == PlSqlLexer.TOKEN_AT_SIGN)
                return true;
            if (type == PlSqlLexer.TOKEN_SEMICOLON ||
                type == PlSqlLexer.TOKEN_LEFT_PAREN ||
                type == PlSqlLexer.TOKEN_RIGHT_PAREN ||
                type == PlSqlLexer.TOKEN_COMMA ||
                type == PlSqlLexer.TOKEN_CALL ||
                type == PlSqlLexer.TOKEN_BEGIN ||
                type == PlSqlLexer.TOKEN_END)
                return false;
        }
        return false;
    }

    bool isFunctionArgumentsDone() {
        if (_predictionPredicatesDisabled)
            return true;
        final stream = tokenStream as CommonTokenStream;
        if (stream.LA(1) != PlSqlLexer.TOKEN_LEFT_PAREN)
            return true;
        if (stream.LA(2) == PlSqlLexer.TOKEN_PLUS_SIGN &&
            stream.LA(3) == PlSqlLexer.TOKEN_RIGHT_PAREN)
            return true;
        final next = stream.LA(2);
        return next == PlSqlLexer.TOKEN_SELECT || next == PlSqlLexer.TOKEN_WITH;
    }

    /// False while another dotted segment can continue the same general element.
    bool isGeneralElementDottedChainDone() {
        if (_predictionPredicatesDisabled)
            return true;
        final stream = tokenStream as CommonTokenStream;
        if (stream.LA(1) != PlSqlLexer.TOKEN_PERIOD)
            return true;
        final next = stream.LT(2);
        if (next == null || next.text == null)
            return true;
        if (isCollectionMethodName(next.type) && isDirectCollectionMethodCallExpression())
            return true;
        final text = next.text!;
        if (text.length >= 2 && text.startsWith('"') && text.endsWith('"'))
            return false;
        if (text.isEmpty)
            return true;
        final c0 = text.codeUnitAt(0);
        if (!(c0 == 95 || (c0 >= 65 && c0 <= 90) || (c0 >= 97 && c0 <= 122)))
            return true;
        for (int i = 1; i < text.length; i++) {
            final c = text.codeUnitAt(i);
            if (!((c >= 65 && c <= 90) || (c >= 97 && c <= 122) ||
                  (c >= 48 && c <= 57) || c == 95 || c == 36 || c == 35))
                return true;
        }
        return false;
    }

    /// True when the input is a simple call that standard_function consumes.
    int skipBalancedTokens(int index, int openType, int closeType) {
        final stream = tokenStream as CommonTokenStream;
        int depth = 0;
        for (int i = index, guard = 0; guard < 10000; i++, guard++) {
            final token = stream.LT(i);
            if (token == null || token.type == Token.EOF)
                return -1;
            if (token.type == openType) {
                depth++;
            } else if (token.type == closeType) {
                depth--;
                if (depth == 0)
                    return i + 1;
            }
        }
        return -1;
    }

    bool standardFunctionSuffixAllowed(int pos) {
        final stream = tokenStream as CommonTokenStream;
        final token = stream.LT(pos);
        if (token == null || token.type == Token.EOF)
            return true;
        if (token.type == PlSqlLexer.TOKEN_LEFT_BRACKET) {
            final after = skipBalancedTokens(pos, PlSqlLexer.TOKEN_LEFT_BRACKET,
                PlSqlLexer.TOKEN_RIGHT_BRACKET);
            if (after < 0)
                return false;
            final following = stream.LT(after);
            if (following == null || following.type == Token.EOF)
                return true;
            return following.type != PlSqlLexer.TOKEN_PERIOD &&
                following.type != PlSqlLexer.TOKEN_LEFT_PAREN &&
                following.type != PlSqlLexer.TOKEN_LEFT_BRACKET;
        }
        return token.type != PlSqlLexer.TOKEN_PERIOD &&
            token.type != PlSqlLexer.TOKEN_LEFT_PAREN;
    }

    bool isStandardFunctionCall() {
        final stream = tokenStream as CommonTokenStream;
        final first = stream.LT(1);
        final text = first == null ? null : first.text;
        if (text == null || text.isEmpty)
            return false;
        final c0 = text.codeUnitAt(0);
        if (!((c0 >= 65 && c0 <= 90) || (c0 >= 97 && c0 <= 122)))
            return false;
        for (int j = 1; j < text.length; j++) {
            final c = text.codeUnitAt(j);
            if (!((c >= 65 && c <= 90) || (c >= 97 && c <= 122) ||
                  (c >= 48 && c <= 57) || c == 95 || c == 36 || c == 35))
                return false;
        }
        if (stream.LA(2) != PlSqlLexer.TOKEN_LEFT_PAREN)
            return false;
        int pos = skipBalancedTokens(2, PlSqlLexer.TOKEN_LEFT_PAREN,
            PlSqlLexer.TOKEN_RIGHT_PAREN);
        if (pos < 0)
            return false;
        if (stream.LA(pos) == PlSqlLexer.TOKEN_KEEP &&
            stream.LA(pos + 1) == PlSqlLexer.TOKEN_LEFT_PAREN) {
            pos = skipBalancedTokens(pos + 1, PlSqlLexer.TOKEN_LEFT_PAREN,
                PlSqlLexer.TOKEN_RIGHT_PAREN);
            if (pos < 0)
                return false;
        }
        final next = stream.LT(pos);
        if (next == null)
            return false;
        final nextType = next.type;
        if (nextType == PlSqlLexer.TOKEN_PERIOD) {
            final after = stream.LT(pos + 1);
            if (after == null)
                return false;
            final afterType = after.type;
            if (isCollectionMethodName(afterType) && isDirectCollectionMethodCallExpression())
                return true;
            if (afterType == PlSqlLexer.TOKEN_COUNT || afterType == PlSqlLexer.TOKEN_FIRST ||
                afterType == PlSqlLexer.TOKEN_LAST || afterType == PlSqlLexer.TOKEN_LIMIT)
                return standardFunctionSuffixAllowed(pos + 2);
            if (afterType == PlSqlLexer.TOKEN_EXISTS || afterType == PlSqlLexer.TOKEN_NEXT ||
                afterType == PlSqlLexer.TOKEN_PRIOR) {
                if (stream.LA(pos + 2) != PlSqlLexer.TOKEN_LEFT_PAREN)
                    return false;
                final afterMethod = skipBalancedTokens(pos + 2,
                    PlSqlLexer.TOKEN_LEFT_PAREN, PlSqlLexer.TOKEN_RIGHT_PAREN);
                if (afterMethod < 0)
                    return false;
                return standardFunctionSuffixAllowed(afterMethod);
            }
            return false;
        }
        if (nextType == PlSqlLexer.TOKEN_LEFT_PAREN)
            return false;
        return standardFunctionSuffixAllowed(pos);
    }

    bool isNotStandardFunctionCall() {
        if (_predictionPredicatesDisabled)
            return true;
        return !isStandardFunctionCall();
    }


    bool _looksLikeSimpleCallStart() {
        final stream = tokenStream as CommonTokenStream;
        final first = stream.LT(1);
        final text = first == null ? null : first.text;
        if (text == null || text.isEmpty)
            return false;
        final c0 = text.codeUnitAt(0);
        if (!((c0 >= 65 && c0 <= 90) || (c0 >= 97 && c0 <= 122)))
            return false;
        for (int j = 1; j < text.length; j++) {
            final c = text.codeUnitAt(j);
            if (!((c >= 65 && c <= 90) || (c >= 97 && c <= 122) ||
                  (c >= 48 && c <= 57) || c == 95 || c == 36 || c == 35))
                return false;
        }
        return stream.LA(2) == PlSqlLexer.TOKEN_LEFT_PAREN;
    }

    bool isStandardFunctionAllowed() {
        if (_predictionPredicatesDisabled)
            return true;
        if (!_looksLikeSimpleCallStart())
            return true;
        final first = (tokenStream as CommonTokenStream).LT(1);
        if (first != null && (first.type == PlSqlLexer.TOKEN_REGULAR_ID ||
            (first.text != null && first.text!.length == 1)))
            return isStandardFunctionCall();
        return true;
    }

    bool _isQuotedText(String? text) {
        if (text == null || text.isEmpty)
            return false;
        if (text.startsWith("'"))
            return true;
        return text.length >= 2 && (text[0] == 'N' || text[0] == 'n') && text[1] == "'";
    }

    bool isSimpleExpressionToken(Token? token) {
        if (token == null || token.text == null)
            return false;
        final t = token.type;
        if (t == PlSqlLexer.TOKEN_UNSIGNED_INTEGER ||
            t == PlSqlLexer.TOKEN_APPROXIMATE_NUM_LIT ||
            t == PlSqlLexer.TOKEN_CHAR_STRING ||
            t == PlSqlLexer.TOKEN_NATIONAL_CHAR_STRING_LIT ||
            t == PlSqlLexer.TOKEN_NULL_ || t == PlSqlLexer.TOKEN_TRUE ||
            t == PlSqlLexer.TOKEN_FALSE || t == PlSqlLexer.TOKEN_DBTIMEZONE ||
            t == PlSqlLexer.TOKEN_SESSIONTIMEZONE || t == PlSqlLexer.TOKEN_MINVALUE ||
            t == PlSqlLexer.TOKEN_MAXVALUE || t == PlSqlLexer.TOKEN_DEFAULT ||
            t == PlSqlLexer.TOKEN_BINDVAR || t == PlSqlLexer.TOKEN_DELIMITED_ID)
            return true;
        final text = token.text!;
        if (text.isEmpty)
            return false;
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

    bool isNotStringFunctionCall() {
        if (_predictionPredicatesDisabled)
            return true;
        final stream = tokenStream as CommonTokenStream;
        final first = stream.LT(1);
        final firstText = first == null ? null : first.text;
        if (firstText == null)
            return true;
        final name = firstText.toUpperCase();
        if (!["SUBSTR", "TO_CHAR", "DECODE", "CHR", "NVL", "TRIM", "TO_DATE"].contains(name))
            return true;
        if (stream.LA(2) != PlSqlLexer.TOKEN_LEFT_PAREN)
            return true;
        final args = <List<int>>[];
        int start = 3;
        for (int i = 3, guard = 0; guard < 10000; i++, guard++) {
            final token = stream.LT(i);
            if (token == null || token.type == Token.EOF)
                return true;
            final tt = token.type;
            if (tt == PlSqlLexer.TOKEN_LEFT_PAREN ||
                tt == PlSqlLexer.TOKEN_LEFT_BRACKET ||
                tt == PlSqlLexer.TOKEN_RIGHT_BRACKET)
                return true;
            if (tt == PlSqlLexer.TOKEN_RIGHT_PAREN) {
                if (i > start)
                    args.add([start, i - 1]);
                break;
            }
            if (tt == PlSqlLexer.TOKEN_COMMA) {
                if (i > start)
                    args.add([start, i - 1]);
                start = i + 1;
            }
        }
        if (args.isEmpty)
            return true;
        if (name == "CHR") {
            if (args.length != 1)
                return true;
            final span = args[0];
            if (span[1] - span[0] != 2)
                return true;
            final expr = stream.LT(span[0]);
            final usingTok = stream.LT(span[0] + 1);
            final nchar = stream.LT(span[0] + 2);
            if (expr == null || usingTok == null || nchar == null)
                return true;
            if (!isSimpleExpressionToken(expr) ||
                usingTok.type != PlSqlLexer.TOKEN_USING ||
                nchar.type != PlSqlLexer.TOKEN_NCHAR_CS)
                return true;
            return false;
        }
        if (name == "TO_CHAR" || name == "TO_DATE") {
            if (args.length > 3)
                return true;
            for (int a = 0; a < args.length; a++) {
                final span = args[a];
                if (span[0] != span[1])
                    return true;
                final tok = stream.LT(span[0]);
                if (tok == null)
                    return true;
                if (a == 0) {
                    if (!isSimpleExpressionToken(tok))
                        return true;
                } else if (tok.type != PlSqlLexer.TOKEN_CHAR_STRING &&
                           tok.type != PlSqlLexer.TOKEN_NATIONAL_CHAR_STRING_LIT) {
                    return true;
                }
            }
            return false;
        }
        if (name == "NVL" && args.length != 2)
            return true;
        if (name == "SUBSTR" && args.length != 2 && args.length != 3)
            return true;
        if (name == "TRIM" && args.length != 1)
            return true;
        for (final span in args) {
            if (span[0] != span[1])
                return true;
            final tok = stream.LT(span[0]);
            if (tok == null || !isSimpleExpressionToken(tok))
                return true;
        }
        return false;
    }

    bool isBindVariableStart() {
        final stream = tokenStream as CommonTokenStream;
        final type = stream.LA(1);
        if (type == PlSqlLexer.TOKEN_BINDVAR || type == PlSqlLexer.TOKEN_COLON)
            return true;
        int pos = 1;
        while (pos <= 64) {
            final token = stream.LT(pos);
            if (token == null || token.type == Token.EOF ||
                token.type == PlSqlLexer.TOKEN_LOOP ||
                token.type == PlSqlLexer.TOKEN_SEMICOLON)
                return false;
            if (token.type == PlSqlLexer.TOKEN_IN) {
                final after = stream.LA(pos + 1);
                if (after == PlSqlLexer.TOKEN_BINDVAR ||
                    after == PlSqlLexer.TOKEN_COLON)
                    return true;
                if (after == PlSqlLexer.TOKEN_LEFT_PAREN) {
                    int depth = 1;
                    int orderClauses = 0;
                    int offsetClauses = 0;
                    int fetchClauses = 0;
                    for (int i = pos + 2, guard = 0; guard < 10000; i++, guard++) {
                        final inner = stream.LT(i);
                        if (inner == null || inner.type == Token.EOF)
                            return false;
                        final it = inner.type;
                        if (it == PlSqlLexer.TOKEN_LEFT_PAREN) {
                            depth++;
                        } else if (it == PlSqlLexer.TOKEN_RIGHT_PAREN) {
                            depth--;
                            if (depth == 0)
                                return false;
                        } else if (depth == 1) {
                            if (it == PlSqlLexer.TOKEN_FOR &&
                                stream.LA(i + 1) == PlSqlLexer.TOKEN_UPDATE)
                                return true;
                            if (it == PlSqlLexer.TOKEN_ORDER &&
                                stream.LA(i + 1) == PlSqlLexer.TOKEN_BY) {
                                orderClauses++;
                                if (orderClauses > 1 || offsetClauses > 0 || fetchClauses > 0)
                                    return true;
                            } else if (it == PlSqlLexer.TOKEN_OFFSET) {
                                offsetClauses++;
                                if (offsetClauses > 1 || fetchClauses > 0)
                                    return true;
                            } else if (it == PlSqlLexer.TOKEN_FETCH &&
                                       (stream.LA(i + 1) == PlSqlLexer.TOKEN_APPROXIMATE ||
                                        stream.LA(i + 1) == PlSqlLexer.TOKEN_APPROX ||
                                        stream.LA(i + 1) == PlSqlLexer.TOKEN_EXACT ||
                                        stream.LA(i + 1) == PlSqlLexer.TOKEN_FIRST ||
                                        stream.LA(i + 1) == PlSqlLexer.TOKEN_NEXT)) {
                                fetchClauses++;
                                if (fetchClauses > 1)
                                    return true;
                            }
                        }
                    }
                }
                return false;
            }
            pos++;
        }
        return false;
    }

    bool isCursorLoopExpressionNeeded() {
        if (_predictionPredicatesDisabled)
            return true;
        final stream = tokenStream as CommonTokenStream;
        int pos = 1;
        while (true) {
            final token = stream.LT(pos);
            if (token == null || token.type == Token.EOF)
                return true;
            final text = (token.text ?? "").toUpperCase();
            if (text == "IN")
                break;
            if (text == "LOOP" || text == ";")
                return true;
            pos++;
            if (pos > 64)
                return true;
        }
        int depth = 0;
        for (int i = pos + 1, guard = 0; guard < 10000; i++, guard++) {
            final token = stream.LT(i);
            if (token == null || token.type == Token.EOF)
                return true;
            final text = token.text ?? "";
            if (text == "(" || text == "[") {
                depth++;
                continue;
            }
            if (text == ")" || text == "]") {
                depth--;
                continue;
            }
            if (depth != 0)
                continue;
            final upper = text.toUpperCase();
            if (upper == "LOOP")
                return false;
            if (["AND", "OR", "NOT", "MULTISET", "MEMBER", "SUBMULTISET", "IN", "BETWEEN",
                 "LIKE", "LIKEC", "LIKE2", "LIKE4", "IS", "CURSOR", "=", "!=", "<>", "<",
                 ">", "<=", ">=", "!", "^", "<->", "<=>", "<#>"].contains(upper))
                return true;
        }
        return true;
    }

    bool isTableFunctionShape() {
        final stream = tokenStream as CommonTokenStream;
        final first = stream.LT(1);
        if (first == null)
            return false;
        final firstText = first.text;
        if (firstText == null || firstText.toUpperCase() == "XMLTABLE")
            return false;
        if (!(firstText.length >= 2 && firstText.startsWith('"') && firstText.endsWith('"'))) {
            if (firstText.isEmpty)
                return false;
            final c0 = firstText.codeUnitAt(0);
            if (!((c0 >= 65 && c0 <= 90) || (c0 >= 97 && c0 <= 122)))
                return false;
            for (int j = 1; j < firstText.length; j++) {
                final c = firstText.codeUnitAt(j);
                if (!((c >= 65 && c <= 90) || (c >= 97 && c <= 122) ||
                      (c >= 48 && c <= 57) || c == 95 || c == 36 || c == 35))
                    return false;
            }
        }
        final second = stream.LT(2);
        if (second != null && second.text == "(")
            return true;
        if (second != null && second.text == ".") {
            final after = stream.LT(3);
            final text = after == null ? null : after.text;
            if (text == null)
                return false;
            if (!(text.length >= 2 && text.startsWith('"') && text.endsWith('"'))) {
                if (text.isEmpty)
                    return false;
                final c0 = text.codeUnitAt(0);
                if (!(c0 == 95 || (c0 >= 65 && c0 <= 90) || (c0 >= 97 && c0 <= 122)))
                    return false;
                for (int j = 1; j < text.length; j++) {
                    final c = text.codeUnitAt(j);
                    if (!((c >= 65 && c <= 90) || (c >= 97 && c <= 122) ||
                          (c >= 48 && c <= 57) || c == 95 || c == 36 || c == 35))
                        return false;
                }
            }
            final fourth = stream.LT(4);
            return fourth != null && fourth.text == "(";
        }
        return false;
    }

    bool isNotTableFunctionShape() {
        if (_predictionPredicatesDisabled)
            return true;
        return !isTableFunctionShape();
    }

    bool isNotDatatypeFirst() {
        if (_predictionPredicatesDisabled)
            return true;
        final stream = tokenStream as CommonTokenStream;
        final first = stream.LT(1);
        final firstText = first == null ? null : first.text;
        if (firstText == null)
            return true;
        final name = firstText.toUpperCase();
        const names = {
            "BINARY_INTEGER", "PLS_INTEGER", "NATURAL", "BINARY_FLOAT", "BINARY_DOUBLE",
            "NATURALN", "POSITIVE", "POSITIVEN", "SIGNTYPE", "SIMPLE_INTEGER", "NVARCHAR2",
            "DEC", "INTEGER", "INT", "NUMERIC", "SMALLINT", "NUMBER", "DECIMAL", "DOUBLE",
            "FLOAT", "REAL", "NCHAR", "NATIONAL", "LONG", "CHAR", "CHARACTER", "VARCHAR2",
            "VARCHAR", "STRING", "RAW", "BOOLEAN", "DATE", "ROWID", "UROWID", "YEAR",
            "MONTH", "DAY", "HOUR", "MINUTE", "SECOND", "SDO_GEOMETRY", "TIMEZONE_HOUR",
            "TIMEZONE_MINUTE", "TIMEZONE_REGION", "TIMEZONE_ABBR", "TIME", "TIMESTAMP",
            "TIMESTAMP_UNCONSTRAINED", "TIMESTAMP_TZ_UNCONSTRAINED",
            "TIMESTAMP_LTZ_UNCONSTRAINED", "YMINTERVAL_UNCONSTRAINED",
            "DSINTERVAL_UNCONSTRAINED", "BFILE", "BLOB", "CLOB", "NCLOB", "MLSLABEL",
            "XMLTYPE", "JSON", "VECTOR", "INTERVAL", "DOMAIN"
        };
        if (!names.contains(name))
            return true;
        final next = stream.LT(2);
        final nextText = next == null ? null : next.text;
        if (nextText == null)
            return true;
        if (nextText == "." || nextText.startsWith("%"))
            return true;
        if (name == "VECTOR")
            return nextText != "(";
        if (name == "INTERVAL")
            return nextText.toUpperCase() != "YEAR" && nextText.toUpperCase() != "DAY";
        if (name == "DOMAIN") {
            final quoted = nextText.length >= 2 && nextText.startsWith('"') &&
                nextText.endsWith('"');
            if (quoted)
                return false;
            if (nextText.isEmpty)
                return true;
            final c0 = nextText.codeUnitAt(0);
            return !(c0 == 95 || (c0 >= 65 && c0 <= 90) || (c0 >= 97 && c0 <= 122));
        }
        if (name == "NATIONAL") {
            final upper = nextText.toUpperCase();
            return upper != "CHAR" && upper != "CHARACTER";
        }
        return false;
    }


    bool isCollectionMethodName(int type) {
        return type == PlSqlLexer.TOKEN_DELETE || type == PlSqlLexer.TOKEN_EXTEND ||
            type == PlSqlLexer.TOKEN_TRIM;
    }

    bool isDirectCollectionMethodCallExpression() {
        var ctx = context;
        while (ctx != null) {
            if (ctx.ruleIndex == PlSqlParser.RULE_expression) {
                final parent = ctx.parent;
                return parent != null &&
                    parent.ruleIndex == PlSqlParser.RULE_collection_method_call;
            }
            ctx = ctx.parent;
        }
        return false;
    }
}
