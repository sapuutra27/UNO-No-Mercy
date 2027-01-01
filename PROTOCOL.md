# Protokol WebSocket

Klien kirim (JSON):
- {"t":"create","name":"Budi"}
- {"t":"join","code":"AB3XK","name":"Sinta"}
- {"t":"resume","code":"AB3XK","token":"..."}
- {"t":"start"} (host saja)
- {"t":"play","card":12,"color":"R","target":"pid"} (color untuk kartu wild, target untuk kartu 7)
- {"t":"draw"}
- {"t":"roulette","color":"R"} (korban Wild Color Roulette memilih warna, lalu menarik kartu sampai warna itu keluar dan kehilangan giliran)
- {"t":"pass"} (hanya setelah draw, ditolak selama kartu yang ditarik masih bisa dimainkan)
- {"t":"uno"} (panggil UNO saat kamu baru memainkan kartu dan sisa 1)
- {"t":"catch"} (tangkap pemain yang sisa 1 kartu dan belum memanggil UNO, korban menarik 2 kartu)
- {"t":"emote","e":"😂"} (kirim emote cepat, hanya emoji dari daftar yang diizinkan, jeda minimal 1,2 detik per pemain)
- {"t":"leave"}

Server kirim:
- joined {code,pid,token}
- room {code,host,started,members[{pid,name,online}]}
- state {state:{players[{pid,count,out,score}],hand,playable,top,color,turn,dir,pending,drawCount,drewThisTurn,roulette,winner,round,gain,matchWinner,unoPid,turnMs,turnLeft,turnSeq,pauseLeft,reveal,revealTo},events[]}
- emote {pid,e} (dikirim ke semua anggota room, termasuk pengirim)
- error {msg}

Jeda roulette: setelah roulette diselesaikan, pauseLeft berisi sisa jeda animasi dalam ms. Selama itu play, draw, dan pass ditolak dengan error paused, dan timer giliran berikutnya baru berjalan setelah jeda habis.

Event baru: uno {pid}, uno_catch {pid,by,n}, win {pid,gain}, timeout {pid}.

Timer giliran: tiap giliran punya batas 20 detik (turnMs). turnLeft adalah sisa waktu dalam ms saat state dikirim, turnSeq naik setiap timer diulang (giliran pindah atau setelah menarik kartu). Jika waktu habis, server otomatis menarik kartu untuk pemain itu. Kalau kartu hasil tarikan bisa dimainkan tapi pemain tidak memainkannya, giliran dilewati dan kartu tetap di tangan. Klien lama yang tidak membaca field ini tetap bisa main.

Skor: pemenang ronde mendapat poin dari kartu sisa lawan (angka sesuai nilainya, kartu aksi berwarna 20, kartu wild 50) ditambah 250 untuk tiap lawan yang gugur. Pertandingan selesai saat ada yang mencapai 1000 poin. Host memulai ronde berikutnya dengan start, skor terbawa sampai pertandingan selesai.
