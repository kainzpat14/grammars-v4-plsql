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
    _plsqlBuffer             bool
    _createHeader            int
    _withHeader              int
    _compoundTrigger         int
    _labelState              int
    _keepCommandBoundary     bool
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
        l.UpdatePlsqlBuffer(token)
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
            } else if text == ";" {
                boundary = !l._plsqlBuffer
            } else if text == "/" {
                boundary = l.IsStandaloneSlash(token)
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
            boundary = token.GetText() == ";" && !l._plsqlBuffer
        }
        l._atSqlPlusCommandBoundary = boundary || l._keepCommandBoundary
        l._lastDefaultTokenLine = line
    }
    return token
}
func (l *PlSqlLexerBase) resetCommandState() {
    l._lastDefaultTokenLine = 0
    l._atSqlPlusCommandBoundary = true
    l._pendingSetLine = 0
    l._sqlPlusCommandLine = 0
    l._plsqlBuffer = false
    l._createHeader = 0
    l._withHeader = 0
    l._compoundTrigger = 0
    l._labelState = 0
    l._keepCommandBoundary = false
}

func isKeyword(text string, keyword string) bool {
    return len(text) == len(keyword) && strings.EqualFold(text, keyword)
}

func isUnitKeyword(text string) bool {
    return isKeyword(text, "PROCEDURE") || isKeyword(text, "FUNCTION") ||
        isKeyword(text, "PACKAGE") || isKeyword(text, "TRIGGER")
}

/**
 * UpdatePlsqlBuffer keeps a confirmed SQL*Plus PL/SQL unit buffered until a
 * standalone slash, so internal semicolons do not start a SQL*Plus command.
 * Outside the buffer, only a CREATE unit-header prefix can arm a candidate.
 * Keyword matching is bounded by the keyword length.
 */
func (l *PlSqlLexerBase) UpdatePlsqlBuffer(token antlr.Token) {
    l._keepCommandBoundary = false
    if l.IsStandaloneSlash(token) {
        l._plsqlBuffer = false
        l._createHeader = 0
        l._withHeader = 0
        l._compoundTrigger = 0
        l._labelState = 0
        return
    }
    if token.GetTokenType() == antlr.TokenEOF {
        l._plsqlBuffer = false
        l._withHeader = 0
        l._compoundTrigger = 0
        return
    }
    if l._plsqlBuffer {
        return
    }

    text := token.GetText()
    statementStart := l.IsSqlPlusCommandStart()

    if l._labelState != 0 {
        if l._labelState == 1 && text == "<" {
            l._labelState = 2
            l._keepCommandBoundary = true
            return
        }
        if l._labelState == 2 && text != "<" && text != ">" {
            l._labelState = 3
            l._keepCommandBoundary = true
            return
        }
        if l._labelState == 3 && text == ">" {
            l._labelState = 4
            l._keepCommandBoundary = true
            return
        }
        if l._labelState == 4 && text == ">" {
            l._labelState = 0
            l._keepCommandBoundary = true
            return
        }
        l._labelState = 0
    }

    if statementStart && text == "<" {
        l._labelState = 1
        l._keepCommandBoundary = true
        return
    }
    if l._withHeader == 1 {
        if isKeyword(text, "FUNCTION") || isKeyword(text, "PROCEDURE") {
            l._withHeader = 2
            return
        }
        // An ordinary WITH CTE is SQL, not a PL/SQL routine header.
        l._withHeader = 0
    } else if l._withHeader == 2 {
        if isKeyword(text, "AS") || text == "(" {
            // WITH function AS (...) is a CTE named function, not a routine.
            l._withHeader = 0
        } else {
            l._withHeader = 3
            return
        }
    } else if l._withHeader == 3 {
        if isKeyword(text, "IS") || isKeyword(text, "AS") ||
            isKeyword(text, "BEGIN") || isKeyword(text, "DECLARE") {
            l._plsqlBuffer = true
            l._withHeader = 0
        } else if text == ";" {
            l._withHeader = 0
        }
        return
    }
    if statementStart && isKeyword(text, "WITH") {
        l._withHeader = 1
        l._createHeader = 0
        return
    }
    if statementStart && (isKeyword(text, "BEGIN") || isKeyword(text, "DECLARE")) {
        l._plsqlBuffer = true
        l._createHeader = 0
        return
    }
    if statementStart && isKeyword(text, "CREATE") {
        l._createHeader = 1
        return
    }

    switch l._createHeader {
    case 1:
        if isKeyword(text, "OR") {
            l._createHeader = 2
        } else if isKeyword(text, "EDITIONABLE") || isKeyword(text, "NONEDITIONABLE") {
            l._createHeader = 3
        } else if isUnitKeyword(text) {
            if isKeyword(text, "TRIGGER") {
                l._createHeader = 6
            } else {
                l._createHeader = 4
            }
        } else if isKeyword(text, "TYPE") {
            l._createHeader = 5
        } else {
            l._createHeader = 0
        }
    case 2:
        if isKeyword(text, "REPLACE") {
            l._createHeader = 3
        } else {
            l._createHeader = 0
        }
    case 3:
        if isKeyword(text, "EDITIONABLE") || isKeyword(text, "NONEDITIONABLE") {
            l._createHeader = 3
        } else if isUnitKeyword(text) {
            if isKeyword(text, "TRIGGER") {
                l._createHeader = 6
            } else {
                l._createHeader = 4
            }
        } else if isKeyword(text, "TYPE") {
            l._createHeader = 5
        } else {
            l._createHeader = 0
        }
    case 5:
        if isKeyword(text, "BODY") {
            l._createHeader = 4
        } else {
            l._createHeader = 0
        }
    case 4:
        if isKeyword(text, "IS") || isKeyword(text, "AS") ||
            isKeyword(text, "BEGIN") || isKeyword(text, "DECLARE") {
            l._plsqlBuffer = true
            l._createHeader = 0
        } else if text == ";" {
            l._createHeader = 0
        }
    case 6:
        if isKeyword(text, "COMPOUND") {
            l._compoundTrigger = 1
        } else if l._compoundTrigger == 1 && isKeyword(text, "TRIGGER") {
            // A compound trigger starts its declaration section right after
            // COMPOUND TRIGGER, without an IS/AS keyword.
            l._plsqlBuffer = true
            l._createHeader = 0
            l._compoundTrigger = 0
        } else {
            l._compoundTrigger = 0
            if isKeyword(text, "IS") || isKeyword(text, "AS") ||
                isKeyword(text, "BEGIN") || isKeyword(text, "DECLARE") {
                l._plsqlBuffer = true
                l._createHeader = 0
            } else if text == ";" {
                l._createHeader = 0
            }
        }
    }
}

/** IsStandaloneSlash reports whether slash occupies its own line. */
func (l *PlSqlLexerBase) IsStandaloneSlash(token antlr.Token) bool {
    if token.GetText() != "/" {
        return false
    }
    input := l.GetInputStream()
    offset := -2
    for {
        la := input.LA(offset)
        if la == -1 || la == '\n' || la == '\r' {
            break
        }
        if la != ' ' && la != '\t' {
            return false
        }
        offset--
    }
    offset = 1
    for {
        la := input.LA(offset)
        if la == -1 || la == '\n' || la == '\r' {
            return true
        }
        if la != ' ' && la != '\t' {
            return false
        }
        offset++
    }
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
