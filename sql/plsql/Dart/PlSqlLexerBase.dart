import 'package:antlr4/antlr4.dart';
import 'dart:io';
import 'dart:convert';

abstract class PlSqlLexerBase extends Lexer
{
    int _lastDefaultTokenLine = -1;
    bool _atSqlPlusCommandBoundary = true;
    int _pendingSetLine = -1;
    int _sqlPlusCommandLine = -1;

    PlSqlLexerBase(CharStream input) : super(input)
    {
    }
    @override
    Token nextToken()
    {
        var token = super.nextToken();
        if (token.channel == Token.DEFAULT_CHANNEL)
        {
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
                else if (text == ";" || text == "/")
                {
                    boundary = true;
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
                boundary = token.text == ";";
            }
            _atSqlPlusCommandBoundary = boundary;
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
        super.reset(resetInput);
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
