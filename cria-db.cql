// --- Bloco 0: importa arquivos
WITH ["file:///tweets_coletados_260.json",
      "file:///tweets_coletados_261.json",
      "file:///tweets_coletados_262.json",
      "file:///tweets_coletados_263.json",
      "file:///tweets_coletados_264.json"] AS arquivos
UNWIND arquivos AS arquivo
CALL apoc.load.json(arquivo) YIELD value AS raiz

// --- Bloco 1: usuários (autores + perfis citados) trazidos em includes.users ---
CALL {
  WITH raiz
  UNWIND raiz.includes.users AS usr
  MERGE (u:User {id: usr.id})
  SET u.username   = usr.username,
      u.nome        = usr.name,
      u.seguidores  = usr.public_metrics.followers_count,
      u.seguindo    = usr.public_metrics.following_count,
      u.verificado  = usr.verified,
      u.ru          = "5397907"
}

// --- Bloco 2: tweets originais trazidos só como contexto (includes.tweets) ---
CALL {
  WITH raiz
  UNWIND raiz.includes.tweets AS tw
  MERGE (t:Tweet:Mensagem {id: tw.id})
  ON CREATE SET t.text = tw.text, t.created_at = tw.created_at,
                t.lang = tw.lang, t.source = tw.source, t.ru = "5397907"
}

// --- Bloco 3: mensagens coletadas (data[]) -> separação Tweet/Retweet/Quoted/Replied_to ---
CALL {
  WITH raiz
  UNWIND raiz.data AS msg
  WITH msg,
       CASE
         WHEN msg.referenced_tweets IS NULL THEN "Tweet"
         WHEN msg.referenced_tweets[0].type = "retweeted"  THEN "Retweet"
         WHEN msg.referenced_tweets[0].type = "quoted"     THEN "Quoted"
         WHEN msg.referenced_tweets[0].type = "replied_to" THEN "Replied_to"
         ELSE "Tweet"
       END AS tipo

  CALL apoc.merge.node(
       [tipo, "Mensagem"],
       {id: msg.id},
       {text: msg.text, created_at: msg.created_at, lang: msg.lang, source: msg.source,
        curtidas: msg.public_metrics.like_count, retweets: msg.public_metrics.retweet_count,
        ru: "5397907"},
       {}
  ) YIELD node AS m

  MERGE (autor:User {id: msg.author_id})
  ON CREATE SET autor.ru = "5397907"
  MERGE (autor)-[:POSTOU]->(m)

  // relaciona com a mensagem original referenciada (evita UNWIND direto em referenced_tweets,
  // que descartaria as mensagens originais por terem esse campo nulo)
  FOREACH (ref IN CASE WHEN msg.referenced_tweets IS NULL THEN [] ELSE msg.referenced_tweets END |
    MERGE (orig:Tweet:Mensagem {id: ref.id})
    FOREACH (_ IN CASE WHEN ref.type = "retweeted"  THEN [1] ELSE [] END | MERGE (m)-[:RETUITOU]->(orig))
    FOREACH (_ IN CASE WHEN ref.type = "quoted"     THEN [1] ELSE [] END | MERGE (m)-[:CITOU]->(orig))
    FOREACH (_ IN CASE WHEN ref.type = "replied_to" THEN [1] ELSE [] END | MERGE (m)-[:RESPONDEU]->(orig))
  )

  FOREACH (h IN msg.entities.hashtags |
    MERGE (tag:Hashtag {texto: toLower(h.tag)})
    SET tag.ru = "5397907"
    MERGE (m)-[:CONTEM_HASHTAG]->(tag)
  )

  FOREACH (men IN msg.entities.mentions |
    MERGE (mu:User {id: men.id})
    ON CREATE SET mu.username = men.username
    MERGE (m)-[:MENCIONOU]->(mu)
  )

  MERGE (dev:Dispositivo {nome: msg.source})
  MERGE (m)-[:USANDO_DISPOSITIVO]->(dev)
}