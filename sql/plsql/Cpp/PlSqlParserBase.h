#ifndef PLSQLPARSERBASE_H
#define PLSQLPARSERBASE_H

#include "antlr4-runtime.h"
#include <cctype>
#include <initializer_list>
#include <string>
#include <utility>
#include <vector>

class PlSqlParserBase : public antlr4::Parser
{
    bool _isVersion12 = true;
    bool _isVersion11 = true;
    bool _isVersion10 = true;

    bool _lastUnitWasPlsql = false;
    bool _predictionPredicatesDisabled = false;

    std::string _trustedStandardSpecOwner;
    std::string _trustedSysTypeOwner;
    std::string _trustedSysTypeName;

  public:
    PlSqlParserBase(antlr4::TokenStream *input) : Parser(input) { }

    void reset() override {
        _lastUnitWasPlsql = false;
        _predictionPredicatesDisabled = false;
        _trustedStandardSpecOwner.clear();
        _trustedSysTypeOwner.clear();
        _trustedSysTypeName.clear();
        Parser::reset();
    }

    /**
     * Trust an unqualified STANDARD package spec for the current token stream.
     * Only the exact, case-sensitive canonical owner "SYS" enables the protected
     * forms. Cleared by reset() (and therefore by setTokenStream).
     */
    void setTrustedStandardSpecOwner(const std::string &canonicalOwner)
    {
        _trustedStandardSpecOwner = canonicalOwner;
    }

    std::string getTrustedStandardSpecOwner() const
    {
        return _trustedStandardSpecOwner;
    }

    void clearTrustedStandardSpecOwner()
    {
        _trustedStandardSpecOwner.clear();
    }

    /**
     * Trust one catalog type identity for this stream. Only the exact owner
     * "SYS" and a nonempty canonical catalog name enable the opaque form.
     * Cleared by reset() and token-stream replacement; independent of the
     * trusted STANDARD package API.
     */
    void setTrustedSysTypeIdentity(const std::string &canonicalOwner,
                                   const std::string &canonicalName)
    {
        if (canonicalOwner == "SYS" && !canonicalName.empty()) {
            _trustedSysTypeOwner = canonicalOwner;
            _trustedSysTypeName = canonicalName;
        } else {
            _trustedSysTypeOwner.clear();
            _trustedSysTypeName.clear();
        }
    }

    std::string getTrustedSysTypeOwner() const
    {
        return _trustedSysTypeOwner;
    }

    std::string getTrustedSysTypeName() const
    {
        return _trustedSysTypeName;
    }

    void clearTrustedSysTypeIdentity()
    {
        _trustedSysTypeOwner.clear();
        _trustedSysTypeName.clear();
    }

    void setPredictionPredicatesEnabled(bool enabled) {
        _predictionPredicatesDisabled = !enabled;
    }

    bool isPredictionPredicatesEnabled() const {
        return !_predictionPredicatesDisabled;
    }

    void setLastUnitPlsql() { _lastUnitWasPlsql = true; }
    void setLastUnitSql()   { _lastUnitWasPlsql = false; }
    bool isLastUnitSql()    { return !_lastUnitWasPlsql; }
    bool isLastUnitPlsql()  { return _lastUnitWasPlsql; }

    bool isSolidusSeparator();

    bool isProtectedSysOpaqueType();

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

    bool isProtectedStandardSpecPragma();
    bool isProtectedStandardSpecRoutine();
    bool isProtectedStandardOperatorName();
    bool isProtectedStandardInterfaceName();
    bool isProtectedStandardCollectionParameter();

    // True for a symbolic character length bound in a scalar PL/SQL declaration.
    bool isPlsqlCharacterLength();

    // Accepts only a quoted ASCII negative integer literal, e.g. '-6511'.
    bool isQuotedNegativeInteger();

    // True when the input starts with a simple identifier named argument.
    bool isNamedIdentifierArgument();

    // True unless the input starts with a simple identifier named argument.
    bool isNotNamedIdentifierArgument();

    bool isFunctionArgumentsDone();
    bool isGeneralElementDottedChainDone();
    bool isStandardFunctionCall();
    bool isNotStandardFunctionCall();
    bool looksLikeSimpleCallStart();
    bool isStandardFunctionAllowed();
    bool isNotStringFunctionCall();
    bool isBindVariableStart();
    bool isCursorLoopExpressionNeeded();
    bool isTableFunctionShape();
    bool isNotTableFunctionShape();
    bool isNotDatatypeFirst();
    bool isCollectionMethodName(int type);
    bool isDirectCollectionMethodCallExpression();
    int skipBalancedTokens(int index, int open, int close);
    bool standardFunctionSuffixAllowed(int pos);
    bool isSimpleExpressionToken(antlr4::Token *token);

  private:
    bool isProtectedStandardSpec(int expectedRule);
    bool isInsideProtectedStandardSpec(antlr4::ParserRuleContext *ctx);
    bool isSysStandardCreatePackage(antlr4::ParserRuleContext *createPackage);
    int nextDefaultTokenIndex(int from, int limit);
    static bool isOracleName(const std::string &text, const std::string &expected);
    static bool isOracleCatalogName(const std::string &text, const std::string &canonicalName);
    static bool hasParentRule(antlr4::ParserRuleContext *ctx,
                              std::initializer_list<int> rules);
    static bool isPlsqlCharacterType(const std::string &text);
    static bool isPlsqlCharacterTypeTail(const std::string &text);
    static bool isStandardOperatorName(const std::string &text);
    static bool isStandardInterfaceKeyword(const std::string &text);
};

#endif
