package parser

import (
    "strings"
    "github.com/antlr4-go/antlr/v4"
)

// PlSqlLexerBase state
type PlSqlLexerBase struct {
    *antlr.BaseLexer
    _lastDefaultTokenLine    int
    _atSqlPlusCommandBoundary bool
    _pendingSetLine          int
    _sqlPlusCommandLine      int
}
func isSqlPlusCommand(text string) bool {
    switch strings.ToUpper(text) {
    case "SHOW", "WHENEVER", "TIMING", "START", "@", "CLEAR", "EXEC", "EXECUTE", "EXIT":
        return true
    }
    return false
}

func (l *PlSqlLexerBase) NextToken() antlr.Token {
    token := l.BaseLexer.NextToken()
    if token.GetChannel() == antlr.TokenDefaultChannel {
        line := token.GetLine()
        boundary := false
        if line != l._lastDefaultTokenLine {
            text := token.GetText()
            l._pendingSetLine = 0
            l._sqlPlusCommandLine = 0
            if l.IsSqlPlusCommandStart() && strings.EqualFold(text, "SET") {
                l._pendingSetLine = line
                boundary = true
            } else if (l.IsSqlPlusCommandStart() && isSqlPlusCommand(text)) || l.IsSqlPlusPrompt(text) {
                l._sqlPlusCommandLine = line
                boundary = true
            } else if text == ";" || text == "/" {
                boundary = true
            }
        } else if l._pendingSetLine == line {
            text := token.GetText()
            l._pendingSetLine = 0
            if l.IsSqlSetTarget(text) {
                boundary = false
            } else {
                l._sqlPlusCommandLine = line
                boundary = true
            }
        } else if l._sqlPlusCommandLine == line {
            boundary = true
        } else if token.GetStart() == token.GetStop() {
            boundary = token.GetText() == ";"
        }
        l._atSqlPlusCommandBoundary = boundary
        l._lastDefaultTokenLine = line
    }
    return token
}
func (l *PlSqlLexerBase) resetCommandState() {
    l._lastDefaultTokenLine = 0
    l._atSqlPlusCommandBoundary = true
    l._pendingSetLine = 0
    l._sqlPlusCommandLine = 0
}

func (l *PlSqlLexerBase) Reset() {
    l.resetCommandState()
    l.BaseLexer.Reset()
}

func (l *PlSqlLexerBase) SetInputStream(input antlr.CharStream) {
    l.resetCommandState()
    l.BaseLexer.SetInputStream(input)
}

/**
 * IsSqlPlusCommandStart reports whether REM/REMARK may start a standalone
 * SQL*Plus comment. Boundaries are the beginning of input, a semicolon, a
 * standalone slash, or a preceding SQL*Plus command (SET, SHOW, PROMPT).
 * A SET followed by TRANSACTION/CONSTRAINT(S)/ROLE is SQL, not SQL*Plus.
 */
func (l *PlSqlLexerBase) IsSqlPlusCommandStart() bool {
    return l._lastDefaultTokenLine == 0 || l._atSqlPlusCommandBoundary
}
func (l *PlSqlLexerBase) IsSqlSetTarget(text string) bool {
    return strings.EqualFold(text, "TRANSACTION") ||
        strings.EqualFold(text, "CONSTRAINT") ||
        strings.EqualFold(text, "CONSTRAINTS") ||
        strings.EqualFold(text, "ROLE")
}
func (l *PlSqlLexerBase) IsSqlPlusPrompt(text string) bool {
    // PROMPT_MESSAGE is the only default-channel token that consumes a newline.
    return len(text) > 0 && text[len(text)-1] == '\n'
}

func (l *PlSqlLexerBase) IsNewlineAtPos(pos int) bool {
    la := l.GetInputStream().LA(pos)
    return la == -1 || la == '\n'
}

func (l *PlSqlLexerBase) IsQQuoteDelimiter() bool {
    input := l.GetInputStream()
    opening := input.LA(l.TokenStartCharIndex + 2 - l.GetCharIndex())
    closing := input.LA(-2)
    switch opening {
    case '[':
        return closing == ']'
    case '{':
        return closing == '}'
    case '<':
        return closing == '>'
    case '(':
        return closing == ')'
    default:
        return closing == opening
    }
}
