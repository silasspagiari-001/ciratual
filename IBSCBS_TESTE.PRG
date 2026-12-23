/*
  IBSCBS_TESTE.PRG - PROTOTIPO ISOLADO, APENAS HOMOLOGACAO
  Nao integrado a GERAXML; nao grava banco; nao transmite.
  Nao compilar em producao. Pendente teste real com SQLMIX e ACBr.

  IBSCalculaTeste(nProduto, dEmissao, nBase) retorna:
    { sucesso, mensagem, cst, classificacao, codigoRegra, codigoAliquota,
      base, aliqUf, aliqMun, aliqCbs, reducaoIbs, reducaoCbs,
      efetivaUf, efetivaMun, efetivaCbs, valorUf, valorMun, valorCbs }
  Percentuais na escala 0..100. Aliquotas efetivas arredondadas a 4 casas;
  valores a 2 casas. Formula de base NAO e determinada aqui.
  Somente aliquota geral com UF/MUNICIPIO NULL e aceita; caso haja aliquota
  especifica aplicavel esta rotina NAO implementa precedencia. Uso apenas em
  banco de teste isolado, sem aliquotas especificas cadastradas.
*/
/* HOMOLOGACAO ISOLADA, NAO CONECTADO A EMISSAO.
   Prepara os itens temporarios ANFSAB usando IBSCalculaTeste.
   Retorna { .T., mensagem, itens, totalBase, totalUF, totalMun, totalCBS }
   ou      { .F., mensagem }. Nao modifica os registros e nao transmite.
   Cada elemento de itens e {recno original, codigo produto, resultado}.
   A base de teste e NFSLIQ; sua adequacao fiscal ainda nao foi validada.
*/
FUNCTION IBSPreparaItensTeste(dEmissao)
   LOCAL nArea := Select(), nRegAnt := 0, nCodigo, nRec
   LOCAL nBase := 0, nUF := 0, nMun := 0, nCBS := 0
   LOCAL aItens := {}, aCalc, aRet := {.F., 'Itens nao processados'}
   LOCAL oErro

   IF ValType(dEmissao) != 'D' .OR. Empty(dEmissao)
      RETURN {.F., 'Data de emissao invalida'}
   ENDIF
   IF Select('ANFSAB') == 0
      RETURN {.F., 'Itens temporarios ANFSAB nao estao abertos'}
   ENDIF
   nRegAnt := ANFSAB->(RecNo())
   TRY
      ANFSAB->(dbGoTop())
      IF ANFSAB->(Eof())
         aRet := {.F., 'Nota sem itens'}
      ELSE
         aRet := {.T., ''}
         DO WHILE !ANFSAB->(Eof())
            nRec := ANFSAB->(RecNo())
            nCodigo := ANFSAB->NFSMAT
            aCalc := IBSCalculaTeste(nCodigo, dEmissao, ANFSAB->NFSLIQ)
            IF !aCalc[1]
               aRet := {.F., 'Produto ' + AllTrim(Str(nCodigo, 12, 0)) + ': ' + aCalc[2]}
               EXIT
            ENDIF
            AAdd(aItens, {nRec, nCodigo, aCalc})
            nBase += aCalc[7]
            nUF += aCalc[16]
            nMun += aCalc[17]
            nCBS += aCalc[18]
            ANFSAB->(dbSkip())
         ENDDO
         IF aRet[1]
            aRet := {.T., 'Somente homologacao; sem aprovacao fiscal', aItens, ;
                     Round(nBase,2), Round(nUF,2), Round(nMun,2), Round(nCBS,2)}
         ENDIF
      ENDIF
   CATCH oErro
      aRet := {.F., 'Erro ao preparar itens temporarios IBS/CBS'}
   END
   IF Select('ANFSAB') > 0
      ANFSAB->(dbGoTo(nRegAnt))
   ENDIF
   IF nArea > 0
      dbSelectArea(nArea)
   ENDIF
RETURN aRet

/*
  IBSCBS_TESTE.PRG - PROTOTIPO ISOLADO, APENAS HOMOLOGACAO
  Nao integrado a GERAXML; nao grava banco; nao transmite.
  Nao compilar em producao. Pendente teste real com SQLMIX e ACBr.

  IBSCalculaTeste(nProduto, dEmissao, nBase) retorna:
    { sucesso, mensagem, cst, classificacao, codigoRegra, codigoAliquota,
      base, aliqUf, aliqMun, aliqCbs, reducaoIbs, reducaoCbs,
      efetivaUf, efetivaMun, efetivaCbs, valorUf, valorMun, valorCbs }
  Percentuais na escala 0..100. Aliquotas efetivas arredondadas a 4 casas;
  valores a 2 casas. Formula de base NAO e determinada aqui.
  Somente aliquota geral com UF/MUNICIPIO NULL e aceita; caso haja aliquota
  especifica aplicavel esta rotina NAO implementa precedencia. Uso apenas em
  banco de teste isolado, sem aliquotas especificas cadastradas.
*/
FUNCTION IBSCalculaTeste(nProduto, dEmissao, nBase)
   LOCAL nArea := Select()
   LOCAL cData, cSql, oErro
   LOCAL cCst := '', cClass := ''
   LOCAL nReg := 0, nAliq := 0
   LOCAL nRedI := 0, nRedC := 0, nUf := 0, nMun := 0, nCbs := 0
   LOCAL nEfUf, nEfMun, nEfCbs
   LOCAL aRet := {.F., 'Dados nao consultados'}

   IF ValType(nProduto) != 'N' .OR. ValType(dEmissao) != 'D' .OR. ;
      ValType(nBase) != 'N'
      RETURN {.F., 'Parametros invalidos'}
   ENDIF
   IF nProduto <= 0 .OR. nProduto != Int(nProduto) .OR. Empty(dEmissao) .OR. nBase < 0
      RETURN {.F., 'Produto, data ou base invalidos'}
   ENDIF
   /* Nao usar alias existente de outro processo ou rotina. */
   IF Select('IBSTPRO') > 0 .OR. Select('IBSTALQ') > 0
      RETURN {.F., 'Alias temporario ja esta em uso'}
   ENDIF
   cData := SubStr(DToS(dEmissao),1,4) + '-' + ;
            SubStr(DToS(dEmissao),5,2) + '-' + SubStr(DToS(dEmissao),7,2)

   TRY
      cSql := 'SELECT P.PCAIBSCBS, R.CODIGO AS REGCOD, R.CST_IBSCBS, ' + ;
              'R.CCLASSTRIB, R.RED_IBS, R.RED_CBS ' + ;
              'FROM APCA00 P LEFT JOIN IBSCBS_REGRA R ON R.CODIGO=P.PCAIBSCBS ' + ;
              "AND R.ATIVO='S' AND R.DT_INICIO <= DATE '" + cData + "' " + ;
              "AND (R.DT_FIM IS NULL OR R.DT_FIM >= DATE '" + cData + "') " + ;
              'WHERE P.PCAMAT=' + AllTrim(Str(nProduto,18,0))
      dbUseArea(.T., 'SQLMIX', cSql, 'IBSTPRO')
      IF IBSTPRO->(Eof())
         aRet := {.F., 'Produto nao encontrado'}
      ELSEIF ValType(IBSTPRO->REGCOD) != 'N' .OR. Empty(IBSTPRO->REGCOD)
         aRet := {.F., 'Regra ausente, inativa ou fora da vigencia'}
      ELSEIF ValType(IBSTPRO->RED_IBS) != 'N' .OR. ValType(IBSTPRO->RED_CBS) != 'N'
         aRet := {.F., 'Reducoes nao informadas'}
      ELSE
         nReg := IBSTPRO->REGCOD
         cCst := AllTrim(IBSTPRO->CST_IBSCBS)
         cClass := AllTrim(IBSTPRO->CCLASSTRIB)
         nRedI := IBSTPRO->RED_IBS
         nRedC := IBSTPRO->RED_CBS
         aRet := {.T., ''}
      ENDIF
      IBSTPRO->(dbCloseArea())

      IF aRet[1]
         cSql := 'SELECT CODIGO, ALIQ_IBS_UF, ALIQ_IBS_MUN, ALIQ_CBS ' + ;
                 "FROM IBSCBS_ALIQUOTA WHERE ATIVO='S' " + ;
                 'AND UF_DESTINO IS NULL AND MUNICIPIO_IBGE IS NULL ' + ;
                 "AND DT_INICIO <= DATE '" + cData + "' " + ;
                 "AND (DT_FIM IS NULL OR DT_FIM >= DATE '" + cData + "')"
         dbUseArea(.T., 'SQLMIX', cSql, 'IBSTALQ')
         IF IBSTALQ->(Eof())
            aRet := {.F., 'Aliquota geral ausente para a data'}
         ELSE
            nAliq := IBSTALQ->CODIGO
            IF ValType(IBSTALQ->ALIQ_IBS_UF) != 'N' .OR. ;
               ValType(IBSTALQ->ALIQ_IBS_MUN) != 'N' .OR. ;
               ValType(IBSTALQ->ALIQ_CBS) != 'N'
               aRet := {.F., 'Aliquota sem os tres percentuais'}
            ELSE
               nUf := IBSTALQ->ALIQ_IBS_UF
               nMun := IBSTALQ->ALIQ_IBS_MUN
               nCbs := IBSTALQ->ALIQ_CBS
               IBSTALQ->(dbSkip())
               IF !IBSTALQ->(Eof())
                  aRet := {.F., 'Mais de uma aliquota geral vigente'}
               ENDIF
            ENDIF
         ENDIF
         IBSTALQ->(dbCloseArea())
      ENDIF
      IF aRet[1]
         IF !(cCst == '200' .AND. (cClass == '200004' .OR. cClass == '200007'))
            aRet := {.F., 'Classificacao fora do escopo deste prototipo'}
         ELSEIF nRedI < 0 .OR. nRedI > 100 .OR. nRedC < 0 .OR. nRedC > 100 .OR. ;
                nUf < 0 .OR. nMun < 0 .OR. nCbs < 0
            aRet := {.F., 'Percentual fora do intervalo esperado'}
         ELSE
            nEfUf := Round(nUf * (1 - nRedI / 100), 4)
            nEfMun := Round(nMun * (1 - nRedI / 100), 4)
            nEfCbs := Round(nCbs * (1 - nRedC / 100), 4)
            aRet := {.T., 'TESTE - nao representa aprovacao fiscal', cCst, cClass, ;
               nReg, nAliq, nBase, nUf, nMun, nCbs, nRedI, nRedC, ;
               nEfUf, nEfMun, nEfCbs, Round(nBase*nEfUf/100,2), ;
               Round(nBase*nEfMun/100,2), Round(nBase*nEfCbs/100,2)}
         ENDIF
      ENDIF
   CATCH oErro
      aRet := {.F., 'Falha na consulta SQLMIX; verificar conexao e campos'}
   END
   IF Select('IBSTPRO') > 0
      IBSTPRO->(dbCloseArea())
   ENDIF
   IF Select('IBSTALQ') > 0
      IBSTALQ->(dbCloseArea())
   ENDIF
   IF nArea > 0
      dbSelectArea(nArea)
   ENDIF
RETURN aRet
