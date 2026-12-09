#!/usr/bin/env bash
set -euo pipefail

mkdir -p tmp saida
UA="Mozilla/5.0"

# Baixa as duas imagens e converte para PNG (aceita jpg/webp/png)
curl -fsSL -A "$UA" "$CARD_URL" -o tmp/card_raw
curl -fsSL -A "$UA" "$FOTO_URL" -o tmp/foto_raw
ffmpeg -y -loglevel error -i tmp/card_raw -frames:v 1 tmp/card.png
ffmpeg -y -loglevel error -i tmp/foto_raw -frames:v 1 tmp/foto.png

# Sorteia uma música da pasta musicas/ (se não houver, o vídeo sai sem áudio)
MUSICA="$(ls musicas/*.mp3 2>/dev/null | shuf -n 1 || true)"
echo "Música escolhida: ${MUSICA:-nenhuma}"

# Cada imagem: quadrado 720x720, zoom suave de 3 segundos
EFEITO="scale=1440:1440:force_original_aspect_ratio=decrease,pad=1440:1440:(ow-iw)/2:(oh-ih)/2:color=white,setsar=1,zoompan=z='min(zoom+0.0012,1.15)':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=75:s=720x720:fps=25"

FILTRO="[0:v]${EFEITO}[v0];[1:v]${EFEITO}[v1];[2:v]${EFEITO}[v2];[v0][v1][v2]concat=n=3:v=1:a=0[v]"

SAIDA="saida/${JOB_ID}.mp4"

if [ -n "$MUSICA" ]; then
  ffmpeg -y -loglevel error \
    -i tmp/card.png -i tmp/foto.png -i tmp/card.png \
    -stream_loop -1 -i "$MUSICA" \
    -filter_complex "${FILTRO};[3:a]volume=0.6,afade=t=out:st=8:d=1[a]" \
    -map "[v]" -map "[a]" -t 9 \
    -c:v libx264 -pix_fmt yuv420p -r 25 -c:a aac -b:a 128k \
    -movflags +faststart "$SAIDA"
else
  ffmpeg -y -loglevel error \
    -i tmp/card.png -i tmp/foto.png -i tmp/card.png \
    -filter_complex "$FILTRO" \
    -map "[v]" -t 9 \
    -c:v libx264 -pix_fmt yuv420p -r 25 \
    -movflags +faststart "$SAIDA"
fi

ls -lh "$SAIDA"
