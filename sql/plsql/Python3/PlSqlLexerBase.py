import sys

from antlr4 import *

class PlSqlLexerBase(Lexer):

    _lastDefaultTokenLine = -1
    _atSqlPlusCommandBoundary = True
    _pendingSetLine = -1
    _sqlPlusCommandLine = -1
    _plsqlBuffer = False
    _createHeader = 0
    _withHeader = 0
    _compoundTrigger = 0
    _labelState = 0
    _keepCommandBoundary = False

    def __init__(self, input, output=sys.stdout):
        super().__init__(input, output)
        self._lastDefaultTokenLine = -1
        self._atSqlPlusCommandBoundary = True
        self._pendingSetLine = -1
        self._sqlPlusCommandLine = -1
        self._plsqlBuffer = False
        self._createHeader = 0
        self._withHeader = 0
        self._compoundTrigger = 0
        self._labelState = 0
        self._keepCommandBoundary = False

    def nextToken(self):
        token = super().nextToken()
        if token.channel == Token.DEFAULT_CHANNEL:
            self.UpdatePlsqlBuffer(token)
            line = token.line
            boundary = False
            if line != self._lastDefaultTokenLine:
                text = token.text or ""
                self._pendingSetLine = -1
                self._sqlPlusCommandLine = -1
                if self._atSqlPlusCommandBoundary and text.upper() == "SET":
                    self._pendingSetLine = line
                    boundary = True
                elif (self._atSqlPlusCommandBoundary and text.upper() in
                      ('SHOW', 'WHENEVER', 'TIMING', 'START', '@', 'CLEAR', 'EXEC', 'EXECUTE', 'EXIT')) or self.IsSqlPlusPrompt(text):
                    self._sqlPlusCommandLine = line
                    boundary = True
                elif text == ";":
                    boundary = not self._plsqlBuffer
                elif text == "/":
                    boundary = self.IsStandaloneSlash(token)
            elif self._pendingSetLine == line:
                text = token.text or ""
                self._pendingSetLine = -1
                if self.IsSqlSetTarget(text):
                    boundary = False
                else:
                    self._sqlPlusCommandLine = line
                    boundary = True
            elif self._sqlPlusCommandLine == line:
                boundary = True
            elif token.start == token.stop:
                boundary = token.text == ";" and not self._plsqlBuffer
            self._atSqlPlusCommandBoundary = boundary or self._keepCommandBoundary
            self._lastDefaultTokenLine = line
        return token

    def reset(self):
        self._lastDefaultTokenLine = -1
        self._atSqlPlusCommandBoundary = True
        self._pendingSetLine = -1
        self._sqlPlusCommandLine = -1
        self._plsqlBuffer = False
        self._createHeader = 0
        self._withHeader = 0
        self._compoundTrigger = 0
        self._labelState = 0
        self._keepCommandBoundary = False
        super().reset()

    @staticmethod
    def IsKeyword(text, keyword):
        return text is not None and len(text) == len(keyword) and text.lower() == keyword

    @classmethod
    def IsUnitKeyword(cls, text):
        return (cls.IsKeyword(text, "procedure") or cls.IsKeyword(text, "function")
                or cls.IsKeyword(text, "package") or cls.IsKeyword(text, "trigger"))

    def UpdatePlsqlBuffer(self, token):
        """Keep a confirmed SQL*Plus PL/SQL unit buffered until a standalone slash.

        Internal semicolons then do not start a SQL*Plus command. Outside the
        buffer, only a CREATE unit-header prefix can arm a candidate; keyword
        matching is bounded by the keyword length.
        """
        self._keepCommandBoundary = False
        if self.IsStandaloneSlash(token):
            self._plsqlBuffer = False
            self._createHeader = 0
            self._withHeader = 0
            self._compoundTrigger = 0
            self._labelState = 0
            return
        if token.type == Token.EOF:
            self._plsqlBuffer = False
            self._withHeader = 0
            self._compoundTrigger = 0
            return
        if self._plsqlBuffer:
            return

        text = token.text or ""
        statementStart = self._atSqlPlusCommandBoundary

        if self._labelState != 0:
            if self._labelState == 1 and text == "<":
                self._labelState = 2
                self._keepCommandBoundary = True
                return
            if self._labelState == 2 and text != "<" and text != ">":
                self._labelState = 3
                self._keepCommandBoundary = True
                return
            if self._labelState == 3 and text == ">":
                self._labelState = 4
                self._keepCommandBoundary = True
                return
            if self._labelState == 4 and text == ">":
                self._labelState = 0
                self._keepCommandBoundary = True
                return
            self._labelState = 0

        if statementStart and text == "<":
            self._labelState = 1
            self._keepCommandBoundary = True
            return
        if self._withHeader == 1:
            if self.IsKeyword(text, "function") or self.IsKeyword(text, "procedure"):
                self._withHeader = 2
                return
            # An ordinary WITH CTE is SQL, not a PL/SQL routine header.
            self._withHeader = 0
        elif self._withHeader == 2:
            if self.IsKeyword(text, "as") or text == "(":
                # WITH function AS (...) is a CTE named function, not a routine.
                self._withHeader = 0
            else:
                self._withHeader = 3
                return
        elif self._withHeader == 3:
            if (self.IsKeyword(text, "is") or self.IsKeyword(text, "as")
                    or self.IsKeyword(text, "begin") or self.IsKeyword(text, "declare")):
                self._plsqlBuffer = True
                self._withHeader = 0
            elif text == ";":
                self._withHeader = 0
            return
        if statementStart and self.IsKeyword(text, "with"):
            self._withHeader = 1
            self._createHeader = 0
            return
        if statementStart and (self.IsKeyword(text, "begin") or self.IsKeyword(text, "declare")):
            self._plsqlBuffer = True
            self._createHeader = 0
            return
        if statementStart and self.IsKeyword(text, "create"):
            self._createHeader = 1
            return

        if self._createHeader == 1:
            if self.IsKeyword(text, "or"):
                self._createHeader = 2
            elif self.IsKeyword(text, "editionable") or self.IsKeyword(text, "noneditionable"):
                self._createHeader = 3
            elif self.IsUnitKeyword(text):
                self._createHeader = 6 if self.IsKeyword(text, "trigger") else 4
            elif self.IsKeyword(text, "type"):
                self._createHeader = 5
            else:
                self._createHeader = 0
        elif self._createHeader == 2:
            self._createHeader = 3 if self.IsKeyword(text, "replace") else 0
        elif self._createHeader == 3:
            if self.IsKeyword(text, "editionable") or self.IsKeyword(text, "noneditionable"):
                self._createHeader = 3
            elif self.IsUnitKeyword(text):
                self._createHeader = 6 if self.IsKeyword(text, "trigger") else 4
            elif self.IsKeyword(text, "type"):
                self._createHeader = 5
            else:
                self._createHeader = 0
        elif self._createHeader == 5:
            self._createHeader = 4 if self.IsKeyword(text, "body") else 0
        elif self._createHeader == 4:
            if (self.IsKeyword(text, "is") or self.IsKeyword(text, "as")
                    or self.IsKeyword(text, "begin") or self.IsKeyword(text, "declare")):
                self._plsqlBuffer = True
                self._createHeader = 0
            elif text == ";":
                self._createHeader = 0
        elif self._createHeader == 6:
            if self.IsKeyword(text, "compound"):
                self._compoundTrigger = 1
            elif self._compoundTrigger == 1 and self.IsKeyword(text, "trigger"):
                # A compound trigger starts its declaration section right
                # after COMPOUND TRIGGER, without an IS/AS keyword.
                self._plsqlBuffer = True
                self._createHeader = 0
                self._compoundTrigger = 0
            else:
                self._compoundTrigger = 0
                if (self.IsKeyword(text, "is") or self.IsKeyword(text, "as")
                        or self.IsKeyword(text, "begin") or self.IsKeyword(text, "declare")):
                    self._plsqlBuffer = True
                    self._createHeader = 0
                elif text == ";":
                    self._createHeader = 0

    def IsStandaloneSlash(self, token):
        if token.text != "/":
            return False
        offset = -2
        while True:
            la = self._input.LA(offset)
            if la == -1 or la == 10 or la == 13:
                break
            if la != 32 and la != 9:
                return False
            offset -= 1
        offset = 1
        while True:
            la = self._input.LA(offset)
            if la == -1 or la == 10 or la == 13:
                return True
            if la != 32 and la != 9:
                return False
            offset += 1

    def IsSqlPlusCommandStart(self):
        return self._atSqlPlusCommandBoundary

    def IsSqlSetTarget(self, text):
        return text.upper() in ("TRANSACTION", "CONSTRAINT", "CONSTRAINTS", "ROLE")

    def IsSqlPlusPrompt(self, text):
        # PROMPT_MESSAGE is the only default-channel token that consumes a newline.
        return len(text) > 0 and text[-1] == "\n"

    def IsNewlineAtPos(self, pos):
        la = self._input.LA(pos)
        return la == -1 or la == 10 

    def IsQQuoteDelimiter(self):
        opening = self._input.LA(self._tokenStartCharIndex + 2 - self._input.index)
        closing = self._input.LA(-2)
        delimiters = {91: 93, 123: 125, 60: 62, 40: 41}
        return closing == delimiters.get(opening, opening)
