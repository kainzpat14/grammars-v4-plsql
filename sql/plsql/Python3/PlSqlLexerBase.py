from antlr4 import *

class PlSqlLexerBase(Lexer):

    _lastDefaultTokenLine = -1
    _atSqlPlusCommandBoundary = True
    _pendingSetLine = -1
    _sqlPlusCommandLine = -1

    def nextToken(self):
        token = super().nextToken()
        if token.channel == Token.DEFAULT_CHANNEL:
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
                elif text == ";" or text == "/":
                    boundary = True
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
                boundary = token.text == ";"
            self._atSqlPlusCommandBoundary = boundary
            self._lastDefaultTokenLine = line
        return token

    def reset(self):
        self._lastDefaultTokenLine = -1
        self._atSqlPlusCommandBoundary = True
        self._pendingSetLine = -1
        self._sqlPlusCommandLine = -1
        super().reset()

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
