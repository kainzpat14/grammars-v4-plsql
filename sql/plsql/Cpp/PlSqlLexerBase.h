#pragma once
#include "antlr4-runtime.h"
#include <cctype>

class PlSqlLexerBase : public antlr4::Lexer
{
private:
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

  static bool IEquals(const std::string &text, const char *word)
  {
    size_t i = 0;
    for (; i < text.size(); ++i) {
      if (word[i] == '\0' || std::tolower(static_cast<unsigned char>(text[i])) != word[i])
        return false;
    }
    return word[i] == '\0';
  }

  static bool IsSqlPlusCommand(const std::string &text)
  {
    for (auto word : {"show", "whenever", "timing", "start", "@", "clear", "exec", "execute", "exit"}) {
      if (IEquals(text, word)) return true;
    }
    return false;
  }

  bool IsSqlSetTarget(const std::string &text)
  {
    return IEquals(text, "transaction") || IEquals(text, "constraint") ||
        IEquals(text, "constraints") || IEquals(text, "role");
  }

  bool IsSqlPlusPrompt(const std::string &text)
  {
    // PROMPT_MESSAGE is the only default-channel token that consumes a newline.
    return !text.empty() && text.back() == '\n';
  }

public:
  PlSqlLexerBase(antlr4::CharStream *input) : Lexer(input) { };

public:
  bool IsNewlineAtPos(int pos)
  {
    int la = _input->LA(pos);
    return la == -1 || la == '\n';
  };

  std::unique_ptr<antlr4::Token> nextToken() override
  {
    auto token = antlr4::Lexer::nextToken();
    if (token->getChannel() == antlr4::Token::DEFAULT_CHANNEL) {
      UpdatePlsqlBuffer(token.get());
      int line = token->getLine();
      bool boundary = false;
      if (line != _lastDefaultTokenLine) {
        std::string text = token->getText();
        _pendingSetLine = -1;
        _sqlPlusCommandLine = -1;
        if (_atSqlPlusCommandBoundary && IEquals(text, "set")) {
          _pendingSetLine = line;
          boundary = true;
        } else if ((_atSqlPlusCommandBoundary && IsSqlPlusCommand(text)) || IsSqlPlusPrompt(text)) {
          _sqlPlusCommandLine = line;
          boundary = true;
        } else if (text == ";") {
          boundary = !_plsqlBuffer;
        } else if (text == "/") {
          boundary = IsStandaloneSlash(token.get());
        }
      } else if (_pendingSetLine == line) {
        std::string text = token->getText();
        _pendingSetLine = -1;
        if (IsSqlSetTarget(text)) {
          boundary = false;
        } else {
          _sqlPlusCommandLine = line;
          boundary = true;
        }
      } else if (_sqlPlusCommandLine == line) {
        boundary = true;
      } else if (token->getStartIndex() == token->getStopIndex()) {
        boundary = token->getText() == ";" && !_plsqlBuffer;
      }
      _atSqlPlusCommandBoundary = boundary || _keepCommandBoundary;
      _lastDefaultTokenLine = line;
    }
    return token;
  };

  void reset() override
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
    antlr4::Lexer::reset();
  };

  static bool IsKeyword(const std::string &text, const char *keyword)
  {
    return IEquals(text, keyword);
  }

  static bool IsUnitKeyword(const std::string &text)
  {
    return IsKeyword(text, "procedure") || IsKeyword(text, "function")
        || IsKeyword(text, "package") || IsKeyword(text, "trigger");
  }

  /**
   * Maintains the SQL*Plus PL/SQL buffer. A confirmed PL/SQL unit stays
   * buffered until a standalone slash, so internal semicolons do not start a
   * SQL*Plus command. Outside the buffer, only a CREATE unit-header prefix can
   * arm a candidate. Keyword matching is bounded by the keyword length, so
   * large literals are never uppercased.
   */
  void UpdatePlsqlBuffer(antlr4::Token *token)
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
    if (token->getType() == antlr4::Token::EOF) {
      _plsqlBuffer = false;
      _withHeader = 0;
      _compoundTrigger = 0;
      return;
    }
    if (_plsqlBuffer) {
      return;
    }

    std::string text = token->getText();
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
      if (IsKeyword(text, "function") || IsKeyword(text, "procedure")) {
        _withHeader = 2;
        return;
      }
      // An ordinary WITH CTE is SQL, not a PL/SQL routine header.
      _withHeader = 0;
    } else if (_withHeader == 2) {
      if (IsKeyword(text, "as") || text == "(") {
        // WITH function AS (...) is a CTE named function, not a routine.
        _withHeader = 0;
      } else {
        _withHeader = 3;
        return;
      }
    } else if (_withHeader == 3) {
      if (IsKeyword(text, "is") || IsKeyword(text, "as")
          || IsKeyword(text, "begin") || IsKeyword(text, "declare")) {
        _plsqlBuffer = true;
        _withHeader = 0;
      } else if (text == ";") {
        _withHeader = 0;
      }
      return;
    }
    if (statementStart && IsKeyword(text, "with")) {
      _withHeader = 1;
      _createHeader = 0;
      return;
    }
    if (statementStart && (IsKeyword(text, "begin") || IsKeyword(text, "declare"))) {
      _plsqlBuffer = true;
      _createHeader = 0;
      return;
    }
    if (statementStart && IsKeyword(text, "create")) {
      _createHeader = 1;
      return;
    }

    switch (_createHeader) {
      case 1:
        if (IsKeyword(text, "or")) {
          _createHeader = 2;
        } else if (IsKeyword(text, "editionable") || IsKeyword(text, "noneditionable")) {
          _createHeader = 3;
        } else if (IsUnitKeyword(text)) {
          _createHeader = IsKeyword(text, "trigger") ? 6 : 4;
        } else if (IsKeyword(text, "type")) {
          _createHeader = 5;
        } else {
          _createHeader = 0;
        }
        break;
      case 2:
        _createHeader = IsKeyword(text, "replace") ? 3 : 0;
        break;
      case 3:
        if (IsKeyword(text, "editionable") || IsKeyword(text, "noneditionable")) {
          _createHeader = 3;
        } else if (IsUnitKeyword(text)) {
          _createHeader = IsKeyword(text, "trigger") ? 6 : 4;
        } else if (IsKeyword(text, "type")) {
          _createHeader = 5;
        } else {
          _createHeader = 0;
        }
        break;
      case 5:
        _createHeader = IsKeyword(text, "body") ? 4 : 0;
        break;
      case 4:
        if (IsKeyword(text, "is") || IsKeyword(text, "as")
            || IsKeyword(text, "begin") || IsKeyword(text, "declare")) {
          _plsqlBuffer = true;
          _createHeader = 0;
        } else if (text == ";") {
          _createHeader = 0;
        }
        break;
      case 6:
        if (IsKeyword(text, "compound")) {
          _compoundTrigger = 1;
        } else if (_compoundTrigger == 1 && IsKeyword(text, "trigger")) {
          // A compound trigger starts its declaration section right after
          // COMPOUND TRIGGER, without an IS/AS keyword.
          _plsqlBuffer = true;
          _createHeader = 0;
          _compoundTrigger = 0;
        } else {
          _compoundTrigger = 0;
          if (IsKeyword(text, "is") || IsKeyword(text, "as")
              || IsKeyword(text, "begin") || IsKeyword(text, "declare")) {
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
  bool IsStandaloneSlash(antlr4::Token *token)
  {
    if (token->getText() != "/") return false;
    int offset = -2;
    while (true) {
      int la = _input->LA(offset);
      if (la == -1 || la == '\n' || la == '\r') break;
      if (la != ' ' && la != '\t') return false;
      offset--;
    }
    offset = 1;
    while (true) {
      int la = _input->LA(offset);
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
  bool IsSqlPlusCommandStart()
  {
    return _atSqlPlusCommandBoundary;
  };

  bool IsQQuoteDelimiter()
  {
    ssize_t offset = static_cast<ssize_t>(tokenStartCharIndex) + 2 - static_cast<ssize_t>(getCharIndex());
    int opening = _input->LA(offset);
    int closing = _input->LA(-2);
    if (opening == '[') return closing == ']';
    if (opening == '{') return closing == '}';
    if (opening == '<') return closing == '>';
    if (opening == '(') return closing == ')';
    return closing == opening;
  };
};
