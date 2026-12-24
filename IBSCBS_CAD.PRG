/* MANUTENCAO PARCIAL DE REGRAS IBS/CBS - INCLUSAO APENAS HOMOLOGACAO.
   Consulta e inclusao com codigo manual; NAO altera nem exclui regras.
   Vinculos existentes e aliquotas nao sao modificados. Nao usar em producao. */
#include "inkey.ch"

FUNCTION IBSRegMenu(nModo)
LOCAL cTela, cGraf, cCor, nCursor, nRow, nCol, aPaint, aObjects
// Consulta e somente leitura. Inclusao continua restrita ao modo de teste;
// o indicador TESTE, sozinho, nao comprova que o banco e de homologacao.

nRow := Row()
nCol := Col()
cCor := SetColor()
nCursor := SetCursor(0)
cTela := SaveScreen(0,0,MaxRow(),MaxCol())
cGraf := Wvt_SaveScreen(0,0,MaxRow(),MaxCol())
aPaint := WvtSetBlocks({})
aObjects := WvtSetObjects({})
IF nModo == 1
   IBSRegLista()
ELSE
   IBSRegIncluir()
ENDIF
WvtSetBlocks(aPaint)
WvtSetObjects(aObjects)
SetColor(cCor)
SetCursor(nCursor)
DevPos(nRow,nCol)
RestScreen(0,0,MaxRow(),MaxCol(),cTela)
Wvt_RestScreen(0,0,MaxRow(),MaxCol(),cGraf)
RETURN ""

STATIC FUNCTION IBSRegLista()
LOCAL nArea := Select(), cSql, aRows := {}, aCodes := {}, aLinha
LOCAL nPos := 0, oErro, lOk := .t., cNome, cCst, cClass, nCodigo, nQt
LOCAL cAtivo, cSituacao, cTitulo, cTela, cCor, aPaint
IF Select("IBSCAD01") > 0
   msgbox1("Consulta de regras em uso. Feche e tente novamente.")
   RETURN ""
ENDIF
cSql := "SELECT FIRST 200 R.CODIGO,R.DESCRICAO,R.CST_IBSCBS,R.CCLASSTRIB, " + ;
        "R.ATIVO,(SELECT COUNT(*) FROM APCA00 P WHERE P.PCAIBSCBS=R.CODIGO) AS QTDPROD " + ;
        "FROM IBSCBS_REGRA R ORDER BY R.CODIGO"
TRY
   dbUseArea(.t.,"SQLMIX",cSql,"IBSCAD01")
   DO WHILE !IBSCAD01->(Eof())
      nCodigo := IBSCAD01->CODIGO
      cNome := ""
      cCst := ""
      cClass := ""
      cAtivo := "?"
      nQt := 0
      IF ValType(IBSCAD01->DESCRICAO) == "C"
         cNome := AllTrim(IBSCAD01->DESCRICAO)
      ENDIF
      IF ValType(IBSCAD01->CST_IBSCBS) == "C"
         cCst := AllTrim(IBSCAD01->CST_IBSCBS)
      ENDIF
      IF ValType(IBSCAD01->CCLASSTRIB) == "C"
         cClass := AllTrim(IBSCAD01->CCLASSTRIB)
      ENDIF
      IF ValType(IBSCAD01->ATIVO) == "C"
         cAtivo := Upper(AllTrim(IBSCAD01->ATIVO))
      ENDIF
      IF ValType(IBSCAD01->QTDPROD) == "N"
         nQt := IBSCAD01->QTDPROD
      ENDIF
      cSituacao := Left(cAtivo,1)
      aLinha := PadL(AllTrim(Str(nCodigo,10,0)),10) + " " + ;
                PadR(cCst,3) + " " + PadR(cClass,6) + " " + cSituacao + ;
                " " + PadL(AllTrim(Str(nQt,6,0)),6) + " " + Left(cNome,31)
      AAdd(aRows,PadR(aLinha,62))
      AAdd(aCodes,nCodigo)
      IBSCAD01->(dbSkip())
   ENDDO
CATCH oErro
   lOk := .f.
END
IF Select("IBSCAD01") > 0
   IBSCAD01->(dbCloseArea())
ENDIF
IF nArea > 0
   dbSelectArea(nArea)
ENDIF
IF !lOk
   msgbox1("Falha ao consultar regras IBS/CBS.")
   RETURN ""
ENDIF
IF Len(aRows) == 0
   msgbox1("Nenhuma regra IBS/CBS cadastrada.")
   RETURN ""
ENDIF
cTela := SaveScreen(3,5,10,74)
cCor := SetColor("N/W*,GR+/B*,,,GR+/B")
Wvt_DrawBoxRaised(5,7,8,69)
aPaint := WvtSetBlocks({})
cTitulo := "CODIGO     CST CLASSE AT  PRODS DESCRICAO (ATE 200)"
@ 04,07 SAY cTitulo
nPos := AChoice(5,7,8,69,aRows)
SetColor(cCor)
RestScreen(3,5,10,74,cTela)
WvtSetBlocks(aPaint)
IF nPos > 0 .and. nPos <= Len(aCodes)
   IBSRegDetalhe(aCodes[nPos])
ENDIF
RETURN ""

STATIC FUNCTION IBSRegDetalhe(nCodigo)
LOCAL nArea := Select(), cSql, oErro, lOk := .f., aTexto := {}
LOCAL cFim := "Sem fim", cDesc := "", cFonte := "", cObs := ""
IF Select("IBSCAD01") > 0
   RETURN ""
ENDIF
cSql := "SELECT CODIGO,DESCRICAO,CST_IBSCBS,CCLASSTRIB,RED_IBS,RED_CBS," + ;
        "DT_INICIO,DT_FIM,ATIVO,FONTE_LEGAL,OBSERVACAO FROM IBSCBS_REGRA WHERE CODIGO=" + ;
        AllTrim(Str(nCodigo,10,0))
TRY
   dbUseArea(.t.,"SQLMIX",cSql,"IBSCAD01")
   IF !IBSCAD01->(Eof())
      IF ValType(IBSCAD01->DESCRICAO) == "C"
         cDesc := AllTrim(IBSCAD01->DESCRICAO)
      ENDIF
      IF ValType(IBSCAD01->FONTE_LEGAL) == "C"
         cFonte := AllTrim(IBSCAD01->FONTE_LEGAL)
      ENDIF
      IF ValType(IBSCAD01->OBSERVACAO) == "C"
         cObs := AllTrim(IBSCAD01->OBSERVACAO)
      ENDIF
      IF ValType(IBSCAD01->DT_FIM) == "D" .and. !Empty(IBSCAD01->DT_FIM)
         cFim := DToC(IBSCAD01->DT_FIM)
      ENDIF
      AAdd(aTexto,"Regra " + AllTrim(Str(nCodigo,10,0)) + ": " + Left(cDesc,45))
      AAdd(aTexto,"CST " + AllTrim(IBSCAD01->CST_IBSCBS) + "  Classificacao " + ;
                    AllTrim(IBSCAD01->CCLASSTRIB) + "  Ativo " + AllTrim(IBSCAD01->ATIVO))
      AAdd(aTexto,"Vigencia: " + DToC(IBSCAD01->DT_INICIO) + " a " + cFim)
      IF ValType(IBSCAD01->RED_IBS) == "N" .and. ValType(IBSCAD01->RED_CBS) == "N"
         AAdd(aTexto,"Reducao IBS " + AllTrim(Str(IBSCAD01->RED_IBS,8,4)) + ;
                     "%  CBS " + AllTrim(Str(IBSCAD01->RED_CBS,8,4)) + "%")
      ELSE
         AAdd(aTexto,"Reducao IBS ou CBS nao informada.")
      ENDIF
      AAdd(aTexto,"Fonte: " + Left(cFonte,52))
      AAdd(aTexto,"Obs.: " + Left(cObs,53))
      lOk := .t.
   ENDIF
CATCH oErro
   lOk := .f.
END
IF Select("IBSCAD01") > 0
   IBSCAD01->(dbCloseArea())
ENDIF
IF nArea > 0
   dbSelectArea(nArea)
ENDIF
IF lOk
   msgbox1(aTexto)
ELSE
   msgbox1("Nao foi possivel consultar a regra.")
ENDIF
RETURN ""

STATIC FUNCTION IBSRegIncluir()
LOCAL nCodigo := 0, cDesc := Space(48), cCst := Space(3), cClass := Space(6)
LOCAL nRedI := 0, nRedC := 0, dIni := Date(), dFim := CToD("")
LOCAL cAtivo := "N", cFonte := Space(48), cObs := Space(48)
LOCAL cTela, cCor, aPaint, lSalvar, cErro := "", aCampos
cTela := SaveScreen(2,4,21,75)
cCor := SetColor("N/W*,GR+/B*,,,GR+/B")
aPaint := WvtSetBlocks({})
@ 03,05 CLEAR TO 20,74
@ 03,07 SAY "NOVA REGRA IBS/CBS - HOMOLOGACAO - CODIGO MANUAL"
@ 04,07 SAY "Nao altera regras existentes. Revise com responsavel fiscal."
@ 06,07 SAY "Codigo........:"
@ 07,07 SAY "Descricao.....:"
@ 08,07 SAY "CST...........:"
@ 09,07 SAY "Classificacao.:"
@ 10,07 SAY "Reducao IBS %.:"
@ 11,07 SAY "Reducao CBS %.:"
@ 12,07 SAY "Data inicio...:"
@ 13,07 SAY "Data fim......:"
@ 14,07 SAY "Ativo S/N.....:"
@ 15,07 SAY "Fonte legal...:"
@ 16,07 SAY "Observacao....:"
@ 18,07 SAY "Esc cancela. Nova regra nao altera produto automaticamente."
SetColor("N/W")
@ 06,24 GET nCodigo PICTURE "9999999999"
@ 07,24 GET cDesc PICTURE "@!"
@ 08,24 GET cCst PICTURE "@!"
@ 09,24 GET cClass PICTURE "@!"
@ 10,24 GET nRedI PICTURE "999.9999"
@ 11,24 GET nRedC PICTURE "999.9999"
@ 12,24 GET dIni
@ 13,24 GET dFim
@ 14,24 GET cAtivo PICTURE "@!"
@ 15,24 GET cFonte PICTURE "@!"
@ 16,24 GET cObs PICTURE "@!"
READ
lSalvar := LastKey() != 27
SetColor(cCor)
RestScreen(2,4,21,75,cTela)
WvtSetBlocks(aPaint)
IF !lSalvar
   RETURN ""
ENDIF
IF nCodigo <= 0 .or. nCodigo != Int(nCodigo) .or. nCodigo > 2147483647
   msgbox1("Codigo invalido. Use inteiro positivo ate 2147483647.")
   RETURN ""
ENDIF
IF Empty(AllTrim(cDesc)) .or. !IBSRegDigitos(cCst,3) .or. !IBSRegDigitos(cClass,6)
   msgbox1("Descricao, CST de 3 digitos e classificacao de 6 digitos sao obrigatorios.")
   RETURN ""
ENDIF
IF nRedI < 0 .or. nRedI > 100 .or. nRedC < 0 .or. nRedC > 100
   msgbox1("Percentuais de reducao devem estar entre 0 e 100.")
   RETURN ""
ENDIF
IF Empty(dIni) .or. (!Empty(dFim) .and. dFim < dIni) .or. !(cAtivo == "S" .or. cAtivo == "N")
   msgbox1("Confira vigencia e situacao ativa S ou N.")
   RETURN ""
ENDIF
IF !IBSRegConfirma()
   RETURN ""
ENDIF
aCampos := {nCodigo,AllTrim(cDesc),cCst,cClass,nRedI,nRedC,dIni,dFim,cAtivo,AllTrim(cFonte),AllTrim(cObs)}
cErro := IBSRegGravar(aCampos)
IF Empty(cErro)
   msgbox1({"Comando de inclusao confirmado pelo Firebird.", ;
            "Consulte a regra e os produtos vinculados.", ;
            "A classificacao deve ser revisada pelo fiscal."})
ELSE
   msgbox1({"Inclusao NAO confirmada.",Left(cErro,60), ;
            "Consulte a regra antes de tentar novamente."})
ENDIF
RETURN ""

STATIC FUNCTION IBSRegConfirma()
LOCAL aOp := {"NAO - VOLTAR SEM GRAVAR","SIM - INCLUIR REGRA EM HOMOLOGACAO"}
LOCAL scr, clr, aPaint, nOpc
scr := SaveScreen(7,15,13,65)
clr := SetColor("N/W*,GR+/B*,,,GR+/B")
Wvt_DrawBoxRaised(9,17,10,62)
aPaint := WvtSetBlocks({})
@ 08,17 SAY "Confirmar a inclusao desta regra de teste?"
nOpc := AChoice(9,17,10,62,aOp)
SetColor(clr)
RestScreen(7,15,13,65,scr)
WvtSetBlocks(aPaint)
RETURN nOpc == 2

STATIC FUNCTION IBSRegDigitos(cTexto,nTam)
LOCAL n
IF ValType(cTexto) != "C" .or. Len(cTexto) != nTam
   RETURN .f.
ENDIF
FOR n := 1 TO Len(cTexto)
   IF !(SubStr(cTexto,n,1) $ "0123456789")
      RETURN .f.
   ENDIF
NEXT
RETURN .t.

STATIC FUNCTION IBSRegCita(cTexto)
RETURN "'" + StrTran(cTexto,"'","''") + "'"

STATIC FUNCTION IBSRegData(dData)
LOCAL cDia := DToS(dData)
RETURN "DATE '" + Left(cDia,4) + "-" + SubStr(cDia,5,2) + "-" + Right(cDia,2) + "'"

STATIC FUNCTION IBSRegDecimal(nValor)
RETURN StrTran(AllTrim(Str(nValor,12,4)),",",".")

STATIC FUNCTION IBSRegGravar(a)
LOCAL cSql, t := NIL, nRet := 0, nCommit := 0, oErro
LOCAL cFim := "NULL", cFonte := "NULL", cObs := "NULL", cErro := ""
LOCAL lTrans := .f., lCommitIniciado := .f., oRollback
IF !Empty(a[8])
   cFim := IBSRegData(a[8])
ENDIF
IF !Empty(a[10])
   cFonte := IBSRegCita(a[10])
ENDIF
IF !Empty(a[11])
   cObs := IBSRegCita(a[11])
ENDIF
cSql := "INSERT INTO IBSCBS_REGRA (CODIGO,DESCRICAO,CST_IBSCBS,CCLASSTRIB," + ;
        "RED_IBS,RED_CBS,DT_INICIO,DT_FIM,ATIVO,FONTE_LEGAL,OBSERVACAO) VALUES (" + ;
        AllTrim(Str(a[1],10,0)) + "," + IBSRegCita(a[2]) + "," + IBSRegCita(a[3]) + "," + ;
        IBSRegCita(a[4]) + "," + IBSRegDecimal(a[5]) + "," + IBSRegDecimal(a[6]) + "," + ;
        IBSRegData(a[7]) + "," + cFim + "," + IBSRegCita(a[9]) + "," + cFonte + "," + cObs + ")"
TRY
   t := FBStartTransaction(db)
   IF ValType(t) == "N" .or. ValType(t) == "U"
      cErro := "Nao foi possivel iniciar transacao."
   ELSE
      lTrans := .t.
      nRet := FBExecute(db,cSql,,t)
      IF ValType(nRet) != "N" .or. nRet != 1
         cErro := "Insert nao confirmado; codigo pode ja existir."
         FBRollback(t)
         lTrans := .f.
      ELSE
         lCommitIniciado := .t.
         nCommit := FBCommit(t)
         IF ValType(nCommit) != "N" .or. nCommit != 1
            cErro := "Commit nao confirmado; resultado incerto."
         ENDIF
      ENDIF
   ENDIF
CATCH oErro
   cErro := "Erro SQL ou de conexao; resultado incerto."
   IF lTrans .and. !lCommitIniciado
      TRY
         FBRollback(t)
      CATCH oRollback
         cErro := "Erro na inclusao e no rollback; confira conexao."
      END
   ENDIF
END
RETURN cErro
