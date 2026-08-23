// usuarios mais mencionados (RU: 5397907)
MATCH (msg:Mensagem)-[:MENCIONOU]->(alvo:User)
WITH alvo, count(msg) AS qtdMencoes, collect(DISTINCT msg.id)[0..5] AS exemplosDeMensagens
ORDER BY qtdMencoes DESC
LIMIT 10
RETURN alvo.username AS usuarioMencionado,
       qtdMencoes,
       exemplosDeMensagens