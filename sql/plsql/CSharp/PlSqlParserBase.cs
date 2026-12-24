using System;
using System.IO;
using System.Reflection;
using Antlr4.Runtime;
using Antlr4.Runtime.Misc;

public abstract class PlSqlParserBase : Parser
{
    private bool _isVersion10 = false;
    private bool _isVersion11 = true;
    private bool _isVersion12 = true;

    private bool _lastUnitWasPlsql = false;
    private bool _predictionPredicatesDisabled = false;
    private string _trustedStandardSpecOwner = null;
    private string _trustedSysTypeOwner = null;
    private string _trustedSysTypeName = null;

    // BEGIN STANDARD OPERATOR INVENTORY
    /// <summary>Bounded quoted STANDARD function names; synthetic public-inventory control.</summary>
    private static readonly string[] StandardOperatorNames =
    {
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
    /// <summary>Bounded quoted STANDARD INTERFACE operand names.</summary>
    private static readonly string[] StandardInterfaceKeywords =
    {
        "CURRENT_DATE", "CURRENT_TIME", "CURRENT_TIMESTAMP"
    };
    // END STANDARD INTERFACE INVENTORY

    protected PlSqlParserBase(ITokenStream input)
        : base(input)
    {
    }

    public PlSqlParserBase(ITokenStream input, TextWriter output, TextWriter errorOutput) : this(input)
    {
    }

    public override void Reset()
    {
        _lastUnitWasPlsql = false;
        _predictionPredicatesDisabled = false;
        _trustedStandardSpecOwner = null;
        _trustedSysTypeOwner = null;
        _trustedSysTypeName = null;
        base.Reset();
    }

    /// <summary>
    /// Trusts an unqualified STANDARD package spec for the current token stream.
    /// Only the exact, case-sensitive canonical owner "SYS" enables the protected
    /// forms. Cleared by Reset() (and therefore when TokenStream is assigned).
    /// </summary>
    public void SetTrustedStandardSpecOwner(string canonicalOwner)
    {
        _trustedStandardSpecOwner = canonicalOwner;
    }

    public string GetTrustedStandardSpecOwner()
    {
        return _trustedStandardSpecOwner;
    }

    public void ClearTrustedStandardSpecOwner()
    {
        _trustedStandardSpecOwner = null;
    }

    /// <summary>
    /// Trusts one catalog type identity for this stream. Only the exact owner
    /// "SYS" and a nonempty canonical catalog name enable the opaque form.
    /// Cleared by Reset() and token-stream replacement; independent of the
    /// trusted STANDARD package API.
    /// </summary>
    public void SetTrustedSysTypeIdentity(string canonicalOwner, string canonicalName)
    {
        if (canonicalOwner == "SYS" && canonicalName != null && canonicalName.Length > 0)
        {
            _trustedSysTypeOwner = canonicalOwner;
            _trustedSysTypeName = canonicalName;
        }
        else
        {
            _trustedSysTypeOwner = null;
            _trustedSysTypeName = null;
        }
    }

    public string GetTrustedSysTypeOwner()
    {
        return _trustedSysTypeOwner;
    }

    public string GetTrustedSysTypeName()
    {
        return _trustedSysTypeName;
    }

    public void ClearTrustedSysTypeIdentity()
    {
        _trustedSysTypeOwner = null;
        _trustedSysTypeName = null;
    }

    public void setPredictionPredicatesEnabled(bool enabled)
    {
        _predictionPredicatesDisabled = !enabled;
    }

    public bool isPredictionPredicatesEnabled()
    {
        return !_predictionPredicatesDisabled;
    }

    public void setLastUnitPlsql() { _lastUnitWasPlsql = true; }
    public void setLastUnitSql()   { _lastUnitWasPlsql = false; }
    public bool isLastUnitSql()    { return !_lastUnitWasPlsql; }
    public bool isLastUnitPlsql()  { return _lastUnitWasPlsql; }

    public bool isSolidusSeparator()
    {
        var stream = (CommonTokenStream)InputStream;
        var solidus = stream.LT(1);
        if (solidus == null || solidus.Type != PlSqlParser.SOLIDUS)
            return false;

        int solidusLine = solidus.Line;

        var prev = stream.LT(-1);
        if (prev != null && prev.Type != TokenConstants.EOF && prev.Line == solidusLine)
            return false;

        var next = stream.LT(2);
        if (next != null && next.Type != TokenConstants.EOF && next.Line == solidusLine)
            return false;

        return true;
    }

    /** True when the current token is the first significant token on its line. */
    public bool isLineStart()
    {
        var stream = (CommonTokenStream)InputStream;
        var token = stream.LT(1);
        if (token == null)
            return false;

        var prev = stream.LT(-1);
        if (prev == null || prev.Type == TokenConstants.EOF)
            return true;

        return prev.Line < token.Line;
    }

    /** Newline-scoped script separation; delegates to the portable line check. */
    public bool isNewlineSeparator()
    {
        return isLineStart();
    }

    public bool isVersion10() => _isVersion10;

    public bool isVersion11() => _isVersion11;

    public bool isMleStatementStart()
    {
        var token = TokenStream.LT(1);
        if (token == null || token.Type == TokenConstants.EOF) return true;
        if (token.Column != 0) return false;
        switch ((token.Text ?? "").ToUpperInvariant())
        {
            case "CREATE": case "ALTER": case "DROP": case "SELECT": case "INSERT":
            case "UPDATE": case "DELETE": case "MERGE": case "WITH": case "BEGIN":
            case "DECLARE": case "CALL": case "COMMENT": case "GRANT": case "REVOKE":
            case "TRUNCATE": case "EXPLAIN": case "LOCK":
                return true;
            default:
                return false;
        }
    }

    public bool isNotMleStatementStart()
    {
        return !isMleStatementStart();
    }

    public bool isVersion12() => _isVersion12;

    public bool setVersion10(bool value) => _isVersion10 = value;

    public bool setVersion11(bool value) => _isVersion11 = value;

    public bool setVersion12(bool value) => _isVersion12 = value;

    public bool IsNotNumericFunction() {
	    var lt1 = (this.InputStream as CommonTokenStream).LT(1);
	    var lt2 = (this.InputStream as CommonTokenStream).LT(2);
	    if ( (lt1.Type == PlSqlParser.SUM ||
		lt1.Type == PlSqlParser.COUNT ||
		lt1.Type == PlSqlParser.AVG ||
		lt1.Type == PlSqlParser.MIN ||
		lt1.Type == PlSqlParser.MAX ||
		lt1.Type == PlSqlParser.ROUND ||
		lt1.Type == PlSqlParser.LEAST ||
		  lt1.Type == PlSqlParser.GREATEST) && lt2.Type == PlSqlParser.LEFT_PAREN)
		    return false;
	    return true;
    }

    public bool isNotStartOfJoin() {
        var lt1 = (this.InputStream as CommonTokenStream).LT(1);
        if (lt1.Type == PlSqlParser.JOIN ||
            lt1.Type == PlSqlParser.INNER ||
            lt1.Type == PlSqlParser.CROSS ||
            lt1.Type == PlSqlParser.NATURAL ||
            lt1.Type == PlSqlParser.PARTITION ||
            lt1.Type == PlSqlParser.FULL ||
            lt1.Type == PlSqlParser.LEFT ||
            lt1.Type == PlSqlParser.RIGHT ||
            lt1.Type == PlSqlParser.OUTER)
            return false;
        return true;
    }

    public bool isNotBulkCollect() {
        var lt1 = (this.InputStream as CommonTokenStream).LT(1);
        var lt2 = (this.InputStream as CommonTokenStream).LT(2);
        return lt1.Type != PlSqlParser.BULK || lt2.Type != PlSqlParser.COLLECT;
    }

    /// <summary>
    /// Stateless context check for Oracle-internal quoted EXCEPTION_INIT codes.
    /// The pragma must be a package specification declaration (optionally inside
    /// a spec-level conditional-compilation branch) of schema SYS, package STANDARD.
    /// </summary>
    public bool isProtectedStandardExceptionInit()
    {
        return isProtectedStandardSpecPragma();
    }

    public bool isProtectedStandardSpecPragma()
    {
        return isProtectedStandardSpec(PlSqlParser.RULE_pragma_declaration);
    }

    public bool isProtectedStandardSpecRoutine()
    {
        return isProtectedStandardSpec(PlSqlParser.RULE_function_spec)
            || isProtectedStandardSpec(PlSqlParser.RULE_procedure_spec);
    }

    public bool isProtectedStandardOperatorName()
    {
        if (!isProtectedStandardSpecRoutine() && !isProtectedStandardSpecPragma())
            return false;
        var token = TokenStream.LT(1);
        return token != null && isStandardOperatorName(token.Text);
    }

    /// <summary>INTERFACE second operand: bounded operator names plus CURRENT_* names.</summary>
    public bool isProtectedStandardInterfaceName()
    {
        if (!isProtectedStandardSpecPragma())
            return false;
        var token = TokenStream.LT(1);
        if (token == null)
            return false;
        string text = token.Text;
        return isStandardOperatorName(text) || isStandardInterfaceKeyword(text);
    }

    public bool isProtectedSysOpaqueType()
    {
        var ctx = Context;
        if (ctx == null || ctx.RuleIndex != PlSqlParser.RULE_opaque_type_def)
            return false;
        var definition = ctx.Parent as ParserRuleContext;
        if (definition == null || definition.RuleIndex != PlSqlParser.RULE_type_definition)
            return false;
        var spec = definition.Parent as ParserRuleContext;
        if (spec == null || spec.RuleIndex != PlSqlParser.RULE_create_type_spec)
            return false;
        if (_trustedSysTypeOwner != "SYS"
            || _trustedSysTypeName == null || _trustedSysTypeName.Length == 0)
            return false;
        var start = definition.Start;
        if (start == null)
            return false;
        int limit = TokenStream.Index;
        int first = nextDefaultTokenIndex(start.TokenIndex, limit);
        if (first < 0)
            return false;
        int afterFirst = nextDefaultTokenIndex(first + 1, limit);
        string sourceOwner = null;
        int nameIndex = first;
        if (afterFirst >= 0 && TokenStream.Get(afterFirst).Type == PlSqlParser.PERIOD)
        {
            int second = nextDefaultTokenIndex(afterFirst + 1, limit);
            if (second < 0)
                return false;
            sourceOwner = TokenStream.Get(first).Text;
            nameIndex = second;
            int afterSecond = nextDefaultTokenIndex(second + 1, limit);
            if (afterSecond >= 0 && TokenStream.Get(afterSecond).Type == PlSqlParser.PERIOD)
                return false;
        }
        if (sourceOwner != null && !isOracleName(sourceOwner, "SYS"))
            return false;
        return isOracleCatalogName(TokenStream.Get(nameIndex).Text, _trustedSysTypeName);
    }

    public bool isProtectedStandardCollectionParameter()
    {
        var ctx = Context;
        if (ctx == null || ctx.RuleIndex != PlSqlParser.RULE_parameter_name)
            return false;
        var parent = ctx.Parent as ParserRuleContext;
        bool formal = false;
        while (parent != null)
        {
            int rule = parent.RuleIndex;
            if (rule == PlSqlParser.RULE_parameter)
            {
                formal = true;
                parent = parent.Parent as ParserRuleContext;
                continue;
            }
            if (rule == PlSqlParser.RULE_conditional_parameter_spec
                || rule == PlSqlParser.RULE_conditional_parameter_parameter_list_tail
                || rule == PlSqlParser.RULE_conditional_parameter_function_spec_tail
                || rule == PlSqlParser.RULE_conditional_parameter_procedure_spec_tail
                || rule == PlSqlParser.RULE_conditional_parameter_function_spec_tail_directive
                || rule == PlSqlParser.RULE_conditional_parameter_procedure_spec_tail_directive)
            {
                if (rule == PlSqlParser.RULE_conditional_parameter_spec)
                    formal = true;
                parent = parent.Parent as ParserRuleContext;
                continue;
            }
            if (rule == PlSqlParser.RULE_function_spec
                || rule == PlSqlParser.RULE_procedure_spec)
                return formal && isInsideProtectedStandardSpec(parent);
            return false;
        }
        return false;
    }

    private bool isProtectedStandardSpec(int expectedRule)
    {
        var ctx = Context;
        if (ctx == null || ctx.RuleIndex != expectedRule)
            return false;
        return isInsideProtectedStandardSpec(ctx);
    }

    private bool isInsideProtectedStandardSpec(ParserRuleContext ctx)
    {
        ParserRuleContext child = ctx;
        var parent = ctx.Parent as ParserRuleContext;
        while (parent != null)
        {
            int rule = parent.RuleIndex;
            if (rule == PlSqlParser.RULE_package_obj_spec
                || rule == PlSqlParser.RULE_package_spec_selection_directive_body
                || rule == PlSqlParser.RULE_package_spec_selection_directive)
            {
                child = parent;
                parent = parent.Parent as ParserRuleContext;
                continue;
            }
            if (rule == PlSqlParser.RULE_create_package)
                return child.RuleIndex == PlSqlParser.RULE_package_obj_spec
                    && isSysStandardCreatePackage(parent);
            return false;
        }
        return false;
    }

    private bool isSysStandardCreatePackage(ParserRuleContext createPackage)
    {
        var start = createPackage.Start;
        if (start == null)
            return false;
        int limit = TokenStream.Index;

        int packageIndex = -1;
        for (int i = nextDefaultTokenIndex(start.TokenIndex, limit); i >= 0; i = nextDefaultTokenIndex(i + 1, limit))
        {
            if (TokenStream.Get(i).Type == PlSqlParser.PACKAGE)
            {
                packageIndex = i;
                break;
            }
        }
        if (packageIndex < 0)
            return false;

        int nameIndex = nextDefaultTokenIndex(packageIndex + 1, limit);
        if (nameIndex < 0)
            return false;
        var token = TokenStream.Get(nameIndex);
        if (token.Type == PlSqlParser.IF)
        {
            nameIndex = nextDefaultTokenIndex(nameIndex + 1, limit);
            if (nameIndex >= 0 && TokenStream.Get(nameIndex).Type == PlSqlParser.NOT)
                nameIndex = nextDefaultTokenIndex(nameIndex + 1, limit);
            if (nameIndex >= 0 && TokenStream.Get(nameIndex).Type == PlSqlParser.EXISTS)
                nameIndex = nextDefaultTokenIndex(nameIndex + 1, limit);
        }
        if (nameIndex < 0)
            return false;

        int nextIndex = nextDefaultTokenIndex(nameIndex + 1, limit);
        if (nextIndex < 0)
            return false;
        var name = TokenStream.Get(nameIndex);

        if (TokenStream.Get(nextIndex).Type == PlSqlParser.PERIOD)
        {
            int packageNameIndex = nextDefaultTokenIndex(nextIndex + 1, limit);
            if (packageNameIndex < 0)
                return false;
            return isOracleName(name.Text, "SYS")
                && isOracleName(TokenStream.Get(packageNameIndex).Text, "STANDARD");
        }

        return _trustedStandardSpecOwner == "SYS"
            && isOracleName(name.Text, "STANDARD");
    }

    private static bool isStandardOperatorName(string text)
    {
        if (text == null || text.Length < 3)
            return false;
        if (text[0] != '\'' || text[text.Length - 1] != '\'')
            return false;
        string inner = text.Substring(1, text.Length - 2);
        return Array.IndexOf(StandardOperatorNames, inner) >= 0;
    }

    private static bool isStandardInterfaceKeyword(string text)
    {
        if (text == null || text.Length < 3)
            return false;
        if (text[0] != '\'' || text[text.Length - 1] != '\'')
            return false;
        string inner = text.Substring(1, text.Length - 2);
        return Array.IndexOf(StandardInterfaceKeywords, inner) >= 0;
    }

    /** Index of the next default-channel token before {@code limit}, or -1. */
    private int nextDefaultTokenIndex(int from, int limit)
    {
        for (int i = from; i < limit; i++)
        {
            var token = TokenStream.Get(i);
            if (token.Type == TokenConstants.EOF)
                return -1;
            if (token.Channel == TokenConstants.DefaultChannel)
                return i;
        }
        return -1;
    }

    /** Oracle identifier comparison: unquoted names fold to upper case, quoted names do not. */
    private static bool isOracleCatalogName(string text, string canonicalName)
    {
        if (text == null || string.IsNullOrEmpty(canonicalName))
            return false;
        if (text.Length >= 2 && text[0] == '"' && text[text.Length - 1] == '"')
            return text.Substring(1, text.Length - 2).Replace("\"\"", "\"") == canonicalName;
        return text.ToUpperInvariant() == canonicalName;
    }

    private static bool isOracleName(string text, string expected)
    {
        if (text == null || text.Length == 0)
            return false;
        if (text.Length >= 2 && text[0] == '"' && text[text.Length - 1] == '"')
            return text.Substring(1, text.Length - 2).Equals(expected, StringComparison.Ordinal);
        return text.ToUpperInvariant().Equals(expected, StringComparison.Ordinal);
    }

    /**
     * True for a symbolic character length bound in a scalar PL/SQL
     * declaration: precision_part -> datatype -> type_spec -> declaration rule.
     * SQL type definitions, CAST/table expressions, non-character datatypes and
     * other contexts stay restricted to the legacy literal precision_part form.
     */
    public bool isPlsqlCharacterLength()
    {
        var ctx = Context;
        if (ctx == null)
            return false;
        int rule = ctx.RuleIndex;
        ParserRuleContext datatype;
        if (rule == PlSqlParser.RULE_precision_part)
            datatype = ctx.Parent as ParserRuleContext;
        else if (rule == PlSqlParser.RULE_datatype)
            datatype = ctx;
        else
            return false;
        if (datatype == null || datatype.RuleIndex != PlSqlParser.RULE_datatype)
            return false;
        var typeSpec = datatype.Parent as ParserRuleContext;
        if (typeSpec == null || typeSpec.RuleIndex != PlSqlParser.RULE_type_spec)
            return false;
        var start = datatype.Start;
        var previous = TokenStream.LT(-1);
        if (start == null || previous == null || previous.Type == TokenConstants.EOF
            || !isPlsqlCharacterType(start.Text)
            || !isPlsqlCharacterTypeTail(previous.Text))
            return false;
        var owner = typeSpec.Parent as ParserRuleContext;
        if (owner == null)
            return false;
        switch (owner.RuleIndex)
        {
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

    private static bool hasParentRule(ParserRuleContext ctx, params int[] rules)
    {
        var parent = ctx.Parent as ParserRuleContext;
        foreach (int rule in rules)
        {
            if (parent == null || parent.RuleIndex != rule)
                return false;
            parent = parent.Parent as ParserRuleContext;
        }
        return true;
    }

    private static bool isPlsqlCharacterType(string text)
    {
        if (text == null)
            return false;
        switch (text.ToUpperInvariant())
        {
            case "VARCHAR2": case "VARCHAR": case "CHAR": case "CHARACTER":
            case "NCHAR": case "NVARCHAR2": case "STRING": case "NATIONAL":
                return true;
            default:
                return false;
        }
    }

    private static bool isPlsqlCharacterTypeTail(string text)
    {
        if (text == null)
            return false;
        switch (text.ToUpperInvariant())
        {
            case "VARCHAR2": case "VARCHAR": case "CHAR": case "CHARACTER":
            case "NCHAR": case "NVARCHAR2": case "STRING": case "NATIONAL":
            case "VARYING":
                return true;
            default:
                return false;
        }
    }

    /** Accepts only a quoted ASCII negative integer literal, e.g. '-6511'. */
    public bool isQuotedNegativeInteger()
    {
        var token = TokenStream.LT(1);
        string text = token == null ? null : token.Text;
        if (text == null || text.Length < 4)
            return false;
        if (text[0] != '\'' || text[text.Length - 1] != '\'')
            return false;
        if (text[1] != '-')
            return false;
        int firstDigit = 2;
        int end = text.Length - 1;
        for (int i = firstDigit; i < end; i++)
        {
            char c = text[i];
            if (c < '0' || c > '9')
                return false;
        }
        return end > firstDigit;
    }

    /// <summary>True when the input starts with a simple identifier named argument.</summary>
    public bool isNamedIdentifierArgument()
    {
        var stream = (this.InputStream as CommonTokenStream);
        var first = stream.LT(1);
        if (first == null)
            return false;
        if (first.Type == PlSqlParser.INTRODUCER ||
            first.Type == PlSqlParser.NULL_ ||
            first.Type == PlSqlParser.DEFAULT)
            return false;
        var second = stream.LT(2);
        var third = stream.LT(3);
        if (second == null || third == null ||
            second.Type != PlSqlParser.EQUALS_OP ||
            third.Type != PlSqlParser.GREATER_THAN_OP)
            return false;
        string text = first.Text;
        if (string.IsNullOrEmpty(text))
            return false;
        if (text[0] == '"')
            return text.Length >= 2 && text[text.Length - 1] == '"';
        if (!char.IsLetter(text[0]) || text[0] > 127)
            return false;
        for (int i = 1; i < text.Length; i++)
        {
            char c = text[i];
            if (!((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') ||
                  (c >= '0' && c <= '9') || c == '_' || c == '$' || c == '#'))
                return false;
        }
        return true;
    }

    /// <summary>True unless the input starts with a simple identifier named argument.</summary>
    public bool isNotNamedIdentifierArgument()
    {
        if (_predictionPredicatesDisabled)
            return true;
        return !isNamedIdentifierArgument();
    }

    /// <summary>True unless the next token starts another function-argument group.</summary>
    public bool isCallDotContinuation()
    {
        if (_predictionPredicatesDisabled)
            return true;
        var stream = TokenStream;
        if (stream.LA(1) != PlSqlParser.PERIOD)
            return true;
        if (stream.LA(2) == PlSqlParser.INTRODUCER)
            return true;
        var prev = stream.LT(-1);
        if (prev != null && prev.Type == PlSqlParser.RIGHT_PAREN)
            return true;
        for (int pos = -2; pos >= -64; pos--)
        {
            var token = stream.LT(pos);
            if (token == null || token.Type == TokenConstants.EOF)
                return false;
            int type = token.Type;
            if (type == PlSqlParser.AT_SIGN)
                return true;
            if (type == PlSqlParser.SEMICOLON || type == PlSqlParser.LEFT_PAREN ||
                type == PlSqlParser.RIGHT_PAREN || type == PlSqlParser.COMMA ||
                type == PlSqlParser.CALL || type == PlSqlParser.BEGIN ||
                type == PlSqlParser.END)
                return false;
        }
        return false;
    }

    public bool isFunctionArgumentsDone()
    {
        if (_predictionPredicatesDisabled)
            return true;
        var stream = TokenStream;
        if (stream.LA(1) != PlSqlParser.LEFT_PAREN)
            return true;
        if (stream.LA(2) == PlSqlParser.PLUS_SIGN &&
            stream.LA(3) == PlSqlParser.RIGHT_PAREN)
            return true;
        int next = stream.LA(2);
        return next == PlSqlParser.SELECT || next == PlSqlParser.WITH;
    }

    /// <summary>False while another dotted segment can continue the same general element.</summary>
    public bool isGeneralElementDottedChainDone()
    {
        if (_predictionPredicatesDisabled)
            return true;
        var stream = TokenStream;
        if (stream.LA(1) != PlSqlParser.PERIOD)
            return true;
        var next = stream.LT(2);
        if (next == null || next.Text == null)
            return true;
        if (isCollectionMethodName(next.Type) && isDirectCollectionMethodCallExpression())
            return true;
        string text = next.Text;
        bool quoted = text.Length >= 2 && text[0] == '"' && text[text.Length - 1] == '"';
        if (quoted)
            return false;
        if (text.Length == 0 || text[0] > 127 || !(text[0] == '_' || char.IsLetter(text[0])))
            return true;
        for (int i = 1; i < text.Length; i++)
        {
            char c = text[i];
            if (!((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') ||
                  (c >= '0' && c <= '9') || c == '_' || c == '$' || c == '#'))
                return true;
        }
        return false;
    }

    /// <summary>True when the input is a simple call that standard_function consumes.</summary>
    private int skipBalancedTokens(int index, int open, int close)
    {
        var stream = TokenStream;
        int depth = 0;
        for (int i = index, guard = 0; guard < 10000; i++, guard++)
        {
            var token = stream.LT(i);
            if (token == null || token.Type == TokenConstants.EOF)
                return -1;
            if (token.Type == open)
                depth++;
            else if (token.Type == close)
            {
                depth--;
                if (depth == 0)
                    return i + 1;
            }
        }
        return -1;
    }

    private bool standardFunctionSuffixAllowed(int pos)
    {
        var stream = TokenStream;
        var token = stream.LT(pos);
        if (token == null || token.Type == TokenConstants.EOF)
            return true;
        if (token.Type == PlSqlParser.LEFT_BRACKET)
        {
            int after = skipBalancedTokens(pos, PlSqlParser.LEFT_BRACKET, PlSqlParser.RIGHT_BRACKET);
            if (after < 0)
                return false;
            var following = stream.LT(after);
            if (following == null || following.Type == TokenConstants.EOF)
                return true;
            return following.Type != PlSqlParser.PERIOD &&
                   following.Type != PlSqlParser.LEFT_PAREN &&
                   following.Type != PlSqlParser.LEFT_BRACKET;
        }
        return token.Type != PlSqlParser.PERIOD && token.Type != PlSqlParser.LEFT_PAREN;
    }

    public bool isStandardFunctionCall()
    {
        var stream = TokenStream;
        var first = stream.LT(1);
        if (first == null || first.Text == null)
            return false;
        string text = first.Text;
        if (text.Length == 0 || text[0] > 127 || !char.IsLetter(text[0]))
            return false;
        for (int j = 1; j < text.Length; j++)
        {
            char c = text[j];
            if (!((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') ||
                  (c >= '0' && c <= '9') || c == '_' || c == '$' || c == '#'))
                return false;
        }
        if (stream.LA(2) != PlSqlParser.LEFT_PAREN)
            return false;
        int pos = skipBalancedTokens(2, PlSqlParser.LEFT_PAREN, PlSqlParser.RIGHT_PAREN);
        if (pos < 0)
            return false;
        if (stream.LA(pos) == PlSqlParser.KEEP && stream.LA(pos + 1) == PlSqlParser.LEFT_PAREN)
        {
            pos = skipBalancedTokens(pos + 1, PlSqlParser.LEFT_PAREN, PlSqlParser.RIGHT_PAREN);
            if (pos < 0)
                return false;
        }
        var next = stream.LT(pos);
        if (next == null)
            return false;
        int nextType = next.Type;
        if (nextType == PlSqlParser.PERIOD)
        {
            var after = stream.LT(pos + 1);
            if (after == null)
                return false;
            int afterType = after.Type;
            if (isCollectionMethodName(afterType) && isDirectCollectionMethodCallExpression())
                return true;
            if (afterType == PlSqlParser.COUNT || afterType == PlSqlParser.FIRST ||
                afterType == PlSqlParser.LAST || afterType == PlSqlParser.LIMIT)
                return standardFunctionSuffixAllowed(pos + 2);
            if (afterType == PlSqlParser.EXISTS || afterType == PlSqlParser.NEXT ||
                afterType == PlSqlParser.PRIOR)
            {
                if (stream.LA(pos + 2) != PlSqlParser.LEFT_PAREN)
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

    public bool isNotStandardFunctionCall()
    {
        if (_predictionPredicatesDisabled)
            return true;
        return !isStandardFunctionCall();
    }


    private bool looksLikeSimpleCallStart()
    {
        var stream = TokenStream;
        var first = stream.LT(1);
        if (first == null || first.Text == null)
            return false;
        string text = first.Text;
        if (text.Length == 0 || !char.IsLetter(text[0]) || text[0] > 127)
            return false;
        for (int j = 1; j < text.Length; j++)
        {
            char c = text[j];
            if (!((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') ||
                  (c >= '0' && c <= '9') || c == '_' || c == '$' || c == '#'))
                return false;
        }
        return stream.LA(2) == PlSqlParser.LEFT_PAREN;
    }

    public bool isStandardFunctionAllowed()
    {
        if (_predictionPredicatesDisabled)
            return true;
        if (!looksLikeSimpleCallStart())
            return true;
        var first = TokenStream.LT(1);
        if (first != null && (first.Type == PlSqlParser.REGULAR_ID ||
            (first.Text != null && first.Text.Length == 1)))
            return isStandardFunctionCall();
        return true;
    }

    private static bool IsQuotedText(string text)
    {
        if (string.IsNullOrEmpty(text))
            return false;
        return text[0] == '\'' ||
            (text.Length >= 2 && (text[0] == 'N' || text[0] == 'n') && text[1] == '\'');
    }

    private bool isSimpleExpressionToken(IToken token)
    {
        if (token == null || token.Text == null)
            return false;
        int t = token.Type;
        if (t == PlSqlParser.UNSIGNED_INTEGER || t == PlSqlParser.APPROXIMATE_NUM_LIT ||
            t == PlSqlParser.CHAR_STRING || t == PlSqlParser.NATIONAL_CHAR_STRING_LIT ||
            t == PlSqlParser.NULL_ || t == PlSqlParser.TRUE || t == PlSqlParser.FALSE ||
            t == PlSqlParser.DBTIMEZONE || t == PlSqlParser.SESSIONTIMEZONE ||
            t == PlSqlParser.MINVALUE || t == PlSqlParser.MAXVALUE ||
            t == PlSqlParser.DEFAULT || t == PlSqlParser.BINDVAR ||
            t == PlSqlParser.DELIMITED_ID)
            return true;
        string text = token.Text;
        if (text.Length == 0 || text[0] > 127 || !char.IsLetter(text[0]))
            return false;
        for (int i = 1; i < text.Length; i++)
        {
            char c = text[i];
            if (!((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') ||
                  (c >= '0' && c <= '9') || c == '_' || c == '$' || c == '#'))
                return false;
        }
        return true;
    }

    public bool isNotStringFunctionCall()
    {
        if (_predictionPredicatesDisabled)
            return true;
        var stream = TokenStream;
        var first = stream.LT(1);
        if (first == null || first.Text == null)
            return true;
        string name = first.Text.ToUpperInvariant();
        if (name != "SUBSTR" && name != "TO_CHAR" && name != "DECODE" && name != "CHR" &&
            name != "NVL" && name != "TRIM" && name != "TO_DATE")
            return true;
        if (stream.LA(2) != PlSqlParser.LEFT_PAREN)
            return true;
        var args = new System.Collections.Generic.List<int[]>();
        int start = 3;
        for (int i = 3, guard = 0; guard < 10000; i++, guard++)
        {
            var token = stream.LT(i);
            if (token == null || token.Type == TokenConstants.EOF)
                return true;
            int tt = token.Type;
            if (tt == PlSqlParser.LEFT_PAREN || tt == PlSqlParser.LEFT_BRACKET ||
                tt == PlSqlParser.RIGHT_BRACKET)
                return true;
            if (tt == PlSqlParser.RIGHT_PAREN)
            {
                if (i > start)
                    args.Add(new int[] { start, i - 1 });
                break;
            }
            if (tt == PlSqlParser.COMMA)
            {
                if (i > start)
                    args.Add(new int[] { start, i - 1 });
                start = i + 1;
            }
        }
        if (args.Count == 0)
            return true;
        if (name == "CHR")
        {
            if (args.Count != 1)
                return true;
            int[] span = args[0];
            if (span[1] - span[0] != 2)
                return true;
            var expr = stream.LT(span[0]);
            var usingTok = stream.LT(span[0] + 1);
            var nchar = stream.LT(span[0] + 2);
            if (expr == null || usingTok == null || nchar == null)
                return true;
            if (!isSimpleExpressionToken(expr) ||
                usingTok.Type != PlSqlParser.USING || nchar.Type != PlSqlParser.NCHAR_CS)
                return true;
            return false;
        }
        if (name == "TO_CHAR" || name == "TO_DATE")
        {
            if (args.Count > 3)
                return true;
            for (int a = 0; a < args.Count; a++)
            {
                int[] span = args[a];
                if (span[0] != span[1])
                    return true;
                var tok = stream.LT(span[0]);
                if (tok == null)
                    return true;
                if (a == 0)
                {
                    if (!isSimpleExpressionToken(tok))
                        return true;
                }
                else if (tok.Type != PlSqlParser.CHAR_STRING &&
                         tok.Type != PlSqlParser.NATIONAL_CHAR_STRING_LIT)
                    return true;
            }
            return false;
        }
        if (name == "NVL" && args.Count != 2)
            return true;
        if (name == "SUBSTR" && args.Count != 2 && args.Count != 3)
            return true;
        if (name == "TRIM" && args.Count != 1)
            return true;
        foreach (var span in args)
        {
            if (span[0] != span[1])
                return true;
            var tok = stream.LT(span[0]);
            if (tok == null || !isSimpleExpressionToken(tok))
                return true;
        }
        return false;
    }

    public bool isBindVariableStart()
    {
        var stream = TokenStream;
        int type = stream.LA(1);
        if (type == PlSqlParser.BINDVAR || type == PlSqlParser.COLON)
            return true;
        int pos = 1;
        while (pos <= 64)
        {
            var token = stream.LT(pos);
            if (token == null || token.Type == TokenConstants.EOF ||
                token.Type == PlSqlParser.LOOP || token.Type == PlSqlParser.SEMICOLON)
                return false;
            if (token.Type == PlSqlParser.IN)
            {
                int after = stream.LA(pos + 1);
                if (after == PlSqlParser.BINDVAR || after == PlSqlParser.COLON)
                    return true;
                if (after == PlSqlParser.LEFT_PAREN)
                {
                    int depth = 1;
                    int orderClauses = 0;
                    int offsetClauses = 0;
                    int fetchClauses = 0;
                    for (int i = pos + 2, guard = 0; guard < 10000; i++, guard++)
                    {
                        var inner = stream.LT(i);
                        if (inner == null || inner.Type == TokenConstants.EOF)
                            return false;
                        int it = inner.Type;
                        if (it == PlSqlParser.LEFT_PAREN)
                            depth++;
                        else if (it == PlSqlParser.RIGHT_PAREN)
                        {
                            depth--;
                            if (depth == 0)
                                return false;
                        }
                        else if (depth == 1)
                        {
                            if (it == PlSqlParser.FOR &&
                                stream.LA(i + 1) == PlSqlParser.UPDATE)
                                return true;
                            if (it == PlSqlParser.ORDER &&
                                stream.LA(i + 1) == PlSqlParser.BY)
                            {
                                orderClauses++;
                                if (orderClauses > 1 || offsetClauses > 0 || fetchClauses > 0)
                                    return true;
                            }
                            else if (it == PlSqlParser.OFFSET)
                            {
                                offsetClauses++;
                                if (offsetClauses > 1 || fetchClauses > 0)
                                    return true;
                            }
                            else if (it == PlSqlParser.FETCH &&
                                     (stream.LA(i + 1) == PlSqlParser.APPROXIMATE ||
                                      stream.LA(i + 1) == PlSqlParser.APPROX ||
                                      stream.LA(i + 1) == PlSqlParser.EXACT ||
                                      stream.LA(i + 1) == PlSqlParser.FIRST ||
                                      stream.LA(i + 1) == PlSqlParser.NEXT))
                            {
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

    public bool isCursorLoopExpressionNeeded()
    {
        if (_predictionPredicatesDisabled)
            return true;
        var stream = TokenStream;
        int pos = 1;
        while (true)
        {
            var token = stream.LT(pos);
            if (token == null || token.Type == TokenConstants.EOF)
                return true;
            string text = (token.Text ?? "").ToUpperInvariant();
            if (text == "IN")
                break;
            if (text == "LOOP" || text == ";")
                return true;
            if (++pos > 64)
                return true;
        }
        int depth = 0;
        for (int i = pos + 1, guard = 0; guard < 10000; i++, guard++)
        {
            var token = stream.LT(i);
            if (token == null || token.Type == TokenConstants.EOF)
                return true;
            string text = token.Text ?? "";
            if (text == "(" || text == "[")
            {
                depth++;
                continue;
            }
            if (text == ")" || text == "]")
            {
                depth--;
                continue;
            }
            if (depth != 0)
                continue;
            string upper = text.ToUpperInvariant();
            if (upper == "LOOP")
                return false;
            if (upper == "AND" || upper == "OR" || upper == "NOT" || upper == "MULTISET" ||
                upper == "MEMBER" || upper == "SUBMULTISET" || upper == "IN" ||
                upper == "BETWEEN" || upper == "LIKE" || upper == "LIKEC" ||
                upper == "LIKE2" || upper == "LIKE4" || upper == "IS" || upper == "CURSOR" ||
                upper == "=" || upper == "!=" || upper == "<>" || upper == "<" ||
                upper == ">" || upper == "<=" || upper == ">=" || upper == "!" ||
                upper == "^" || upper == "<->" || upper == "<=>" || upper == "<#>")
                return true;
        }
        return true;
    }

    public bool isTableFunctionShape()
    {
        var stream = TokenStream;
        var first = stream.LT(1);
        if (first == null)
            return false;
        string firstText = first.Text;
        if (firstText == null || firstText.ToUpperInvariant() == "XMLTABLE")
            return false;
        if (firstText.Length >= 2 && firstText[0] == '"' && firstText[firstText.Length - 1] == '"')
        {
        }
        else
        {
            if (firstText.Length == 0 || firstText[0] > 127 || !char.IsLetter(firstText[0]))
                return false;
            for (int j = 1; j < firstText.Length; j++)
            {
                char c = firstText[j];
                if (!((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') ||
                      (c >= '0' && c <= '9') || c == '_' || c == '$' || c == '#'))
                    return false;
            }
        }
        var second = stream.LT(2);
        if (second != null && second.Text == "(")
            return true;
        if (second != null && second.Text == ".")
        {
            var after = stream.LT(3);
            if (after == null || after.Text == null)
                return false;
            string text = after.Text;
            bool quoted = text.Length >= 2 && text[0] == '"' && text[text.Length - 1] == '"';
            if (!quoted)
            {
                if (text.Length == 0 || text[0] > 127 || !char.IsLetter(text[0]))
                    return false;
                for (int j = 1; j < text.Length; j++)
                {
                    char c = text[j];
                    if (!((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') ||
                          (c >= '0' && c <= '9') || c == '_' || c == '$' || c == '#'))
                        return false;
                }
            }
            var fourth = stream.LT(4);
            return fourth != null && fourth.Text == "(";
        }
        return false;
    }

    public bool isNotTableFunctionShape()
    {
        if (_predictionPredicatesDisabled)
            return true;
        return !isTableFunctionShape();
    }

    public bool isNotDatatypeFirst()
    {
        if (_predictionPredicatesDisabled)
            return true;
        var stream = TokenStream;
        var first = stream.LT(1);
        if (first == null || first.Text == null)
            return true;
        string name = first.Text.ToUpperInvariant();
        var names = new System.Collections.Generic.HashSet<string>
        {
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
        if (!names.Contains(name))
            return true;
        var next = stream.LT(2);
        string nextText = next == null ? null : next.Text;
        if (nextText == null)
            return true;
        if (nextText == "." || nextText.StartsWith("%"))
            return true;
        if (name == "VECTOR")
            return nextText != "(";
        if (name == "INTERVAL")
        {
            string upper = nextText.ToUpperInvariant();
            return upper != "YEAR" && upper != "DAY";
        }
        if (name == "DOMAIN")
        {
            bool quoted = nextText.Length >= 2 && nextText[0] == '"' && nextText[nextText.Length - 1] == '"';
            if (quoted)
                return false;
            return nextText.Length == 0 || nextText[0] > 127 ||
                !(nextText[0] == '_' || char.IsLetter(nextText[0]));
        }
        if (name == "NATIONAL")
        {
            string upper = nextText.ToUpperInvariant();
            return upper != "CHAR" && upper != "CHARACTER";
        }
        return false;
    }


    private bool isCollectionMethodName(int type)
    {
        return type == PlSqlParser.DELETE || type == PlSqlParser.EXTEND || type == PlSqlParser.TRIM;
    }

    private bool isDirectCollectionMethodCallExpression()
    {
        var ctx = Context;
        while (ctx != null)
        {
            if (ctx.RuleIndex == PlSqlParser.RULE_expression)
            {
                var parent = ctx.Parent as ParserRuleContext;
                return parent != null && parent.RuleIndex == PlSqlParser.RULE_collection_method_call;
            }
            ctx = ctx.Parent as ParserRuleContext;
        }
        return false;
    }
}
