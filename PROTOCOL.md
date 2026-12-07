# Protokol WebSocket

Klien kirim (JSON):
- {"t":"create","name":"Budi"}
- {"t":"join","code":"AB3XK","name":"Sinta"}
- {"t":"resume","code":"AB3XK","token":"..."}
- {"t":"start"} (host saja)
- {"t":"play","card":12,"color":"R","target":"pid"} (color untuk kartu wild, target untuk kartu 7)
- {"t":"draw"}
- {"t":"pass"} (hanya setelah draw)
- {"t":"leave"}

Server kirim:
- joined {code,pid,token}
- room {code,host,started,members[{pid,name,online}]}
- state {state:{players,hand,playable,top,color,turn,dir,pending,drawCount,drewThisTurn,winner},events[]}
- error {msg}
