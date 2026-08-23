// ================= QUESTÃO 02 (RU: 5397907) =================

CALL {
  MATCH (t:Tweet)<-[:POSTOU]-(:User)
  WHERE NOT t:Retweet AND NOT t:Quoted AND NOT t:Replied_to
  RETURN count(t) AS totalOriginais
}
MATCH (h:Hashtag)<-[:CONTEM_HASHTAG]-(t2:Tweet)<-[:POSTOU]-(:User)
WHERE NOT t2:Retweet AND NOT t2:Quoted AND NOT t2:Replied_to
WITH replace(h.texto, "ã", "a") AS hashtag, t2, totalOriginais
WITH hashtag, count(DISTINCT t2) AS qtd, totalOriginais
WHERE qtd = totalOriginais
RETURN hashtag, qtd, totalOriginais

// --- Grafo de visualização  (RU: 5397907) ---
MATCH (h:Hashtag {texto: "issoaglobonaomostra"})<-[:CONTEM_HASHTAG]-(t:Tweet)<-[:POSTOU]-(:User)
WHERE NOT t:Retweet AND NOT t:Quoted AND NOT t:Replied_to
WITH h, t LIMIT 14
RETURN h, t