///{packageLine}

import org.antlr.v4.runtime.*;

public abstract class PlSqlParserBase extends Parser
{
    private boolean _isVersion12 = true;
    private boolean _isVersion11 = true;
    private boolean _isVersion10 = true;

    /** True if the last script_unit was PL/SQL (bare '/' requires preceding ';'). */
    private boolean _lastUnitWasPlsql = false;

    /** When set, prediction predicates added after the baseline grammar are bypassed. */
    private boolean _predictionPredicatesDisabled = false;

    /** Canonical catalog owner trusted for an unqualified STANDARD package spec. */
    private String _trustedStandardSpecOwner = null;

    /** Canonical catalog identity trusted for one top-level opaque type spec. */
    private String _trustedSysTypeOwner = null;
    private String _trustedSysTypeName = null;

    // BEGIN STANDARD OPERATOR INVENTORY
    /** Bounded quoted STANDARD function names; synthetic public-inventory control. */
    private static final java.util.Set<String> STANDARD_OPERATOR_NAMES = java.util.Set.of(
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
            "REMAINDER", "SUBMULTISET", "||");
    // END STANDARD OPERATOR INVENTORY

    // BEGIN STANDARD INTERFACE INVENTORY
    /** Bounded quoted STANDARD INTERFACE operand names. */
    private static final java.util.Set<String> STANDARD_INTERFACE_KEYWORDS = java.util.Set.of(
            "CURRENT_DATE", "CURRENT_TIME", "CURRENT_TIMESTAMP");
    // END STANDARD INTERFACE INVENTORY

    public PlSqlParserBase(TokenStream input) {
        super(input);
    }

    @Override
    public void reset() {
        _lastUnitWasPlsql = false;
        _predictionPredicatesDisabled = false;
        _trustedStandardSpecOwner = null;
        _trustedSysTypeOwner = null;
        _trustedSysTypeName = null;
        super.reset();
    }

    /**
     * Trusts an unqualified STANDARD package specification for the current token
     * stream. canonicalOwner is the catalog owner exactly as stored for the
     * source object: uppercase, unquoted, no surrounding whitespace. Only the
     * exact, case-sensitive value "SYS" enables the protected extensions.
     * Null or any other value disables them. The value is cleared by reset()
     * (and therefore by setTokenStream), so set it after those calls.
     */
    public void setTrustedStandardSpecOwner(String canonicalOwner) {
        _trustedStandardSpecOwner = canonicalOwner;
    }

    public String getTrustedStandardSpecOwner() {
        return _trustedStandardSpecOwner;
    }

    public void clearTrustedStandardSpecOwner() {
        _trustedStandardSpecOwner = null;
    }

    /**
     * Trusts exactly one catalog type identity for the current token stream.
     * canonicalOwner must be the exact, case-sensitive value "SYS"; the
     * canonicalName is the unquoted catalog type name (which may itself contain
     * a double quote). Any other owner, or an empty name, clears the identity.
     * A source name must match canonicalName, and an explicit source owner must
     * also be SYS. Cleared by reset() (and therefore by setTokenStream).
     */
    public void setTrustedSysTypeIdentity(String canonicalOwner, String canonicalName) {
        if ("SYS".equals(canonicalOwner) && canonicalName != null && !canonicalName.isEmpty()) {
            _trustedSysTypeOwner = canonicalOwner;
            _trustedSysTypeName = canonicalName;
        } else {
            _trustedSysTypeOwner = null;
            _trustedSysTypeName = null;
        }
    }

    public String getTrustedSysTypeOwner() {
        return _trustedSysTypeOwner;
    }

    public String getTrustedSysTypeName() {
        return _trustedSysTypeName;
    }

    public void clearTrustedSysTypeIdentity() {
        _trustedSysTypeOwner = null;
        _trustedSysTypeName = null;
    }

    public void setPredictionPredicatesEnabled(boolean enabled) {
        _predictionPredicatesDisabled = !enabled;
    }

    public boolean isPredictionPredicatesEnabled() {
        return !_predictionPredicatesDisabled;
    }

    public void setLastUnitPlsql() { _lastUnitWasPlsql = true; }
    public void setLastUnitSql()   { _lastUnitWasPlsql = false; }
    public boolean isLastUnitSql()   { return !_lastUnitWasPlsql; }
    public boolean isLastUnitPlsql() { return _lastUnitWasPlsql; }

    /**
     * Parser-level predicate: distinguishes SOLIDUS as a SQL*Plus separator
     * (on its own line) from SOLIDUS as a division operator (inside an expression).
     */
    public boolean isSolidusSeparator()
    {
        Token solidus = _input.LT(1);
        if (solidus == null || solidus.getType() != PlSqlParser.SOLIDUS)
            return false;

        int solidusLine = solidus.getLine();

        // Look-behind: previous significant token must be on a different line.
        Token prev = _input.LT(-1);
        if (prev != null && prev.getType() != Token.EOF && prev.getLine() == solidusLine)
            return false;

        // Look-ahead: next significant token must be on a different line or EOF.
        Token next = _input.LT(2);
        if (next != null && next.getType() != Token.EOF && next.getLine() == solidusLine)
            return false;

        return true;
    }

    /** True when the current token is the first significant token on its line. */
    public boolean isLineStart()
    {
        Token token = _input.LT(1);
        if (token == null)
            return false;

        Token prev = _input.LT(-1);
        if (prev == null || prev.getType() == Token.EOF)
            return true;

        return prev.getLine() < token.getLine();
    }


    /** True when the next token begins a new statement at column 0. Used to stop
     *  the embedded JavaScript body of an MLE module without a raw EOF sink. */
    public boolean isMleStatementStart()
    {
        Token token = _input.LT(1);
        if (token == null || token.getType() == Token.EOF)
            return true;
        if (token.getCharPositionInLine() != 0)
            return false;
        String text = token.getText();
        if (text == null)
            return false;
        switch (text.toUpperCase(java.util.Locale.ROOT)) {
            case "CREATE": case "ALTER": case "DROP": case "SELECT": case "INSERT":
            case "UPDATE": case "DELETE": case "MERGE": case "WITH": case "BEGIN":
            case "DECLARE": case "CALL": case "COMMENT": case "GRANT": case "REVOKE":
            case "TRUNCATE": case "EXPLAIN": case "LOCK":
                return true;
            default:
                return false;
        }
    }

    public boolean isVersion12() {
        return _isVersion12;
    }

    public void setVersion12(boolean value) {
        _isVersion12 = value;
    }

    public boolean isVersion11() {
        return _isVersion11;
    }

    public void setVersion11(boolean value) {
        _isVersion11 = value;
    }

    public boolean isVersion10() {
        return _isVersion10;
    }

    public void setVersion10(boolean value) {
        _isVersion10 = value;
    }

    public boolean IsNotNumericFunction() {
        Token lt1 = _input.LT(1);
        Token lt2 = _input.LT(2);
        if ((lt1.getType() == PlSqlParser.SUM ||
             lt1.getType() == PlSqlParser.COUNT ||
             lt1.getType() == PlSqlParser.AVG ||
             lt1.getType() == PlSqlParser.MIN ||
             lt1.getType() == PlSqlParser.MAX ||
             lt1.getType() == PlSqlParser.ROUND ||
             lt1.getType() == PlSqlParser.LEAST ||
             lt1.getType() == PlSqlParser.GREATEST) &&
             lt2.getType() == PlSqlParser.LEFT_PAREN)
            return false;
        return true;
    }

    public boolean isNotStartOfJoin() {
        Token lt1 = _input.LT(1);
        if (lt1.getType() == PlSqlParser.JOIN ||
            lt1.getType() == PlSqlParser.INNER ||
            lt1.getType() == PlSqlParser.CROSS ||
            lt1.getType() == PlSqlParser.NATURAL ||
            lt1.getType() == PlSqlParser.PARTITION ||
            lt1.getType() == PlSqlParser.FULL ||
            lt1.getType() == PlSqlParser.LEFT ||
            lt1.getType() == PlSqlParser.RIGHT ||
            lt1.getType() == PlSqlParser.OUTER)
            return false;
        return true;
    }

    public boolean isNotBulkCollect() {
        Token lt1 = _input.LT(1);
        Token lt2 = _input.LT(2);
        return lt1.getType() != PlSqlParser.BULK || lt2.getType() != PlSqlParser.COLLECT;
    }

    /**
     * Stateless context check for Oracle-internal quoted EXCEPTION_INIT codes.
     * The pragma must be a package specification declaration (optionally inside
     * a spec-level conditional-compilation branch) of schema SYS, package STANDARD.
     */
    public boolean isProtectedStandardExceptionInit() {
        return isProtectedStandardSpecPragma();
    }

    /** True in a pragma declaration inside the protected standard package spec. */
    public boolean isProtectedStandardSpecPragma() {
        return isProtectedStandardSpec(PlSqlParser.RULE_pragma_declaration);
    }

    /** True in a routine spec inside the protected standard package spec. */
    public boolean isProtectedStandardSpecRoutine() {
        return isProtectedStandardSpec(PlSqlParser.RULE_function_spec)
                || isProtectedStandardSpec(PlSqlParser.RULE_procedure_spec);
    }

    /** Bounded internal operator names, accepted only in the protected spec. */
    public boolean isProtectedStandardOperatorName() {
        if (!isProtectedStandardSpecRoutine() && !isProtectedStandardSpecPragma())
            return false;
        Token token = _input.LT(1);
        return token != null && isStandardOperatorName(token.getText());
    }

    /** INTERFACE second operand: bounded operator names plus CURRENT_* names. */
    public boolean isProtectedStandardInterfaceName() {
        if (!isProtectedStandardSpecPragma())
            return false;
        Token token = _input.LT(1);
        if (token == null)
            return false;
        String text = token.getText();
        return isStandardOperatorName(text) || isStandardInterfaceKeyword(text);
    }

    /**
     * True only for a top-level CREATE TYPE specification opaque definition
     * whose source identity matches the caller-supplied SYS catalog identity.
     * The enclosing spec (never a type body) and explicit source owner/name are
     * authoritative; caller metadata can only confirm, never override them.
     */
    public boolean isProtectedSysOpaqueType() {
        ParserRuleContext ctx = _ctx;
        if (ctx == null || ctx.getRuleIndex() != PlSqlParser.RULE_opaque_type_def)
            return false;
        ParserRuleContext definition = ctx.getParent();
        if (definition == null || definition.getRuleIndex() != PlSqlParser.RULE_type_definition)
            return false;
        ParserRuleContext spec = definition.getParent();
        if (spec == null || spec.getRuleIndex() != PlSqlParser.RULE_create_type_spec)
            return false;
        if (!"SYS".equals(_trustedSysTypeOwner)
                || _trustedSysTypeName == null || _trustedSysTypeName.isEmpty())
            return false;

        Token start = definition.getStart();
        if (start == null)
            return false;
        int limit = _input.index();
        int first = nextDefaultTokenIndex(start.getTokenIndex(), limit);
        if (first < 0)
            return false;
        int afterFirst = nextDefaultTokenIndex(first + 1, limit);
        String sourceOwner = null;
        int nameIndex = first;
        if (afterFirst >= 0 && _input.get(afterFirst).getType() == PlSqlParser.PERIOD) {
            int second = nextDefaultTokenIndex(afterFirst + 1, limit);
            if (second < 0)
                return false;
            sourceOwner = _input.get(first).getText();
            nameIndex = second;
            int afterSecond = nextDefaultTokenIndex(second + 1, limit);
            if (afterSecond >= 0 && _input.get(afterSecond).getType() == PlSqlParser.PERIOD)
                return false;
        }
        if (sourceOwner != null && !isOracleName(sourceOwner, "SYS"))
            return false;
        return isOracleCatalogName(_input.get(nameIndex).getText(), _trustedSysTypeName);
    }

    /**
     * COLLECTION is a formal parameter name only in a routine declaration of the
     * protected package specification. It is not a general identifier.
     */
    public boolean isProtectedStandardCollectionParameter() {
        ParserRuleContext ctx = _ctx;
        if (ctx == null || ctx.getRuleIndex() != PlSqlParser.RULE_parameter_name)
            return false;
        ParserRuleContext parent = ctx.getParent();
        boolean formal = false;
        while (parent != null) {
            int rule = parent.getRuleIndex();
            if (rule == PlSqlParser.RULE_parameter) {
                formal = true;
                parent = parent.getParent();
                continue;
            }
            if (rule == PlSqlParser.RULE_conditional_parameter_spec
                    || rule == PlSqlParser.RULE_conditional_parameter_parameter_list_tail
                    || rule == PlSqlParser.RULE_conditional_parameter_function_spec_tail
                    || rule == PlSqlParser.RULE_conditional_parameter_procedure_spec_tail
                    || rule == PlSqlParser.RULE_conditional_parameter_function_spec_tail_directive
                    || rule == PlSqlParser.RULE_conditional_parameter_procedure_spec_tail_directive) {
                if (rule == PlSqlParser.RULE_conditional_parameter_spec)
                    formal = true;
                parent = parent.getParent();
                continue;
            }
            if (rule == PlSqlParser.RULE_function_spec
                    || rule == PlSqlParser.RULE_procedure_spec) {
                return formal && isInsideProtectedStandardSpec(parent);
            }
            return false;
        }
        return false;
    }

    private boolean isProtectedStandardSpec(int expectedRule) {
        ParserRuleContext ctx = _ctx;
        if (ctx == null || ctx.getRuleIndex() != expectedRule)
            return false;
        return isInsideProtectedStandardSpec(ctx);
    }

    /**
     * Walks ancestor rule contexts (never parse-tree children) to the enclosing
     * package specification element and validates the CREATE PACKAGE header.
     */
    private boolean isInsideProtectedStandardSpec(ParserRuleContext ctx) {
        ParserRuleContext child = ctx;
        ParserRuleContext parent = ctx.getParent();
        while (parent != null) {
            int rule = parent.getRuleIndex();
            if (rule == PlSqlParser.RULE_package_obj_spec
                    || rule == PlSqlParser.RULE_package_spec_selection_directive_body
                    || rule == PlSqlParser.RULE_package_spec_selection_directive) {
                child = parent;
                parent = parent.getParent();
                continue;
            }
            if (rule == PlSqlParser.RULE_create_package) {
                return child.getRuleIndex() == PlSqlParser.RULE_package_obj_spec
                        && isSysStandardCreatePackage(parent);
            }
            return false;
        }
        return false;
    }

    private boolean isSysStandardCreatePackage(ParserRuleContext createPackage) {
        Token start = createPackage.getStart();
        if (start == null)
            return false;
        int limit = _input.index();

        int packageIndex = -1;
        for (int i = nextDefaultTokenIndex(start.getTokenIndex(), limit); i >= 0; i = nextDefaultTokenIndex(i + 1, limit)) {
            if (_input.get(i).getType() == PlSqlParser.PACKAGE) {
                packageIndex = i;
                break;
            }
        }
        if (packageIndex < 0)
            return false;

        int nameIndex = nextDefaultTokenIndex(packageIndex + 1, limit);
        if (nameIndex < 0)
            return false;
        Token token = _input.get(nameIndex);
        if (token.getType() == PlSqlParser.IF) {
            nameIndex = nextDefaultTokenIndex(nameIndex + 1, limit);
            if (nameIndex >= 0 && _input.get(nameIndex).getType() == PlSqlParser.NOT)
                nameIndex = nextDefaultTokenIndex(nameIndex + 1, limit);
            if (nameIndex >= 0 && _input.get(nameIndex).getType() == PlSqlParser.EXISTS)
                nameIndex = nextDefaultTokenIndex(nameIndex + 1, limit);
        }
        if (nameIndex < 0)
            return false;

        int nextIndex = nextDefaultTokenIndex(nameIndex + 1, limit);
        if (nextIndex < 0)
            return false;
        Token name = _input.get(nameIndex);

        if (_input.get(nextIndex).getType() == PlSqlParser.PERIOD) {
            // An explicit source owner is authoritative and is never overridden.
            int packageNameIndex = nextDefaultTokenIndex(nextIndex + 1, limit);
            if (packageNameIndex < 0)
                return false;
            return isOracleName(name.getText(), "SYS")
                    && isOracleName(_input.get(packageNameIndex).getText(), "STANDARD");
        }

        // Unqualified source: only the caller-supplied canonical SYS owner enables it.
        return "SYS".equals(_trustedStandardSpecOwner)
                && isOracleName(name.getText(), "STANDARD");
    }

    /** Bounded operator names reported for the protected package specification. */
    private static boolean isStandardOperatorName(String text) {
        if (text == null || text.length() < 3)
            return false;
        if (text.charAt(0) != '\'' || text.charAt(text.length() - 1) != '\'')
            return false;
        String inner = text.substring(1, text.length() - 1);
        return STANDARD_OPERATOR_NAMES.contains(inner);
    }

    /** Bounded CURRENT_* INTERFACE operand names for the protected spec. */
    private static boolean isStandardInterfaceKeyword(String text) {
        if (text == null || text.length() < 3)
            return false;
        if (text.charAt(0) != '\'' || text.charAt(text.length() - 1) != '\'')
            return false;
        String inner = text.substring(1, text.length() - 1);
        return STANDARD_INTERFACE_KEYWORDS.contains(inner);
    }

    /** Index of the next default-channel token before {@code limit}, or -1. */
    private int nextDefaultTokenIndex(int from, int limit) {
        for (int i = from; i < limit; i++) {
            Token token = _input.get(i);
            if (token.getType() == Token.EOF)
                return -1;
            if (token.getChannel() == Token.DEFAULT_CHANNEL)
                return i;
        }
        return -1;
    }

    /**
     * Catalog-name comparison: unquoted source folds to upper case; a delimited
     * source compares its decoded text exactly, including doubled quotes.
     */
    private static boolean isOracleCatalogName(String text, String canonicalName) {
        if (text == null || canonicalName == null || canonicalName.isEmpty())
            return false;
        if (text.length() >= 2 && text.charAt(0) == '"' && text.charAt(text.length() - 1) == '"') {
            String inner = text.substring(1, text.length() - 1);
            return inner.replace("\"\"", "\"").equals(canonicalName);
        }
        return text.toUpperCase(java.util.Locale.ROOT).equals(canonicalName);
    }

    /** Oracle identifier comparison: unquoted names fold to upper case, quoted names do not. */
    private static boolean isOracleName(String text, String expected) {
        if (text == null || text.isEmpty())
            return false;
        if (text.length() >= 2 && text.charAt(0) == '"' && text.charAt(text.length() - 1) == '"')
            return text.substring(1, text.length() - 1).equals(expected);
        return text.toUpperCase(java.util.Locale.ROOT).equals(expected);
    }

    /**
     * True for a symbolic character length bound in a scalar PL/SQL
     * declaration: precision_part -> datatype -> type_spec -> declaration rule.
     * SQL type definitions, CAST/table expressions, non-character datatypes and
     * other contexts stay restricted to the legacy literal precision_part form.
     */
    public boolean isPlsqlCharacterLength() {
        ParserRuleContext ctx = _ctx;
        if (ctx == null)
            return false;
        int rule = ctx.getRuleIndex();
        ParserRuleContext datatype;
        if (rule == PlSqlParser.RULE_precision_part)
            datatype = ctx.getParent();
        else if (rule == PlSqlParser.RULE_datatype)
            datatype = ctx;
        else
            return false;
        if (datatype == null || datatype.getRuleIndex() != PlSqlParser.RULE_datatype)
            return false;
        ParserRuleContext typeSpec = datatype.getParent();
        if (typeSpec == null || typeSpec.getRuleIndex() != PlSqlParser.RULE_type_spec)
            return false;
        Token start = datatype.getStart();
        Token previous = _input.LT(-1);
        if (start == null || previous == null || previous.getType() == Token.EOF
                || !isPlsqlCharacterType(start.getText())
                || !isPlsqlCharacterTypeTail(previous.getText()))
            return false;
        ParserRuleContext owner = typeSpec.getParent();
        if (owner == null)
            return false;
        switch (owner.getRuleIndex()) {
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
                return hasParentRule(owner, PlSqlParser.RULE_record_type_def,
                        PlSqlParser.RULE_type_declaration);
            case PlSqlParser.RULE_ref_cursor_type_def:
            case PlSqlParser.RULE_table_type_def:
            case PlSqlParser.RULE_varray_type_def:
                return hasParentRule(owner, PlSqlParser.RULE_type_declaration);
            case PlSqlParser.RULE_table_indexed_by_part:
                return hasParentRule(owner, PlSqlParser.RULE_table_type_def,
                        PlSqlParser.RULE_type_declaration);
            default:
                return false;
        }
    }

    private static boolean hasParentRule(ParserRuleContext ctx, int... rules) {
        ParserRuleContext parent = ctx.getParent();
        for (int rule : rules) {
            if (parent == null || parent.getRuleIndex() != rule)
                return false;
            parent = parent.getParent();
        }
        return true;
    }

    private static boolean isPlsqlCharacterType(String text) {
        if (text == null)
            return false;
        switch (text.toUpperCase(java.util.Locale.ROOT)) {
            case "VARCHAR2": case "VARCHAR": case "CHAR": case "CHARACTER":
            case "NCHAR": case "NVARCHAR2": case "STRING": case "NATIONAL":
                return true;
            default:
                return false;
        }
    }

    private static boolean isPlsqlCharacterTypeTail(String text) {
        if (text == null)
            return false;
        switch (text.toUpperCase(java.util.Locale.ROOT)) {
            case "VARCHAR2": case "VARCHAR": case "CHAR": case "CHARACTER":
            case "NCHAR": case "NVARCHAR2": case "STRING": case "NATIONAL":
            case "VARYING":
                return true;
            default:
                return false;
        }
    }

    /** Accepts only a quoted ASCII negative integer literal, e.g. '-6511'. */
    public boolean isQuotedNegativeInteger() {
        Token token = _input.LT(1);
        String text = token == null ? null : token.getText();
        if (text == null || text.length() < 4)
            return false;
        if (text.charAt(0) != '\'' || text.charAt(text.length() - 1) != '\'')
            return false;
        if (text.charAt(1) != '-')
            return false;
        int firstDigit = 2;
        int end = text.length() - 1;
        for (int i = firstDigit; i < end; i++) {
            char c = text.charAt(i);
            if (c < '0' || c > '9')
                return false;
        }
        return end > firstDigit;
    }

    /** Newline-scoped script separation; delegates to the portable line check. */
    public boolean isNewlineSeparator() {
        return isLineStart();
    }

    public boolean isNotMleStatementStart() {
        return !isMleStatementStart();
    }

    public boolean isNotDatatypeFirst() {
        if (_predictionPredicatesDisabled)
            return true;
        Token first = _input.LT(1);
        if (first == null)
            return true;
        int type = first.getType();
        org.antlr.v4.runtime.misc.IntervalSet datatypeFirst =
                getATN().nextTokens(getATN().ruleToStartState[PlSqlParser.RULE_datatype]);
        if (!datatypeFirst.contains(type))
            return true;
        int next = _input.LA(2);
        if (next == PlSqlParser.PERIOD
                || next == PlSqlParser.PERCENT_ROWTYPE
                || next == PlSqlParser.PERCENT_TYPE)
            return true;
        if (type == PlSqlParser.VECTOR)
            return next != PlSqlParser.LEFT_PAREN;
        if (type == PlSqlParser.INTERVAL)
            return next != PlSqlParser.YEAR && next != PlSqlParser.DAY;
        if (type == PlSqlParser.DOMAIN) {
            org.antlr.v4.runtime.misc.IntervalSet identFirst =
                    getATN().nextTokens(getATN().ruleToStartState[PlSqlParser.RULE_identifier]);
            return !identFirst.contains(next);
        }
        if (type == PlSqlParser.NATIONAL)
            return next != PlSqlParser.CHAR && next != PlSqlParser.CHARACTER;
        if (type == PlSqlParser.JSON)
            return false;
        return false;
    }

    public boolean isTableFunctionShape() {
        Token first = _input.LT(1);
        if (first == null)
            return false;
        int type = first.getType();
        if (type == PlSqlParser.XMLTABLE)
            return false;
        org.antlr.v4.runtime.misc.IntervalSet identFirst =
                getATN().nextTokens(getATN().ruleToStartState[PlSqlParser.RULE_identifier]);
        if (!identFirst.contains(type))
            return false;
        int next = _input.LA(2);
        if (next == PlSqlParser.LEFT_PAREN)
            return true;
        if (next == PlSqlParser.PERIOD) {
            Token after = _input.LT(3);
            if (after == null)
                return false;
            org.antlr.v4.runtime.misc.IntervalSet idFirst =
                    getATN().nextTokens(getATN().ruleToStartState[PlSqlParser.RULE_id_expression]);
            return idFirst.contains(after.getType()) && _input.LA(4) == PlSqlParser.LEFT_PAREN;
        }
        return false;
    }

    public boolean isNotTableFunctionShape() {
        if (_predictionPredicatesDisabled)
            return true;
        return !isTableFunctionShape();
    }

    public boolean isBindVariableStart() {
        if (_predictionPredicatesDisabled)
            return true;
        int type = _input.LA(1);
        if (type == PlSqlParser.BINDVAR || type == PlSqlParser.COLON)
            return true;
        int pos = 1;
        while (pos <= 64) {
            Token token = _input.LT(pos);
            if (token == null || token.getType() == Token.EOF
                    || token.getType() == PlSqlParser.LOOP
                    || token.getType() == PlSqlParser.SEMICOLON)
                return false;
            if (token.getType() == PlSqlParser.IN) {
                int after = _input.LA(pos + 1);
                if (after == PlSqlParser.BINDVAR || after == PlSqlParser.COLON)
                    return true;
                if (after == PlSqlParser.LEFT_PAREN) {
                    int depth = 1;
                    int orderClauses = 0;
                    int offsetClauses = 0;
                    int fetchClauses = 0;
                    for (int i = pos + 2, guard = 0; guard < 10000; i++, guard++) {
                        Token inner = _input.LT(i);
                        if (inner == null || inner.getType() == Token.EOF)
                            return false;
                        int it = inner.getType();
                        if (it == PlSqlParser.LEFT_PAREN) {
                            depth++;
                        } else if (it == PlSqlParser.RIGHT_PAREN) {
                            depth--;
                            if (depth == 0)
                                return false;
                        } else if (depth == 1) {
                            if (it == PlSqlParser.FOR
                                    && _input.LA(i + 1) == PlSqlParser.UPDATE)
                                return true;
                            if (it == PlSqlParser.ORDER
                                    && _input.LA(i + 1) == PlSqlParser.BY) {
                                if (++orderClauses > 1 || offsetClauses > 0 || fetchClauses > 0)
                                    return true;
                            } else if (it == PlSqlParser.OFFSET) {
                                if (++offsetClauses > 1 || fetchClauses > 0)
                                    return true;
                            } else if (it == PlSqlParser.FETCH
                                    && (_input.LA(i + 1) == PlSqlParser.APPROXIMATE
                                        || _input.LA(i + 1) == PlSqlParser.APPROX
                                        || _input.LA(i + 1) == PlSqlParser.EXACT
                                        || _input.LA(i + 1) == PlSqlParser.FIRST
                                        || _input.LA(i + 1) == PlSqlParser.NEXT)) {
                                if (++fetchClauses > 1)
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

    public boolean isCursorLoopExpressionNeeded() {
        if (_predictionPredicatesDisabled)
            return true;
        int pos = 1;
        while (true) {
            Token token = _input.LT(pos);
            if (token == null || token.getType() == Token.EOF)
                return true;
            if (token.getType() == PlSqlParser.IN)
                break;
            if (token.getType() == PlSqlParser.LOOP || token.getType() == PlSqlParser.SEMICOLON)
                return true;
            pos++;
            if (pos > 64)
                return true;
        }
        int depth = 0;
        pos++;
        for (int guard = 0; guard < 10000; guard++, pos++) {
            Token token = _input.LT(pos);
            if (token == null || token.getType() == Token.EOF)
                return true;
            int type = token.getType();
            if (type == PlSqlParser.LEFT_PAREN || type == PlSqlParser.LEFT_BRACKET) {
                depth++;
                continue;
            }
            if (type == PlSqlParser.RIGHT_PAREN || type == PlSqlParser.RIGHT_BRACKET) {
                depth--;
                continue;
            }
            if (depth != 0)
                continue;
            if (type == PlSqlParser.LOOP)
                return false;
            if (type == PlSqlParser.AND || type == PlSqlParser.OR || type == PlSqlParser.NOT
                    || type == PlSqlParser.MULTISET || type == PlSqlParser.MEMBER
                    || type == PlSqlParser.SUBMULTISET
                    || type == PlSqlParser.VECTOR_L2_OP || type == PlSqlParser.VECTOR_COSINE_OP
                    || type == PlSqlParser.VECTOR_DOT_OP || type == PlSqlParser.EQUALS_OP
                    || type == PlSqlParser.NOT_EQUAL_OP || type == PlSqlParser.LESS_THAN_OP
                    || type == PlSqlParser.GREATER_THAN_OP
                    || type == PlSqlParser.EXCLAMATION_OPERATOR_PART
                    || type == PlSqlParser.CARRET_OPERATOR_PART
                    || type == PlSqlParser.IN || type == PlSqlParser.BETWEEN
                    || type == PlSqlParser.LIKE || type == PlSqlParser.LIKEC
                    || type == PlSqlParser.LIKE2 || type == PlSqlParser.LIKE4
                    || type == PlSqlParser.IS || type == PlSqlParser.CURSOR)
                return true;
        }
        return true;
    }

    private boolean isDirectCollectionMethodCallExpression() {
        ParserRuleContext ctx = _ctx;
        while (ctx != null) {
            if (ctx.getRuleIndex() == PlSqlParser.RULE_expression) {
                ParserRuleContext parent = ctx.getParent();
                return parent != null
                        && parent.getRuleIndex() == PlSqlParser.RULE_collection_method_call;
            }
            ctx = ctx.getParent();
        }
        return false;
    }

    private static boolean isCollectionMethodName(int type) {
        return type == PlSqlParser.DELETE || type == PlSqlParser.EXTEND
                || type == PlSqlParser.TRIM;
    }

    /** False while another dotted segment can continue the same general element. */
    public boolean isGeneralElementDottedChainDone() {
        if (_predictionPredicatesDisabled)
            return true;
        if (_input.LA(1) != PlSqlParser.PERIOD)
            return true;
        Token next = _input.LT(2);
        if (next == null)
            return true;
        if (isCollectionMethodName(next.getType())
                && isDirectCollectionMethodCallExpression())
            return true;
        org.antlr.v4.runtime.misc.IntervalSet firstSet =
                getATN().nextTokens(getATN().ruleToStartState[PlSqlParser.RULE_general_element_part]);
        return !firstSet.contains(next.getType());
    }


    public boolean isCallDotContinuation() {
        if (_predictionPredicatesDisabled)
            return true;
        if (_input.LA(1) != PlSqlParser.PERIOD)
            return true;
        if (_input.LA(2) == PlSqlParser.INTRODUCER)
            return true;
        Token prev = _input.LT(-1);
        if (prev != null && prev.getType() == PlSqlParser.RIGHT_PAREN)
            return true;
        for (int pos = -2; pos >= -64; pos--) {
            Token token = _input.LT(pos);
            if (token == null || token.getType() == Token.EOF)
                return false;
            int type = token.getType();
            if (type == PlSqlParser.AT_SIGN)
                return true;
            if (type == PlSqlParser.SEMICOLON || type == PlSqlParser.LEFT_PAREN
                    || type == PlSqlParser.RIGHT_PAREN || type == PlSqlParser.COMMA
                    || type == PlSqlParser.CALL || type == PlSqlParser.BEGIN
                    || type == PlSqlParser.END)
                return false;
        }
        return false;
    }

    public boolean isFunctionArgumentsDone() {
        if (_predictionPredicatesDisabled)
            return true;
        if (_input.LA(1) != PlSqlParser.LEFT_PAREN)
            return true;
        if (_input.LA(2) == PlSqlParser.PLUS_SIGN
                && _input.LA(3) == PlSqlParser.RIGHT_PAREN)
            return true;
        int next = _input.LA(2);
        return next == PlSqlParser.SELECT || next == PlSqlParser.WITH;
    }

    private int skipBalancedTokens(int index, int open, int close) {
        int depth = 0;
        for (int i = index, guard = 0; guard < 10000; i++, guard++) {
            Token token = _input.LT(i);
            if (token == null || token.getType() == Token.EOF)
                return -1;
            int tt = token.getType();
            if (tt == open) {
                depth++;
            } else if (tt == close) {
                depth--;
                if (depth == 0)
                    return i + 1;
            }
        }
        return -1;
    }

    private boolean standardFunctionSuffixAllowed(int pos) {
        Token token = _input.LT(pos);
        if (token == null || token.getType() == Token.EOF)
            return true;
        int type = token.getType();
        if (type == PlSqlParser.LEFT_BRACKET) {
            int after = skipBalancedTokens(pos, PlSqlParser.LEFT_BRACKET,
                    PlSqlParser.RIGHT_BRACKET);
            if (after < 0)
                return false;
            Token following = _input.LT(after);
            if (following == null || following.getType() == Token.EOF)
                return true;
            int ft = following.getType();
            return ft != PlSqlParser.PERIOD && ft != PlSqlParser.LEFT_PAREN
                    && ft != PlSqlParser.LEFT_BRACKET;
        }
        return type != PlSqlParser.PERIOD && type != PlSqlParser.LEFT_PAREN;
    }

    /** True when the input is a simple call that standard_function consumes. */
    public boolean isStandardFunctionCall() {
        Token first = _input.LT(1);
        if (first == null)
            return false;
        int type = first.getType();
        if (type == PlSqlParser.INTRODUCER || type == PlSqlParser.DELIMITED_ID)
            return false;
        if (_input.LA(2) != PlSqlParser.LEFT_PAREN)
            return false;
        org.antlr.v4.runtime.misc.IntervalSet firstSet =
                getATN().nextTokens(getATN().ruleToStartState[PlSqlParser.RULE_regular_id]);
        if (!firstSet.contains(type))
            return false;
        int afterCall = skipBalancedTokens(2, PlSqlParser.LEFT_PAREN,
                PlSqlParser.RIGHT_PAREN);
        if (afterCall < 0)
            return false;
        int pos = afterCall;
        if (_input.LA(pos) == PlSqlParser.KEEP
                && _input.LA(pos + 1) == PlSqlParser.LEFT_PAREN) {
            int afterKeep = skipBalancedTokens(pos + 1, PlSqlParser.LEFT_PAREN,
                    PlSqlParser.RIGHT_PAREN);
            if (afterKeep < 0)
                return false;
            pos = afterKeep;
        }
        Token next = _input.LT(pos);
        if (next == null)
            return false;
        int nextType = next.getType();
        if (nextType == PlSqlParser.PERIOD) {
            Token after = _input.LT(pos + 1);
            if (after == null)
                return false;
            int afterType = after.getType();
            if (isCollectionMethodName(afterType)
                    && isDirectCollectionMethodCallExpression())
                return true;
            if (afterType == PlSqlParser.COUNT || afterType == PlSqlParser.FIRST
                    || afterType == PlSqlParser.LAST || afterType == PlSqlParser.LIMIT) {
                return standardFunctionSuffixAllowed(pos + 2);
            }
            if (afterType == PlSqlParser.EXISTS || afterType == PlSqlParser.NEXT
                    || afterType == PlSqlParser.PRIOR) {
                if (_input.LA(pos + 2) != PlSqlParser.LEFT_PAREN)
                    return false;
                int afterMethod = skipBalancedTokens(pos + 2, PlSqlParser.LEFT_PAREN,
                        PlSqlParser.RIGHT_PAREN);
                if (afterMethod < 0)
                    return false;
                return standardFunctionSuffixAllowed(afterMethod);
            }
            return false;
        }
        if (nextType == PlSqlParser.LEFT_PAREN)
            return false;
        return standardFunctionSuffixAllowed(pos);
    }

    public boolean isNotStandardFunctionCall() {
        if (_predictionPredicatesDisabled)
            return true;
        return !isStandardFunctionCall();
    }

    private boolean looksLikeSimpleCallStart() {
        Token first = _input.LT(1);
        if (first == null)
            return false;
        int type = first.getType();
        if (type == PlSqlParser.INTRODUCER || type == PlSqlParser.DELIMITED_ID)
            return false;
        if (_input.LA(2) != PlSqlParser.LEFT_PAREN)
            return false;
        org.antlr.v4.runtime.misc.IntervalSet firstSet =
                getATN().nextTokens(getATN().ruleToStartState[PlSqlParser.RULE_regular_id]);
        return firstSet.contains(type);
    }

    public boolean isStandardFunctionAllowed() {
        if (_predictionPredicatesDisabled)
            return true;
        if (!looksLikeSimpleCallStart())
            return true;
        Token first = _input.LT(1);
        if (first != null && (first.getType() == PlSqlParser.REGULAR_ID
                || (first.getText() != null && first.getText().length() == 1)))
            return isStandardFunctionCall();
        return true;
    }

    private boolean isSimpleExpressionToken(int type) {
        if (type == PlSqlParser.UNSIGNED_INTEGER || type == PlSqlParser.APPROXIMATE_NUM_LIT
                || type == PlSqlParser.CHAR_STRING
                || type == PlSqlParser.NATIONAL_CHAR_STRING_LIT
                || type == PlSqlParser.NULL_ || type == PlSqlParser.TRUE
                || type == PlSqlParser.FALSE || type == PlSqlParser.DBTIMEZONE
                || type == PlSqlParser.SESSIONTIMEZONE || type == PlSqlParser.MINVALUE
                || type == PlSqlParser.MAXVALUE || type == PlSqlParser.DEFAULT
                || type == PlSqlParser.BINDVAR || type == PlSqlParser.DELIMITED_ID)
            return true;
        org.antlr.v4.runtime.misc.IntervalSet regularFirst =
                getATN().nextTokens(getATN().ruleToStartState[PlSqlParser.RULE_regular_id]);
        return regularFirst.contains(type);
    }

    public boolean isNotStringFunctionCall() {
        if (_predictionPredicatesDisabled)
            return true;
        Token first = _input.LT(1);
        if (first == null)
            return true;
        int type = first.getType();
        boolean isStringFn = type == PlSqlParser.SUBSTR || type == PlSqlParser.TO_CHAR
                || type == PlSqlParser.DECODE || type == PlSqlParser.CHR
                || type == PlSqlParser.NVL || type == PlSqlParser.TRIM
                || type == PlSqlParser.TO_DATE;
        if (!isStringFn || _input.LA(2) != PlSqlParser.LEFT_PAREN)
            return true;
        java.util.List<int[]> args = new java.util.ArrayList<>();
        int start = 3;
        for (int i = 3, guard = 0; guard < 10000; i++, guard++) {
            Token token = _input.LT(i);
            if (token == null || token.getType() == Token.EOF)
                return true;
            int tt = token.getType();
            if (tt == PlSqlParser.LEFT_PAREN || tt == PlSqlParser.LEFT_BRACKET
                    || tt == PlSqlParser.RIGHT_BRACKET)
                return true;
            if (tt == PlSqlParser.RIGHT_PAREN) {
                if (i > start)
                    args.add(new int[]{start, i - 1});
                break;
            }
            if (tt == PlSqlParser.COMMA) {
                if (i > start)
                    args.add(new int[]{start, i - 1});
                start = i + 1;
            }
        }
        if (args.isEmpty())
            return true;
        if (type == PlSqlParser.CHR) {
            if (args.size() != 1)
                return true;
            int[] span = args.get(0);
            if (span[1] - span[0] != 2)
                return true;
            Token expr = _input.LT(span[0]);
            Token using = _input.LT(span[0] + 1);
            Token nchar = _input.LT(span[0] + 2);
            if (expr == null || using == null || nchar == null)
                return true;
            if (!isSimpleExpressionToken(expr.getType())
                    || using.getType() != PlSqlParser.USING
                    || nchar.getType() != PlSqlParser.NCHAR_CS)
                return true;
            return false;
        }
        if (type == PlSqlParser.TO_CHAR || type == PlSqlParser.TO_DATE) {
            if (args.size() > 3)
                return true;
            for (int a = 0; a < args.size(); a++) {
                int[] span = args.get(a);
                if (span[0] != span[1])
                    return true;
                Token tok = _input.LT(span[0]);
                if (tok == null)
                    return true;
                if (a == 0) {
                    if (!isSimpleExpressionToken(tok.getType()))
                        return true;
                } else if (tok.getType() != PlSqlParser.CHAR_STRING
                        && tok.getType() != PlSqlParser.NATIONAL_CHAR_STRING_LIT) {
                    return true;
                }
            }
            return false;
        }
        if (type == PlSqlParser.NVL && args.size() != 2)
            return true;
        if (type == PlSqlParser.SUBSTR && args.size() != 2 && args.size() != 3)
            return true;
        if (type == PlSqlParser.TRIM && args.size() != 1)
            return true;
        for (int[] span : args) {
            if (span[0] != span[1])
                return true;
            Token tok = _input.LT(span[0]);
            if (tok == null || !isSimpleExpressionToken(tok.getType()))
                return true;
        }
        return false;
    }

    /** True unless the input starts with a simple identifier named argument. */
    public boolean isNamedIdentifierArgument() {
        Token first = _input.LT(1);
        if (first == null || first.getType() == PlSqlParser.INTRODUCER)
            return false;
        if (_input.LA(2) != PlSqlParser.EQUALS_OP || _input.LA(3) != PlSqlParser.GREATER_THAN_OP)
            return false;
        org.antlr.v4.runtime.misc.IntervalSet firstSet =
                getATN().nextTokens(getATN().ruleToStartState[PlSqlParser.RULE_identifier]);
        return firstSet.contains(first.getType());
    }

    /** True unless the input starts with a simple identifier named argument. */
    public boolean isNotNamedIdentifierArgument() {
        if (_predictionPredicatesDisabled)
            return true;
        return !isNamedIdentifierArgument();
    }

}
