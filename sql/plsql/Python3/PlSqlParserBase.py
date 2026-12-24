from antlr4 import *

# BEGIN STANDARD OPERATOR INVENTORY
_STANDARD_OPERATOR_NAMES = frozenset((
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
))
# END STANDARD OPERATOR INVENTORY

# BEGIN STANDARD INTERFACE INVENTORY
_STANDARD_INTERFACE_KEYWORDS = frozenset((
    "CURRENT_DATE", "CURRENT_TIME", "CURRENT_TIMESTAMP"
))
# END STANDARD INTERFACE INVENTORY

class PlSqlParserBase(Parser):

    _isVersion10 = False
    _isVersion11 = True
    _isVersion12 = True

    def __init__(self, input, output=None):
        super().__init__(input, output)
        self._lastUnitWasPlsql = False
        self._predictionPredicatesDisabled = False
        self._trustedStandardSpecOwner = None
        self._trustedSysTypeOwner = None
        self._trustedSysTypeName = None

    def reset(self):
        self._lastUnitWasPlsql = False
        self._predictionPredicatesDisabled = False
        self._trustedStandardSpecOwner = None
        self._trustedSysTypeOwner = None
        self._trustedSysTypeName = None
        super().reset()

    def setTrustedStandardSpecOwner(self, canonicalOwner):
        """Trust an unqualified STANDARD spec for this stream.

        Only the exact, case-sensitive canonical owner "SYS" enables the
        protected forms. Cleared by reset() (and therefore setTokenStream).
        """
        self._trustedStandardSpecOwner = canonicalOwner

    def getTrustedStandardSpecOwner(self):
        return self._trustedStandardSpecOwner

    def clearTrustedStandardSpecOwner(self):
        self._trustedStandardSpecOwner = None

    def setTrustedSysTypeIdentity(self, canonicalOwner, canonicalName):
        """Trust one catalog type identity for this stream.

        Only the exact owner "SYS" and a nonempty canonical catalog name
        enable the opaque form. Cleared by reset() and token-stream
        replacement; independent of the trusted STANDARD package API.
        """
        if canonicalOwner == "SYS" and canonicalName is not None and len(canonicalName) > 0:
            self._trustedSysTypeOwner = canonicalOwner
            self._trustedSysTypeName = canonicalName
        else:
            self._trustedSysTypeOwner = None
            self._trustedSysTypeName = None

    def getTrustedSysTypeOwner(self):
        return self._trustedSysTypeOwner

    def getTrustedSysTypeName(self):
        return self._trustedSysTypeName

    def clearTrustedSysTypeIdentity(self):
        self._trustedSysTypeOwner = None
        self._trustedSysTypeName = None

    def setLastUnitPlsql(self):
        self._lastUnitWasPlsql = True

    def setLastUnitSql(self):
        self._lastUnitWasPlsql = False

    def isLastUnitSql(self):
        return not self._lastUnitWasPlsql

    def isLastUnitPlsql(self):
        return self._lastUnitWasPlsql

    def setPredictionPredicatesEnabled(self, enabled):
        self._predictionPredicatesDisabled = not enabled

    def isPredictionPredicatesEnabled(self):
        return not self._predictionPredicatesDisabled

    def isSolidusSeparator(self):
        from PlSqlLexer import PlSqlLexer as _Lexer
        solidus = self._input.LT(1)
        if solidus is None or solidus.type != _Lexer.SOLIDUS:
            return False

        solidusLine = solidus.line

        prev = self._input.LT(-1)
        if prev is not None and prev.type != Token.EOF and prev.line == solidusLine:
            return False

        next = self._input.LT(2)
        if next is not None and next.type != Token.EOF and next.line == solidusLine:
            return False

        return True

    def isLineStart(self):
        """True when the current token is the first significant token on its line."""
        token = self._input.LT(1)
        if token is None:
            return False

        prev = self._input.LT(-1)
        if prev is None or prev.type == Token.EOF:
            return True

        return prev.line < token.line

    def isNewlineSeparator(self):
        return self.isLineStart()

    def isVersion10(self):
        return self._isVersion10

    def isVersion11(self):
        return self._isVersion11

    def isMleStatementStart(self):
        token = self._input.LT(1)
        if token is None or token.type == Token.EOF:
            return True
        if token.column != 0:
            return False
        return (token.text or "").upper() in {"CREATE", "ALTER", "DROP", "SELECT", "INSERT", "UPDATE", "DELETE", "MERGE", "WITH", "BEGIN", "DECLARE", "CALL", "COMMENT", "GRANT", "REVOKE", "TRUNCATE", "EXPLAIN", "LOCK"}

    def isNotMleStatementStart(self):
        return not self.isMleStatementStart()

    def isVersion12(self):
        return self._isVersion12

    def setVersion10(self, value):
        self._isVersion10 = value

    def setVersion11(self, value):
        self._isVersion11 = value

    def setVersion12(self, value):
        self._isVersion12 = value

    def IsNotNumericFunction(self):
        from PlSqlLexer import PlSqlLexer as _Lexer
        lt1 = self._input.LT(1)
        lt2 = self._input.LT(2)
        if (lt1.type in (_Lexer.SUM, _Lexer.COUNT, _Lexer.AVG,
                         _Lexer.MIN, _Lexer.MAX, _Lexer.ROUND,
                         _Lexer.LEAST, _Lexer.GREATEST) and
                lt2.type == _Lexer.LEFT_PAREN):
            return False
        return True

    def isNotStartOfJoin(self):
        from PlSqlLexer import PlSqlLexer as _Lexer
        lt1 = self._input.LT(1)
        if (lt1.type in (_Lexer.JOIN, _Lexer.INNER, _Lexer.CROSS, _Lexer.NATURAL,
                         _Lexer.PARTITION, _Lexer.FULL, _Lexer.LEFT,
                         _Lexer.RIGHT, _Lexer.OUTER)):
            return False
        return True

    def isNotBulkCollect(self):
        from PlSqlLexer import PlSqlLexer as _Lexer
        lt1 = self._input.LT(1)
        lt2 = self._input.LT(2)
        return lt1.type != _Lexer.BULK or lt2.type != _Lexer.COLLECT

    def isProtectedStandardExceptionInit(self):
        """Stateless check for a quoted EXCEPTION_INIT code in SYS.STANDARD spec."""
        return self.isProtectedStandardSpecPragma()

    def isProtectedStandardSpecPragma(self):
        from PlSqlParser import PlSqlParser as _Parser
        return self.isProtectedStandardSpec(_Parser.RULE_pragma_declaration)

    def isProtectedStandardSpecRoutine(self):
        from PlSqlParser import PlSqlParser as _Parser
        return (self.isProtectedStandardSpec(_Parser.RULE_function_spec)
                or self.isProtectedStandardSpec(_Parser.RULE_procedure_spec))

    def isProtectedStandardOperatorName(self):
        if not self.isProtectedStandardSpecRoutine() and not self.isProtectedStandardSpecPragma():
            return False
        token = self._input.LT(1)
        return token is not None and self.isStandardOperatorName(token.text)

    def isProtectedStandardInterfaceName(self):
        if not self.isProtectedStandardSpecPragma():
            return False
        token = self._input.LT(1)
        if token is None:
            return False
        text = token.text
        return (self.isStandardOperatorName(text)
                or self.isStandardInterfaceKeyword(text))

    def isProtectedSysOpaqueType(self):
        from PlSqlParser import PlSqlParser as _Parser
        ctx = self._ctx
        if ctx is None or ctx.getRuleIndex() != _Parser.RULE_opaque_type_def:
            return False
        definition = ctx.parentCtx
        if definition is None or definition.getRuleIndex() != _Parser.RULE_type_definition:
            return False
        spec = definition.parentCtx
        if spec is None or spec.getRuleIndex() != _Parser.RULE_create_type_spec:
            return False
        if (self._trustedSysTypeOwner != "SYS"
                or self._trustedSysTypeName is None
                or len(self._trustedSysTypeName) == 0):
            return False
        start = definition.start
        if start is None:
            return False
        limit = self._input.index
        first = self.nextDefaultTokenIndex(start.tokenIndex, limit)
        if first < 0:
            return False
        afterFirst = self.nextDefaultTokenIndex(first + 1, limit)
        sourceOwner = None
        nameIndex = first
        if afterFirst >= 0 and self._input.get(afterFirst).type == _Parser.PERIOD:
            second = self.nextDefaultTokenIndex(afterFirst + 1, limit)
            if second < 0:
                return False
            sourceOwner = self._input.get(first).text
            nameIndex = second
            afterSecond = self.nextDefaultTokenIndex(second + 1, limit)
            if afterSecond >= 0 and self._input.get(afterSecond).type == _Parser.PERIOD:
                return False
        if sourceOwner is not None and not self.isOracleName(sourceOwner, "SYS"):
            return False
        return self.isOracleCatalogName(self._input.get(nameIndex).text,
                                       self._trustedSysTypeName)

    def isProtectedStandardCollectionParameter(self):
        from PlSqlParser import PlSqlParser as _Parser
        ctx = self._ctx
        if ctx is None or ctx.getRuleIndex() != _Parser.RULE_parameter_name:
            return False
        parent = ctx.parentCtx
        formal = False
        while parent is not None:
            rule = parent.getRuleIndex()
            if rule == _Parser.RULE_parameter:
                formal = True
                parent = parent.parentCtx
                continue
            if rule in (_Parser.RULE_conditional_parameter_spec,
                        _Parser.RULE_conditional_parameter_parameter_list_tail,
                        _Parser.RULE_conditional_parameter_function_spec_tail,
                        _Parser.RULE_conditional_parameter_procedure_spec_tail,
                        _Parser.RULE_conditional_parameter_function_spec_tail_directive,
                        _Parser.RULE_conditional_parameter_procedure_spec_tail_directive):
                if rule == _Parser.RULE_conditional_parameter_spec:
                    formal = True
                parent = parent.parentCtx
                continue
            if rule in (_Parser.RULE_function_spec, _Parser.RULE_procedure_spec):
                return formal and self.isInsideProtectedStandardSpec(parent)
            return False
        return False

    def isProtectedStandardSpec(self, expectedRule):
        ctx = self._ctx
        if ctx is None or ctx.getRuleIndex() != expectedRule:
            return False
        return self.isInsideProtectedStandardSpec(ctx)

    def isInsideProtectedStandardSpec(self, ctx):
        from PlSqlParser import PlSqlParser as _Parser
        child = ctx
        parent = ctx.parentCtx
        while parent is not None:
            rule = parent.getRuleIndex()
            if rule in (_Parser.RULE_package_obj_spec,
                        _Parser.RULE_package_spec_selection_directive_body,
                        _Parser.RULE_package_spec_selection_directive):
                child = parent
                parent = parent.parentCtx
                continue
            if rule == _Parser.RULE_create_package:
                return (child.getRuleIndex() == _Parser.RULE_package_obj_spec
                        and self.isSysStandardCreatePackage(parent))
            return False
        return False

    def isSysStandardCreatePackage(self, createPackage):
        from PlSqlParser import PlSqlParser as _Parser
        start = createPackage.start
        if start is None:
            return False
        limit = self._input.index
        packageIndex = -1
        index = self.nextDefaultTokenIndex(start.tokenIndex, limit)
        while index >= 0:
            if self._input.get(index).type == _Parser.PACKAGE:
                packageIndex = index
                break
            index = self.nextDefaultTokenIndex(index + 1, limit)
        if packageIndex < 0:
            return False
        nameIndex = self.nextDefaultTokenIndex(packageIndex + 1, limit)
        if nameIndex < 0:
            return False
        if self._input.get(nameIndex).type == _Parser.IF:
            nameIndex = self.nextDefaultTokenIndex(nameIndex + 1, limit)
            if nameIndex >= 0 and self._input.get(nameIndex).type == _Parser.NOT:
                nameIndex = self.nextDefaultTokenIndex(nameIndex + 1, limit)
            if nameIndex >= 0 and self._input.get(nameIndex).type == _Parser.EXISTS:
                nameIndex = self.nextDefaultTokenIndex(nameIndex + 1, limit)
        if nameIndex < 0:
            return False
        nextIndex = self.nextDefaultTokenIndex(nameIndex + 1, limit)
        if nextIndex < 0:
            return False
        name = self._input.get(nameIndex)
        if self._input.get(nextIndex).type == _Parser.PERIOD:
            packageNameIndex = self.nextDefaultTokenIndex(nextIndex + 1, limit)
            if packageNameIndex < 0:
                return False
            return (self.isOracleName(name.text, "SYS")
                    and self.isOracleName(self._input.get(packageNameIndex).text, "STANDARD"))
        return (self._trustedStandardSpecOwner == "SYS"
                and self.isOracleName(name.text, "STANDARD"))

    @staticmethod
    def isStandardOperatorName(text):
        if text is None or len(text) < 3:
            return False
        if text[0] != "'" or text[-1] != "'":
            return False
        inner = text[1:-1]
        return inner in _STANDARD_OPERATOR_NAMES

    @staticmethod
    def isStandardInterfaceKeyword(text):
        if text is None or len(text) < 3:
            return False
        if text[0] != "'" or text[-1] != "'":
            return False
        inner = text[1:-1]
        return inner in _STANDARD_INTERFACE_KEYWORDS

    def nextDefaultTokenIndex(self, start, limit):
        index = start
        while index < limit:
            token = self._input.get(index)
            if token.type == Token.EOF:
                return -1
            if token.channel == Token.DEFAULT_CHANNEL:
                return index
            index += 1
        return -1

    @staticmethod
    def isOracleCatalogName(text, canonicalName):
        if not text or not canonicalName:
            return False
        if len(text) >= 2 and text[0] == '"' and text[-1] == '"':
            return text[1:-1].replace('""', '"') == canonicalName
        return text.upper() == canonicalName

    @staticmethod
    def isOracleName(text, expected):
        if not text:
            return False
        if len(text) >= 2 and text[0] == '"' and text[-1] == '"':
            return text[1:-1] == expected
        return text.upper() == expected

    def isPlsqlCharacterLength(self):
        """True for a symbolic character length bound in a scalar PL/SQL
        declaration: precision_part -> datatype -> type_spec -> declaration rule.
        SQL type definitions, CAST/table expressions, non-character datatypes and
        other contexts stay restricted to the legacy literal precision_part form.
        """
        from PlSqlParser import PlSqlParser as _Parser
        ctx = self._ctx
        if ctx is None:
            return False
        rule = ctx.getRuleIndex()
        if rule == _Parser.RULE_precision_part:
            datatype = ctx.parentCtx
        elif rule == _Parser.RULE_datatype:
            datatype = ctx
        else:
            return False
        if datatype is None or datatype.getRuleIndex() != _Parser.RULE_datatype:
            return False
        typeSpec = datatype.parentCtx
        if typeSpec is None or typeSpec.getRuleIndex() != _Parser.RULE_type_spec:
            return False
        start = datatype.start
        previous = self._input.LT(-1)
        if (start is None or previous is None or previous.type == Token.EOF
                or not self.isPlsqlCharacterType(start.text)
                or not self.isPlsqlCharacterTypeTail(previous.text)):
            return False
        owner = typeSpec.parentCtx
        if owner is None:
            return False
        ownerRule = owner.getRuleIndex()
        if ownerRule in (_Parser.RULE_variable_declaration,
                         _Parser.RULE_subtype_declaration,
                         _Parser.RULE_parameter,
                         _Parser.RULE_conditional_parameter_spec,
                         _Parser.RULE_cursor_declaration,
                         _Parser.RULE_parameter_spec,
                         _Parser.RULE_create_function_body,
                         _Parser.RULE_function_spec,
                         _Parser.RULE_function_body,
                         _Parser.RULE_conditional_parameter_function_tail,
                         _Parser.RULE_conditional_parameter_function_spec_tail):
            return True
        if ownerRule == _Parser.RULE_field_spec:
            return self.hasParentRule(owner,
                                      _Parser.RULE_record_type_def,
                                      _Parser.RULE_type_declaration)
        if ownerRule in (_Parser.RULE_ref_cursor_type_def,
                         _Parser.RULE_table_type_def,
                         _Parser.RULE_varray_type_def):
            return self.hasParentRule(owner, _Parser.RULE_type_declaration)
        if ownerRule == _Parser.RULE_table_indexed_by_part:
            return self.hasParentRule(owner,
                                      _Parser.RULE_table_type_def,
                                      _Parser.RULE_type_declaration)
        return False

    @staticmethod
    def hasParentRule(ctx, *rules):
        parent = ctx.parentCtx
        for rule in rules:
            if parent is None or parent.getRuleIndex() != rule:
                return False
            parent = parent.parentCtx
        return True

    @staticmethod
    def isPlsqlCharacterType(text):
        if not text:
            return False
        return text.upper() in ("VARCHAR2", "VARCHAR", "CHAR", "CHARACTER",
                                "NCHAR", "NVARCHAR2", "STRING", "NATIONAL")

    @staticmethod
    def isPlsqlCharacterTypeTail(text):
        if not text:
            return False
        return text.upper() in ("VARCHAR2", "VARCHAR", "CHAR", "CHARACTER",
                                "NCHAR", "NVARCHAR2", "STRING", "NATIONAL",
                                "VARYING")

    def isQuotedNegativeInteger(self):
        """Accepts only a quoted ASCII negative integer literal, e.g. '-6511'."""
        token = self._input.LT(1)
        text = None if token is None else token.text
        if text is None or len(text) < 4:
            return False
        if text[0] != "'" or text[-1] != "'":
            return False
        if text[1] != "-":
            return False
        firstDigit = 2
        end = len(text) - 1
        for i in range(firstDigit, end):
            if text[i] < "0" or text[i] > "9":
                return False
        return end > firstDigit

    def isNamedIdentifierArgument(self):
        """True when the input starts with a simple identifier named argument."""
        from PlSqlParser import PlSqlParser as _Parser
        first = self._input.LT(1)
        if first is None:
            return False
        if (first.type == _Parser.INTRODUCER or first.type == _Parser.NULL_
                or first.type == _Parser.DEFAULT):
            return False
        second = self._input.LT(2)
        third = self._input.LT(3)
        if (second is None or third is None
                or second.type != _Parser.EQUALS_OP
                or third.type != _Parser.GREATER_THAN_OP):
            return False
        text = first.text
        if text is None or len(text) == 0:
            return False
        if text[0] == '"':
            return len(text) >= 2 and text[-1] == '"'
        if not ("A" <= text[0] <= "Z" or "a" <= text[0] <= "z"):
            return False
        for ch in text[1:]:
            if not ("A" <= ch <= "Z" or "a" <= ch <= "z" or "0" <= ch <= "9"
                    or ch in "_$#"):
                return False
        return True

    def isNotNamedIdentifierArgument(self):
        if self._predictionPredicatesDisabled:
            return True
        return not self.isNamedIdentifierArgument()

    def isCallDotContinuation(self):
        if self._predictionPredicatesDisabled:
            return True
        from PlSqlParser import PlSqlParser as _Parser
        if self._input.LA(1) != _Parser.PERIOD:
            return True
        if self._input.LA(2) == _Parser.INTRODUCER:
            return True
        prev = self._input.LT(-1)
        if prev is not None and prev.type == _Parser.RIGHT_PAREN:
            return True
        for pos in range(-2, -65, -1):
            token = self._input.LT(pos)
            if token is None or token.type == Token.EOF:
                return False
            typ = token.type
            if typ == _Parser.AT_SIGN:
                return True
            if typ in (_Parser.SEMICOLON, _Parser.LEFT_PAREN, _Parser.RIGHT_PAREN,
                       _Parser.COMMA, _Parser.CALL, _Parser.BEGIN, _Parser.END):
                return False
        return False

    def isFunctionArgumentsDone(self):
        if self._predictionPredicatesDisabled:
            return True
        from PlSqlParser import PlSqlParser as _Parser
        if self._input.LA(1) != _Parser.LEFT_PAREN:
            return True
        if (self._input.LA(2) == _Parser.PLUS_SIGN
                and self._input.LA(3) == _Parser.RIGHT_PAREN):
            return True
        next_type = self._input.LA(2)
        return next_type in (_Parser.SELECT, _Parser.WITH)


    def isGeneralElementDottedChainDone(self):
        if self._predictionPredicatesDisabled:
            return True
        from PlSqlParser import PlSqlParser as _Parser
        if self._input.LA(1) != _Parser.PERIOD:
            return True
        nxt = self._input.LT(2)
        if nxt is None or nxt.text is None:
            return True
        if self.isCollectionMethodName(nxt.type) and self.isDirectCollectionMethodCallExpression():
            return True
        text = nxt.text
        if text.startswith('"') and len(text) >= 2 and text.endswith('"'):
            return False
        if len(text) == 0 or not (text[0] == "_" or "A" <= text[0] <= "Z" or "a" <= text[0] <= "z"):
            return True
        for ch in text[1:]:
            if not ("A" <= ch <= "Z" or "a" <= ch <= "z" or "0" <= ch <= "9"
                    or ch in "_$#"):
                return True
        return False

    def isStandardFunctionCall(self):
        from PlSqlParser import PlSqlParser as _Parser
        first = self._input.LT(1)
        if first is None or first.text is None:
            return False
        text = first.text
        if len(text) == 0 or not ("A" <= text[0] <= "Z" or "a" <= text[0] <= "z"):
            return False
        for ch in text[1:]:
            if not ("A" <= ch <= "Z" or "a" <= ch <= "z" or "0" <= ch <= "9"
                    or ch in "_$#"):
                return False
        if self._input.LA(2) != _Parser.LEFT_PAREN:
            return False
        pos = self.skipBalancedTokens(2, _Parser.LEFT_PAREN, _Parser.RIGHT_PAREN)
        if pos < 0:
            return False
        if (self._input.LA(pos) == _Parser.KEEP
                and self._input.LA(pos + 1) == _Parser.LEFT_PAREN):
            pos = self.skipBalancedTokens(pos + 1, _Parser.LEFT_PAREN, _Parser.RIGHT_PAREN)
            if pos < 0:
                return False
        nxt = self._input.LT(pos)
        if nxt is None:
            return False
        nt = nxt.type
        if nt == _Parser.PERIOD:
            after = self._input.LT(pos + 1)
            if after is None:
                return False
            at = after.type
            if self.isCollectionMethodName(at) and self.isDirectCollectionMethodCallExpression():
                return True
            if at in (_Parser.COUNT, _Parser.FIRST, _Parser.LAST, _Parser.LIMIT):
                return self.standardFunctionSuffixAllowed(pos + 2)
            if at in (_Parser.EXISTS, _Parser.NEXT, _Parser.PRIOR):
                if self._input.LA(pos + 2) != _Parser.LEFT_PAREN:
                    return False
                after_method = self.skipBalancedTokens(pos + 2, _Parser.LEFT_PAREN,
                                                      _Parser.RIGHT_PAREN)
                if after_method < 0:
                    return False
                return self.standardFunctionSuffixAllowed(after_method)
            return False
        if nt == _Parser.LEFT_PAREN:
            return False
        return self.standardFunctionSuffixAllowed(pos)

    def isNotStandardFunctionCall(self):
        if self._predictionPredicatesDisabled:
            return True
        return not self.isStandardFunctionCall()

    def looksLikeSimpleCallStart(self):
        from PlSqlParser import PlSqlParser as _Parser
        first = self._input.LT(1)
        if first is None or first.text is None:
            return False
        text = first.text
        if len(text) == 0 or not ("A" <= text[0] <= "Z" or "a" <= text[0] <= "z"):
            return False
        for ch in text[1:]:
            if not ("A" <= ch <= "Z" or "a" <= ch <= "z" or "0" <= ch <= "9"
                    or ch in "_$#"):
                return False
        return self._input.LA(2) == _Parser.LEFT_PAREN

    def isStandardFunctionAllowed(self):
        if self._predictionPredicatesDisabled:
            return True
        from PlSqlParser import PlSqlParser as _Parser
        if not self.looksLikeSimpleCallStart():
            return True
        first = self._input.LT(1)
        if first is not None and (first.type == _Parser.REGULAR_ID or
                (first.text is not None and len(first.text) == 1)):
            return self.isStandardFunctionCall()
        return True

    def isSimpleExpressionToken(self, token):
        from PlSqlParser import PlSqlParser as _Parser
        if token is None or token.text is None:
            return False
        t = token.type
        if t in (_Parser.UNSIGNED_INTEGER, _Parser.APPROXIMATE_NUM_LIT,
                 _Parser.CHAR_STRING, _Parser.NATIONAL_CHAR_STRING_LIT,
                 _Parser.NULL_, _Parser.TRUE, _Parser.FALSE,
                 _Parser.DBTIMEZONE, _Parser.SESSIONTIMEZONE,
                 _Parser.MINVALUE, _Parser.MAXVALUE, _Parser.DEFAULT,
                 _Parser.BINDVAR, _Parser.DELIMITED_ID):
            return True
        text = token.text
        if len(text) == 0 or not ("A" <= text[0] <= "Z" or "a" <= text[0] <= "z"):
            return False
        for ch in text[1:]:
            if not ("A" <= ch <= "Z" or "a" <= ch <= "z" or "0" <= ch <= "9"
                    or ch in "_$#"):
                return False
        return True

    def isNotStringFunctionCall(self):
        if self._predictionPredicatesDisabled:
            return True
        from PlSqlParser import PlSqlParser as _Parser
        first = self._input.LT(1)
        if first is None or first.text is None:
            return True
        name = first.text.upper()
        if name not in ("SUBSTR", "TO_CHAR", "DECODE", "CHR", "NVL", "TRIM", "TO_DATE"):
            return True
        if self._input.LA(2) != _Parser.LEFT_PAREN:
            return True
        args = []
        start = 3
        i = 3
        for _ in range(10000):
            token = self._input.LT(i)
            if token is None or token.type == Token.EOF:
                return True
            tt = token.type
            if tt in (_Parser.LEFT_PAREN, _Parser.LEFT_BRACKET, _Parser.RIGHT_BRACKET):
                return True
            if tt == _Parser.RIGHT_PAREN:
                if i > start:
                    args.append((start, i - 1))
                break
            if tt == _Parser.COMMA:
                if i > start:
                    args.append((start, i - 1))
                start = i + 1
            i += 1
        if len(args) == 0:
            return True
        if name == "CHR":
            if len(args) != 1:
                return True
            span = args[0]
            if span[1] - span[0] != 2:
                return True
            expr = self._input.LT(span[0])
            using = self._input.LT(span[0] + 1)
            nchar = self._input.LT(span[0] + 2)
            if expr is None or using is None or nchar is None:
                return True
            if (not self.isSimpleExpressionToken(expr)
                    or using.type != _Parser.USING or nchar.type != _Parser.NCHAR_CS):
                return True
            return False
        if name in ("TO_CHAR", "TO_DATE"):
            if len(args) > 3:
                return True
            for a, span in enumerate(args):
                if span[0] != span[1]:
                    return True
                tok = self._input.LT(span[0])
                if tok is None:
                    return True
                if a == 0:
                    if not self.isSimpleExpressionToken(tok):
                        return True
                elif tok.type not in (_Parser.CHAR_STRING, _Parser.NATIONAL_CHAR_STRING_LIT):
                    return True
            return False
        if name == "NVL" and len(args) != 2:
            return True
        if name == "SUBSTR" and len(args) not in (2, 3):
            return True
        if name == "TRIM" and len(args) != 1:
            return True
        for span in args:
            if span[0] != span[1]:
                return True
            tok = self._input.LT(span[0])
            if tok is None or not self.isSimpleExpressionToken(tok):
                return True
        return False

    def isBindVariableStart(self):
        from PlSqlParser import PlSqlParser as _Parser
        if self._input.LA(1) in (_Parser.BINDVAR, _Parser.COLON):
            return True
        pos = 1
        while pos <= 64:
            token = self._input.LT(pos)
            if (token is None or token.type == Token.EOF
                    or token.type in (_Parser.LOOP, _Parser.SEMICOLON)):
                return False
            if token.type == _Parser.IN:
                after = self._input.LA(pos + 1)
                if after in (_Parser.BINDVAR, _Parser.COLON):
                    return True
                if after == _Parser.LEFT_PAREN:
                    depth = 1
                    order_clauses = 0
                    offset_clauses = 0
                    fetch_clauses = 0
                    i = pos + 2
                    for _ in range(10000):
                        inner = self._input.LT(i)
                        if inner is None or inner.type == Token.EOF:
                            return False
                        it = inner.type
                        if it == _Parser.LEFT_PAREN:
                            depth += 1
                        elif it == _Parser.RIGHT_PAREN:
                            depth -= 1
                            if depth == 0:
                                return False
                        elif depth == 1:
                            if (it == _Parser.FOR
                                    and self._input.LA(i + 1) == _Parser.UPDATE):
                                return True
                            if (it == _Parser.ORDER
                                    and self._input.LA(i + 1) == _Parser.BY):
                                order_clauses += 1
                                if (order_clauses > 1 or offset_clauses > 0
                                        or fetch_clauses > 0):
                                    return True
                            elif it == _Parser.OFFSET:
                                offset_clauses += 1
                                if offset_clauses > 1 or fetch_clauses > 0:
                                    return True
                            elif (it == _Parser.FETCH
                                  and self._input.LA(i + 1) in (
                                      _Parser.APPROXIMATE, _Parser.APPROX,
                                      _Parser.EXACT, _Parser.FIRST, _Parser.NEXT)):
                                fetch_clauses += 1
                                if fetch_clauses > 1:
                                    return True
                        i += 1
                return False
            pos += 1
        return False



    def isCursorLoopExpressionNeeded(self):
        if self._predictionPredicatesDisabled:
            return True
        from PlSqlParser import PlSqlParser as _Parser
        pos = 1
        while True:
            token = self._input.LT(pos)
            if token is None or token.type == Token.EOF:
                return True
            text = (token.text or "").upper()
            if text == "IN":
                break
            if text in ("LOOP", ";"):
                return True
            pos += 1
            if pos > 64:
                return True
        depth = 0
        i = pos + 1
        for _ in range(10000):
            token = self._input.LT(i)
            if token is None or token.type == Token.EOF:
                return True
            text = token.text or ""
            if text in ("(", "["):
                depth += 1
                i += 1
                continue
            if text in (")", "]"):
                depth -= 1
                i += 1
                continue
            if depth == 0:
                upper = text.upper()
                if upper == "LOOP":
                    return False
                if upper in ("AND", "OR", "NOT", "MULTISET", "MEMBER", "SUBMULTISET",
                             "IN", "BETWEEN", "LIKE", "LIKEC", "LIKE2", "LIKE4", "IS",
                             "CURSOR", "=", "!=", "<>", "<", ">", "<=", ">=", "!", "^",
                             "<->", "<=>", "<#>"):
                    return True
            i += 1
        return True

    def isTableFunctionShape(self):
        from PlSqlParser import PlSqlParser as _Parser
        first = self._input.LT(1)
        if first is None:
            return False
        text = first.text
        if text is None or text.upper() == "XMLTABLE":
            return False
        if text.startswith('"') and len(text) >= 2 and text.endswith('"'):
            pass
        elif len(text) == 0 or not ("A" <= text[0] <= "Z" or "a" <= text[0] <= "z"):
            return False
        else:
            for ch in text[1:]:
                if not ("A" <= ch <= "Z" or "a" <= ch <= "z" or "0" <= ch <= "9"
                        or ch in "_$#"):
                    return False
        second = self._input.LT(2)
        if second is not None and second.text == "(":
            return True
        if second is not None and second.text == ".":
            after = self._input.LT(3)
            if after is None or after.text is None:
                return False
            text = after.text
            if text.startswith('"') and len(text) >= 2 and text.endswith('"'):
                pass
            elif len(text) == 0 or not (text[0] == "_" or "A" <= text[0] <= "Z" or "a" <= text[0] <= "z"):
                return False
            else:
                for ch in text[1:]:
                    if not ("A" <= ch <= "Z" or "a" <= ch <= "z" or "0" <= ch <= "9"
                            or ch in "_$#"):
                        return False
            fourth = self._input.LT(4)
            return fourth is not None and fourth.text == "("
        return False

    def isNotTableFunctionShape(self):
        if self._predictionPredicatesDisabled:
            return True
        return not self.isTableFunctionShape()

    def isNotDatatypeFirst(self):
        if self._predictionPredicatesDisabled:
            return True
        from PlSqlParser import PlSqlParser as _Parser
        first = self._input.LT(1)
        if first is None or first.text is None:
            return True
        name = first.text.upper()
        names = {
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
            "XMLTYPE", "JSON", "VECTOR", "INTERVAL", "DOMAIN",
        }
        if name not in names:
            return True
        nxt = self._input.LT(2)
        next_text = None if nxt is None else nxt.text
        if next_text is None:
            return True
        if next_text == "." or next_text.startswith("%"):
            return True
        if name == "VECTOR":
            return next_text != "("
        if name == "INTERVAL":
            return next_text.upper() not in ("YEAR", "DAY")
        if name == "DOMAIN":
            if next_text.startswith('"') and len(next_text) >= 2 and next_text.endswith('"'):
                return False
            return not (len(next_text) > 0 and
                        (next_text[0] == "_" or "A" <= next_text[0] <= "Z" or "a" <= next_text[0] <= "z"))
        if name == "NATIONAL":
            return next_text.upper() not in ("CHAR", "CHARACTER")
        if name == "JSON":
            return False
        return False

    def isCollectionMethodName(self, token_type):
        from PlSqlParser import PlSqlParser as _Parser
        return token_type in (_Parser.DELETE, _Parser.EXTEND, _Parser.TRIM)

    def isDirectCollectionMethodCallExpression(self):
        from PlSqlParser import PlSqlParser as _Parser
        ctx = self._ctx
        while ctx is not None:
            if ctx.getRuleIndex() == _Parser.RULE_expression:
                parent = ctx.parentCtx
                return parent is not None and parent.getRuleIndex() == _Parser.RULE_collection_method_call
            ctx = ctx.parentCtx
        return False

    def skipBalancedTokens(self, index, open_type, close_type):
        depth = 0
        i = index
        for _ in range(10000):
            token = self._input.LT(i)
            if token is None or token.type == Token.EOF:
                return -1
            if token.type == open_type:
                depth += 1
            elif token.type == close_type:
                depth -= 1
                if depth == 0:
                    return i + 1
            i += 1
        return -1

    def standardFunctionSuffixAllowed(self, pos):
        from PlSqlParser import PlSqlParser as _Parser
        token = self._input.LT(pos)
        if token is None or token.type == Token.EOF:
            return True
        if token.type == _Parser.LEFT_BRACKET:
            after = self.skipBalancedTokens(pos, _Parser.LEFT_BRACKET, _Parser.RIGHT_BRACKET)
            if after < 0:
                return False
            following = self._input.LT(after)
            if following is None or following.type == Token.EOF:
                return True
            return following.type not in (_Parser.PERIOD, _Parser.LEFT_PAREN, _Parser.LEFT_BRACKET)
        return token.type not in (_Parser.PERIOD, _Parser.LEFT_PAREN)
