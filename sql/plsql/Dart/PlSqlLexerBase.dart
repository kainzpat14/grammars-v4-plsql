import 'package:antlr4/antlr4.dart';
import 'dart:io';
import 'dart:convert';

abstract class PlSqlLexerBase extends Lexer
{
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

    PlSqlLexerBase(CharStream input) : super(input)
    {
    }
    @override
    Token nextToken()
    {
        var token = super.nextToken();
        if (token.channel == Token.DEFAULT_CHANNEL)
        {
            UpdatePlsqlBuffer(token);
            var line = token.line ?? 0;
            var boundary = false;
            if (line != _lastDefaultTokenLine)
            {
                var text = token.text ?? "";
                _pendingSetLine = -1;
                _sqlPlusCommandLine = -1;
                var upper = text.toUpperCase();
                if (_atSqlPlusCommandBoundary && upper == "SET")
                {
                    _pendingSetLine = line;
                    boundary = true;
                }
                else if ((_atSqlPlusCommandBoundary &&
                    const {"SHOW", "WHENEVER", "TIMING", "START", "@", "CLEAR", "EXEC", "EXECUTE", "EXIT"}.contains(upper)) || text.endsWith("\n"))
                {
                    _sqlPlusCommandLine = line;
                    boundary = true;
                }
                else if (text == ";")
                {
                    boundary = !_plsqlBuffer;
                }
                else if (text == "/")
                {
                    boundary = IsStandaloneSlash(token);
                }
            }
            else if (_pendingSetLine == line)
            {
                var text = token.text ?? "";
                _pendingSetLine = -1;
                var upper = text.toUpperCase();
                if (upper == "TRANSACTION" || upper == "CONSTRAINT" ||
                    upper == "CONSTRAINTS" || upper == "ROLE")
                {
                    boundary = false;
                }
                else
                {
                    _sqlPlusCommandLine = line;
                    boundary = true;
                }
            }
            else if (_sqlPlusCommandLine == line)
            {
                boundary = true;
            }
            else if (token.startIndex == token.stopIndex)
            {
                boundary = token.text == ";" && !_plsqlBuffer;
            }
            _atSqlPlusCommandBoundary = boundary || _keepCommandBoundary;
            _lastDefaultTokenLine = line;
        }
        return token;
    }
    @override
    void reset([bool resetInput = false])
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
        super.reset(resetInput);
    }

    static bool IsKeyword(String? text, String keyword)
    {
        return text != null && text.length == keyword.length &&
            text.toLowerCase() == keyword;
    }

    static bool IsUnitKeyword(String text)
    {
        return IsKeyword(text, "procedure") || IsKeyword(text, "function") ||
            IsKeyword(text, "package") || IsKeyword(text, "trigger");
    }

    /**
     * Maintains the SQL*Plus PL/SQL buffer. A confirmed PL/SQL unit stays
     * buffered until a standalone slash, so internal semicolons do not start a
     * SQL*Plus command. Outside the buffer, only a CREATE unit-header prefix can
     * arm a candidate. Keyword matching is bounded by the keyword length.
     */
    void UpdatePlsqlBuffer(Token token)
    {
        _keepCommandBoundary = false;
        if (IsStandaloneSlash(token))
        {
            _plsqlBuffer = false;
            _createHeader = 0;
            _withHeader = 0;
            _compoundTrigger = 0;
            _labelState = 0;
            return;
        }
        if (token.type == Token.EOF)
        {
            _plsqlBuffer = false;
            _withHeader = 0;
            _compoundTrigger = 0;
            return;
        }
        if (_plsqlBuffer)
        {
            return;
        }

        var text = token.text ?? "";
        var statementStart = _atSqlPlusCommandBoundary;

        if (_labelState != 0)
        {
            if (_labelState == 1 && text == "<")
            {
                _labelState = 2;
                _keepCommandBoundary = true;
                return;
            }
            if (_labelState == 2 && text != "<" && text != ">")
            {
                _labelState = 3;
                _keepCommandBoundary = true;
                return;
            }
            if (_labelState == 3 && text == ">")
            {
                _labelState = 4;
                _keepCommandBoundary = true;
                return;
            }
            if (_labelState == 4 && text == ">")
            {
                _labelState = 0;
                _keepCommandBoundary = true;
                return;
            }
            _labelState = 0;
        }

        if (statementStart && text == "<")
        {
            _labelState = 1;
            _keepCommandBoundary = true;
            return;
        }
        if (_withHeader == 1)
        {
            if (IsKeyword(text, "function") || IsKeyword(text, "procedure"))
            {
                _withHeader = 2;
                return;
            }
            // An ordinary WITH CTE is SQL, not a PL/SQL routine header.
            _withHeader = 0;
        }
        else if (_withHeader == 2)
        {
            if (IsKeyword(text, "as") || text == "(")
            {
                // WITH function AS (...) is a CTE named function, not a routine.
                _withHeader = 0;
            }
            else
            {
                _withHeader = 3;
                return;
            }
        }
        else if (_withHeader == 3)
        {
            if (IsKeyword(text, "is") || IsKeyword(text, "as") ||
                IsKeyword(text, "begin") || IsKeyword(text, "declare"))
            {
                _plsqlBuffer = true;
                _withHeader = 0;
            }
            else if (text == ";")
            {
                _withHeader = 0;
            }
            return;
        }
        if (statementStart && IsKeyword(text, "with"))
        {
            _withHeader = 1;
            _createHeader = 0;
            return;
        }
        if (statementStart && (IsKeyword(text, "begin") || IsKeyword(text, "declare")))
        {
            _plsqlBuffer = true;
            _createHeader = 0;
            return;
        }
        if (statementStart && IsKeyword(text, "create"))
        {
            _createHeader = 1;
            return;
        }

        switch (_createHeader)
        {
            case 1:
                if (IsKeyword(text, "or"))
                    _createHeader = 2;
                else if (IsKeyword(text, "editionable") || IsKeyword(text, "noneditionable"))
                    _createHeader = 3;
                else if (IsUnitKeyword(text))
                    _createHeader = IsKeyword(text, "trigger") ? 6 : 4;
                else if (IsKeyword(text, "type"))
                    _createHeader = 5;
                else
                    _createHeader = 0;
                break;
            case 2:
                _createHeader = IsKeyword(text, "replace") ? 3 : 0;
                break;
            case 3:
                if (IsKeyword(text, "editionable") || IsKeyword(text, "noneditionable"))
                    _createHeader = 3;
                else if (IsUnitKeyword(text))
                    _createHeader = IsKeyword(text, "trigger") ? 6 : 4;
                else if (IsKeyword(text, "type"))
                    _createHeader = 5;
                else
                    _createHeader = 0;
                break;
            case 5:
                _createHeader = IsKeyword(text, "body") ? 4 : 0;
                break;
            case 4:
                if (IsKeyword(text, "is") || IsKeyword(text, "as") ||
                    IsKeyword(text, "begin") || IsKeyword(text, "declare"))
                {
                    _plsqlBuffer = true;
                    _createHeader = 0;
                }
                else if (text == ";")
                {
                    _createHeader = 0;
                }
                break;
            case 6:
                if (IsKeyword(text, "compound"))
                {
                    _compoundTrigger = 1;
                }
                else if (_compoundTrigger == 1 && IsKeyword(text, "trigger"))
                {
                    // A compound trigger starts its declaration section right
                    // after COMPOUND TRIGGER, without an IS/AS keyword.
                    _plsqlBuffer = true;
                    _createHeader = 0;
                    _compoundTrigger = 0;
                }
                else
                {
                    _compoundTrigger = 0;
                    if (IsKeyword(text, "is") || IsKeyword(text, "as") ||
                        IsKeyword(text, "begin") || IsKeyword(text, "declare"))
                    {
                        _plsqlBuffer = true;
                        _createHeader = 0;
                    }
                    else if (text == ";")
                    {
                        _createHeader = 0;
                    }
                }
                break;
            default:
                break;
        }
    }

    /** True only for a slash that occupies its own line (SQL*Plus separator). */
    bool IsStandaloneSlash(Token token)
    {
        if (token.text != "/") return false;
        var offset = -2;
        while (true)
        {
            var la = inputStream.LA(offset)!;
            if (la == -1 || la == 10 || la == 13) break;
            if (la != 32 && la != 9) return false;
            offset--;
        }
        offset = 1;
        while (true)
        {
            var la = inputStream.LA(offset)!;
            if (la == -1 || la == 10 || la == 13) return true;
            if (la != 32 && la != 9) return false;
            offset++;
        }
    }

    bool IsSqlPlusCommandStart()
    {
        return _atSqlPlusCommandBoundary;
    }

    bool IsNewlineAtPos(int pos)
    {
        int la = inputStream.LA(pos)!;
		if (la == -1) return true;
		return '\n' == String.fromCharCode(inputStream.LA(pos)!);
    }

    bool IsQQuoteDelimiter()
    {
        final opening = inputStream.LA(tokenStartCharIndex + 2 - inputStream.index)!;
        final closing = inputStream.LA(-2)!;
        switch (opening) {
            case 91: return closing == 93;
            case 123: return closing == 125;
            case 60: return closing == 62;
            case 40: return closing == 41;
            default: return closing == opening;
        }
    }
}
