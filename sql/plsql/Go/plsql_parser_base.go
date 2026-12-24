package parser

import (
    "strings"

    "github.com/antlr4-go/antlr/v4"
)

// BEGIN STANDARD OPERATOR INVENTORY
var standardOperatorNames = map[string]struct{}{
    "(+)": {}, "!=": {}, "!=ALL": {}, "!=ANY": {},
    "!=SOME": {}, "*": {}, "**": {}, "+": {},
    "-": {}, "/": {}, "<": {}, "<=": {},
    "<=ALL": {}, "<=ANY": {}, "<=SOME": {}, "<ALL": {},
    "<ANY": {}, "<SOME": {}, "=": {}, "=ALL": {},
    "=ANY": {}, "=SOME": {}, ">": {}, ">=": {},
    ">=ALL": {}, ">=ANY": {}, ">=SOME": {}, ">ALL": {},
    ">ANY": {}, ">SOME": {}, "IS A SET": {}, "IS DANGLING": {},
    "IS EMPTY": {}, "IS INFINITE": {}, "IS NAN": {}, "IS NOT A SET": {},
    "IS NOT DANGLING": {}, "IS NOT EMPTY": {}, "IS NOT INFINITE": {}, "IS NOT NAN": {},
    "IS NOT NULL": {}, "IS NULL": {}, "LIKE": {}, "LIKE2": {},
    "LIKE4": {}, "LIKEC": {}, "MOD": {}, "MULTISET_EXCEPT_ALL": {},
    "MULTISET_EXCEPT_DISTINCT": {}, "MULTISET_INTERSECT_ALL": {}, "MULTISET_INTERSECT_DISTINCT": {}, "MULTISET_UNION_ALL": {},
    "MULTISET_UNION_DISTINCT": {}, "NOT": {}, "NOT_LIKE": {}, "NOT_LIKE2": {},
    "NOT_LIKE4": {}, "NOT_LIKEC": {}, "PRIOR": {}, "REM": {},
    "REMAINDER": {}, "SUBMULTISET": {}, "||": {},
}
// END STANDARD OPERATOR INVENTORY

// BEGIN STANDARD INTERFACE INVENTORY
var standardInterfaceKeywords = map[string]struct{}{
    "CURRENT_DATE": {}, "CURRENT_TIME": {}, "CURRENT_TIMESTAMP": {},
}
// END STANDARD INTERFACE INVENTORY

// PlSqlParserBase implementation.
type PlSqlParserBase struct {
    *antlr.BaseParser
    _isVersion12 bool
    _isVersion11 bool
    _isVersion10 bool
    _lastUnitWasPlsql bool
    _predictionPredicatesDisabled bool
    _trustedStandardSpecOwner string
    _trustedSysTypeOwner string
    _trustedSysTypeName string
}

var StaticConfig PlSqlParserBase

func init() {
    StaticConfig = PlSqlParserBase {
        _isVersion12: true,
        _isVersion11: true,
	    _isVersion10: true,
    }
}

// Reset clears per-parse state, including the supplied standard owner, so a
// reused parser cannot keep protected context across streams. The Go runtime's
// BaseParser.reset is unexported, so reinstall the current stream through the
// public API (which resets parser state) and seek it back to the start.
func (p *PlSqlParserBase) Reset() {
    p._lastUnitWasPlsql = false
    p._predictionPredicatesDisabled = false
    p._trustedStandardSpecOwner = ""
    p._trustedSysTypeOwner = ""
    p._trustedSysTypeName = ""
    stream := p.BaseParser.GetTokenStream()
    p.BaseParser.SetTokenStream(stream)
    if stream != nil {
        stream.Seek(0)
    }
}

// SetTokenStream is a lifecycle boundary: trust never survives a new stream.
func (p *PlSqlParserBase) SetTokenStream(input antlr.TokenStream) {
    p._lastUnitWasPlsql = false
    p._predictionPredicatesDisabled = false
    p._trustedStandardSpecOwner = ""
    p._trustedSysTypeOwner = ""
    p._trustedSysTypeName = ""
    p.BaseParser.SetTokenStream(input)
}

// SetInputStream routes through SetTokenStream so the embedded BaseParser
// cannot bypass the trust boundary by receiving a new stream directly.
func (p *PlSqlParserBase) SetInputStream(input antlr.TokenStream) {
    p.SetTokenStream(input)
}

func (p *PlSqlParserBase) reset() {
    p._lastUnitWasPlsql = false
    p._predictionPredicatesDisabled = false
    p._trustedStandardSpecOwner = ""
    p._trustedSysTypeOwner = ""
    p._trustedSysTypeName = ""
}

// SetTrustedStandardSpecOwner trusts an unqualified STANDARD package spec for
// the current token stream. Only the exact, case-sensitive canonical owner
// "SYS" enables the protected forms. An empty value means absent.
func (p *PlSqlParserBase) SetTrustedStandardSpecOwner(canonicalOwner string) {
    p._trustedStandardSpecOwner = canonicalOwner
}

func (p *PlSqlParserBase) GetTrustedStandardSpecOwner() string {
    return p._trustedStandardSpecOwner
}

func (p *PlSqlParserBase) ClearTrustedStandardSpecOwner() {
    p._trustedStandardSpecOwner = ""
}

// SetTrustedSysTypeIdentity trusts one catalog type identity for this stream.
// Only the exact owner "SYS" and a nonempty canonical catalog name enable the
// opaque form. Cleared by Reset and token-stream replacement; independent of
// the trusted STANDARD package API.
func (p *PlSqlParserBase) SetTrustedSysTypeIdentity(canonicalOwner, canonicalName string) {
    if canonicalOwner == "SYS" && canonicalName != "" {
        p._trustedSysTypeOwner = canonicalOwner
        p._trustedSysTypeName = canonicalName
    } else {
        p._trustedSysTypeOwner = ""
        p._trustedSysTypeName = ""
    }
}

func (p *PlSqlParserBase) GetTrustedSysTypeOwner() string {
    return p._trustedSysTypeOwner
}

func (p *PlSqlParserBase) GetTrustedSysTypeName() string {
    return p._trustedSysTypeName
}

func (p *PlSqlParserBase) ClearTrustedSysTypeIdentity() {
    p._trustedSysTypeOwner = ""
    p._trustedSysTypeName = ""
}

func (p *PlSqlParserBase) setPredictionPredicatesEnabled(enabled bool) {
    p._predictionPredicatesDisabled = !enabled
}

func (p *PlSqlParserBase) isPredictionPredicatesEnabled() bool {
    return !p._predictionPredicatesDisabled
}

func (p *PlSqlParserBase) setLastUnitPlsql() { p._lastUnitWasPlsql = true }
func (p *PlSqlParserBase) setLastUnitSql()   { p._lastUnitWasPlsql = false }
func (p *PlSqlParserBase) isLastUnitSql() bool    { return !p._lastUnitWasPlsql }
func (p *PlSqlParserBase) isLastUnitPlsql() bool  { return p._lastUnitWasPlsql }

func (p *PlSqlParserBase) isSolidusSeparator() bool {
    stream := p.GetTokenStream().(*antlr.CommonTokenStream)
    solidus := stream.LT(1)
    if solidus == nil || solidus.GetTokenType() != PlSqlParserSOLIDUS {
        return false
    }

    solidusLine := solidus.GetLine()

    prev := stream.LT(-1)
    if prev != nil && prev.GetTokenType() != antlr.TokenEOF && prev.GetLine() == solidusLine {
        return false
    }

    next := stream.LT(2)
    if next != nil && next.GetTokenType() != antlr.TokenEOF && next.GetLine() == solidusLine {
        return false
    }

    return true
}

// isNotNamedIdentifierArgument reports whether the input does not start with
// a simple identifier named argument.
func (p *PlSqlParserBase) isNotNamedIdentifierArgument() bool {
    if p._predictionPredicatesDisabled {
        return true
    }
    return !p.isNamedIdentifierArgument()
}

// isLineStart reports whether the current token is the first significant token
// on its line.
func (p *PlSqlParserBase) isLineStart() bool {
    stream := p.GetTokenStream().(*antlr.CommonTokenStream)
    token := stream.LT(1)
    if token == nil {
        return false
    }

    prev := stream.LT(-1)
    if prev == nil || prev.GetTokenType() == antlr.TokenEOF {
        return true
    }

    return prev.GetLine() < token.GetLine()
}

func (p *PlSqlParserBase) isNewlineSeparator() bool {
    return p.isLineStart()
}

func (p *PlSqlParserBase) isMleStatementStart() bool {
    tok := p.GetTokenStream().LT(1)
    if tok == nil || tok.GetTokenType() == antlr.TokenEOF {
        return true
    }
    if tok.GetColumn() != 0 {
        return false
    }
    switch strings.ToUpper(tok.GetText()) {
    case "CREATE", "ALTER", "DROP", "SELECT", "INSERT", "UPDATE", "DELETE",
        "MERGE", "WITH", "BEGIN", "DECLARE", "CALL", "COMMENT", "GRANT",
        "REVOKE", "TRUNCATE", "EXPLAIN", "LOCK":
        return true
    }
    return false
}

func (p *PlSqlParserBase) isNotMleStatementStart() bool {
    return !p.isMleStatementStart()
}

func (p *PlSqlParserBase) isVersion12() bool {
    return StaticConfig._isVersion12;
}

func (p *PlSqlParserBase) setVersion12(value bool) {
    StaticConfig._isVersion12 = value;
}

func (p *PlSqlParserBase) isVersion11() bool {
    return StaticConfig._isVersion11;
}

func (p *PlSqlParserBase) setVersion11(value bool) {
    StaticConfig._isVersion11 = value;
}

func (p *PlSqlParserBase) isVersion10() bool {
    return StaticConfig._isVersion10;
}

func (p *PlSqlParserBase) setVersion10(value bool) {
    StaticConfig._isVersion10 = value;
}

func (p *PlSqlParserBase) IsNotNumericFunction() bool {
    stream := p.GetTokenStream().(*antlr.CommonTokenStream)
    lt1 := stream.LT(1)
    lt2 := stream.LT(2)
    if (lt1.GetTokenType() == PlSqlParserSUM ||
        lt1.GetTokenType() == PlSqlParserCOUNT ||
        lt1.GetTokenType() == PlSqlParserAVG ||
        lt1.GetTokenType() == PlSqlParserMIN ||
        lt1.GetTokenType() == PlSqlParserMAX ||
        lt1.GetTokenType() == PlSqlParserROUND ||
        lt1.GetTokenType() == PlSqlParserLEAST ||
        lt1.GetTokenType() == PlSqlParserGREATEST) &&
        lt2.GetTokenType() == PlSqlParserLEFT_PAREN {
        return false
    }
    return true
}

func (p *PlSqlParserBase) isNotStartOfJoin() bool {
    stream := p.GetTokenStream().(*antlr.CommonTokenStream)
    lt1 := stream.LT(1)
    if lt1.GetTokenType() == PlSqlParserJOIN ||
       lt1.GetTokenType() == PlSqlParserINNER ||
       lt1.GetTokenType() == PlSqlParserCROSS ||
       lt1.GetTokenType() == PlSqlParserNATURAL ||
       lt1.GetTokenType() == PlSqlParserPARTITION ||
       lt1.GetTokenType() == PlSqlParserFULL ||
       lt1.GetTokenType() == PlSqlParserLEFT ||
       lt1.GetTokenType() == PlSqlParserRIGHT ||
       lt1.GetTokenType() == PlSqlParserOUTER {
        return false
    }
    return true
}

func (p *PlSqlParserBase) isNotBulkCollect() bool {
    stream := p.GetTokenStream().(*antlr.CommonTokenStream)
    lt1 := stream.LT(1)
    lt2 := stream.LT(2)
    return lt1.GetTokenType() != PlSqlParserBULK || lt2.GetTokenType() != PlSqlParserCOLLECT
}

// isProtectedStandardExceptionInit is a stateless check for a quoted
// EXCEPTION_INIT code in a SYS.STANDARD package specification declaration.
func (p *PlSqlParserBase) isProtectedStandardExceptionInit() bool {
    return p.isProtectedStandardSpecPragma()
}

func (p *PlSqlParserBase) isProtectedStandardSpecPragma() bool {
    return p.isProtectedStandardSpec(PlSqlParserRULE_pragma_declaration)
}

func (p *PlSqlParserBase) isProtectedStandardSpecRoutine() bool {
    return p.isProtectedStandardSpec(PlSqlParserRULE_function_spec) ||
        p.isProtectedStandardSpec(PlSqlParserRULE_procedure_spec)
}

func (p *PlSqlParserBase) isProtectedStandardOperatorName() bool {
    if !p.isProtectedStandardSpecRoutine() && !p.isProtectedStandardSpecPragma() {
        return false
    }
    token := p.GetTokenStream().LT(1)
    return token != nil && p.isStandardOperatorName(token.GetText())
}

func (p *PlSqlParserBase) isProtectedStandardInterfaceName() bool {
    if !p.isProtectedStandardSpecPragma() {
        return false
    }
    token := p.GetTokenStream().LT(1)
    if token == nil {
        return false
    }
    text := token.GetText()
    return p.isStandardOperatorName(text) || p.isStandardInterfaceKeyword(text)
}

func (p *PlSqlParserBase) isProtectedSysOpaqueType() bool {
    ctx := p.GetParserRuleContext()
    if ctx == nil || ctx.GetRuleIndex() != PlSqlParserRULE_opaque_type_def {
        return false
    }
    definition, ok := ctx.GetParent().(antlr.ParserRuleContext)
    if !ok || definition.GetRuleIndex() != PlSqlParserRULE_type_definition {
        return false
    }
    spec, ok := definition.GetParent().(antlr.ParserRuleContext)
    if !ok || spec.GetRuleIndex() != PlSqlParserRULE_create_type_spec {
        return false
    }
    if p._trustedSysTypeOwner != "SYS" || p._trustedSysTypeName == "" {
        return false
    }
    start := definition.GetStart()
    if start == nil {
        return false
    }
    stream := p.GetTokenStream()
    limit := stream.Index()
    first := p.nextDefaultTokenIndex(start.GetTokenIndex(), limit)
    if first < 0 {
        return false
    }
    afterFirst := p.nextDefaultTokenIndex(first+1, limit)
    sourceOwner := ""
    hasOwner := false
    nameIndex := first
    if afterFirst >= 0 && stream.Get(afterFirst).GetTokenType() == PlSqlParserPERIOD {
        second := p.nextDefaultTokenIndex(afterFirst+1, limit)
        if second < 0 {
            return false
        }
        sourceOwner = stream.Get(first).GetText()
        hasOwner = true
        nameIndex = second
        afterSecond := p.nextDefaultTokenIndex(second+1, limit)
        if afterSecond >= 0 && stream.Get(afterSecond).GetTokenType() == PlSqlParserPERIOD {
            return false
        }
    }
    if hasOwner && !p.isOracleName(sourceOwner, "SYS") {
        return false
    }
    return p.isOracleCatalogName(stream.Get(nameIndex).GetText(), p._trustedSysTypeName)
}

func (p *PlSqlParserBase) isProtectedStandardCollectionParameter() bool {
    ctx := p.GetParserRuleContext()
    if ctx == nil || ctx.GetRuleIndex() != PlSqlParserRULE_parameter_name {
        return false
    }
    parent := ctx.GetParent()
    formal := false
    for parent != nil {
        pc, ok := parent.(antlr.ParserRuleContext)
        if !ok {
            return false
        }
        switch pc.GetRuleIndex() {
        case PlSqlParserRULE_parameter:
            formal = true
            parent = pc.GetParent()
            continue
        case PlSqlParserRULE_conditional_parameter_spec,
            PlSqlParserRULE_conditional_parameter_parameter_list_tail,
            PlSqlParserRULE_conditional_parameter_function_spec_tail,
            PlSqlParserRULE_conditional_parameter_procedure_spec_tail,
            PlSqlParserRULE_conditional_parameter_function_spec_tail_directive,
            PlSqlParserRULE_conditional_parameter_procedure_spec_tail_directive:
            if pc.GetRuleIndex() == PlSqlParserRULE_conditional_parameter_spec {
                formal = true
            }
            parent = pc.GetParent()
            continue
        case PlSqlParserRULE_function_spec, PlSqlParserRULE_procedure_spec:
            return formal && p.isInsideProtectedStandardSpec(pc)
        default:
            return false
        }
    }
    return false
}

func (p *PlSqlParserBase) isProtectedStandardSpec(expectedRule int) bool {
    ctx := p.GetParserRuleContext()
    if ctx == nil || ctx.GetRuleIndex() != expectedRule {
        return false
    }
    return p.isInsideProtectedStandardSpec(ctx)
}

func (p *PlSqlParserBase) isInsideProtectedStandardSpec(ctx antlr.ParserRuleContext) bool {
    child := ctx
    parent := ctx.GetParent()
    for parent != nil {
        pc, ok := parent.(antlr.ParserRuleContext)
        if !ok {
            return false
        }
        switch pc.GetRuleIndex() {
        case PlSqlParserRULE_package_obj_spec,
            PlSqlParserRULE_package_spec_selection_directive_body,
            PlSqlParserRULE_package_spec_selection_directive:
            child = pc
            parent = pc.GetParent()
            continue
        case PlSqlParserRULE_create_package:
            return child.GetRuleIndex() == PlSqlParserRULE_package_obj_spec &&
                p.isSysStandardCreatePackage(pc)
        default:
            return false
        }
    }
    return false
}

func (p *PlSqlParserBase) isSysStandardCreatePackage(createPackage antlr.ParserRuleContext) bool {
    start := createPackage.GetStart()
    if start == nil {
        return false
    }
    limit := p.GetTokenStream().Index()
    packageIndex := -1
    for i := p.nextDefaultTokenIndex(start.GetTokenIndex(), limit); i >= 0; i = p.nextDefaultTokenIndex(i+1, limit) {
        if p.GetTokenStream().Get(i).GetTokenType() == PlSqlParserPACKAGE {
            packageIndex = i
            break
        }
    }
    if packageIndex < 0 {
        return false
    }
    nameIndex := p.nextDefaultTokenIndex(packageIndex+1, limit)
    if nameIndex < 0 {
        return false
    }
    if p.GetTokenStream().Get(nameIndex).GetTokenType() == PlSqlParserIF {
        nameIndex = p.nextDefaultTokenIndex(nameIndex+1, limit)
        if nameIndex >= 0 && p.GetTokenStream().Get(nameIndex).GetTokenType() == PlSqlParserNOT {
            nameIndex = p.nextDefaultTokenIndex(nameIndex+1, limit)
        }
        if nameIndex >= 0 && p.GetTokenStream().Get(nameIndex).GetTokenType() == PlSqlParserEXISTS {
            nameIndex = p.nextDefaultTokenIndex(nameIndex+1, limit)
        }
    }
    if nameIndex < 0 {
        return false
    }
    nextIndex := p.nextDefaultTokenIndex(nameIndex+1, limit)
    if nextIndex < 0 {
        return false
    }
    name := p.GetTokenStream().Get(nameIndex)
    if p.GetTokenStream().Get(nextIndex).GetTokenType() == PlSqlParserPERIOD {
        packageNameIndex := p.nextDefaultTokenIndex(nextIndex+1, limit)
        if packageNameIndex < 0 {
            return false
        }
        return p.isOracleName(name.GetText(), "SYS") &&
            p.isOracleName(p.GetTokenStream().Get(packageNameIndex).GetText(), "STANDARD")
    }
    return p._trustedStandardSpecOwner == "SYS" &&
        p.isOracleName(name.GetText(), "STANDARD")
}

func (p *PlSqlParserBase) isStandardOperatorName(text string) bool {
    if len(text) < 3 {
        return false
    }
    if text[0] != '\'' || text[len(text)-1] != '\'' {
        return false
    }
    inner := text[1 : len(text)-1]
    _, ok := standardOperatorNames[inner]
    return ok
}

func (p *PlSqlParserBase) isStandardInterfaceKeyword(text string) bool {
    if len(text) < 3 {
        return false
    }
    if text[0] != '\'' || text[len(text)-1] != '\'' {
        return false
    }
    inner := text[1 : len(text)-1]
    _, ok := standardInterfaceKeywords[inner]
    return ok
}

// nextDefaultTokenIndex returns the next default-channel token index before
// limit, or -1 when the header is exhausted.
func (p *PlSqlParserBase) nextDefaultTokenIndex(from, limit int) int {
    for i := from; i < limit; i++ {
        token := p.GetTokenStream().Get(i)
        if token.GetTokenType() == antlr.TokenEOF {
            return -1
        }
        if token.GetChannel() == antlr.TokenDefaultChannel {
            return i
        }
    }
    return -1
}

// isOracleCatalogName folds unquoted names; delimited names are decoded exactly.
func (p *PlSqlParserBase) isOracleCatalogName(text, canonicalName string) bool {
    if canonicalName == "" {
        return false
    }
    if len(text) >= 2 && text[0] == '"' && text[len(text)-1] == '"' {
        return strings.ReplaceAll(text[1:len(text)-1], "\"\"", "\"") == canonicalName
    }
    return strings.ToUpper(text) == canonicalName
}

// isOracleName folds unquoted identifiers to upper case, quoted identifiers do not.
func (p *PlSqlParserBase) isOracleName(text, expected string) bool {
    if len(text) >= 2 && text[0] == '"' && text[len(text)-1] == '"' {
        return text[1:len(text)-1] == expected
    }
    return strings.ToUpper(text) == expected
}

// isPlsqlCharacterLength is true for a symbolic character length bound in a
// scalar PL/SQL declaration: precision_part -> datatype -> type_spec ->
// declaration rule. SQL type definitions, CAST/table expressions,
// non-character datatypes and other contexts stay restricted to the legacy
// literal precision_part form.
func (p *PlSqlParserBase) isPlsqlCharacterLength() bool {
    ctx := p.GetParserRuleContext()
    if ctx == nil {
        return false
    }
    rule := ctx.GetRuleIndex()
    var datatype antlr.ParserRuleContext
    if rule == PlSqlParserRULE_precision_part {
        datatype, _ = ctx.GetParent().(antlr.ParserRuleContext)
    } else if rule == PlSqlParserRULE_datatype {
        datatype = ctx
    } else {
        return false
    }
    if datatype == nil || datatype.GetRuleIndex() != PlSqlParserRULE_datatype {
        return false
    }
    typeSpec, ok := datatype.GetParent().(antlr.ParserRuleContext)
    if !ok || typeSpec == nil || typeSpec.GetRuleIndex() != PlSqlParserRULE_type_spec {
        return false
    }
    start := datatype.GetStart()
    previous := p.GetTokenStream().LT(-1)
    if start == nil || previous == nil || previous.GetTokenType() == antlr.TokenEOF ||
        !isPlsqlCharacterType(start.GetText()) ||
        !isPlsqlCharacterTypeTail(previous.GetText()) {
        return false
    }
    owner, ok := typeSpec.GetParent().(antlr.ParserRuleContext)
    if !ok || owner == nil {
        return false
    }
    switch owner.GetRuleIndex() {
    case PlSqlParserRULE_variable_declaration,
        PlSqlParserRULE_subtype_declaration,
        PlSqlParserRULE_parameter,
        PlSqlParserRULE_conditional_parameter_spec,
        PlSqlParserRULE_cursor_declaration,
        PlSqlParserRULE_parameter_spec,
        PlSqlParserRULE_create_function_body,
        PlSqlParserRULE_function_spec,
        PlSqlParserRULE_function_body,
        PlSqlParserRULE_conditional_parameter_function_tail,
        PlSqlParserRULE_conditional_parameter_function_spec_tail:
        return true
    case PlSqlParserRULE_field_spec:
        return hasParentRule(owner,
            PlSqlParserRULE_record_type_def,
            PlSqlParserRULE_type_declaration)
    case PlSqlParserRULE_ref_cursor_type_def,
        PlSqlParserRULE_table_type_def,
        PlSqlParserRULE_varray_type_def:
        return hasParentRule(owner, PlSqlParserRULE_type_declaration)
    case PlSqlParserRULE_table_indexed_by_part:
        return hasParentRule(owner,
            PlSqlParserRULE_table_type_def,
            PlSqlParserRULE_type_declaration)
    default:
        return false
    }
}

func hasParentRule(ctx antlr.ParserRuleContext, rules ...int) bool {
    parent, ok := ctx.GetParent().(antlr.ParserRuleContext)
    if !ok || parent == nil {
        return false
    }
    for _, rule := range rules {
        if parent == nil || parent.GetRuleIndex() != rule {
            return false
        }
        parent, ok = parent.GetParent().(antlr.ParserRuleContext)
        if !ok {
            parent = nil
        }
    }
    return true
}

func isPlsqlCharacterType(text string) bool {
    switch strings.ToUpper(text) {
    case "VARCHAR2", "VARCHAR", "CHAR", "CHARACTER",
        "NCHAR", "NVARCHAR2", "STRING", "NATIONAL":
        return true
    default:
        return false
    }
}

func isPlsqlCharacterTypeTail(text string) bool {
    switch strings.ToUpper(text) {
    case "VARCHAR2", "VARCHAR", "CHAR", "CHARACTER",
        "NCHAR", "NVARCHAR2", "STRING", "NATIONAL", "VARYING":
        return true
    default:
        return false
    }
}

// isQuotedNegativeInteger accepts only a quoted ASCII negative integer literal.
func (p *PlSqlParserBase) isQuotedNegativeInteger() bool {
    token := p.GetTokenStream().LT(1)
    if token == nil {
        return false
    }
    text := token.GetText()
    if len(text) < 4 {
        return false
    }
    if text[0] != '\'' || text[1] != '-' || text[len(text)-1] != '\'' {
        return false
    }
    firstDigit := 2
    end := len(text) - 1
    for i := firstDigit; i < end; i++ {
        if text[i] < '0' || text[i] > '9' {
            return false
        }
    }
    return end > firstDigit
}

// isNamedIdentifierArgument reports whether the input starts with a simple
// identifier named argument.
func (p *PlSqlParserBase) isNamedIdentifierArgument() bool {
    stream := p.GetTokenStream().(*antlr.CommonTokenStream)
    first := stream.LT(1)
    if first == nil {
        return false
    }
    typ := first.GetTokenType()
    if typ == PlSqlParserINTRODUCER || typ == PlSqlParserNULL_ ||
        typ == PlSqlParserDEFAULT {
        return false
    }
    second := stream.LT(2)
    third := stream.LT(3)
    if second == nil || third == nil ||
        second.GetTokenType() != PlSqlParserEQUALS_OP ||
        third.GetTokenType() != PlSqlParserGREATER_THAN_OP {
        return false
    }
    text := first.GetText()
    if len(text) == 0 {
        return false
    }
    if text[0] == '"' {
        return len(text) >= 2 && text[len(text)-1] == '"'
    }
    isAlpha := func(c byte) bool {
        return (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z')
    }
    if !isAlpha(text[0]) {
        return false
    }
    for i := 1; i < len(text); i++ {
        c := text[i]
        if !(isAlpha(c) || (c >= '0' && c <= '9') || c == '_' || c == '$' || c == '#') {
            return false
        }
    }
    return true
}

func (p *PlSqlParserBase) isCallDotContinuation() bool {
    if p._predictionPredicatesDisabled {
        return true
    }
    stream := p.GetTokenStream().(*antlr.CommonTokenStream)
    if stream.LA(1) != PlSqlParserPERIOD {
        return true
    }
    if stream.LA(2) == PlSqlParserINTRODUCER {
        return true
    }
    if prev := stream.LT(-1); prev != nil && prev.GetTokenType() == PlSqlParserRIGHT_PAREN {
        return true
    }
    for pos := -2; pos >= -64; pos-- {
        token := stream.LT(pos)
        if token == nil || token.GetTokenType() == antlr.TokenEOF {
            return false
        }
        typ := token.GetTokenType()
        if typ == PlSqlParserAT_SIGN {
            return true
        }
        if typ == PlSqlParserSEMICOLON || typ == PlSqlParserLEFT_PAREN ||
            typ == PlSqlParserRIGHT_PAREN || typ == PlSqlParserCOMMA ||
            typ == PlSqlParserCALL || typ == PlSqlParserBEGIN ||
            typ == PlSqlParserEND {
            return false
        }
    }
    return false
}

// isFunctionArgumentsDone reports that no further function-argument group starts.

// isFunctionArgumentsDone reports that no further function-argument group starts.
func (p *PlSqlParserBase) isFunctionArgumentsDone() bool {
    if p._predictionPredicatesDisabled {
        return true
    }
    stream := p.GetTokenStream().(*antlr.CommonTokenStream)
    if stream.LA(1) != PlSqlParserLEFT_PAREN {
        return true
    }
    if stream.LA(2) == PlSqlParserPLUS_SIGN &&
        stream.LA(3) == PlSqlParserRIGHT_PAREN {
        return true
    }
    next := stream.LA(2)
    return next == PlSqlParserSELECT || next == PlSqlParserWITH
}

// isGeneralElementDottedChainDone reports whether no dotted segment continues.
func (p *PlSqlParserBase) isGeneralElementDottedChainDone() bool {
    if p._predictionPredicatesDisabled {
        return true
    }
    stream := p.GetTokenStream().(*antlr.CommonTokenStream)
    if stream.LA(1) != PlSqlParserPERIOD {
        return true
    }
    next := stream.LT(2)
    if next == nil {
        return true
    }
    if p.isCollectionMethodName(next.GetTokenType()) &&
        p.isDirectCollectionMethodCallExpression() {
        return true
    }
    text := next.GetText()
    quoted := len(text) >= 2 && text[0] == '"' && text[len(text)-1] == '"'
    if quoted {
        return false
    }
    if len(text) == 0 {
        return true
    }
    isAlpha := func(c byte) bool {
        return (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z')
    }
    if text[0] != '_' && !isAlpha(text[0]) {
        return true
    }
    for i := 1; i < len(text); i++ {
        c := text[i]
        if !(isAlpha(c) || (c >= '0' && c <= '9') || c == '_' || c == '$' || c == '#') {
            return true
        }
    }
    return false
}

// isStandardFunctionCall reports a simple call shape consumed by standard_function.
func (p *PlSqlParserBase) skipBalancedTokens(index, open, close int) int {
    stream := p.GetTokenStream().(*antlr.CommonTokenStream)
    depth := 0
    for i, guard := index, 0; guard < 10000; i, guard = i+1, guard+1 {
        token := stream.LT(i)
        if token == nil || token.GetTokenType() == antlr.TokenEOF {
            return -1
        }
        if token.GetTokenType() == open {
            depth++
        } else if token.GetTokenType() == close {
            depth--
            if depth == 0 {
                return i + 1
            }
        }
    }
    return -1
}

func (p *PlSqlParserBase) standardFunctionSuffixAllowed(pos int) bool {
    stream := p.GetTokenStream().(*antlr.CommonTokenStream)
    token := stream.LT(pos)
    if token == nil || token.GetTokenType() == antlr.TokenEOF {
        return true
    }
    if token.GetTokenType() == PlSqlParserLEFT_BRACKET {
        after := p.skipBalancedTokens(pos, PlSqlParserLEFT_BRACKET, PlSqlParserRIGHT_BRACKET)
        if after < 0 {
            return false
        }
        following := stream.LT(after)
        if following == nil || following.GetTokenType() == antlr.TokenEOF {
            return true
        }
        ft := following.GetTokenType()
        return ft != PlSqlParserPERIOD && ft != PlSqlParserLEFT_PAREN &&
            ft != PlSqlParserLEFT_BRACKET
    }
    return token.GetTokenType() != PlSqlParserPERIOD &&
        token.GetTokenType() != PlSqlParserLEFT_PAREN
}

func (p *PlSqlParserBase) isStandardFunctionCall() bool {
    stream := p.GetTokenStream().(*antlr.CommonTokenStream)
    first := stream.LT(1)
    if first == nil {
        return false
    }
    text := first.GetText()
    if len(text) == 0 {
        return false
    }
    isAlpha := func(c byte) bool {
        return (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z')
    }
    if !isAlpha(text[0]) {
        return false
    }
    for j := 1; j < len(text); j++ {
        c := text[j]
        if !(isAlpha(c) || (c >= '0' && c <= '9') || c == '_' || c == '$' || c == '#') {
            return false
        }
    }
    if stream.LA(2) != PlSqlParserLEFT_PAREN {
        return false
    }
    pos := p.skipBalancedTokens(2, PlSqlParserLEFT_PAREN, PlSqlParserRIGHT_PAREN)
    if pos < 0 {
        return false
    }
    if stream.LA(pos) == PlSqlParserKEEP && stream.LA(pos+1) == PlSqlParserLEFT_PAREN {
        pos = p.skipBalancedTokens(pos+1, PlSqlParserLEFT_PAREN, PlSqlParserRIGHT_PAREN)
        if pos < 0 {
            return false
        }
    }
    next := stream.LT(pos)
    if next == nil {
        return false
    }
    nextType := next.GetTokenType()
    if nextType == PlSqlParserPERIOD {
        after := stream.LT(pos + 1)
        if after == nil {
            return false
        }
        afterType := after.GetTokenType()
        if p.isCollectionMethodName(afterType) && p.isDirectCollectionMethodCallExpression() {
            return true
        }
        if afterType == PlSqlParserCOUNT || afterType == PlSqlParserFIRST ||
            afterType == PlSqlParserLAST || afterType == PlSqlParserLIMIT {
            return p.standardFunctionSuffixAllowed(pos + 2)
        }
        if afterType == PlSqlParserEXISTS || afterType == PlSqlParserNEXT ||
            afterType == PlSqlParserPRIOR {
            if stream.LA(pos+2) != PlSqlParserLEFT_PAREN {
                return false
            }
            afterMethod := p.skipBalancedTokens(pos+2, PlSqlParserLEFT_PAREN, PlSqlParserRIGHT_PAREN)
            if afterMethod < 0 {
                return false
            }
            return p.standardFunctionSuffixAllowed(afterMethod)
        }
        return false
    }
    if nextType == PlSqlParserLEFT_PAREN {
        return false
    }
    return p.standardFunctionSuffixAllowed(pos)
}

func (p *PlSqlParserBase) isNotStandardFunctionCall() bool {
    if p._predictionPredicatesDisabled {
        return true
    }
    return !p.isStandardFunctionCall()
}

func (p *PlSqlParserBase) looksLikeSimpleCallStart() bool {
    stream := p.GetTokenStream().(*antlr.CommonTokenStream)
    first := stream.LT(1)
    if first == nil {
        return false
    }
    text := first.GetText()
    if len(text) == 0 || !((text[0] >= 'A' && text[0] <= 'Z') || (text[0] >= 'a' && text[0] <= 'z')) {
        return false
    }
    for i := 1; i < len(text); i++ {
        c := text[i]
        if !((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') ||
            (c >= '0' && c <= '9') || c == '_' || c == '$' || c == '#') {
            return false
        }
    }
    return stream.LA(2) == PlSqlParserLEFT_PAREN
}

func (p *PlSqlParserBase) isStandardFunctionAllowed() bool {
    if p._predictionPredicatesDisabled {
        return true
    }
    if !p.looksLikeSimpleCallStart() {
        return true
    }
    stream := p.GetTokenStream().(*antlr.CommonTokenStream)
    first := stream.LT(1)
    if first != nil && (first.GetTokenType() == PlSqlParserREGULAR_ID ||
        len(first.GetText()) == 1) {
        return p.isStandardFunctionCall()
    }
    return true
}

func isQuotedStringText(text string) bool {
    if len(text) == 0 {
        return false
    }
    if text[0] == '\'' {
        return true
    }
    return len(text) >= 2 && (text[0] == 'N' || text[0] == 'n') && text[1] == '\''
}

func (p *PlSqlParserBase) isSimpleExpressionToken(token antlr.Token) bool {
    if token == nil {
        return false
    }
    t := token.GetTokenType()
    switch t {
    case PlSqlParserUNSIGNED_INTEGER, PlSqlParserAPPROXIMATE_NUM_LIT,
        PlSqlParserCHAR_STRING, PlSqlParserNATIONAL_CHAR_STRING_LIT,
        PlSqlParserNULL_, PlSqlParserTRUE, PlSqlParserFALSE,
        PlSqlParserDBTIMEZONE, PlSqlParserSESSIONTIMEZONE,
        PlSqlParserMINVALUE, PlSqlParserMAXVALUE, PlSqlParserDEFAULT,
        PlSqlParserBINDVAR, PlSqlParserDELIMITED_ID:
        return true
    }
    text := token.GetText()
    if len(text) == 0 {
        return false
    }
    isAlpha := func(c byte) bool {
        return (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z')
    }
    if !isAlpha(text[0]) {
        return false
    }
    for i := 1; i < len(text); i++ {
        c := text[i]
        if !(isAlpha(c) || (c >= '0' && c <= '9') || c == '_' || c == '$' || c == '#') {
            return false
        }
    }
    return true
}

func (p *PlSqlParserBase) isNotStringFunctionCall() bool {
    if p._predictionPredicatesDisabled {
        return true
    }
    stream := p.GetTokenStream().(*antlr.CommonTokenStream)
    first := stream.LT(1)
    if first == nil {
        return true
    }
    name := strings.ToUpper(first.GetText())
    if name != "SUBSTR" && name != "TO_CHAR" && name != "DECODE" && name != "CHR" &&
        name != "NVL" && name != "TRIM" && name != "TO_DATE" {
        return true
    }
    if stream.LA(2) != PlSqlParserLEFT_PAREN {
        return true
    }
    type span struct{ start, end int }
    var args []span
    start := 3
    for i, guard := 3, 0; guard < 10000; i, guard = i+1, guard+1 {
        token := stream.LT(i)
        if token == nil || token.GetTokenType() == antlr.TokenEOF {
            return true
        }
        tt := token.GetTokenType()
        if tt == PlSqlParserLEFT_PAREN || tt == PlSqlParserLEFT_BRACKET ||
            tt == PlSqlParserRIGHT_BRACKET {
            return true
        }
        if tt == PlSqlParserRIGHT_PAREN {
            if i > start {
                args = append(args, span{start, i - 1})
            }
            break
        }
        if tt == PlSqlParserCOMMA {
            if i > start {
                args = append(args, span{start, i - 1})
            }
            start = i + 1
        }
    }
    if len(args) == 0 {
        return true
    }
    if name == "CHR" {
        if len(args) != 1 {
            return true
        }
        sp := args[0]
        if sp.end-sp.start != 2 {
            return true
        }
        expr := stream.LT(sp.start)
        usingTok := stream.LT(sp.start + 1)
        nchar := stream.LT(sp.start + 2)
        if expr == nil || usingTok == nil || nchar == nil {
            return true
        }
        if !p.isSimpleExpressionToken(expr) ||
            usingTok.GetTokenType() != PlSqlParserUSING ||
            nchar.GetTokenType() != PlSqlParserNCHAR_CS {
            return true
        }
        return false
    }
    if name == "TO_CHAR" || name == "TO_DATE" {
        if len(args) > 3 {
            return true
        }
        for a := 0; a < len(args); a++ {
            sp := args[a]
            if sp.start != sp.end {
                return true
            }
            tok := stream.LT(sp.start)
            if tok == nil {
                return true
            }
            if a == 0 {
                if !p.isSimpleExpressionToken(tok) {
                    return true
                }
            } else if tok.GetTokenType() != PlSqlParserCHAR_STRING &&
                tok.GetTokenType() != PlSqlParserNATIONAL_CHAR_STRING_LIT {
                return true
            }
        }
        return false
    }
    if name == "NVL" && len(args) != 2 {
        return true
    }
    if name == "SUBSTR" && len(args) != 2 && len(args) != 3 {
        return true
    }
    if name == "TRIM" && len(args) != 1 {
        return true
    }
    for _, sp := range args {
        if sp.start != sp.end {
            return true
        }
        tok := stream.LT(sp.start)
        if tok == nil || !p.isSimpleExpressionToken(tok) {
            return true
        }
    }
    return false
}

func (p *PlSqlParserBase) isBindVariableStart() bool {
    if p._predictionPredicatesDisabled {
        return true
    }
    stream := p.GetTokenStream().(*antlr.CommonTokenStream)
    typ := stream.LA(1)
    if typ == PlSqlParserBINDVAR || typ == PlSqlParserCOLON {
        return true
    }
    pos := 1
    for pos <= 64 {
        token := stream.LT(pos)
        if token == nil || token.GetTokenType() == antlr.TokenEOF ||
            token.GetTokenType() == PlSqlParserLOOP ||
            token.GetTokenType() == PlSqlParserSEMICOLON {
            return false
        }
        if token.GetTokenType() == PlSqlParserIN {
            after := stream.LA(pos + 1)
            if after == PlSqlParserBINDVAR || after == PlSqlParserCOLON {
                return true
            }
            if after == PlSqlParserLEFT_PAREN {
                depth := 1
                orderClauses := 0
                offsetClauses := 0
                fetchClauses := 0
                for i, guard := pos+2, 0; guard < 10000; i, guard = i+1, guard+1 {
                    inner := stream.LT(i)
                    if inner == nil || inner.GetTokenType() == antlr.TokenEOF {
                        return false
                    }
                    it := inner.GetTokenType()
                    if it == PlSqlParserLEFT_PAREN {
                        depth++
                    } else if it == PlSqlParserRIGHT_PAREN {
                        depth--
                        if depth == 0 {
                            return false
                        }
                    } else if depth == 1 {
                        if it == PlSqlParserFOR && stream.LA(i+1) == PlSqlParserUPDATE {
                            return true
                        }
                        if it == PlSqlParserORDER && stream.LA(i+1) == PlSqlParserBY {
                            orderClauses++
                            if orderClauses > 1 || offsetClauses > 0 || fetchClauses > 0 {
                                return true
                            }
                        } else if it == PlSqlParserOFFSET {
                            offsetClauses++
                            if offsetClauses > 1 || fetchClauses > 0 {
                                return true
                            }
                        } else if it == PlSqlParserFETCH &&
                            (stream.LA(i+1) == PlSqlParserAPPROXIMATE ||
                                stream.LA(i+1) == PlSqlParserAPPROX ||
                                stream.LA(i+1) == PlSqlParserEXACT ||
                                stream.LA(i+1) == PlSqlParserFIRST ||
                                stream.LA(i+1) == PlSqlParserNEXT) {
                            fetchClauses++
                            if fetchClauses > 1 {
                                return true
                            }
                        }
                    }
                }
            }
            return false
        }
        pos++
    }
    return false
}

func (p *PlSqlParserBase) isCursorLoopExpressionNeeded() bool {
    if p._predictionPredicatesDisabled {
        return true
    }
    stream := p.GetTokenStream().(*antlr.CommonTokenStream)
    pos := 1
    for {
        token := stream.LT(pos)
        if token == nil || token.GetTokenType() == antlr.TokenEOF {
            return true
        }
        text := strings.ToUpper(token.GetText())
        if text == "IN" {
            break
        }
        if text == "LOOP" || text == ";" {
            return true
        }
        pos++
        if pos > 64 {
            return true
        }
    }
    depth := 0
    for i, guard := pos+1, 0; guard < 10000; i, guard = i+1, guard+1 {
        token := stream.LT(i)
        if token == nil || token.GetTokenType() == antlr.TokenEOF {
            return true
        }
        text := token.GetText()
        if text == "(" || text == "[" {
            depth++
            continue
        }
        if text == ")" || text == "]" {
            depth--
            continue
        }
        if depth != 0 {
            continue
        }
        upper := strings.ToUpper(text)
        if upper == "LOOP" {
            return false
        }
        switch upper {
        case "AND", "OR", "NOT", "MULTISET", "MEMBER", "SUBMULTISET", "IN",
            "BETWEEN", "LIKE", "LIKEC", "LIKE2", "LIKE4", "IS", "CURSOR",
            "=", "!=", "<>", "<", ">", "<=", ">=", "!", "^", "<->", "<=>", "<#>":
            return true
        }
    }
    return true
}

func (p *PlSqlParserBase) isTableFunctionShape() bool {
    stream := p.GetTokenStream().(*antlr.CommonTokenStream)
    first := stream.LT(1)
    if first == nil {
        return false
    }
    firstText := first.GetText()
    if strings.ToUpper(firstText) == "XMLTABLE" {
        return false
    }
    firstQuoted := len(firstText) >= 2 && firstText[0] == '"' && firstText[len(firstText)-1] == '"'
    if !firstQuoted {
        if len(firstText) == 0 {
            return false
        }
        c0 := firstText[0]
        if !((c0 >= 'A' && c0 <= 'Z') || (c0 >= 'a' && c0 <= 'z')) {
            return false
        }
        for j := 1; j < len(firstText); j++ {
            c := firstText[j]
            if !((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') ||
                (c >= '0' && c <= '9') || c == '_' || c == '$' || c == '#') {
                return false
            }
        }
    }
    second := stream.LT(2)
    if second != nil && second.GetText() == "(" {
        return true
    }
    if second != nil && second.GetText() == "." {
        after := stream.LT(3)
        if after == nil {
            return false
        }
        text := after.GetText()
        quoted := len(text) >= 2 && text[0] == '"' && text[len(text)-1] == '"'
        if !quoted {
            if len(text) == 0 {
                return false
            }
            isAlpha := func(c byte) bool {
                return (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z')
            }
            if text[0] != '_' && !isAlpha(text[0]) {
                return false
            }
            for j := 1; j < len(text); j++ {
                c := text[j]
                if !(isAlpha(c) || (c >= '0' && c <= '9') || c == '_' || c == '$' || c == '#') {
                    return false
                }
            }
        }
        fourth := stream.LT(4)
        return fourth != nil && fourth.GetText() == "("
    }
    return false
}

func (p *PlSqlParserBase) isNotTableFunctionShape() bool {
    if p._predictionPredicatesDisabled {
        return true
    }
    return !p.isTableFunctionShape()
}

func (p *PlSqlParserBase) isNotDatatypeFirst() bool {
    if p._predictionPredicatesDisabled {
        return true
    }
    stream := p.GetTokenStream().(*antlr.CommonTokenStream)
    first := stream.LT(1)
    if first == nil {
        return true
    }
    name := strings.ToUpper(first.GetText())
    names := map[string]struct{}{
        "BINARY_INTEGER": {}, "PLS_INTEGER": {}, "NATURAL": {}, "BINARY_FLOAT": {},
        "BINARY_DOUBLE": {}, "NATURALN": {}, "POSITIVE": {}, "POSITIVEN": {},
        "SIGNTYPE": {}, "SIMPLE_INTEGER": {}, "NVARCHAR2": {}, "DEC": {}, "INTEGER": {},
        "INT": {}, "NUMERIC": {}, "SMALLINT": {}, "NUMBER": {}, "DECIMAL": {}, "DOUBLE": {},
        "FLOAT": {}, "REAL": {}, "NCHAR": {}, "NATIONAL": {}, "LONG": {}, "CHAR": {},
        "CHARACTER": {}, "VARCHAR2": {}, "VARCHAR": {}, "STRING": {}, "RAW": {},
        "BOOLEAN": {}, "DATE": {}, "ROWID": {}, "UROWID": {}, "YEAR": {}, "MONTH": {},
        "DAY": {}, "HOUR": {}, "MINUTE": {}, "SECOND": {}, "SDO_GEOMETRY": {},
        "TIMEZONE_HOUR": {}, "TIMEZONE_MINUTE": {}, "TIMEZONE_REGION": {},
        "TIMEZONE_ABBR": {}, "TIME": {}, "TIMESTAMP": {},
        "TIMESTAMP_UNCONSTRAINED": {}, "TIMESTAMP_TZ_UNCONSTRAINED": {},
        "TIMESTAMP_LTZ_UNCONSTRAINED": {}, "YMINTERVAL_UNCONSTRAINED": {},
        "DSINTERVAL_UNCONSTRAINED": {}, "BFILE": {}, "BLOB": {}, "CLOB": {},
        "NCLOB": {}, "MLSLABEL": {}, "XMLTYPE": {}, "JSON": {}, "VECTOR": {},
        "INTERVAL": {}, "DOMAIN": {},
    }
    if _, ok := names[name]; !ok {
        return true
    }
    next := stream.LT(2)
    if next == nil {
        return true
    }
    nextText := next.GetText()
    if nextText == "." || strings.HasPrefix(nextText, "%") {
        return true
    }
    if name == "VECTOR" {
        return nextText != "("
    }
    if name == "INTERVAL" {
        upper := strings.ToUpper(nextText)
        return upper != "YEAR" && upper != "DAY"
    }
    if name == "DOMAIN" {
        quoted := len(nextText) >= 2 && nextText[0] == '"' && nextText[len(nextText)-1] == '"'
        if quoted {
            return false
        }
        if len(nextText) == 0 {
            return true
        }
        c0 := nextText[0]
        return !(c0 == '_' || (c0 >= 'A' && c0 <= 'Z') || (c0 >= 'a' && c0 <= 'z'))
    }
    if name == "NATIONAL" {
        upper := strings.ToUpper(nextText)
        return upper != "CHAR" && upper != "CHARACTER"
    }
    return false
}

func (p *PlSqlParserBase) isCollectionMethodName(typ int) bool {
    return typ == PlSqlParserDELETE || typ == PlSqlParserEXTEND || typ == PlSqlParserTRIM
}

func (p *PlSqlParserBase) isDirectCollectionMethodCallExpression() bool {
    ctx := p.GetParserRuleContext()
    for ctx != nil {
        if ctx.GetRuleIndex() == PlSqlParserRULE_expression {
            parent, ok := ctx.GetParent().(antlr.ParserRuleContext)
            return ok && parent.GetRuleIndex() == PlSqlParserRULE_collection_method_call
        }
        parent, ok := ctx.GetParent().(antlr.ParserRuleContext)
        if !ok {
            return false
        }
        ctx = parent
    }
    return false
}
