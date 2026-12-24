/* IBSSalvaRetrato - PROTOTIPO PARA HOMOLOGACAO EM BANCO ISOLADO.
   Grava cabecalho e itens antes da transmissao, com commits separados.
   Falha pode deixar retrato parcial; conferir antes de repetir.
   Nao muda ANFS00/01, nao transmite e nao restaura notas automaticamente.
   A chave ja existente causa erro; nunca sobrepoe retrato existente.
   Nao garante atomicidade da emissao, estoque ou financeiro. */
FUNCTION IBSSalvaRetrato(nEmp,nNum,cSer,dData,aMapa,aItens,aTotais)
   LOCAL t := NIL, nRet, cSql := '', cCab, cValores, cData
   LOCAL n, nQt := 0, a, nSeq, nMat, oErro, lTrans := .F.
   LOCAL cErro := ''
   IF ValType(nEmp) != 'N' .OR. ValType(nNum) != 'N' .OR. ;
      ValType(cSer) != 'C' .OR. ValType(dData) != 'D' .OR. ;
      ValType(aMapa) != 'A' .OR. ValType(aItens) != 'A' .OR. ;
      ValType(aTotais) != 'A'
      RETURN {.F., 'Parametros invalidos do retrato.'}
   ENDIF

altd()

   cSer := AllTrim(cSer)
   IF nEmp <= 0 .OR. nEmp != Int(nEmp) .OR. nNum <= 0 .OR. ;
      nNum != Int(nNum) .OR. Empty(cSer) .OR. Len(cSer) > 2 .OR. ;
      "'" $ cSer .OR. Empty(dData) .OR. Len(aMapa) != Len(aItens) .OR. ;
      Len(aTotais) < 7
      RETURN {.F., 'Identificacao, data ou itens invalidos do retrato.'}
   ENDIF
   IF !aTotais[1]
      RETURN {.F., 'Calculo IBS/CBS invalido.'}
   ENDIF
   FOR n := 1 TO Len(aItens)
      IF ValType(aItens[n]) != 'A'
         RETURN {.F., 'Estrutura de item invalida.'}
      ENDIF
      IF Len(aItens[n]) < 7
         RETURN {.F., 'Estrutura de item incompleta.'}
      ENDIF
      IF aItens[n][3] != 0
         IF ValType(aMapa[n]) != 'A'
            RETURN {.F., 'Item sem calculo no retrato.'}
         ENDIF
         a := aMapa[n]
         IF Len(a) < 18
            RETURN {.F., 'Calculo de item incompleto.'}
         ENDIF
         IF !a[1] .OR. ;
            !((a[3] == '200' .AND. (a[4] == '200004' .OR. a[4] == '200007')) .OR. ;
              (a[3] == '000' .AND. a[4] == '000001' .AND. a[11] == 0 .AND. a[12] == 0)) .OR. ;
            aItens[n][1] <= 0 .OR. aItens[n][1] != Int(aItens[n][1]) .OR. ;
            aItens[n][3] <= 0 .OR. aItens[n][3] != Int(aItens[n][3]) .OR. ;
            Round(a[7],2) != Round(aItens[n][7],2)
            RETURN {.F., 'Dados de item divergentes ou fora do escopo de teste.'}
         ENDIF
         nQt ++
      ENDIF
   NEXT
   IF nQt == 0 .OR. nQt != Len(aTotais[3])
      RETURN {.F., 'Quantidade de itens do retrato divergente.'}
   ENDIF

   TRY

    sqlCAMPO = {}
    sqlCHAVE =  {}
    sqlARQUI = {"IBSREC00","INSERT"}
    aadd(sqlCAMPO,{"AMBIENTE"    ,"2",.t.})
    aadd(sqlCAMPO,{"NFSEMP"      ,str(nEmp,2),.t.})
    aadd(sqlCAMPO,{"NFSNUM"      ,str(nNum,7),.t.})
    aadd(sqlCAMPO,{"NFSSER"      ,cSer,.t.})
    aadd(sqlCAMPO,{"NFSDTE"      ,formatdta(dData),.t.})
    aadd(sqlCAMPO,{"QTDITENS"    ,str1(nQt,0),.t.})
    aadd(sqlCAMPO,{"BASE_IBSCBS" ,str1(aTotais[4],2),.t.})
    aadd(sqlCAMPO,{"TOTAL_IBSUF" ,str1(aTotais[5],2),.t.})
    aadd(sqlCAMPO,{"TOTAL_IBSMUN",str1(aTotais[6],2),.t.})
    aadd(sqlCAMPO,{"TOTAL_IBS"   ,str1(aTotais[5]+aTotais[6],2),.t.})
    aadd(sqlCAMPO,{"TOTAL_CBS"   ,str1(aTotais[7],2),.t.})
    IF !executasql()
       cErro := 'Falha ao gravar IBSREC00. Nao transmitir.'
    ENDIF

      IF Empty(cErro)
         FOR n := 1 TO Len(aItens)
            IF aItens[n][3] != 0

               a    := aMapa[n]
               nSeq := aItens[n][1]
               nMat := aItens[n][3]

               sqlCAMPO := {}
               sqlCHAVE := {}
               sqlARQUI := {"IBSREC01", "INSERT"}

               aadd(sqlCAMPO, {"AMBIENTE",   "2",                     .T.})
               aadd(sqlCAMPO, {"NFSEMP",     str(nEmp, 2),            .T.})
               aadd(sqlCAMPO, {"NFSNUM",     str(nNum, 7),            .T.})
               aadd(sqlCAMPO, {"NFSSER",     cSer,                    .T.})
               aadd(sqlCAMPO, {"NFSSEQ",     str(nSeq, 3),            .T.})
               aadd(sqlCAMPO, {"NFSMAT",     str(nMat, 7),            .T.})
               aadd(sqlCAMPO, {"CODREGIBS",  str(a[5], 10),           .T.})
               aadd(sqlCAMPO, {"CST_IBSCBS", a[3],                    .T.})
               aadd(sqlCAMPO, {"CCLASSTRIB", a[4],                    .T.})

               aadd(sqlCAMPO, {"BC_IBSCBS",  str1(a[7], 2),           .T.})
               aadd(sqlCAMPO, {"ALIQIBSUF",  str1(a[8], 4),           .T.})
               aadd(sqlCAMPO, {"RED_IBS_UF", str1(a[11], 4),          .T.})
               aadd(sqlCAMPO, {"AEFIBSUF",   str1(a[13], 4),          .T.})
               aadd(sqlCAMPO, {"VLR_IBS_UF", str1(a[16], 2),          .T.})

               aadd(sqlCAMPO, {"ALIQIBSMUN", str1(a[9], 4),           .T.})
               aadd(sqlCAMPO, {"REDIBSMUN",  str1(a[11], 4),          .T.})
               aadd(sqlCAMPO, {"AEFIBSMUN",  str1(a[14], 4),          .T.})
               aadd(sqlCAMPO, {"VLRIBSMUN",  str1(a[17], 2),          .T.})
               aadd(sqlCAMPO, {"VLR_IBS",    str1(a[16]+a[17], 2),    .T.})

               aadd(sqlCAMPO, {"ALIQ_CBS",   str1(a[10], 4),          .T.})
               aadd(sqlCAMPO, {"RED_CBS",    str1(a[12], 4),          .T.})
               aadd(sqlCAMPO, {"AEFCBS",     str1(a[15], 4),          .T.})
               aadd(sqlCAMPO, {"VLR_CBS",    str1(a[18], 2),          .T.})
               IF !executasql()
                  cErro := 'Falha ao gravar IBSREC01. Retrato pode estar parcial; nao transmitir.'
                  EXIT
               ENDIF
            ENDIF

         NEXT
      ENDIF

   CATCH oErro
      cErro := 'Erro ao preparar retrato. Pode estar parcial; nao transmitir.'
   END
   IF !Empty(cErro)
      RETURN {.F., cErro}
   ENDIF
RETURN {.T., 'Retrato preparado; ainda nao comprova autorizacao.'}

STATIC FUNCTION IBSRecNum(nValor,nDec)
RETURN AllTrim(Str(nValor,22,nDec))


STATIC FUNCTION IBSRecLog(cSql,nCodigo)
   LOCAL nArq, cTexto := ''
   cTexto := 'Codigo SQL: ' + AllTrim(Str(nCodigo)) + Chr(13)+Chr(10)
   IF nCodigo < 0
      cTexto += 'Mensagem: ' + FBError(nCodigo) + Chr(13)+Chr(10)
   ELSE
      cTexto += 'Comando em execucao; 0 nao confirma sucesso.' + Chr(13)+Chr(10)
   ENDIF
   cTexto += Chr(13)+Chr(10) + cSql + Chr(13)+Chr(10)
   nArq := FCreate('C:\CIRUR\NFE\IBS_ERRO_SQL.TXT')
   IF nArq >= 0
      FWrite(nArq,cTexto)
      FClose(nArq)
   ENDIF
RETURN NIL


*******************
function executasql
*******************

local ABC


*cArqant = select()

if type("sqlRETOR") == "U"
  sqlRETOR = ""
endif

if type("sqlORDEM") == "U"
  sqlORDEM = {}
endif

cSQL = ""


try


do case
case sqlARQUI[2] == "UPDATE OR INSERT"

  cSQL = "update or insert into " + sqlARQUI[1] + " ("

   for ABC = 1 to len(sqlCAMPO)
     cSQL += sqlCAMPO[ABC][1]
     if ABC < len(sqlCAMPO)
       cSQL += ","
     endif
   next

   cSQL += ") VALUES ("

   for ABC = 1 to len(sqlCAMPO)
     if sqlCAMPO[ABC][2] == "NULL"
       cSQL += sqlCAMPO[ABC][2]
     else
       cSQL += + "'" + sqlCAMPO[ABC][2] + "'"
     endif

     if ABC < len(sqlCAMPO)
       cSQL += ","
     endif
   next
   cSQL += ") matching ( "

  for ABC = 1 to len(sqlCHAVE)
    cSQL += sqlCHAVE[ABC][1]
    if ABC < len(sqlCHAVE)
      cSQL += ","
    endif
  next

  cSQL += " )"

case sqlARQUI[2] == "UPDATE"
  cSQL = "update " + sqlARQUI[1] + " set "

  for ABC = 1 to len(sqlCAMPO)

    if sqlCAMPO[ABC][1] == "CONDICAO"
      cSQL += sqlCAMPO[ABC][2]
    else
      if ValType(sqlCAMPO[ABC][2]) == ValType(" ") .and. sqlCAMPO[ABC][2] == "NULL"
        cSQL += sqlCAMPO[ABC][1]  + " = " + sqlCAMPO[ABC][2]  // sem aspas
      else
        if sqlCAMPO[ABC][3]
          cSQL += sqlCAMPO[ABC][1]  + " = '" + sqlCAMPO[ABC][2] + "'"
        else
          cSQL += sqlCAMPO[ABC][1]  + " = " + sqlCAMPO[ABC][2]
        endif
      endif
    endif

    if ABC < len(sqlCAMPO)
      cSQL += ","
    endif
  next

  cSQL += " where "

  for ABC = 1 to len(sqlCHAVE)
    if sqlCHAVE[ABC][1] == "CONDICAO"
      cSQL += sqlCHAVE[ABC][2]
    else
      cSQL += sqlCHAVE[ABC][1]  + " = " + sqlCHAVE[ABC][2]
      if ABC < len(sqlCHAVE)
        cSQL += " and "
      endif
    endif
  next

case sqlARQUI[2] == "INSERT"
     cSql := "INSERT INTO " + sqlARQUI[1] + " ("
     for ABC = 1 to len(sqlCAMPO)
       cSQL += sqlCAMPO[ABC][1]
       if ABC < len(sqlCAMPO)
         cSQL += ","
       endif
     next

     cSQL += ") VALUES ("

     for ABC = 1 to len(sqlCAMPO)
       if sqlCAMPO[ABC][2] == "NULL"
         cSQL += sqlCAMPO[ABC][2]
       else
         cSQL += + "'" + sqlCAMPO[ABC][2] + "'"
       endif

       if ABC < len(sqlCAMPO)
         cSQL += ","
       endif
     next
     cSQL += ")"

case sqlARQUI[2] == "DELETE"
       cSQL = "DELETE FROM " + sqlARQUI[1] + " where "

       for ABC = 1 to len(sqlCHAVE)
         cSQL += sqlCHAVE[ABC][1]  + " = " + sqlCHAVE[ABC][2]
         if ABC < len(sqlCHAVE)
           cSQL += " and "
         endif
       next

case sqlARQUI[2] == "SELECT"

      cSQL = "SELECT "

      if len(sqlCAMPO) > 0
        for ABC = 1 to len(sqlCAMPO)
          cSQL += sqlCAMPO[ABC][1]
          if ABC < len(sqlCAMPO)
            cSQL += ","
          endif
        next
        cSQL += " FROM " + sqlARQUI[1] + " where "
      else
        cSQL += "* FROM " + sqlARQUI[1]
      endif

      if len(sqlCHAVE) > 0
        cSQL += " where "
      endif

      for ABC = 1 to len(sqlCHAVE)
        if "LIKE" $ sqlCHAVE[ABC][2]
          cSQL += sqlCHAVE[ABC][1] + " " + sqlCHAVE[ABC][2]
        else
           if sqlCHAVE[ABC][1] == "CONDICAO"
             cSQL += sqlCHAVE[ABC][2]
           else
             cSQL += sqlCHAVE[ABC][1]  + " = " + sqlCHAVE[ABC][2]

             if sqlCHAVE[len(sqlCHAVE)][1] == "CONDICAO"
               if ABC < len(sqlCHAVE)-1
                 cSQL += " and "
               endif
             else
               if ABC < len(sqlCHAVE) .and. !sqlCHAVE[len(sqlCHAVE)][1] == "CONDICAO"
                 cSQL += " and "
               endif
             endif
           endif
        endif
      next

      if len(sqlORDEM) > 0
        cSQL += " order by "
      endif

      for ABC = 1 to len(sqlORDEM)
        cSQL += sqlORDEM[ABC]
        if ABC < len(sqlORDEM)
          cSQL += ", "
        endif
      next

endcase
catch oErro


msgbox1( { "Ocorreu um Erro.", "", ;
	               "Erro: " + oErro:subsystem + "/" + LTrim(Str(oErro:subcode)),  ;
	               "Descrição: " + LTrim(Str(oErro:genCode))  + " " + oErro:description, ;
	               "Operação: " + oErro:operation, ;
	               "Veja em Errosql.txt"    } ;
	            )

  nHan := FCreate("Errosql.txt")   // a tentar CRIAR.
  FWrite( nHan, cSQL )
  FClose( nHan )   // Fechamos o Arquivo.

  return .f.
end


nHan := FCreate("sqlA.txt")   // a tentar CRIAR.
FWrite( nHan, cSQL )
FClose( nHan )   // Fechamos o Arquivo.

nMotivoSQL = ""

if !sqlARQUI[2] == "SELECT"   // QUANDO SELECT dbusearea(lJAEXISTE,,cSQL,"ANFS00")
  if !empty(sqlRETOR)
    cSQL += " " + sqlRETOR
  endif
  sqlRETOR = ""


*  seexiste("NOVOID")
*  if dbuseareasql(.T.,"SQLMIX",cSQL,"NOVOID")
*    select &cArqant
 *   return .t.
 * else
 *   select &cArqant
 *   return .f.
 * endif

 ALTD()
  trans := FBStartTransaction( db )
  ncod := FBExecute( db,cSQL,, trans )

  if nCod < 0
    nHan := FCreate("RELATO.RPT")   // a tentar CRIAR.
    FWrite( nHan, FBError(ncod) )
    FWrite( nHan, cSQL )
    FClose( nHan )   // Fechamos o Arquivo.
    if "duplicate column" $ FBError(ncod)
      nMotivoSQL = "DUPLICADO"
      FBROLLBACK(trans)
      EDITREL()
      return .f.
    endif
    FBROLLBACK(trans)
    EDITREL()
    return .f.
  endif
  FBCommit( trans )
else
  if len(sqlARQUI) = 3
    seexistesql(sqlARQUI[3])
    dbusearea(.t.,"SQLMIX",cSQL,sqlARQUI[3])
    if lastrec() = 0
      return .f.
    endif
  else
    seexistesql(sqlARQUI[1])
    dbusearea(.t.,"SQLMIX",cSQL,sqlARQUI[1])
    if lastrec() = 0
      return .f.
    endif
  endif
endif


return .t.
