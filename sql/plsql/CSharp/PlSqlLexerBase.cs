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
                } else if (text == ";" || text == "/") {
                    boundary = true;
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
                boundary = token.Text == ";";
            }
            _atSqlPlusCommandBoundary = boundary;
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
        base.Reset();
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
