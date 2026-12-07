///{packageLine}

import org.antlr.v4.runtime.*;

public abstract class PlSqlLexerBase extends Lexer
{
    private static final java.util.Set<String> SQL_PLUS_COMMANDS = new java.util.HashSet<>(
            java.util.Arrays.asList("SHOW", "WHENEVER", "TIMING", "START", "@", "CLEAR", "EXEC", "EXECUTE", "EXIT"));

    private int _lastDefaultTokenLine = -1;
    private boolean _atSqlPlusCommandBoundary = true;
    private int _pendingSetLine = -1;
    private int _sqlPlusCommandLine = -1;
    public PlSqlLexerBase(CharStream input)
    {
        super(input);
    }
    @Override
    public Token nextToken()
    {
        Token token = super.nextToken();
        if (token.getChannel() == Token.DEFAULT_CHANNEL) {
            int line = token.getLine();
            boolean boundary = false;
            if (line != _lastDefaultTokenLine) {
                String text = token.getText();
                _pendingSetLine = -1;
                _sqlPlusCommandLine = -1;
                if (_atSqlPlusCommandBoundary && "SET".equalsIgnoreCase(text)) {
                    _pendingSetLine = line;
                    boundary = true;
                } else if ((_atSqlPlusCommandBoundary && text != null
                            && SQL_PLUS_COMMANDS.contains(text.toUpperCase(java.util.Locale.ROOT)))
                           || IsSqlPlusPrompt(text)) {
                    _sqlPlusCommandLine = line;
                    boundary = true;
                } else if (";".equals(text) || "/".equals(text)) {
                    boundary = true;
                }
            } else if (_pendingSetLine == line) {
                String text = token.getText();
                _pendingSetLine = -1;
                if (IsSqlSetTarget(text)) {
                    boundary = false;
                } else {
                    _sqlPlusCommandLine = line;
                    boundary = true;
                }
            } else if (_sqlPlusCommandLine == line) {
                boundary = true;
            } else if (token.getStartIndex() == token.getStopIndex()) {
                boundary = ";".equals(token.getText());
            }
            _atSqlPlusCommandBoundary = boundary;
            _lastDefaultTokenLine = line;
        }
        return token;
    }
    @Override
    public void reset()
    {
        _lastDefaultTokenLine = -1;
        _atSqlPlusCommandBoundary = true;
        _pendingSetLine = -1;
        _sqlPlusCommandLine = -1;
        super.reset();
    }
    /**
     * True when REM/REMARK may start a standalone SQL*Plus comment. Boundaries
     * are the beginning of input, a semicolon, a standalone slash, or a
     * preceding SQL*Plus command (SET, SHOW, PROMPT). A SET followed by
     * TRANSACTION/CONSTRAINT(S)/ROLE is SQL, not SQL*Plus.
     */
    public boolean IsSqlPlusCommandStart()
    {
        return _atSqlPlusCommandBoundary;
    }
    private boolean IsSqlSetTarget(String text)
    {
        return "TRANSACTION".equalsIgnoreCase(text)
                || "CONSTRAINT".equalsIgnoreCase(text)
                || "CONSTRAINTS".equalsIgnoreCase(text)
                || "ROLE".equalsIgnoreCase(text);
    }
    private boolean IsSqlPlusPrompt(String text)
    {
        // PROMPT_MESSAGE is the only default-channel token that consumes a newline.
        return text != null && !text.isEmpty() && text.charAt(text.length() - 1) == '\n';
    }

    protected boolean IsNewlineAtPos(int pos)
    {
        int la = _input.LA(pos);
        return la == -1 || la == '\n';
    }

    protected boolean IsQQuoteDelimiter()
    {
        int openingOffset = _tokenStartCharIndex + 2 - _input.index();
        int opening = _input.LA(openingOffset);
        int closing = _input.LA(-2);
        if (Character.isHighSurrogate((char) opening)) {
            opening = Character.toCodePoint((char) opening, (char) _input.LA(openingOffset + 1));
        }
        if (Character.isLowSurrogate((char) closing)) {
            closing = Character.toCodePoint((char) _input.LA(-3), (char) closing);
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
