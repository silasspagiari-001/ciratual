/* HOMOLOGACAO - PROTOTIPO ISOLADO.
   Gera SOMENTE as secoes IBS/CBS em arquivo separado para conferencia.
   Nao altera XML.PRG, nao transmite e nao grava os valores na nota.
   Recebe resultado valido de IBSPreparaItensTeste(). Sem garantia fiscal.
   NAO usar como INI completo para transmissao. Nao testado no xHarbour.
*/
FUNCTION IBSIniPrevia(aPreparacao, cArquivo)
   LOCAL nArq := -1, nItem, a, cTexto := '', cNum, cRet
   IF ValType(aPreparacao) != 'A' .OR. ValType(cArquivo) != 'C'
      RETURN {.F., 'Parametros invalidos'}
   ENDIF
   IF Len(aPreparacao) < 7 .OR. !aPreparacao[1] .OR. Empty(cArquivo)
      RETURN {.F., 'Preparacao invalida'}
   ENDIF
   IF Len(aPreparacao[3]) == 0
      RETURN {.F., 'Nenhum item preparado'}
   ENDIF
   FOR nItem := 1 TO Len(aPreparacao[3])
      a := aPreparacao[3][nItem][3]
      IF Len(a) < 18 .OR. !a[1]
         RETURN {.F., 'Resultado de item invalido'}
      ENDIF
      cNum := StrZero(nItem,3)
      cTexto += '[IBSCBS' + cNum + ']' + Chr(13)+Chr(10)
      cTexto += 'CST=' + a[3] + Chr(13)+Chr(10)
      cTexto += 'cClassTrib=' + a[4] + Chr(13)+Chr(10)
      cTexto += '[gIBSCBS' + cNum + ']' + Chr(13)+Chr(10)
      cTexto += 'vBC=' + IBSNumIni(a[7],2) + Chr(13)+Chr(10)
      cTexto += 'vIBS=' + IBSNumIni(a[16]+a[17],2) + Chr(13)+Chr(10)
      cTexto += '[gIBSUF' + cNum + ']' + Chr(13)+Chr(10)
      cTexto += 'pIBSUF=' + IBSNumIni(a[8],4) + Chr(13)+Chr(10)
      cTexto += 'vIBSUF=' + IBSNumIni(a[16],2) + Chr(13)+Chr(10)
      cTexto += 'pRedAliq=' + IBSNumIni(a[11],4) + Chr(13)+Chr(10)
      cTexto += 'pAliqEfet=' + IBSNumIni(a[13],4) + Chr(13)+Chr(10)
      cTexto += '[gIBSMun' + cNum + ']' + Chr(13)+Chr(10)
      cTexto += 'pIBSMun=' + IBSNumIni(a[9],4) + Chr(13)+Chr(10)
      cTexto += 'vIBSMun=' + IBSNumIni(a[17],2) + Chr(13)+Chr(10)
      cTexto += 'pRedAliq=' + IBSNumIni(a[11],4) + Chr(13)+Chr(10)
      cTexto += 'pAliqEfet=' + IBSNumIni(a[14],4) + Chr(13)+Chr(10)
      cTexto += '[gCBS' + cNum + ']' + Chr(13)+Chr(10)
      cTexto += 'pCBS=' + IBSNumIni(a[10],4) + Chr(13)+Chr(10)
      cTexto += 'vCBS=' + IBSNumIni(a[18],2) + Chr(13)+Chr(10)
      cTexto += 'pRedAliq=' + IBSNumIni(a[12],4) + Chr(13)+Chr(10)
      cTexto += 'pAliqEfet=' + IBSNumIni(a[15],4) + Chr(13)+Chr(10)
   NEXT
   cTexto += '[IBSCBSTot]' + Chr(13)+Chr(10)
   cTexto += 'vBCIBSCBS=' + IBSNumIni(aPreparacao[4],2) + Chr(13)+Chr(10)
   cTexto += '[gIBS]' + Chr(13)+Chr(10)
   cTexto += 'vIBS=' + IBSNumIni(aPreparacao[5]+aPreparacao[6],2) + Chr(13)+Chr(10)
   cTexto += '[gIBSUFTot]' + Chr(13)+Chr(10)
   cTexto += 'vIBSUF=' + IBSNumIni(aPreparacao[5],2) + Chr(13)+Chr(10)
   cTexto += '[gIBSMunTot]' + Chr(13)+Chr(10)
   cTexto += 'vIBSMun=' + IBSNumIni(aPreparacao[6],2) + Chr(13)+Chr(10)
   cTexto += '[gCBSTot]' + Chr(13)+Chr(10)
   cTexto += 'vCBS=' + IBSNumIni(aPreparacao[7],2) + Chr(13)+Chr(10)
   /* Nao sobrescreve arquivo existente, em particular o XML.INI. */
   IF File(cArquivo)
      RETURN {.F., 'Arquivo ja existe; escolha outro nome'}
   ENDIF
   nArq := FCreate(cArquivo)
   IF nArq < 0
      RETURN {.F., 'Nao foi possivel criar arquivo de previa'}
   ENDIF
   IF FWrite(nArq,cTexto) != Len(cTexto)
      FClose(nArq)
      RETURN {.F., 'Falha ao escrever a previa'}
   ENDIF
   FClose(nArq)
RETURN {.T., 'Previa gerada; NAO transmitir'}

STATIC FUNCTION IBSNumIni(nValor,nDec)
RETURN StrTran(AllTrim(Str(nValor,18,nDec)),'.',',')
