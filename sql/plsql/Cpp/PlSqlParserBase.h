#ifndef PLSQLPARSERBASE_H
#define PLSQLPARSERBASE_H

#include "antlr4-runtime.h"
#include <cctype>
#include <string>

class PlSqlParserBase : public antlr4::Parser
{
    bool _isVersion12 = true;
    bool _isVersion11 = true;
    bool _isVersion10 = true;

    bool _lastUnitWasPlsql = false;

  public:
    PlSqlParserBase(antlr4::TokenStream *input) : Parser(input) { }

    void reset() override {
        _lastUnitWasPlsql = false;
        Parser::reset();
    }

    void setLastUnitPlsql() { _lastUnitWasPlsql = true; }
    void setLastUnitSql()   { _lastUnitWasPlsql = false; }
    bool isLastUnitSql()    { return !_lastUnitWasPlsql; }
    bool isLastUnitPlsql()  { return _lastUnitWasPlsql; }

    bool isSolidusSeparator();

    // True when the current token is the first significant token on its line.
    bool isLineStart();
    bool isNewlineSeparator();
    bool isNotMleStatementStart();

    bool isMleStatementStart()
    {
        auto *token = _input->LT(1);
        if (token == nullptr || token->getType() == antlr4::Token::EOF) return true;
        if (token->getCharPositionInLine() != 0) return false;
        std::string text = token->getText();
        for (auto &c : text) c = static_cast<char>(std::toupper(static_cast<unsigned char>(c)));
        return text == "CREATE" || text == "ALTER" || text == "DROP" || text == "SELECT"
            || text == "INSERT" || text == "UPDATE" || text == "DELETE" || text == "MERGE"
            || text == "WITH" || text == "BEGIN" || text == "DECLARE" || text == "CALL"
            || text == "COMMENT" || text == "GRANT" || text == "REVOKE" || text == "TRUNCATE"
            || text == "EXPLAIN" || text == "LOCK";
    }

    bool isVersion12()
    {
        return _isVersion12;
    }

    void setVersion12(bool value)
    {
        _isVersion12 = value;
    }

    bool isVersion11()
    {
        return _isVersion11;
    }

    void setVersion11(bool value)
    {
        _isVersion11 = value;
    }

    bool isVersion10()
    {
        return _isVersion10;
    }

    void setVersion10(bool value)
    {
        _isVersion10 = value;
    }

    bool IsNotNumericFunction();

    bool isNotStartOfJoin();

    bool isNotBulkCollect();

    // Stateless check for a quoted EXCEPTION_INIT code in a SYS.STANDARD spec.
    bool isProtectedStandardExceptionInit();

    // Accepts only a quoted ASCII negative integer literal, e.g. '-6511'.
    bool isQuotedNegativeInteger();

  private:
    bool isSysStandardCreatePackage(antlr4::ParserRuleContext *createPackage);
    int nextDefaultTokenIndex(int from, int limit);
    static bool isOracleName(const std::string &text, const std::string &expected);
};

#endif
