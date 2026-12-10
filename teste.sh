#!/bin/bash
# Uma medição completa num ponto: sinal, latência e débito (download e upload).
# Uso:    ./teste.sh <interface> <ip_servidor_iperf3> <etiqueta> [repeticoes]
# Exemplo: ./teste.sh wlo1 192.168.1.76 serieA_2ext_noA2 3
# Antes: no portátil ligado POR CABO ao router, correr:  iperf3 -s

IF=${1:?Falta a interface (ex.: wlo1)}
SRV=${2:?Falta o IP do servidor iperf3}
TAG=${3:?Falta a etiqueta (ex.: serieA_2ext_noA2)}
N=${4:-3}

DIR="data/$(date +%Y%m%d)/${TAG}_$(date +%H%M%S)"
mkdir -p "$DIR"
iw dev "$IF" link > "$DIR/link_inicio.txt"
echo "AP (BSSID): $(awk '/Connected to/{print $3}' "$DIR/link_inicio.txt")  |  $(grep -E 'freq|signal' "$DIR/link_inicio.txt" | tr -s ' ' | tr '\n' ' ')"

# Registo do sinal a cada segundo, em fundo: timestamp BSSID sinal(dBm) tx_bitrate
( while true; do
    L=$(iw dev "$IF" link)
    echo "$(date +%s.%N) $(echo "$L" | awk '/Connected to/{print $3}') $(echo "$L" | awk '/signal:/{print $2}') $(echo "$L" | awk '/tx bitrate:/{print $3}')"
    sleep 1
  done ) > "$DIR/sinal.log" &
SPID=$!
trap 'kill $SPID 2>/dev/null' EXIT

echo "Latência: 150 pings (30 s)..."
ping -D -i 0.2 -c 150 "$SRV" > "$DIR/ping.txt"

for i in $(seq 1 "$N"); do
  echo "Corrida $i/$N: download (30 s)"
  iperf3 -c "$SRV" -t 30 -R -J > "$DIR/down_$i.json"; sleep 3
  echo "Corrida $i/$N: upload (30 s)"
  iperf3 -c "$SRV" -t 30 -J > "$DIR/up_$i.json"; sleep 3
done
iw dev "$IF" link > "$DIR/link_fim.txt"

python3 - "$DIR" <<'EOF'
import json, glob, sys, re, statistics as st
d = sys.argv[1]
for k, nome in (("down", "Download"), ("up", "Upload")):
    v = []
    for f in sorted(glob.glob(f"{d}/{k}_*.json")):
        try:
            v.append(json.load(open(f))["end"]["sum_received"]["bits_per_second"] / 1e6)
        except Exception:
            print(f"  aviso: {f} falhou (servidor ligado?)")
    if v:
        print(f"{nome}: média {st.mean(v):.1f} Mbit/s  (corridas: {', '.join(f'{x:.0f}' for x in v)})")
t = [float(x) for x in re.findall(r"time=([\d.]+)", open(f"{d}/ping.txt").read())]
if t:
    print(f"Ping: média {st.mean(t):.2f} ms | jitter (desvio) {st.pstdev(t):.2f} ms | perdas {100*(1-len(t)/150):.0f}%")
else:
    print("Ping: sem respostas")
EOF
echo "Dados guardados em $DIR"
