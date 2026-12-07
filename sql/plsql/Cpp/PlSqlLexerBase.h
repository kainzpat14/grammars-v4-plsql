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
        } else if (text == ";" || text == "/") {
          boundary = true;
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
        boundary = token->getText() == ";";
      }
      _atSqlPlusCommandBoundary = boundary;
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
    antlr4::Lexer::reset();
  };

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
