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
    // SQL*Plus sees a PL/SQL unit as one buffered command until a standalone
    // slash. While that buffer is active, its internal semicolons do not start
    // a new SQL*Plus command (and therefore cannot turn an identifier into a
    // REM/REMARK comment).
    private boolean _plsqlBuffer = false;
    private int _createHeader = 0;
    private int _withHeader = 0;
    private int _compoundTrigger = 0;
    private int _labelState = 0;
    private boolean _keepCommandBoundary = false;
    public PlSqlLexerBase(CharStream input)
    {
        super(input);
    }
    @Override
    public Token nextToken()
    {
        Token token = super.nextToken();
        if (token.getChannel() == Token.DEFAULT_CHANNEL) {
            UpdatePlsqlBuffer(token);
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
                } else if (";".equals(text)) {
                    boundary = !_plsqlBuffer;
                } else if ("/".equals(text)) {
                    boundary = IsStandaloneSlash(token);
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
                boundary = ";".equals(token.getText()) && !_plsqlBuffer;
            }
            _atSqlPlusCommandBoundary = boundary || _keepCommandBoundary;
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
        _plsqlBuffer = false;
        _createHeader = 0;
        _withHeader = 0;
        _compoundTrigger = 0;
        _labelState = 0;
        _keepCommandBoundary = false;
        super.reset();
    }

    private static boolean IsKeyword(String text, String keyword)
    {
        return text != null && text.length() == keyword.length() && text.equalsIgnoreCase(keyword);
    }

    private static boolean IsUnitKeyword(String text)
    {
        return IsKeyword(text, "PROCEDURE")
                || IsKeyword(text, "FUNCTION")
                || IsKeyword(text, "PACKAGE")
                || IsKeyword(text, "TRIGGER");
    }

    /**
     * Maintains the SQL*Plus PL/SQL buffer. A confirmed PL/SQL unit (anonymous
     * block or stored unit) stays buffered until a standalone slash, so no
     * speculative block parsing is needed for CASE/IF/LOOP or nested
     * subroutines. Outside the buffer, only a CREATE unit-header prefix can arm
     * a candidate; it becomes a buffer at IS/AS (stored units and call specs)
     * or BEGIN/DECLARE (triggers). Keywords are compared only when their length
     * matches, so large literals are never uppercased.
     */
    private void UpdatePlsqlBuffer(Token token)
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
        if (token.getType() == Token.EOF) {
            _plsqlBuffer = false;
            _withHeader = 0;
            _compoundTrigger = 0;
            return;
        }
        if (_plsqlBuffer) {
            return;
        }

        String text = token.getText();
        if (text == null) return;
        boolean statementStart = _atSqlPlusCommandBoundary;

        if (_labelState != 0) {
            if (_labelState == 1 && "<".equals(text)) {
                _labelState = 2;
                _keepCommandBoundary = true;
                return;
            }
            if (_labelState == 2 && !"<".equals(text) && !">".equals(text)) {
                _labelState = 3;
                _keepCommandBoundary = true;
                return;
            }
            if (_labelState == 3 && ">".equals(text)) {
                _labelState = 4;
                _keepCommandBoundary = true;
                return;
            }
            if (_labelState == 4 && ">".equals(text)) {
                _labelState = 0;
                _keepCommandBoundary = true;
                return;
            }
            _labelState = 0;
        }

        if (statementStart && "<".equals(text)) {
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
            if (IsKeyword(text, "AS") || "(".equals(text)) {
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
            } else if (";".equals(text)) {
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
                } else if (";".equals(text)) {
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
                    } else if (";".equals(text)) {
                        _createHeader = 0;
                    }
                }
                break;
            default:
                break;
        }
    }

    /** True only for a slash that occupies its own line (SQL*Plus separator). */
    private boolean IsStandaloneSlash(Token token)
    {
        if (!"/".equals(token.getText())) return false;
        int offset = -2;
        while (true) {
            int la = _input.LA(offset);
            if (la == -1 || la == '\n' || la == '\r') break;
            if (la != ' ' && la != '\t') return false;
            offset--;
        }
        offset = 1;
        while (true) {
            int la = _input.LA(offset);
            if (la == -1 || la == '\n' || la == '\r') return true;
            if (la != ' ' && la != '\t') return false;
            offset++;
        }
    }

    /**
     * True when REM/REMARK may start a standalone SQL*Plus comment. Boundaries
     * are the beginning of input, a script-level semicolon, a standalone slash,
     * or a preceding SQL*Plus command (SET, SHOW, PROMPT). Semicolons inside a
     * buffered PL/SQL unit are internal and must not start a SQL*Plus command.
     * A SET followed by TRANSACTION/CONSTRAINT(S)/ROLE is SQL, not SQL*Plus.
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
