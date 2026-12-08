using System;
using System.IO;
using System.Reflection;
using Antlr4.Runtime;
using Antlr4.Runtime.Misc;

public class PlSqlLexerBase : Lexer
{
    ICharStream myinput;
    static readonly System.Collections.Generic.HashSet<string> SqlPlusCommands =
        new System.Collections.Generic.HashSet<string>(StringComparer.OrdinalIgnoreCase)
        { "SHOW", "WHENEVER", "TIMING", "START", "@", "CLEAR", "EXEC", "EXECUTE", "EXIT" };

    int _lastDefaultTokenLine = -1;
    bool _atSqlPlusCommandBoundary = true;
    int _pendingSetLine = -1;
    int _sqlPlusCommandLine = -1;
    bool _plsqlBuffer = false;
    int _createHeader = 0;
    int _withHeader = 0;
    int _compoundTrigger = 0;
    int _labelState = 0;
    bool _keepCommandBoundary = false;

    public override string[] RuleNames => throw new NotImplementedException();

    public override IVocabulary Vocabulary => throw new NotImplementedException();

    public override string GrammarFileName => throw new NotImplementedException();

    protected PlSqlLexerBase(ICharStream input, TextWriter output, TextWriter errorOutput)
        : base(input, output, errorOutput)
    {
        myinput = input;
    }

    public PlSqlLexerBase(ICharStream input)
        : base(input)
    {
        myinput = input;
    }

    public bool IsNewlineAtPos(int pos)
    {
        int la = InputStream.LA(pos);
        return la == -1 || la == '\n';
    }
    public override IToken NextToken()
    {
        IToken token = base.NextToken();
        if (token.Channel == TokenConstants.DefaultChannel) {
            UpdatePlsqlBuffer(token);
            int line = token.Line;
            bool boundary = false;
            if (line != _lastDefaultTokenLine) {
                string text = token.Text;
                _pendingSetLine = -1;
                _sqlPlusCommandLine = -1;
                if (_atSqlPlusCommandBoundary && string.Equals(text, "SET", StringComparison.OrdinalIgnoreCase)) {
                    _pendingSetLine = line;
                    boundary = true;
                } else if ((_atSqlPlusCommandBoundary && SqlPlusCommands.Contains(text)) || IsSqlPlusPrompt(text)) {
                    _sqlPlusCommandLine = line;
                    boundary = true;
                } else if (text == ";") {
                    boundary = !_plsqlBuffer;
                } else if (text == "/") {
                    boundary = IsStandaloneSlash(token);
                }
            } else if (_pendingSetLine == line) {
                string text = token.Text;
                _pendingSetLine = -1;
                if (IsSqlSetTarget(text)) {
                    boundary = false;
                } else {
                    _sqlPlusCommandLine = line;
                    boundary = true;
                }
            } else if (_sqlPlusCommandLine == line) {
                boundary = true;
            } else if (token.StartIndex == token.StopIndex) {
                boundary = token.Text == ";" && !_plsqlBuffer;
            }
            _atSqlPlusCommandBoundary = boundary || _keepCommandBoundary;
            _lastDefaultTokenLine = line;
        }
        return token;
    }
    public override void Reset()
    {
        _lastDefaultTokenLine = -1;
        _atSqlPlusCommandBoundary = true;
        _pendingSetLine = -1;
        _sqlPlusCommandLine = -1;
        _plsqlBuffer = false;
        _createHeader = 0;
        _withHeader = 0;
        _compoundTrigger = 0;
        _labelState = 0;
        _keepCommandBoundary = false;
        base.Reset();
    }

    static bool IsKeyword(string text, string keyword)
    {
        return text != null && text.Length == keyword.Length
                && string.Equals(text, keyword, StringComparison.OrdinalIgnoreCase);
    }

    static bool IsUnitKeyword(string text)
    {
        return IsKeyword(text, "PROCEDURE")
                || IsKeyword(text, "FUNCTION")
                || IsKeyword(text, "PACKAGE")
                || IsKeyword(text, "TRIGGER");
    }

    /**
     * Maintains the SQL*Plus PL/SQL buffer. A confirmed PL/SQL unit stays
     * buffered until a standalone slash, so internal semicolons do not start a
     * SQL*Plus command. Outside the buffer, only a CREATE unit-header prefix can
     * arm a candidate. Keywords are compared only at matching lengths, so large
     * literals are never uppercased.
     */
    void UpdatePlsqlBuffer(IToken token)
    {
        _keepCommandBoundary = false;
        if (IsStandaloneSlash(token)) {
            _plsqlBuffer = false;
            _createHeader = 0;
            _withHeader = 0;
            _compoundTrigger = 0;
            _labelState = 0;
            return;
        }
        if (token.Type == TokenConstants.EOF) {
            _plsqlBuffer = false;
            _withHeader = 0;
            _compoundTrigger = 0;
            return;
        }
        if (_plsqlBuffer) {
            return;
        }

        string text = token.Text;
        if (text == null) return;
        bool statementStart = _atSqlPlusCommandBoundary;

        if (_labelState != 0) {
            if (_labelState == 1 && text == "<") {
                _labelState = 2;
                _keepCommandBoundary = true;
                return;
            }
            if (_labelState == 2 && text != "<" && text != ">") {
                _labelState = 3;
                _keepCommandBoundary = true;
                return;
            }
            if (_labelState == 3 && text == ">") {
                _labelState = 4;
                _keepCommandBoundary = true;
                return;
            }
            if (_labelState == 4 && text == ">") {
                _labelState = 0;
                _keepCommandBoundary = true;
                return;
            }
            _labelState = 0;
        }

        if (statementStart && text == "<") {
            _labelState = 1;
            _keepCommandBoundary = true;
            return;
        }
        if (_withHeader == 1) {
            if (IsKeyword(text, "FUNCTION") || IsKeyword(text, "PROCEDURE")) {
                _withHeader = 2;
                return;
            }
            // An ordinary WITH CTE is SQL, not a PL/SQL routine header.
            _withHeader = 0;
        } else if (_withHeader == 2) {
            if (IsKeyword(text, "AS") || text == "(") {
                // WITH function AS (...) is a CTE named function, not a routine.
                _withHeader = 0;
            } else {
                _withHeader = 3;
                return;
            }
        } else if (_withHeader == 3) {
            if (IsKeyword(text, "IS") || IsKeyword(text, "AS")
                    || IsKeyword(text, "BEGIN") || IsKeyword(text, "DECLARE")) {
                _plsqlBuffer = true;
                _withHeader = 0;
            } else if (text == ";") {
                _withHeader = 0;
            }
            return;
        }
        if (statementStart && IsKeyword(text, "WITH")) {
            _withHeader = 1;
            _createHeader = 0;
            return;
        }
        if (statementStart && (IsKeyword(text, "BEGIN") || IsKeyword(text, "DECLARE"))) {
            _plsqlBuffer = true;
            _createHeader = 0;
            return;
        }
        if (statementStart && IsKeyword(text, "CREATE")) {
            _createHeader = 1;
            return;
        }

        switch (_createHeader) {
            case 1:
                if (IsKeyword(text, "OR")) {
                    _createHeader = 2;
                } else if (IsKeyword(text, "EDITIONABLE") || IsKeyword(text, "NONEDITIONABLE")) {
                    _createHeader = 3;
                } else if (IsUnitKeyword(text)) {
                    _createHeader = IsKeyword(text, "TRIGGER") ? 6 : 4;
                } else if (IsKeyword(text, "TYPE")) {
                    _createHeader = 5;
                } else {
                    _createHeader = 0;
                }
                break;
            case 2:
                _createHeader = IsKeyword(text, "REPLACE") ? 3 : 0;
                break;
            case 3:
                if (IsKeyword(text, "EDITIONABLE") || IsKeyword(text, "NONEDITIONABLE")) {
                    _createHeader = 3;
                } else if (IsUnitKeyword(text)) {
                    _createHeader = IsKeyword(text, "TRIGGER") ? 6 : 4;
                } else if (IsKeyword(text, "TYPE")) {
                    _createHeader = 5;
                } else {
                    _createHeader = 0;
                }
                break;
            case 5:
                _createHeader = IsKeyword(text, "BODY") ? 4 : 0;
                break;
            case 4:
                if (IsKeyword(text, "IS") || IsKeyword(text, "AS")
                        || IsKeyword(text, "BEGIN") || IsKeyword(text, "DECLARE")) {
                    _plsqlBuffer = true;
                    _createHeader = 0;
                } else if (text == ";") {
                    _createHeader = 0;
                }
                break;
            case 6:
                if (IsKeyword(text, "COMPOUND")) {
                    _compoundTrigger = 1;
                } else if (_compoundTrigger == 1 && IsKeyword(text, "TRIGGER")) {
                    // A compound trigger starts its declaration section right
                    // after COMPOUND TRIGGER, without an IS/AS keyword.
                    _plsqlBuffer = true;
                    _createHeader = 0;
                    _compoundTrigger = 0;
                } else {
                    _compoundTrigger = 0;
                    if (IsKeyword(text, "IS") || IsKeyword(text, "AS")
                            || IsKeyword(text, "BEGIN") || IsKeyword(text, "DECLARE")) {
                        _plsqlBuffer = true;
                        _createHeader = 0;
                    } else if (text == ";") {
                        _createHeader = 0;
                    }
                }
                break;
            default:
                break;
        }
    }

    /** True only for a slash that occupies its own line (SQL*Plus separator). */
    bool IsStandaloneSlash(IToken token)
    {
        if (token.Text != "/") return false;
        int offset = -2;
        while (true) {
            int la = InputStream.LA(offset);
            if (la == -1 || la == '\n' || la == '\r') break;
            if (la != ' ' && la != '\t') return false;
            offset--;
        }
        offset = 1;
        while (true) {
            int la = InputStream.LA(offset);
            if (la == -1 || la == '\n' || la == '\r') return true;
            if (la != ' ' && la != '\t') return false;
            offset++;
        }
    }

    /**
     * True when REM/REMARK may start a standalone SQL*Plus comment. Boundaries
     * are the beginning of input, a semicolon, a standalone slash, or a
     * preceding SQL*Plus command (SET, SHOW, PROMPT). A SET followed by
     * TRANSACTION/CONSTRAINT(S)/ROLE is SQL, not SQL*Plus.
     */
    public bool IsSqlPlusCommandStart()
    {
        return _atSqlPlusCommandBoundary;
    }
    private bool IsSqlSetTarget(string text)
    {
        return string.Equals(text, "TRANSACTION", StringComparison.OrdinalIgnoreCase)
                || string.Equals(text, "CONSTRAINT", StringComparison.OrdinalIgnoreCase)
                || string.Equals(text, "CONSTRAINTS", StringComparison.OrdinalIgnoreCase)
                || string.Equals(text, "ROLE", StringComparison.OrdinalIgnoreCase);
    }
    private bool IsSqlPlusPrompt(string text)
    {
        // PROMPT_MESSAGE is the only default-channel token that consumes a newline.
        return !string.IsNullOrEmpty(text) && text[text.Length - 1] == '\n';
    }

    public bool IsQQuoteDelimiter()
    {
        int openingOffset = TokenStartCharIndex + 2 - myinput.Index;
        int opening = myinput.LA(openingOffset);
        int closing = myinput.LA(-2);
        if (Char.IsHighSurrogate((char)opening)) {
            int openingLow = myinput.LA(openingOffset + 1);
            if (Char.IsLowSurrogate((char)openingLow)) {
                opening = Char.ConvertToUtf32((char)opening, (char)openingLow);
            }
        }
        if (Char.IsLowSurrogate((char)closing)) {
            int closingHigh = myinput.LA(-3);
            if (Char.IsHighSurrogate((char)closingHigh)) {
                closing = Char.ConvertToUtf32((char)closingHigh, (char)closing);
            }
        }
        switch (opening) {
            case '[': return closing == ']';
            case '{': return closing == '}';
            case '<': return closing == '>';
            case '(': return closing == ')';
            default: return closing == opening;
        }
    }
}
