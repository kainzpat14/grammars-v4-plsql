from antlr4 import *

class PlSqlParserBase(Parser):

    _isVersion10 = False
    _isVersion11 = True
    _isVersion12 = True

    def __init__(self, input, output=None):
        super().__init__(input, output)
        self._lastUnitWasPlsql = False

    def reset(self):
        self._lastUnitWasPlsql = False
        super().reset()

    def setLastUnitPlsql(self):
        self._lastUnitWasPlsql = True

    def setLastUnitSql(self):
        self._lastUnitWasPlsql = False

    def isLastUnitSql(self):
        return not self._lastUnitWasPlsql

    def isLastUnitPlsql(self):
        return self._lastUnitWasPlsql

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
        from PlSqlParser import PlSqlParser as _Parser
        ctx = self._ctx
        if ctx is None or ctx.getRuleIndex() != _Parser.RULE_pragma_declaration:
            return False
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
        dotIndex = self.nextDefaultTokenIndex(nameIndex + 1, limit)
        if dotIndex < 0 or self._input.get(dotIndex).type != _Parser.PERIOD:
            return False
        packageNameIndex = self.nextDefaultTokenIndex(dotIndex + 1, limit)
        if packageNameIndex < 0:
            return False
        schema = self._input.get(nameIndex)
        pkg = self._input.get(packageNameIndex)
        return (self.isOracleName(schema.text, "SYS")
                and self.isOracleName(pkg.text, "STANDARD"))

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
    def isOracleName(text, expected):
        if not text:
            return False
        if len(text) >= 2 and text[0] == '"' and text[-1] == '"':
            return text[1:-1] == expected
        return text.upper() == expected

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
